import 'dart:io';

import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart' as sf;
import 'package:visualcheckup/core/constants/medical_disclaimer.dart';
import 'package:visualcheckup/features/checkup/domain/analysis_result.dart';
import 'package:visualcheckup/features/checkup/domain/check_category.dart';
import 'package:visualcheckup/features/growth/data/growth_calculator.dart';
import 'package:visualcheckup/features/growth/domain/growth_models.dart';
import 'package:visualcheckup/features/labs_vitals/domain/lab_models.dart';
import 'package:visualcheckup/features/labs_vitals/domain/vital_models.dart';

/// Generates a print-ready, Turkish-Unicode clinical summary PDF for doctor
/// visits and shares/saves it via the native OS share sheet.
class LabReportPdfGenerator {
  LabReportPdfGenerator._();

  static Future<Uint8List> generateSummaryPdf({
    required LabReportRecord report,
    LabReportRecord? previousReport,
    bool isTr = true,
  }) async {
    final document = sf.PdfDocument();
    document.pageSettings.size = sf.PdfPageSize.a4;
    document.pageSettings.margins.all = 36;

    final fonts = await _loadFonts();
    final df = DateFormat('dd.MM.yyyy');
    final primaryTeal = sf.PdfColor(15, 118, 110);
    final softTint = sf.PdfColor(240, 250, 248);
    final darkInk = sf.PdfColor(23, 35, 34);
    final mutedInk = sf.PdfColor(92, 108, 106);

    var page = document.pages.add();
    final pageWidth = page.getClientSize().width;
    var y = 0.0;

    // 1. Header Banner
    page.graphics.drawRectangle(
      brush: sf.PdfSolidBrush(primaryTeal),
      bounds: Rect.fromLTWH(0, y, pageWidth, 62),
    );
    page.graphics.drawString(
      isTr
          ? 'VisualCheckUp • Doktor Görüşmesi Tahlil Özeti'
          : 'VisualCheckUp • Doctor Visit Lab Summary',
      fonts.title,
      brush: sf.PdfBrushes.white,
      bounds: Rect.fromLTWH(14, y + 12, pageWidth - 28, 22),
    );
    page.graphics.drawString(
      isTr
          ? 'Rapor Tarihi: ${df.format(report.reportDate)}   |   Danışılabilecek Bölüm: ${report.suggestedSpecialty}'
          : 'Report Date: ${df.format(report.reportDate)}   |   Suggested Department: ${report.suggestedSpecialty}',
      fonts.small,
      brush: sf.PdfSolidBrush(sf.PdfColor(220, 245, 240)),
      bounds: Rect.fromLTWH(14, y + 36, pageWidth - 28, 18),
    );
    y += 74;

    // 2. Metadata & Summary Card
    final metaLines = <String>[
      '${isTr ? 'Rapor' : 'Report'}: ${report.title}',
      if (report.hasAttachment)
        '${isTr ? 'Ekli Belge' : 'Attachment'}: ${report.attachmentFileName}',
      if (report.hospitalDiagnosis != null)
        '${isTr ? 'Hastane / Doktor Teşhisi' : 'Hospital / Doctor Diagnosis'}: ${report.hospitalDiagnosis}',
      if (report.userComplaintNote != null)
        '${isTr ? 'Şikayet / Not' : 'Complaint / Note'}: ${report.userComplaintNote}',
      '${isTr ? 'Genel Özet' : 'Summary'}: ${report.overallSummary}',
    ];
    final metaText = metaLines.join('\n');
    final metaLayout = sf.PdfTextElement(
      text: metaText,
      font: fonts.body,
      brush: sf.PdfSolidBrush(darkInk),
    ).draw(
      page: page,
      bounds: Rect.fromLTWH(10, y + 8, pageWidth - 20, 0),
    )!;
    final boxHeight = (metaLayout.bounds.bottom - y) + 10;
    page.graphics.drawRectangle(
      pen: sf.PdfPen(sf.PdfColor(195, 224, 219), width: 0.8),
      bounds: Rect.fromLTWH(0, y, pageWidth, boxHeight),
    );
    page = metaLayout.page;
    y = metaLayout.bounds.bottom + 18;

    // 3. Holistic Clinical Evaluation / Correlations
    if (report.contextualInterpretation != null &&
        report.contextualInterpretation!.trim().isNotEmpty) {
      final heading = sf.PdfTextElement(
        text: isTr
            ? 'Bütüncül Ön Değerlendirme & Klinik Örüntüler'
            : 'Holistic Pre-Evaluation & Clinical Patterns',
        font: fonts.section,
        brush: sf.PdfSolidBrush(primaryTeal),
      ).draw(
        page: page,
        bounds: Rect.fromLTWH(0, y, pageWidth, 0),
      )!;
      page = heading.page;
      y = heading.bounds.bottom + 6;

      final bodyRes = sf.PdfTextElement(
        text: report.contextualInterpretation!.trim(),
        font: fonts.body,
        brush: sf.PdfSolidBrush(darkInk),
      ).draw(
        page: page,
        bounds: Rect.fromLTWH(0, y, pageWidth, 0),
        format: sf.PdfLayoutFormat(layoutType: sf.PdfLayoutType.paginate),
      )!;
      page = bodyRes.page;
      y = bodyRes.bounds.bottom + 16;
    }

    // 4. Structured Lab Values Table (with previous-report comparison if available)
    if (report.items.isNotEmpty) {
      final prevByCode = <String, LabTestItem>{
        if (previousReport != null)
          for (final item in previousReport.items) item.code: item,
      };
      final hasPrev = prevByCode.isNotEmpty;

      final tableTitle = sf.PdfTextElement(
        text: hasPrev
            ? (isTr
                ? 'Tahlil Sonuç Tablosu (${report.items.length} Parametre • Önceki Rapor: ${df.format(previousReport!.reportDate)})'
                : 'Lab Results Table (${report.items.length} Parameters • Previous Report: ${df.format(previousReport!.reportDate)})')
            : (isTr
                ? 'Tahlil Sonuç Tablosu (${report.items.length} Parametre)'
                : 'Lab Results Table (${report.items.length} Parameters)'),
        font: fonts.section,
        brush: sf.PdfSolidBrush(primaryTeal),
      ).draw(
        page: page,
        bounds: Rect.fromLTWH(0, y, pageWidth, 0),
      )!;
      page = tableTitle.page;
      y = tableTitle.bounds.bottom + 8;

      final grid = sf.PdfGrid();
      grid.columns.add(count: hasPrev ? 5 : 4);
      grid.headers.add(1);

      final header = grid.headers[0];
      header.cells[0].value = isTr ? 'Parametre' : 'Parameter';
      header.cells[1].value = isTr ? 'Sonuç' : 'Result';
      header.cells[2].value = isTr ? 'Referans' : 'Reference';
      header.cells[3].value = isTr ? 'Durum' : 'Status';
      if (hasPrev) {
        header.cells[4].value = isTr ? 'Öncekiyle Kıyas' : 'vs Previous';
      }

      header.style = sf.PdfGridRowStyle(
        backgroundBrush: sf.PdfSolidBrush(primaryTeal),
        textBrush: sf.PdfBrushes.white,
        font: fonts.tableHeader,
      );

      for (var i = 0; i < report.items.length; i++) {
        final item = report.items[i];
        final row = grid.rows.add();
        row.cells[0].value = item.name;
        row.cells[1].value = item.formattedValue;
        row.cells[2].value = item.referenceRangeText;
        row.cells[3].value = isTr ? item.status.label : _labStatusEn(item.status);

        if (hasPrev) {
          final prev = prevByCode[item.code];
          if (prev == null) {
            row.cells[4].value = '-';
          } else {
            final d = item.value - prev.value;
            if (d.abs() < 0.005) {
              row.cells[4].value = isTr ? 'Sabit' : 'Stable';
            } else {
              final sign = d > 0 ? '+' : '';
              row.cells[4].value =
                  '$sign${_fmtCompact(d)} (${isTr ? 'önceki' : 'prev'}: ${_fmtCompact(prev.value)})';
            }
          }
        }

        final isAbnormal = item.status.isAbnormal;
        final bg = isAbnormal
            ? (item.status.isCritical
                ? sf.PdfColor(255, 232, 232)
                : sf.PdfColor(255, 245, 230))
            : (i.isEven ? sf.PdfColor(255, 255, 255) : softTint);

        row.style = sf.PdfGridRowStyle(
          backgroundBrush: sf.PdfSolidBrush(bg),
          textBrush: sf.PdfSolidBrush(
            isAbnormal ? sf.PdfColor(175, 55, 35) : darkInk,
          ),
          font: isAbnormal ? fonts.tableBold : fonts.tableBody,
        );
      }

      grid.style = sf.PdfGridStyle(
        cellPadding: sf.PdfPaddings(left: 6, right: 6, top: 5, bottom: 5),
        borderOverlapStyle: sf.PdfBorderOverlapStyle.inside,
      );
      grid.repeatHeader = true;

      final gridRes = grid.draw(
        page: page,
        bounds: Rect.fromLTWH(0, y, pageWidth, 0),
        format: sf.PdfLayoutFormat(layoutType: sf.PdfLayoutType.paginate),
      )!;
      page = gridRes.page;
      y = gridRes.bounds.bottom + 16;
    }

    // 5. Follow-up Questions for Doctor
    if (report.followUpQuestions.isNotEmpty) {
      if (y > page.getClientSize().height - 90) {
        page = document.pages.add();
        y = 0;
      }
      final qHead = sf.PdfTextElement(
        text: isTr
            ? 'Doktorunuza Sorabileceğiniz Sorular'
            : 'Questions to Ask Your Doctor',
        font: fonts.section,
        brush: sf.PdfSolidBrush(primaryTeal),
      ).draw(
        page: page,
        bounds: Rect.fromLTWH(0, y, pageWidth, 0),
      )!;
      page = qHead.page;
      y = qHead.bounds.bottom + 6;

      final qText = report.followUpQuestions.map((q) => '• $q').join('\n');
      final qBody = sf.PdfTextElement(
        text: qText,
        font: fonts.body,
        brush: sf.PdfSolidBrush(darkInk),
      ).draw(
        page: page,
        bounds: Rect.fromLTWH(0, y, pageWidth, 0),
        format: sf.PdfLayoutFormat(layoutType: sf.PdfLayoutType.paginate),
      )!;
      page = qBody.page;
      y = qBody.bounds.bottom + 14;
    }

    // 6. Medical Disclaimer Footer
    if (y > page.getClientSize().height - 45) {
      page = document.pages.add();
      y = 0;
    }
    sf.PdfTextElement(
      text: isTr
          ? MedicalDisclaimer.shortBanner
          : 'For informational and visual self-awareness only; does not provide a medical diagnosis.',
      font: fonts.small,
      brush: sf.PdfSolidBrush(mutedInk),
    ).draw(
      page: page,
      bounds: Rect.fromLTWH(0, y, pageWidth, 0),
    );

    final bytes = Uint8List.fromList(await document.save());
    document.dispose();
    return bytes;
  }

