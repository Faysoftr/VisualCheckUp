import 'package:intl/intl.dart';
import 'package:visualcheckup/core/constants/medical_disclaimer.dart';
import 'package:visualcheckup/features/checkup/domain/analysis_result.dart';
import 'package:visualcheckup/features/checkup/domain/check_category.dart';
import 'package:visualcheckup/features/checkup/domain/tongue_visual_assessment.dart';

/// Structured non-diagnostic observation summary designed to help users share
/// chronological visual observations and questions during a doctor visit.
class DoctorVisitReport {
  const DoctorVisitReport({
    required this.currentResult,
    required this.previousCategoryResults,
    required this.recommendedSpecialty,
    required this.colorHex,
    required this.questionsForDoctor,
  });

  final AnalysisResult currentResult;
  final List<AnalysisResult> previousCategoryResults;
  final String recommendedSpecialty;
  final String colorHex;
  final List<String> questionsForDoctor;

  bool get hasTimelineHistory => previousCategoryResults.isNotEmpty;

  String toShareableText({bool isTr = true}) {
    final dateFmt = DateFormat('dd.MM.yyyy HH:mm');
    final buffer = StringBuffer()
      ..writeln(
        isTr
            ? '=== VisualCheckUp • Doktora Hazırlık Özeti ==='
            : '=== VisualCheckUp • Doctor Visit Preparation Summary ===',
      )
      ..writeln('${isTr ? 'Tarih' : 'Date'}: ${dateFmt.format(currentResult.createdAt)}')
      ..writeln(
        '${isTr ? 'Alan' : 'Area'}: ${isTr ? currentResult.category.title : _categoryEn(currentResult.category)}',
      )
      ..writeln(
        '${isTr ? 'Durum' : 'Status'}: ${isTr ? currentResult.riskLevel.label : _riskEn(currentResult.riskLevel)}',
      )
      ..writeln('${isTr ? 'Danışılabilecek Bölüm' : 'Suggested Department'}: $recommendedSpecialty')
      ..writeln('${isTr ? 'Özet' : 'Summary'}: ${currentResult.summaryTitle}')
      ..writeln('${isTr ? 'Detay' : 'Details'}: ${currentResult.summaryDetail}')
      ..writeln(
        isTr
            ? 'Renk Kaydı: $colorHex (${currentResult.whiteBalanceCalibrated ? 'Beyaz referans ile kalibre edildi' : 'Standart ölçüm / renk kartı'})'
            : 'Color Log: $colorHex (${currentResult.whiteBalanceCalibrated ? 'White-reference calibrated' : 'Standard measurement / color card'})',
      );

    if (currentResult.baselineComparisonNote != null) {
      buffer.writeln(
        '${isTr ? 'Kişisel Normal Kıyas' : 'Personal Baseline Comparison'}: ${currentResult.baselineComparisonNote}',
      );
    }

    if (currentResult.tongueAssessment != null) {
      final ta = currentResult.tongueAssessment!;
      buffer
        ..writeln(
          isTr
              ? '\nYapılandırılmış Dil Görsel Özeti (${ta.pipelineVersion}):'
              : '\nStructured Tongue Visual Summary (${ta.pipelineVersion}):',
        )
        ..writeln('- ${isTr ? 'Taban Rengi' : 'Base Color'}: ${ta.baseColor.label(isTr)}')
        ..writeln(
          '- ${isTr ? 'Pas / Kaplama' : 'Coating'}: ${ta.coatingLevel.label(isTr)} (${ta.coatingColor.label(isTr)})',
        )
        ..writeln('- ${isTr ? 'Yüzey Dokusu' : 'Surface Texture'}: ${ta.texture.label(isTr)}')
        ..writeln(
          '- ${isTr ? 'Çatlak (Fissür)' : 'Fissures'}: ${ta.fissuresPresent ? (isTr ? 'Var' : 'Present') : (isTr ? 'Yok' : 'None')}',
        )
        ..writeln('- ${isTr ? 'Görünür Lezyon' : 'Visible Lesion'}: ${ta.lesionStatus.label(isTr)}')
        ..writeln(
          isTr
              ? '- Segmentasyon Güveni: %${(ta.segmentationConfidence * 100).round()} (${ta.segmentationBackend})'
              : '- Segmentation Confidence: ${(ta.segmentationConfidence * 100).round()}% (${ta.segmentationBackend})',
        )
        ..writeln(
          isTr
              ? '- Görsel Bulgu Güveni: %${(ta.visualFindingConfidence * 100).round()} (${ta.featureBackend})'
              : '- Finding Confidence: ${(ta.visualFindingConfidence * 100).round()}% (${ta.featureBackend})',
        )
        ..writeln(
          '- ${isTr ? 'Klinik Değerlendirme' : 'Clinical Assessment'}: ${ta.clinicalStatus.label(isTr)}',
        );
    }

    if (currentResult.clinicalMetrics.isNotEmpty) {
      buffer.writeln(
        isTr ? '\nKantitatif Görsel Ölçümler:' : '\nQuantitative Visual Metrics:',
      );
      for (final entry in currentResult.clinicalMetrics.entries) {
        buffer.writeln('- ${entry.key}: ${entry.value}');
      }
    }

    if (currentResult.observations.isNotEmpty) {
      buffer.writeln(isTr ? '\nGözlemler:' : '\nObservations:');
      for (final item in currentResult.observations) {
        buffer.writeln('- $item');
      }
    }

    if (currentResult.warningFlags.isNotEmpty) {
      buffer.writeln(isTr ? '\nDikkat Çeken Belirtiler:' : '\nAttention Flags:');
      for (final flag in currentResult.warningFlags) {
        buffer.writeln('! $flag');
      }
    }

    if (previousCategoryResults.isNotEmpty) {
      buffer.writeln(
        isTr ? '\nÖnceki Kayıtlarla Zaman Çizelgesi:' : '\nTimeline with Previous Records:',
      );
      for (final prev in previousCategoryResults) {
        buffer.writeln(
          '- ${dateFmt.format(prev.createdAt)}: ${prev.summaryTitle} (${isTr ? prev.riskLevel.label : _riskEn(prev.riskLevel)})',
        );
      }
    }

    if (questionsForDoctor.isNotEmpty) {
      buffer.writeln(
        isTr ? '\nDoktorunuza Sorabileceğiniz Sorular:' : '\nQuestions to Ask Your Doctor:',
      );
      for (final q in questionsForDoctor) {
        buffer.writeln('? $q');
      }
    }

    buffer
      ..writeln('\n---')
      ..writeln(
        isTr
            ? MedicalDisclaimer.shortBanner
            : 'For informational and visual self-awareness only; does not provide a medical diagnosis.',
      );
    return buffer.toString().trim();
  }

