import 'dart:convert';

import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:visualcheckup/core/l10n/locale_controller.dart';
import 'package:visualcheckup/features/labs_vitals/data/lab_document_picker.dart';
import 'package:visualcheckup/features/labs_vitals/data/lab_report_analyzer.dart';
import 'package:visualcheckup/features/labs_vitals/domain/lab_models.dart';

class AiLabExtractionResult {
  const AiLabExtractionResult({
    required this.items,
    this.detectedDate,
    this.hospitalName,
  });

  final List<LabTestItem> items;
  final DateTime? detectedDate;
  final String? hospitalName;
}

abstract class LabDocumentAiExtractor {
  bool get isAvailable;
  Future<AiLabExtractionResult> extractFromDocument(PickedLabDocument document);
}

/// Authenticated lab-document extractor.
///
/// Production sends the document only to a Firebase Cloud Function. The Gemini
/// API key remains in server-side secret configuration and is never shipped
/// with the mobile application.
class GeminiLabReportExtractor implements LabDocumentAiExtractor {
  const GeminiLabReportExtractor();

  @override
  bool get isAvailable {
    try {
      return Firebase.apps.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<AiLabExtractionResult> extractFromDocument(
    PickedLabDocument document,
  ) async {
    if (!isAvailable) {
      throw StateError(
        LocaleController.isActiveTurkish
            ? 'Lab belgesi analizi için güvenli bulut bağlantısı yapılandırılmamış.'
            : 'Secure cloud connection for lab document analysis is not configured.',
      );
    }

    final callable = FirebaseFunctions.instanceFor(region: 'europe-west1')
        .httpsCallable(
          'extractLabReport',
          options: HttpsCallableOptions(timeout: const Duration(seconds: 40)),
        );
    final result = await callable.call<Map<dynamic, dynamic>>({
      'mimeType': document.mimeType,
      'documentBase64': base64Encode(document.bytes),
    });
    final text = result.data['text']?.toString();
    if (text == null || text.trim().isEmpty) {
      throw StateError(
        LocaleController.isActiveTurkish
            ? 'Güvenli laboratuvar analizi boş sonuç döndürdü.'
            : 'Secure lab analysis returned an empty result.',
      );
    }
    return parseAiJson(text);
  }

  static AiLabExtractionResult parseAiJson(String rawJson) {
    final cleaned = rawJson
        .trim()
        .replaceFirst(RegExp(r'^```json\s*'), '')
        .replaceFirst(RegExp(r'^```\s*'), '')
        .replaceFirst(RegExp(r'\s*```$'), '')
        .trim();

    final decoded = jsonDecode(cleaned) as Map<String, dynamic>;
    final hospitalName = (decoded['hospitalName'] as String?)?.trim();
    final rawDate = (decoded['reportDate'] as String?)?.trim();
    DateTime? detectedDate;
    if (rawDate != null && rawDate.isNotEmpty) {
      detectedDate = DateTime.tryParse(rawDate);
    }

    final rawItems = decoded['items'] as List<dynamic>? ?? const [];
    final byCode = <String, LabTestItem>{};

    for (final entry in rawItems) {
      if (entry is! Map<String, dynamic>) continue;
      final name = (entry['name'] as String?)?.trim() ?? '';
      final rawVal = entry['value'];
      final value = rawVal is num
          ? rawVal.toDouble()
          : double.tryParse(rawVal?.toString().replaceAll(',', '.') ?? '');
      if (name.isEmpty || value == null) continue;

      final item = LabReportAnalyzer.evaluateExtractedItem(
        rawName: name,
        value: value,
        unit: (entry['unit'] as String?)?.trim() ?? '',
        refMin: _parseNullableNum(entry['refMin']),
        refMax: _parseNullableNum(entry['refMax']),
      );
      byCode[item.code] = item;
    }

    return AiLabExtractionResult(
      items: byCode.values.toList(),
      detectedDate: detectedDate,
      hospitalName:
          (hospitalName != null && hospitalName.isNotEmpty) ? hospitalName : null,
    );
  }

  static double? _parseNullableNum(dynamic raw) {
    if (raw == null) return null;
    if (raw is num) return raw.toDouble();
    return double.tryParse(raw.toString().trim().replaceAll(',', '.'));
  }
}