  /// Generates the summary PDF, writes it to a temporary file, and opens the
  /// native Android/iOS Share sheet so the user can save, print, or send it
  /// to their doctor.
  static Future<File> saveAndShareSummaryPdf({
    required LabReportRecord report,
    LabReportRecord? previousReport,
    bool isTr = true,
  }) async {
    final pdfBytes = await generateSummaryPdf(
      report: report,
      previousReport: previousReport,
      isTr: isTr,
    );
    final dir = await getTemporaryDirectory();
    final dateTag = DateFormat('yyyy-MM-dd').format(report.reportDate);
    final filePath =
        '${dir.path}${Platform.pathSeparator}VisualCheckUp_${isTr ? 'Tahlil_Ozeti' : 'Lab_Summary'}_$dateTag.pdf';
    final file = File(filePath);
    await file.writeAsBytes(pdfBytes, flush: true);

    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path, mimeType: 'application/pdf')],
        subject: isTr
            ? 'VisualCheckUp Tahlil Özeti ($dateTag)'
            : 'VisualCheckUp Lab Summary ($dateTag)',
        text: isTr
            ? 'Doktor görüşmesi için hazırlanmış kan tahlili özet raporu.'
            : 'Blood test summary report prepared for your doctor visit.',
      ),
    );
    return file;
  }

  /// Generates a unified A4 "Holistic Doctor File PDF" combining the user's
  /// latest blood test report, blood pressure & blood sugar logs, and recent
  /// visual checks in one doctor-ready file.
  static Future<Uint8List> generateHolisticDoctorPdf({
    required String profileName,
    List<LabReportRecord> labReports = const [],
    List<BloodPressureReading> bpReadings = const [],
    List<BloodSugarReading> sugarReadings = const [],
    List<AnalysisResult> visualChecks = const [],
    List<AdultBodyMeasurement> adultBodyLogs = const [],
    bool isTr = true,
  }) async {
    final document = sf.PdfDocument();
    document.pageSettings.size = sf.PdfPageSize.a4;
    document.pageSettings.margins.all = 36;

    final fonts = await _loadFonts();
    final df = DateFormat('dd.MM.yyyy');
    final dtf = DateFormat('dd.MM.yyyy HH:mm');
    final primaryTeal = sf.PdfColor(15, 118, 110);
    final darkInk = sf.PdfColor(23, 35, 34);
    final mutedInk = sf.PdfColor(92, 108, 106);

    var page = document.pages.add();
    final pageWidth = page.getClientSize().width;
    var y = 0.0;

    page.graphics.drawRectangle(
      brush: sf.PdfSolidBrush(primaryTeal),
      bounds: Rect.fromLTWH(0, y, pageWidth, 60),
    );
    page.graphics.drawString(
      isTr
          ? 'VisualCheckUp • Bütüncül Doktor Dosyası'
          : 'VisualCheckUp • Holistic Doctor File',
      fonts.title,
      brush: sf.PdfBrushes.white,
      bounds: Rect.fromLTWH(14, y + 10, pageWidth - 28, 22),
    );
    page.graphics.drawString(
      isTr
          ? 'Profil: $profileName   |   Oluşturma: ${df.format(DateTime.now())}'
          : 'Profile: $profileName   |   Generated: ${df.format(DateTime.now())}',
      fonts.small,
      brush: sf.PdfSolidBrush(sf.PdfColor(220, 245, 240)),
      bounds: Rect.fromLTWH(14, y + 34, pageWidth - 28, 18),
    );
    y += 74;

    // 0. Body Metrics & BMI Summary
    if (adultBodyLogs.isNotEmpty) {
      final latestBody = adultBodyLogs.first;
      final bmi = latestBody.bmi;
      final cat = GrowthCalculator.classifyAdultBmi(bmi);
      final ideal = GrowthCalculator.idealAdultWeightRange(latestBody.heightCm);

      final h = sf.PdfTextElement(
        text: isTr
            ? 'Boy, Kilo & Vücut Kitle İndeksi (VKİ)'
            : 'Height, Weight & Body Mass Index (BMI)',
        font: fonts.section,
        brush: sf.PdfSolidBrush(primaryTeal),
      ).draw(page: page, bounds: Rect.fromLTWH(0, y, pageWidth, 0))!;
      page = h.page;
      y = h.bounds.bottom + 6;

      final bodyText = isTr
          ? 'Son Ölçüm (${df.format(latestBody.recordedAt)}): '
              '${latestBody.heightCm.toStringAsFixed(0)} cm • '
              '${latestBody.weightKg.toStringAsFixed(1)} kg • '
              'VKİ: ${bmi.toStringAsFixed(1)} kg/m² (${cat.label})\n'
              'İdeal Kilo Aralığı: ${ideal.minKg.toStringAsFixed(1)} – ${ideal.maxKg.toStringAsFixed(1)} kg'
          : 'Latest Measurement (${df.format(latestBody.recordedAt)}): '
              '${latestBody.heightCm.toStringAsFixed(0)} cm • '
              '${latestBody.weightKg.toStringAsFixed(1)} kg • '
              'BMI: ${bmi.toStringAsFixed(1)} kg/m² (${cat.localizedLabel(false)})\n'
              'Healthy Weight Range: ${ideal.minKg.toStringAsFixed(1)} – ${ideal.maxKg.toStringAsFixed(1)} kg';

      final res = sf.PdfTextElement(
        text: bodyText,
        font: fonts.body,
        brush: sf.PdfSolidBrush(darkInk),
      ).draw(page: page, bounds: Rect.fromLTWH(0, y, pageWidth, 0))!;
      page = res.page;
      y = res.bounds.bottom + 14;
    }

    void ensureRoom(double minHeight) {
      if (y > page.getClientSize().height - minHeight) {
        page = document.pages.add();
        y = 0;
      }
    }

    // 1. Blood Pressure & Blood Sugar Summary
    if (bpReadings.isNotEmpty || sugarReadings.isNotEmpty) {
      ensureRoom(70);
      final h = sf.PdfTextElement(
        text: isTr
            ? 'Tansiyon & Kan Şekeri Özeti'
            : 'Blood Pressure & Blood Sugar Summary',
        font: fonts.section,
        brush: sf.PdfSolidBrush(primaryTeal),
      ).draw(
        page: page,
        bounds: Rect.fromLTWH(0, y, pageWidth, 0),
        format: sf.PdfLayoutFormat(layoutType: sf.PdfLayoutType.paginate),
      );
      if (h != null) {
        page = h.page;
        y = h.bounds.bottom + 6;
      }

      final lines = <String>[];
      if (bpReadings.isNotEmpty) {
        final avgSys = bpReadings.map((e) => e.systolic).reduce((a, b) => a + b) /
            bpReadings.length;
        final avgDia = bpReadings.map((e) => e.diastolic).reduce((a, b) => a + b) /
            bpReadings.length;
        lines.add(
          isTr
              ? 'Tansiyon (${bpReadings.length} ölçüm • Ortalama: ${avgSys.round()}/${avgDia.round()} mmHg):'
              : 'Blood Pressure (${bpReadings.length} readings • Avg: ${avgSys.round()}/${avgDia.round()} mmHg):',
        );
        for (final bp in bpReadings.take(8)) {
          final pulse = bp.pulse != null
              ? ' • ${isTr ? 'Nabız' : 'Pulse'} ${bp.pulse}'
              : '';
          final bpCat = isTr ? bp.category.label : _bpCategoryEn(bp.category);
          lines.add('  - ${dtf.format(bp.recordedAt)}: ${bp.formatted}$pulse ($bpCat)');
        }
      }
      if (sugarReadings.isNotEmpty) {
        final avgS = sugarReadings.map((e) => e.valueMgDl).reduce((a, b) => a + b) /
            sugarReadings.length;
        lines.add(
          isTr
              ? 'Kan Şekeri (${sugarReadings.length} ölçüm • Ortalama: ${avgS.round()} mg/dL):'
              : 'Blood Sugar (${sugarReadings.length} readings • Avg: ${avgS.round()} mg/dL):',
        );
        for (final s in sugarReadings.take(8)) {
          final mType = isTr ? s.measurementType.label : _sugarTypeEn(s.measurementType);
          final sCat = isTr ? s.category.label : _sugarCatEn(s.category);
          lines.add('  - ${dtf.format(s.recordedAt)}: ${s.formatted} [$mType] ($sCat)');
        }
      }

      final body = sf.PdfTextElement(
        text: lines.join('\n'),
        font: fonts.body,
        brush: sf.PdfSolidBrush(darkInk),
      ).draw(
        page: page,
        bounds: Rect.fromLTWH(0, y, pageWidth, 0),
        format: sf.PdfLayoutFormat(layoutType: sf.PdfLayoutType.paginate),
      );
      if (body != null) {
        page = body.page;
        y = body.bounds.bottom + 14;
      }
    }

    // 2. Latest Lab Report Summary
    if (labReports.isNotEmpty) {
      ensureRoom(70);
      final latest = labReports.first;
      final h = sf.PdfTextElement(
        text: isTr
            ? 'Son Kan Tahlili (${df.format(latest.reportDate)} • ${latest.title})'
            : 'Latest Lab Report (${df.format(latest.reportDate)} • ${latest.title})',
        font: fonts.section,
        brush: sf.PdfSolidBrush(primaryTeal),
      ).draw(
        page: page,
        bounds: Rect.fromLTWH(0, y, pageWidth, 0),
        format: sf.PdfLayoutFormat(layoutType: sf.PdfLayoutType.paginate),
      );
      if (h != null) {
        page = h.page;
        y = h.bounds.bottom + 6;
      }

      final labLines = <String>[
        latest.overallSummary,
        if (latest.contextualInterpretation != null)
          latest.contextualInterpretation!,
        for (final item in latest.items.where((e) => e.status.isAbnormal))
          '  ! ${item.name}: ${item.formattedValue} [${isTr ? item.status.label : _labStatusEn(item.status)}] (Ref: ${item.referenceRangeText})',
      ];
      final body = sf.PdfTextElement(
        text: labLines.join('\n'),
        font: fonts.body,
        brush: sf.PdfSolidBrush(darkInk),
      ).draw(
        page: page,
        bounds: Rect.fromLTWH(0, y, pageWidth, 0),
        format: sf.PdfLayoutFormat(layoutType: sf.PdfLayoutType.paginate),
      );
      if (body != null) {
        page = body.page;
        y = body.bounds.bottom + 14;
      }
    }

    // 3. Recent Visual Checkups
    if (visualChecks.isNotEmpty) {
      ensureRoom(70);
      final h = sf.PdfTextElement(
        text: isTr
            ? 'Son Görsel Kontroller (${visualChecks.length} kayıt)'
            : 'Recent Visual Checkups (${visualChecks.length} records)',
        font: fonts.section,
        brush: sf.PdfSolidBrush(primaryTeal),
      ).draw(
        page: page,
        bounds: Rect.fromLTWH(0, y, pageWidth, 0),
        format: sf.PdfLayoutFormat(layoutType: sf.PdfLayoutType.paginate),
      );
      if (h != null) {
        page = h.page;
        y = h.bounds.bottom + 6;
      }

      final vLines = visualChecks.take(10).map((c) {
        final metricsSuffix = c.clinicalMetrics.isEmpty
            ? ''
            : '\n   ${isTr ? 'Ölçümler' : 'Metrics'}: ${c.clinicalMetrics.entries.take(4).map((e) => '${e.key}=${e.value}').join(' | ')}';
        final catLabel = isTr ? c.category.title : _categoryEn(c.category);
        final riskLabel = isTr ? c.riskLevel.label : _riskEn(c.riskLevel);
        return '• ${df.format(c.createdAt)} — $catLabel: ${c.summaryTitle} [$riskLabel]$metricsSuffix';
      }).join('\n');

      final body = sf.PdfTextElement(
        text: vLines,
        font: fonts.body,
        brush: sf.PdfSolidBrush(darkInk),
      ).draw(
        page: page,
        bounds: Rect.fromLTWH(0, y, pageWidth, 0),
        format: sf.PdfLayoutFormat(layoutType: sf.PdfLayoutType.paginate),
      );
      if (body != null) {
        page = body.page;
        y = body.bounds.bottom + 14;
      }
    }

    if (y > page.getClientSize().height - 45) {
      page = document.pages.add();
      y = 0;
    }
    sf.PdfTextElement(
      text: isTr
          ? MedicalDisclaimer.shortBanner
          : 'For informational and visual self-awareness only; does not provide a medical diagnosis.',
      font: fonts.small,
      brush: sf.PdfSolidBrush(mutedInk),
    ).draw(page: page, bounds: Rect.fromLTWH(0, y, pageWidth, 0));

    final bytes = Uint8List.fromList(await document.save());
    document.dispose();
    return bytes;
  }

  static Future<File> saveAndShareHolisticDoctorPdf({
    required String profileName,
    List<LabReportRecord> labReports = const [],
    List<BloodPressureReading> bpReadings = const [],
    List<BloodSugarReading> sugarReadings = const [],
    List<AnalysisResult> visualChecks = const [],
    List<AdultBodyMeasurement> adultBodyLogs = const [],
    bool isTr = true,
  }) async {
    final pdfBytes = await generateHolisticDoctorPdf(
      profileName: profileName,
      labReports: labReports,
      bpReadings: bpReadings,
      sugarReadings: sugarReadings,
      visualChecks: visualChecks,
      adultBodyLogs: adultBodyLogs,
      isTr: isTr,
    );
    final dir = await getTemporaryDirectory();
    final dateTag = DateFormat('yyyy-MM-dd').format(DateTime.now());
    final file = File(
      '${dir.path}${Platform.pathSeparator}VisualCheckUp_${isTr ? 'Doktor_Dosyasi' : 'Doctor_File'}_$dateTag.pdf',
    );
    await file.writeAsBytes(pdfBytes, flush: true);

    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path, mimeType: 'application/pdf')],
        subject: isTr
            ? 'VisualCheckUp Bütüncül Doktor Dosyası ($dateTag)'
            : 'VisualCheckUp Holistic Doctor File ($dateTag)',
        text: isTr
            ? 'Doktor görüşmesi için hazırlanmış bütüncül sağlık özeti.'
            : 'Holistic health summary prepared for your doctor visit.',
      ),
    );
    return file;
  }

  static String _labStatusEn(LabStatus s) => switch (s) {
        LabStatus.criticalLow => 'Critical Low',
        LabStatus.low => 'Low',
        LabStatus.normal => 'Normal',
        LabStatus.high => 'High',
        LabStatus.criticalHigh => 'Critical High',
      };

  static String _bpCategoryEn(BloodPressureCategory c) => switch (c) {
        BloodPressureCategory.low => 'Low BP',
        BloodPressureCategory.normal => 'Normal',
        BloodPressureCategory.elevated => 'Elevated',
        BloodPressureCategory.highStage1 => 'Stage 1 High',
        BloodPressureCategory.highStage2 => 'Stage 2 High',
        BloodPressureCategory.crisis => 'Hypertensive Crisis',
      };

  static String _sugarTypeEn(SugarMeasurementType t) => switch (t) {
        SugarMeasurementType.fasting => 'Fasting',
        SugarMeasurementType.postMeal => 'Post-Meal (2h)',
        SugarMeasurementType.random => 'Random',
      };

  static String _sugarCatEn(BloodSugarCategory c) => switch (c) {
        BloodSugarCategory.hypoglycemia => 'Low Blood Sugar',
        BloodSugarCategory.normal => 'Normal',
        BloodSugarCategory.borderline => 'Borderline',
        BloodSugarCategory.high => 'High Blood Sugar',
        BloodSugarCategory.veryHigh => 'Very High Sugar',
      };

  static String _categoryEn(CheckCategory c) => switch (c) {
        CheckCategory.eye => 'Eye (Sclera)',
        CheckCategory.nail => 'Nail',
        CheckCategory.tongue => 'Tongue',
        CheckCategory.face => 'Face & Skin',
        CheckCategory.skinCondition => 'Skin Conditions',
        CheckCategory.urine => 'Urine Color',
        CheckCategory.stool => 'Stool Color',
      };

  static String _riskEn(RiskLevel r) => switch (r) {
        RiskLevel.normal => 'Normal',
        RiskLevel.attention => 'Follow-Up',
        RiskLevel.urgent => 'Doctor Review',
      };

  static Future<_PdfFontSet> _loadFonts() async {
    try {
      Uint8List regBytes;
      Uint8List boldBytes;
      try {
        final regData = await rootBundle.load('assets/fonts/roboto-regular.ttf');
        final boldData = await rootBundle.load('assets/fonts/roboto-bold.ttf');
        regBytes = regData.buffer.asUint8List();
        boldBytes = boldData.buffer.asUint8List();
      } catch (_) {
        regBytes = await File('assets/fonts/roboto-regular.ttf').readAsBytes();
        boldBytes = await File('assets/fonts/roboto-bold.ttf').readAsBytes();
      }
      return _PdfFontSet(
        title: sf.PdfTrueTypeFont(boldBytes, 15),
        section: sf.PdfTrueTypeFont(boldBytes, 11.5),
        body: sf.PdfTrueTypeFont(regBytes, 9.8),
        small: sf.PdfTrueTypeFont(regBytes, 8.5),
        tableHeader: sf.PdfTrueTypeFont(boldBytes, 9.2),
        tableBody: sf.PdfTrueTypeFont(regBytes, 9.0),
        tableBold: sf.PdfTrueTypeFont(boldBytes, 9.0),
      );
    } catch (_) {
      return _PdfFontSet(
        title: sf.PdfStandardFont(
          sf.PdfFontFamily.helvetica,
          15,
          style: sf.PdfFontStyle.bold,
        ),
        section: sf.PdfStandardFont(
          sf.PdfFontFamily.helvetica,
          11.5,
          style: sf.PdfFontStyle.bold,
        ),
        body: sf.PdfStandardFont(sf.PdfFontFamily.helvetica, 9.8),
        small: sf.PdfStandardFont(sf.PdfFontFamily.helvetica, 8.5),
        tableHeader: sf.PdfStandardFont(
          sf.PdfFontFamily.helvetica,
          9.2,
          style: sf.PdfFontStyle.bold,
        ),
        tableBody: sf.PdfStandardFont(sf.PdfFontFamily.helvetica, 9.0),
        tableBold: sf.PdfStandardFont(
          sf.PdfFontFamily.helvetica,
          9.0,
          style: sf.PdfFontStyle.bold,
        ),
      );
    }
  }

  static String _fmtCompact(double v) {
    if ((v - v.roundToDouble()).abs() < 0.001) {
      return v.round().toString();
    }
    final two = v.toStringAsFixed(2);
    return two.endsWith('0') ? v.toStringAsFixed(1) : two;
  }
}

class _PdfFontSet {
  const _PdfFontSet({
    required this.title,
    required this.section,
    required this.body,
    required this.small,
    required this.tableHeader,
    required this.tableBody,
    required this.tableBold,
  });

  final sf.PdfFont title;
  final sf.PdfFont section;
  final sf.PdfFont body;
  final sf.PdfFont small;
  final sf.PdfFont tableHeader;
  final sf.PdfFont tableBody;
  final sf.PdfFont tableBold;
}
