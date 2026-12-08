import 'package:intl/intl.dart';
import 'package:visualcheckup/core/l10n/locale_controller.dart';
import 'package:visualcheckup/features/checkup/domain/analysis_result.dart';
import 'package:visualcheckup/features/checkup/domain/check_category.dart';
import 'package:visualcheckup/features/labs_vitals/domain/lab_models.dart';
import 'package:visualcheckup/features/labs_vitals/domain/vital_models.dart';

class CrossModuleInsight {
  const CrossModuleInsight({
    required this.title,
    required this.detail,
    required this.sourceLabel,
  });

  final String title;
  final String detail;
  final String sourceLabel;
}

/// Correlates visual checkup findings (Eye, Nail, Tongue, Face, Skin, Urine)
/// with the user's latest saved blood lab reports, blood pressure, and blood
/// sugar logs to surface holistic, doctor-ready connections.
class CrossModuleHealthCorrelator {
  CrossModuleHealthCorrelator._();

  static List<CrossModuleInsight> correlate({
    required AnalysisResult visualResult,
    required List<LabReportRecord> labReports,
    List<BloodPressureReading> bpReadings = const [],
    List<BloodSugarReading> sugarReadings = const [],
    List<AnalysisResult> visualHistory = const [],
  }) {
    final isTr = LocaleController.isActiveTurkish;
    final insights = <CrossModuleInsight>[];
    final df = DateFormat('dd.MM.yyyy');
    final visualText =
        '${visualResult.summaryTitle} ${visualResult.summaryDetail} ${visualResult.observations.join(' ')}'
            .toLowerCase();

    final latestLab = labReports.isEmpty
        ? null
        : ([...labReports]..sort((a, b) => b.reportDate.compareTo(a.reportDate)))
            .first;

    if (latestLab != null && latestLab.items.isNotEmpty) {
      final byCode = {for (final i in latestLab.items) i.code: i};
      final labDateStr = df.format(latestLab.reportDate);

      bool isLow(String code) =>
          byCode[code]?.status == LabStatus.low ||
          byCode[code]?.status == LabStatus.criticalLow;
      bool isHigh(String code) =>
          byCode[code]?.status == LabStatus.high ||
          byCode[code]?.status == LabStatus.criticalHigh;

      // 1. Anemia / Iron / B12 / Folate <-> Nail, Tongue, Face, Eye conjunctiva pallor
      if (visualResult.category == CheckCategory.nail ||
          visualResult.category == CheckCategory.tongue ||
          visualResult.category == CheckCategory.face ||
          visualResult.category == CheckCategory.eye) {
        final lowAnemiaMarkers = [
          if (isLow('HGB')) byCode['HGB']!,
          if (isLow('HCT')) byCode['HCT']!,
          if (isLow('IRON')) byCode['IRON']!,
          if (isLow('FERRITIN')) byCode['FERRITIN']!,
          if (isLow('B12')) byCode['B12']!,
          if (isLow('FOLATE')) byCode['FOLATE']!,
        ];
        final visualMatchesAnemia = visualText.contains('soluk') ||
            visualText.contains('anemi') ||
            visualText.contains('kırıl') ||
            visualText.contains('soyul') ||
            visualText.contains('kaşık') ||
            visualText.contains('beyaz') ||
            visualText.contains('yarık') ||
            visualText.contains('çatlak') ||
            visualText.contains('pale') ||
            visualText.contains('anemia') ||
            visualText.contains('brittle') ||
            visualText.contains('spoon') ||
            visualText.contains('fissure') ||
            visualText.contains('crack') ||
            (visualResult.category != CheckCategory.eye &&
                visualResult.riskLevel != RiskLevel.normal);

        if (lowAnemiaMarkers.isNotEmpty && visualMatchesAnemia) {
          final markerText = lowAnemiaMarkers
              .map((e) => '${e.code} (${e.formattedValue})')
              .join(', ');
          insights.add(
            CrossModuleInsight(
              title: isTr
                  ? 'Kan Tahliliyle Örtüşen Bulgu (Demir / Vitamin Profili)'
                  : 'Lab-Correlated Finding (Iron / Vitamin Profile)',
              detail: isTr
                  ? '$labDateStr tarihli tahlilinizde düşük görünen $markerText değerleri, tırnak/dil/göz kapağı/yüzdeki solukluk, kırılganlık veya çatlak görünümüyle ilişkili olabilir. İki kaydı doktorunuza birlikte göstermeniz faydalı olur.'
                  : 'Low $markerText levels in your $labDateStr lab report may relate to pallor, brittleness, or fissuring across nail, tongue, eyelid, or facial cues. Sharing both records with your physician may be helpful.',
              sourceLabel: isTr ? 'Tahlil • $labDateStr' : 'Lab • $labDateStr',
            ),
          );
        }
      }

      // 2. Liver enzymes (ALT/AST/GGT) <-> Eye/Skin/Urine yellowish tint
      if (visualResult.category == CheckCategory.eye ||
          visualResult.category == CheckCategory.face ||
          visualResult.category == CheckCategory.urine) {
        final highLiver = [
          if (isHigh('ALT')) byCode['ALT']!,
          if (isHigh('AST')) byCode['AST']!,
          if (isHigh('GGT')) byCode['GGT']!,
        ];
        final visualYellow = visualText.contains('sarı') ||
            visualText.contains('koyu') ||
            visualText.contains('yellow') ||
            visualText.contains('jaundice') ||
            visualText.contains('dark');
        if (highLiver.isNotEmpty && visualYellow) {
          final markerText = highLiver
              .map((e) => '${e.code} (${e.formattedValue})')
              .join(', ');
          insights.add(
            CrossModuleInsight(
              title: isTr
                  ? 'Karaciğer Enzimleriyle Birlikte Değerlendirme'
                  : 'Review Together with Liver Enzymes',
              detail: isTr
                  ? '$labDateStr tarihli tahlilinizde yüksek saptanan $markerText değerleri varken göz akında, ciltte veya idrarda sarımsı/koyu ton görülmesi hekim değerlendirmesi gerektirir.'
                  : 'Elevated $markerText values in your $labDateStr report alongside yellowish or dark tones in the sclera, skin, or urine warrant medical evaluation.',
              sourceLabel: isTr ? 'Tahlil • $labDateStr' : 'Lab • $labDateStr',
            ),
          );
        }
      }

      // 3. Infection / Inflammation (WBC/CRP/NEU%) <-> Eye redness, Tongue coating/fissures, Skin redness
      if (visualResult.category == CheckCategory.eye ||
          visualResult.category == CheckCategory.tongue ||
          visualResult.category == CheckCategory.skinCondition) {
        final highInflam = [
          if (isHigh('WBC')) byCode['WBC']!,
          if (isHigh('CRP')) byCode['CRP']!,
          if (isHigh('NEU_PCT')) byCode['NEU_PCT']!,
        ];
        if (highInflam.isNotEmpty && visualResult.riskLevel != RiskLevel.normal) {
          final markerText = highInflam
              .map((e) => '${e.code} (${e.formattedValue})')
              .join(', ');
          insights.add(
            CrossModuleInsight(
              title: isTr
                  ? 'Enfeksiyon / İltihap Belirteçleriyle Bağlantı'
                  : 'Link with Infection / Inflammation Markers',
              detail: isTr
                  ? '$labDateStr tarihli tahlilinizde yüksek görünen $markerText değerleriyle bu görsel bulgu (kızarıklık/pas/hassasiyet) aynı döneme denk geliyor olabilir.'
                  : 'Elevated $markerText levels in your $labDateStr report may coincide with this visual cue (redness, coating, or irritation).',
              sourceLabel: isTr ? 'Tahlil • $labDateStr' : 'Lab • $labDateStr',
            ),
          );
        }
      }

      // 4. Blood Sugar / HbA1c <-> Tongue dryness/fissures, Skin, Urine
      if (isHigh('GLU') || isHigh('HBA1C')) {
        if (visualResult.category == CheckCategory.tongue ||
            visualResult.category == CheckCategory.skinCondition ||
            visualResult.category == CheckCategory.urine) {
          final markers = [
            if (isHigh('GLU'))
              '${isTr ? 'Glukoz' : 'Glucose'} (${byCode['GLU']!.formattedValue})',
            if (isHigh('HBA1C')) 'HbA1c (${byCode['HBA1C']!.formattedValue})',
          ].join(', ');
          insights.add(
            CrossModuleInsight(
              title: isTr
                  ? 'Kan Şekeri Profiliyle İlişkili Takip'
                  : 'Blood Sugar Profile Follow-Up',
              detail: isTr
                  ? '$labDateStr tarihli tahlilinizde yüksek olan $markers nedeniyle ağız/dil kuruluğu, cilt hassasiyeti ve idrar rengi takibi önemlidir.'
                  : 'Due to elevated $markers in your $labDateStr report, monitoring dry mouth/tongue, skin sensitivity, and urine color is important.',
              sourceLabel: isTr ? 'Tahlil • $labDateStr' : 'Lab • $labDateStr',
            ),
          );
        }
      }
    }

    // 5. Elevated Blood Pressure <-> Eye redness / Face flushing
    if (bpReadings.isNotEmpty &&
        (visualResult.category == CheckCategory.eye ||
            visualResult.category == CheckCategory.face) &&
        visualResult.riskLevel != RiskLevel.normal) {
      final latestBp = ([...bpReadings]
            ..sort((a, b) => b.recordedAt.compareTo(a.recordedAt)))
          .first;
      if (latestBp.systolic >= 140 || latestBp.diastolic >= 90) {
        final bpDate = df.format(latestBp.recordedAt);
        insights.add(
          CrossModuleInsight(
            title: isTr
                ? 'Yüksek Tansiyon Kaydıyla Birlikte Değerlendirin'
                : 'Review Alongside Elevated Blood Pressure Log',
            detail: isTr
                ? '$bpDate tarihli son tansiyon ölçümünüz ${latestBp.formatted} (${latestBp.category.label}). Göz kanlanması veya yüzde kızarıklık eşlik ediyorsa tansiyonunuzu tekrar ölçmeniz önerilir.'
                : 'Your latest blood pressure log on $bpDate was ${latestBp.formatted} (${_localizedBpCategoryLabel(latestBp.category, isTr)}). If eye redness or facial flushing persists, consider rechecking your blood pressure.',
            sourceLabel: isTr ? 'Tansiyon • $bpDate' : 'BP • $bpDate',
          ),
        );
      }
    }

    // 6. Elevated Home Blood Sugar <-> Tongue / Urine
    if (sugarReadings.isNotEmpty &&
        (visualResult.category == CheckCategory.tongue ||
            visualResult.category == CheckCategory.urine)) {
      final latestSugar = ([...sugarReadings]
            ..sort((a, b) => b.recordedAt.compareTo(a.recordedAt)))
          .first;
      if (latestSugar.valueMgDl >= 180) {
        final sugarDate = df.format(latestSugar.recordedAt);
        insights.add(
          CrossModuleInsight(
            title: isTr
                ? 'Yüksek Şeker Ölçümüyle İlişki'
                : 'Link with Elevated Blood Sugar Reading',
            detail: isTr
                ? '$sugarDate tarihli kan şekeri ölçümünüz ${latestSugar.formatted}. Yüksek şeker dönemlerinde ağız kuruluğu ve sıvı ihtiyacı artabilir.'
                : 'Your blood sugar reading on $sugarDate was ${latestSugar.formatted}. Dry mouth and hydration needs can increase during high glucose periods.',
            sourceLabel: isTr ? 'Kan Şekeri • $sugarDate' : 'Blood Sugar • $sugarDate',
          ),
        );
      }
    }

    // 7. Multi-Module Visual Triads across recent visual checks (within 14 days)
    if (visualHistory.isNotEmpty) {
      final recentOthers = visualHistory.where((r) {
        if (r.id == visualResult.id || r.category == visualResult.category) {
          return false;
        }
        final diffDays = visualResult.createdAt.difference(r.createdAt).inDays.abs();
        return diffDays <= 14;
      }).toList();

      bool hasAnyCue(AnalysisResult r, List<String> keywords) {
        final combined =
            '${r.summaryTitle} ${r.summaryDetail} ${r.matchedFindingIds.join(' ')}'
                .toLowerCase();
        return keywords.any(combined.contains);
      }

      // 7a. Hepatobiliary / Jaundice Triad: Eye/Face yellow + Dark urine / Clay stool
      final currentJaundiceCue =
          (visualResult.category == CheckCategory.eye &&
                  hasAnyCue(visualResult, ['sarı', 'yellow', 'jaundice'])) ||
              (visualResult.category == CheckCategory.urine &&
                  hasAnyCue(visualResult, ['kehribar', 'çay', 'amber', 'dark_amber'])) ||
              (visualResult.category == CheckCategory.stool &&
                  hasAnyCue(visualResult, ['kil', 'beyaz', 'clay', 'pale_clay'])) ||
              (visualResult.category == CheckCategory.face &&
                  hasAnyCue(visualResult, ['sarı', 'yellow', 'jaundice']));
      if (currentJaundiceCue) {
        final partner = recentOthers.where((r) {
          if (r.category == CheckCategory.eye || r.category == CheckCategory.face) {
            return hasAnyCue(r, ['sarı', 'yellow', 'jaundice']);
          }
          if (r.category == CheckCategory.urine) {
            return hasAnyCue(r, ['kehribar', 'çay', 'amber', 'dark_amber']);
          }
          if (r.category == CheckCategory.stool) {
            return hasAnyCue(r, ['kil', 'beyaz', 'clay', 'pale_clay']);
          }
          return false;
        }).firstOrNull;
        if (partner != null) {
          final partnerDate = df.format(partner.createdAt);
          insights.add(
            CrossModuleInsight(
              title: isTr
                  ? 'Çoklu Modül Sarılık / Safra Yolu Uyarısı'
                  : 'Multi-Module Jaundice / Biliary Awareness Alert',
              detail: isTr
                  ? '${partner.category.title} kaydınızdaki "${partner.summaryTitle}" bulgusu ile bugünkü ${visualResult.category.title} bulgunuz birlikte görüldüğünde karaciğer/safra yolu (bilirubin) değerlendirmesi için gecikmeden Dahiliye uzmanına başvurmanız önerilir.'
                  : 'Seeing a flagged cue in your ${_localizedCategoryTitle(partner.category, isTr)} log alongside today\'s ${_localizedCategoryTitle(visualResult.category, isTr)} finding suggests consulting an internal medicine physician promptly for liver/biliary (bilirubin) evaluation.',
              sourceLabel: isTr ? 'Çapraz Görsel • $partnerDate' : 'Cross-Check • $partnerDate',
            ),
          );
        }
      }

      // 7b. Multi-Site Anemia Pallor Triad: Nail + Tongue + Eye conjunctiva + Face
      final currentAnemiaCue = (visualResult.category == CheckCategory.nail ||
              visualResult.category == CheckCategory.tongue ||
              visualResult.category == CheckCategory.eye ||
              visualResult.category == CheckCategory.face) &&
          hasAnyCue(visualResult, [
            'soluk',
            'anemi',
            'pale',
            'anemia',
            'conjunctiva_pallor',
            'kaşık',
            'spoon',
            'yarık',
            'fissure',
          ]);
      if (currentAnemiaCue) {
        final partner = recentOthers.where((r) {
          return (r.category == CheckCategory.nail ||
                  r.category == CheckCategory.tongue ||
                  r.category == CheckCategory.eye ||
                  r.category == CheckCategory.face) &&
              hasAnyCue(r, [
                'soluk',
                'anemi',
                'pale',
                'anemia',
                'conjunctiva_pallor',
                'kaşık',
                'spoon',
                'yarık',
                'fissure',
              ]);
        }).firstOrNull;
        if (partner != null) {
          final partnerDate = df.format(partner.createdAt);
          insights.add(
            CrossModuleInsight(
              title: isTr
                  ? 'Çoklu Bölge Anemi (Kansızlık) Ön Farkındalığı'
                  : 'Multi-Site Pallor / Anemia Awareness',
              detail: isTr
                  ? 'Hem ${partner.category.title} hem de ${visualResult.category.title} taramalarında solukluk/eksiklik ipucu saptandı. Birden fazla bölgede solukluk görülmesi tam kan sayımı (HGB, Ferritin, Demir, B12, Folat) kontrolünü destekler.'
                  : 'Pallor or deficiency cues appeared across both ${_localizedCategoryTitle(partner.category, isTr)} and ${_localizedCategoryTitle(visualResult.category, isTr)} checks. Multi-site pallor supports discussing a CBC, ferritin, iron, B12, and folate check with your clinician.',
              sourceLabel: isTr ? 'Çapraz Görsel • $partnerDate' : 'Cross-Check • $partnerDate',
            ),
          );
        }
      }

      // 7c. Cardiopulmonary Oxygenation / Cyanosis Triad: Nail + Tongue + Face
      final currentCyanosisCue = (visualResult.category == CheckCategory.nail ||
              visualResult.category == CheckCategory.tongue ||
              visualResult.category == CheckCategory.face) &&
          hasAnyCue(visualResult, ['mor', 'mavi', 'siyanoz', 'cyanot', 'purple', 'blue']);
      if (currentCyanosisCue) {
        final partner = recentOthers.where((r) {
          return (r.category == CheckCategory.nail ||
                  r.category == CheckCategory.tongue ||
                  r.category == CheckCategory.face) &&
              hasAnyCue(r, ['mor', 'mavi', 'siyanoz', 'cyanot', 'purple', 'blue']);
        }).firstOrNull;
        if (partner != null) {
          final partnerDate = df.format(partner.createdAt);
          insights.add(
            CrossModuleInsight(
              title: isTr
                  ? 'Çoklu Bölge Morarma (Oksijenlenme / Dolaşım Uyarısı)'
                  : 'Multi-Site Bluish / Circulation Alert',
              detail: isTr
                  ? 'Hem ${partner.category.title} hem de ${visualResult.category.title} kayıtlarında mor/mavimsi ton saptandı. Nefes darlığı, çarpıntı veya göğüs rahatsızlığı eşlik ediyorsa acil tıbbi değerlendirme alın.'
                  : 'Bluish or purplish tones were detected across both ${_localizedCategoryTitle(partner.category, isTr)} and ${_localizedCategoryTitle(visualResult.category, isTr)} checks. Seek urgent medical care if accompanied by shortness of breath, palpitations, or chest discomfort.',
              sourceLabel: isTr ? 'Çapraz Görsel • $partnerDate' : 'Cross-Check • $partnerDate',
            ),
          );
        }
      }
    }

    return insights;
  }

  static String _localizedBpCategoryLabel(
    BloodPressureCategory category,
    bool isTr,
  ) {
    if (isTr) return category.label;
    switch (category) {
      case BloodPressureCategory.low:
        return 'Low Blood Pressure';
      case BloodPressureCategory.normal:
        return 'Normal Range';
      case BloodPressureCategory.elevated:
        return 'Elevated';
      case BloodPressureCategory.highStage1:
        return 'Stage 1 High';
      case BloodPressureCategory.highStage2:
        return 'Stage 2 High';
      case BloodPressureCategory.crisis:
        return 'Hypertensive Crisis';
    }
  }

  static String _localizedCategoryTitle(CheckCategory category, bool isTr) {
    if (isTr) return category.title;
    switch (category) {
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
}