  static String _categoryEn(CheckCategory c) {
    switch (c) {
      case CheckCategory.eye:
        return 'Eye (Sclera)';
      case CheckCategory.nail:
        return 'Nail';
      case CheckCategory.tongue:
        return 'Tongue';
      case CheckCategory.face:
        return 'Face & Skin';
      case CheckCategory.skinCondition:
        return 'Skin Conditions';
      case CheckCategory.urine:
        return 'Urine Color';
      case CheckCategory.stool:
        return 'Stool Color';
    }
  }

  static String _riskEn(RiskLevel r) {
    switch (r) {
      case RiskLevel.normal:
        return 'Normal Appearance';
      case RiskLevel.attention:
        return 'Follow-Up Advised';
      case RiskLevel.urgent:
        return 'Doctor Review Advised';
    }
  }
}

class DoctorReportBuilder {
  DoctorReportBuilder._();

  static DoctorVisitReport build({
    required AnalysisResult currentResult,
    List<AnalysisResult> allHistory = const [],
    bool isTr = true,
  }) {
    final previous = allHistory
        .where(
          (item) =>
              item.category == currentResult.category &&
              item.id != currentResult.id,
        )
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    final rgb = currentResult.dominantColorValue & 0x00FFFFFF;
    final colorHex = '#${rgb.toRadixString(16).padLeft(6, '0').toUpperCase()}';

    var specialty = isTr
        ? currentResult.category.recommendedSpecialty
        : _specialtyEn(currentResult.category);
    if (currentResult.category == CheckCategory.skinCondition &&
        currentResult.summaryTitle.toLowerCase().contains('morluk')) {
      specialty = currentResult.riskLevel == RiskLevel.urgent
          ? (isTr ? 'Dahiliye veya Hematoloji' : 'Internal Medicine or Hematology')
          : (isTr ? 'Dahiliye veya Dermatoloji' : 'Internal Medicine or Dermatology');
    }

    return DoctorVisitReport(
      currentResult: currentResult,
      previousCategoryResults: previous.take(4).toList(),
      recommendedSpecialty: specialty,
      colorHex: colorHex,
      questionsForDoctor: _questionsFor(currentResult, isTr: isTr),
    );
  }

  static String _specialtyEn(CheckCategory c) {
    switch (c) {
      case CheckCategory.eye:
        return 'Ophthalmology / Internal Medicine';
      case CheckCategory.nail:
      case CheckCategory.face:
      case CheckCategory.skinCondition:
        return 'Dermatology / Internal Medicine';
      case CheckCategory.tongue:
        return 'ENT / Dentistry / Internal Medicine';
      case CheckCategory.urine:
        return 'Urology / Internal Medicine';
      case CheckCategory.stool:
        return 'Gastroenterology / Internal Medicine';
    }
  }

  static List<String> _questionsFor(
    AnalysisResult result, {
    bool isTr = true,
  }) {
    final questions = <String>[];
    switch (result.category) {
      case CheckCategory.skinCondition:
        final lower = result.summaryTitle.toLowerCase();
        if (lower.contains('morluk') || lower.contains('bruise')) {
          questions.addAll(
            isTr
                ? const [
                    'Bu morluk için tam kan sayımı (trombosit) veya pıhtılaşma testi yaptırmam gerekir mi?',
                    'Kullandığım ilaç veya takviyeler kolay morarmaya yol açıyor olabilir mi?',
                    'Morluğun kaç gün içinde tamamen açılmasını beklemeliyim?',
                  ]
                : const [
                    'Should I have a complete blood count (platelets) or clotting panel for this bruising?',
                    'Could any of my medications or supplements be increasing bruising?',
                    'Within how many days should I expect this bruise to fade completely?',
                  ],
          );
        } else if (lower.contains('siğil') || lower.contains('wart')) {
          questions.addAll(
            isTr
                ? const [
                    'Bu kabartı siğil mi, nasır mı yoksa farklı bir cilt lezyonu mu?',
                    'Bu bölge için en güvenli tedavi yöntemi (kriyoterapi veya reçeteli ürün) hangisidir?',
                    'Çevreye veya diğer bölgelere bulaşmaması için nelere dikkat etmeliyim?',
                  ]
                : const [
                    'Is this bump a wart, callus, or another type of skin lesion?',
                    'What is the safest treatment approach for this area?',
                    'What precautions should I take to prevent spreading?',
                  ],
          );
        } else if (lower.contains('yüz') || lower.contains('face') || lower.contains('spot')) {
          questions.addAll(
            isTr
                ? const [
                    'Bu yüz lekesi güneş lekesi/melazma mı yoksa dermoskopik takip gerektiren bir pigment lezyonu mu?',
                    'Leke bakımı veya işlem öncesi hangi güneş koruyucu ve içerikleri önerirsiniz?',
                  ]
                : const [
                    'Is this facial spot a sun spot/melasma or a pigmented lesion needing dermoscopic tracking?',
                    'Which sunscreen and gentle topical routine do you recommend?',
                  ],
          );
        } else {
          questions.addAll(
            isTr
                ? const [
                    'Bu leke/ben için dermatoskopi muayenesi gerekir mi?',
                    'Boyut, renk veya kenar değişimini ne sıklıkla takip etmeliyim?',
                    'Güneşten korunma veya topikal bakım için ne önerirsiniz?',
                  ]
                : const [
                    'Does this spot or mole need a dermoscopic examination?',
                    'How often should I monitor changes in size, color, or borders?',
                    'What sun protection or skincare approach do you recommend?',
                  ],
          );
        }
      case CheckCategory.eye:
        questions.addAll(
          isTr
              ? const [
                  'Göz akındaki bu renk değişimi ışık/yorgunluk kaynaklı mı yoksa kan tahlili (bilirubin vb.) gerekir mi?',
                  'Kızarıklık veya kuruluk için güvenli damla öneriniz nedir?',
                ]
              : const [
                  'Could this eye tone be fatigue/lighting related, or do I need blood tests (bilirubin, etc.)?',
                  'Which lubricating eye drops are safe for redness or dryness?',
                ],
        );
      case CheckCategory.nail:
        questions.addAll(
          isTr
              ? const [
                  'Tırnaktaki bu renk/yapı değişimi mantar, travma veya vitamin/demir eksikliği ile ilişkili olabilir mi?',
                  'Kan tahlili veya mikroskobik mantar incelemesi gerekir mi?',
                ]
              : const [
                  'Could this nail change be related to fungus, trauma, or iron/vitamin levels?',
                  'Are blood tests or microscopic fungal testing warranted?',
                ],
        );
      case CheckCategory.tongue:
        questions.addAll(
          isTr
              ? const [
                  'Dildeki bu görünüm ağız kuruluğu, mantar veya vitamin eksikliği ile ilgili olabilir mi?',
                  'Hangi durumlarda ileri inceleme gerekir?',
                ]
              : const [
                  'Could this tongue appearance be linked to dry mouth, thrush, or vitamin levels?',
                  'Under what signs is further evaluation needed?',
                ],
        );
      case CheckCategory.face:
        questions.addAll(
          isTr
              ? const [
                  'Cilt tonundaki bu solgunluk/kızarıklık için tam kan sayımı veya dermatoloji değerlendirmesi önerir misiniz?',
                  'Günlük bakım ve güneş koruması açısından nelere dikkat etmeliyim?',
                ]
              : const [
                  'Do you recommend a CBC or dermatology check for this pallor or redness?',
                  'What daily skincare and sun protection precautions should I follow?',
                ],
        );
      case CheckCategory.urine:
        questions.addAll(
          isTr
              ? const [
                  'Bu idrar rengi hidrasyon/beslenme kaynaklı mı yoksa tam idrar tahlili (TİT) yaptırmalı mıyım?',
                  'Kullandığım ilaç veya takviyeler bu renk değişimine yol açabilir mi?',
                ]
              : const [
                  'Is this urine tone hydration/food-related, or should I get a urinalysis?',
                  'Could any medication or vitamin I take cause this color shift?',
                ],
        );
      case CheckCategory.stool:
        questions.addAll(
          isTr
              ? const [
                  'Bu renk değişimi diyet veya ilaç (demir/bizmut vb.) kaynaklı olabilir mi?',
                  'Gaitada gizli kan veya kan tahlili yaptırmam gerekir mi?',
                ]
              : const [
                  'Could this stool color change come from food or iron/bismuth medications?',
                  'Do I need a fecal occult blood test or blood work?',
                ],
        );
    }

    if (result.riskLevel == RiskLevel.urgent) {
      questions.insert(
        0,
        isTr
            ? 'Bu bulgu için ne kadar kısa sürede ileri tetkik yaptırmalıyım?'
            : 'How soon should I schedule diagnostic follow-up for this finding?',
      );
    }

    return questions;
  }
}
