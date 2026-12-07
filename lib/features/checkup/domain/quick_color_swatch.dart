import 'package:flutter/material.dart';
import 'package:visualcheckup/features/checkup/domain/analysis_result.dart';
import 'package:visualcheckup/features/checkup/domain/check_category.dart';

/// A single curated color swatch for camera-free rapid visual logging
/// (urine hydration chart and stool awareness chart).
class QuickColorSwatch {
  const QuickColorSwatch({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.riskLevel,
    required this.summaryDetail,
    required this.observations,
    required this.recommendations,
    this.warningFlags = const [],
    this.canBeBenignFoodOrMed = false,
    this.referenceFindingId,
  });

  final String id;
  final String title;
  final String subtitle;
  final Color color;
  final RiskLevel riskLevel;
  final String summaryDetail;
  final List<String> observations;
  final List<String> recommendations;
  final List<String> warningFlags;
  final bool canBeBenignFoodOrMed;
  final String? referenceFindingId;
}

class QuickContextOption {
  const QuickContextOption({
    required this.id,
    required this.label,
    required this.note,
    this.isFoodOrMedication = false,
    this.isRedFlagSymptom = false,
  });

  final String id;
  final String label;
  final String note;
  final bool isFoodOrMedication;
  final bool isRedFlagSymptom;
}

/// Standard gastroenterology Bristol Stool Form Scale (Types 1–7).
class BristolStoolType {
  const BristolStoolType({
    required this.typeNumber,
    required this.title,
    required this.detail,
    required this.clinicalCue,
    this.isAbnormal = false,
  });

  final int typeNumber;
  final String title;
  final String detail;
  final String clinicalCue;
  final bool isAbnormal;
}

class QuickColorCardCatalog {
  QuickColorCardCatalog._();

  static List<BristolStoolType> bristolScaleFor({bool isTr = true}) =>
      isTr ? bristolScale : bristolScaleEn;

  static const List<BristolStoolType> bristolScaleEn = [
    BristolStoolType(
      typeNumber: 1,
      title: 'Type 1 • Hard Lumps',
      detail: 'Separate hard lumps (nut-like)',
      clinicalCue: 'Clear constipation — increase water and dietary fiber.',
      isAbnormal: true,
    ),
    BristolStoolType(
      typeNumber: 2,
      title: 'Type 2 • Lumpy & Hard',
      detail: 'Sausage-shaped but lumpy and hard',
      clinicalCue: 'Mild constipation tendency — activity and fiber recommended.',
      isAbnormal: true,
    ),
    BristolStoolType(
      typeNumber: 3,
      title: 'Type 3 • Cracked Sausage',
      detail: 'Sausage-shaped with cracks on the surface',
      clinicalCue: 'Normal healthy transit range.',
    ),
    BristolStoolType(
      typeNumber: 4,
      title: 'Type 4 • Smooth & Soft',
      detail: 'Smooth, soft, and easy to pass',
      clinicalCue: 'Ideal digestion and hydration balance.',
    ),
    BristolStoolType(
      typeNumber: 5,
      title: 'Type 5 • Soft Blobs',
      detail: 'Soft blobs with clear-cut edges',
      clinicalCue: 'Slightly low fiber or faster transit.',
    ),
    BristolStoolType(
      typeNumber: 6,
      title: 'Type 6 • Mushy / Loose',
      detail: 'Fluffy pieces with ragged edges, mushy stool',
      clinicalCue: 'Mild diarrhea tendency — increase fluid intake.',
      isAbnormal: true,
    ),
    BristolStoolType(
      typeNumber: 7,
      title: 'Type 7 • Entirely Liquid',
      detail: 'Watery, no solid pieces',
      clinicalCue:
          'Acute diarrhea — fluid/electrolyte support and medical care if lasting 48+ hours.',
      isAbnormal: true,
    ),
  ];

  static const List<BristolStoolType> bristolScale = [
    BristolStoolType(
      typeNumber: 1,
      title: 'Tip 1 • Sert Topaklar',
      detail: 'Ayrı sert topaklar (fındık gibi)',
      clinicalCue: 'Belirgin kabızlık — su ve lif alımını artırın.',
      isAbnormal: true,
    ),
    BristolStoolType(
      typeNumber: 2,
      title: 'Tip 2 • Topaklı Sert',
      detail: 'Topaklı, sert ve sosis şeklinde',
      clinicalCue: 'Hafif kabızlık eğilimi — hareket ve lif önerilir.',
      isAbnormal: true,
    ),
    BristolStoolType(
      typeNumber: 3,
      title: 'Tip 3 • Çatlaklı Şekilli',
      detail: 'Yüzeyinde ince çatlaklar olan şekilli',
      clinicalCue: 'İdeal bağırsak geçişi aralığı.',
    ),
    BristolStoolType(
      typeNumber: 4,
      title: 'Tip 4 • Pürüzsüz Yumuşak',
      detail: 'Pürüzsüz, yumuşak ve kolay geçişli',
      clinicalCue: 'En ideal sindirim ve hidrasyon dengesi.',
    ),
    BristolStoolType(
      typeNumber: 5,
      title: 'Tip 5 • Yumuşak Parçalar',
      detail: 'Keskin kenarlı yumuşak parçalar',
      clinicalCue: 'Lif azlığı veya hafif hızlı geçiş.',
    ),
    BristolStoolType(
      typeNumber: 6,
      title: 'Tip 6 • Lapa / Dağınık',
      detail: 'Pürüzlü kenarlı yumuşak lapa kıvamı',
      clinicalCue: 'Hafif ishal eğilimi — sıvı alımını artırın.',
      isAbnormal: true,
    ),
    BristolStoolType(
      typeNumber: 7,
      title: 'Tip 7 • Tamamen Sulu',
      detail: 'Katı parça içermeyen tamamen sıvı',
      clinicalCue: 'Akut ishal — sıvı/elektrolit desteği ve 48+ saat sürerse hekim kontrolü gerekir.',
      isAbnormal: true,
    ),
  ];

  static List<QuickColorSwatch> swatchesFor(
    CheckCategory category, {
    bool isTr = true,
  }) {
    switch (category) {
      case CheckCategory.urine:
        return isTr ? _urineSwatches : _urineSwatchesEn;
      case CheckCategory.stool:
        return isTr ? _stoolSwatches : _stoolSwatchesEn;
      default:
        return const [];
    }
  }

  static List<QuickContextOption> contextOptionsFor(
    CheckCategory category, {
    bool isTr = true,
  }) {
    switch (category) {
      case CheckCategory.urine:
        return isTr ? _urineContextOptions : _urineContextOptionsEn;
      case CheckCategory.stool:
        return isTr ? _stoolContextOptions : _stoolContextOptionsEn;
      default:
        return const [];
    }
  }

  static String? _resolveFindingId(QuickColorSwatch swatch) {
    if (swatch.referenceFindingId != null) return swatch.referenceFindingId;
    return switch (swatch.id) {
      'urine_clear' => 'urine_clear_overhydrated',
      'urine_straw' => 'urine_healthy_pale_straw',
      'urine_amber' => 'urine_dark_yellow_dehydration',
      'urine_cloudy' => 'urine_cloudy_foamy',
      'urine_tea' => 'urine_dark_amber_tea',
      'urine_pink_red' => 'urine_pink_red_hematuria',
      'stool_brown' => 'stool_healthy_brown',
      'stool_green' => 'stool_greenish',
      'stool_yellow' => 'stool_yellow_greasy',
      'stool_pale_clay' => 'stool_pale_clay_white',
      'stool_black_tar' => 'stool_black_tarry_melena',
      'stool_red' => 'stool_bright_red_blood',
      _ => null,
    };
  }

  static AnalysisResult buildResult({
    required CheckCategory category,
    required QuickColorSwatch swatch,
    Set<String> selectedContextIds = const {},
    BristolStoolType? bristolType,
    DateTime? now,
    bool isTr = true,
  }) {
    final timestamp = now ?? DateTime.now();
    final options = contextOptionsFor(category, isTr: isTr);
    final selectedOptions =
        options.where((o) => selectedContextIds.contains(o.id)).toList();

    final hasFoodOrMed = selectedOptions.any((o) => o.isFoodOrMedication);
    final hasRedFlag = selectedOptions.any((o) => o.isRedFlagSymptom);

    var riskLevel = swatch.riskLevel;
    if (hasRedFlag && riskLevel == RiskLevel.normal) {
      riskLevel = RiskLevel.attention;
    } else if (hasRedFlag && riskLevel == RiskLevel.attention) {
      riskLevel = RiskLevel.urgent;
    }
    if (bristolType != null &&
        bristolType.isAbnormal &&
        riskLevel == RiskLevel.normal) {
      riskLevel = RiskLevel.attention;
    }

    final observations = <String>[
      isTr
          ? 'Kamerasız renk kartı seçimi: ${swatch.title}'
          : 'Camera-free color card selection: ${swatch.title}',
      ...swatch.observations,
      if (bristolType != null)
        isTr
            ? 'Bristol Kıvam Skalası: ${bristolType.title} — ${bristolType.clinicalCue}'
            : 'Bristol Stool Scale: ${bristolType.title} — ${bristolType.clinicalCue}',
      for (final opt in selectedOptions) opt.note,
    ];

    final recommendations = <String>[...swatch.recommendations];
    final warningFlags = <String>[...swatch.warningFlags];

    if (hasFoodOrMed && swatch.canBeBenignFoodOrMed) {
      recommendations.insert(
        0,
        isTr
            ? 'Seçtiğiniz gıda/ilaç/takviye geçici renk değişimi yapabilir; 24–48 saat içinde normale dönmezse doktora danışın.'
            : 'The selected food, supplement, or medication can temporarily alter color; consult a doctor if it does not normalize within 24–48 hours.',
      );
    }

    if (hasRedFlag) {
      warningFlags.add(
        isTr
            ? 'Eşlik eden rahatsızlık belirtisi işaretlendi; gecikmeden bir sağlık uzmanına başvurmanız önerilir.'
            : 'An accompanying discomfort symptom was selected; prompt evaluation by a healthcare professional is advised.',
      );
    }

    final refId = _resolveFindingId(swatch);
    final metrics = <String, String>{
      if (isTr) 'Yöntem': 'Standart Renk Kartı' else 'Method': 'Standard Color Card',
      if (bristolType != null)
        (isTr ? 'Bristol Kıvamı' : 'Bristol Consistency'):
            '${isTr ? 'Tip' : 'Type'} ${bristolType.typeNumber} (${bristolType.title.split('•').last.trim()})',
    };

    return AnalysisResult(
      id: 'quick_${category.id}_${timestamp.microsecondsSinceEpoch}',
      category: category,
      riskLevel: riskLevel,
      summaryTitle: swatch.title,
      summaryDetail: swatch.summaryDetail,
      dominantColorValue: swatch.color.toARGB32(),
      observations: observations,
      recommendations: recommendations,
      warningFlags: warningFlags,
      confidence: 0.90,
      createdAt: timestamp,
      whiteBalanceCalibrated: false,
      lightingNote: isTr
          ? 'Fotoğraf çekmeden standart renk kartı üzerinden doğrudan kullanıcı seçimiyle kaydedildi.'
          : 'Logged directly via the standard color chart without taking a photo.',
      matchedFindingIds: refId != null ? [refId] : const [],
      clinicalMetrics: metrics,
    );
  }

  static const List<QuickColorSwatch> _urineSwatches = [
    QuickColorSwatch(
      id: 'urine_clear',
      title: 'Çok Açık / Şeffaf',
      subtitle: 'Çok yüksek sıvı alımı',
      color: Color(0xFFF6F8E8),
      riskLevel: RiskLevel.normal,
      summaryDetail:
          'Oldukça açık ve berrak idrar genellikle bol su tüketimini gösterir.',
      observations: [
        'Renk neredeyse şeffaf / çok açık tonda.',
        'Sıvı alımınız yüksek görünüyor.',
      ],
      recommendations: [
        'Susama hissine göre dengeli su içmeye devam edin; aşırı sıvı yüklenmesinden kaçının.',
      ],
    ),
    QuickColorSwatch(
      id: 'urine_straw',
      title: 'Açık Saman Sarısı',
      subtitle: 'İdeal hidrasyon aralığı',
      color: Color(0xFFF3E49A),
      riskLevel: RiskLevel.normal,
      summaryDetail:
          'Açık saman sarısı, günlük sıvı dengesinin sağlıklı aralıkta olduğuna işaret eden olağan görünümdür.',
      observations: [
        'İdeal hidrasyon skalasına uyumlu açık sarı ton.',
      ],
      recommendations: [
        'Mevcut su tüketim alışkanlığınızı sürdürün.',
      ],
    ),
    QuickColorSwatch(
      id: 'urine_amber',
      title: 'Koyu Sarı / Kehribar',
      subtitle: 'Sıvı alımı azalmış olabilir',
      color: Color(0xFFDCA62A),
      riskLevel: RiskLevel.attention,
      summaryDetail:
          'Yoğun sarı veya kehribar tonu sıklıkla yetersiz su tüketimine ya da B vitamini kullanımına bağlıdır.',
      observations: [
        'Yoğun sarı / kehribar tonu seçildi.',
      ],
      recommendations: [
        'Gün içinde 2–3 bardak su içtikten sonra rengin açılıp açılmadığını tekrar kontrol edin.',
        'Su tüketimine rağmen koyuluk sürerse Dahiliye veya Üroloji uzmanına danışın.',
      ],
      canBeBenignFoodOrMed: true,
    ),
    QuickColorSwatch(
      id: 'urine_cloudy',
      title: 'Bulanık / Köpüklü',
      subtitle: 'Tekrarlıyorsa kontrol önerilir',
      color: Color(0xFFE0D5A6),
      riskLevel: RiskLevel.attention,
      summaryDetail:
          'Tekrarlayan bulanıklık veya kalıcı köpüklenme idrar yolu enfeksiyonu ya da protein kaçağı açısından basit bir idrar tahlili gerektirebilir.',
      observations: [
        'Bulanık veya köpüklü görünüm seçildi.',
      ],
      recommendations: [
        'Durum birkaç kez tekrarlıyorsa tam idrar tahlili (TİT) için doktora başvurun.',
        'Yanma, ateş veya yan ağrısı varsa beklemeyin.',
      ],
      warningFlags: [
        'Kalıcı bulanıklık veya köpüklenme tekrarlıyorsa idrar tahlili önerilir.',
      ],
    ),
    QuickColorSwatch(
      id: 'urine_tea',
      title: 'Çay / Kola Kahverengisi',
      subtitle: 'Doktor değerlendirmesi önerilir',
      color: Color(0xFF8B4F24),
      riskLevel: RiskLevel.urgent,
      summaryDetail:
          'Çay veya kola rengindeki koyu kahverengi idrar; yoğun sıvı kaybı, karaciğer/safra yolu veya kas yıkımı gibi tıbbi değerlendirme gerektiren durumlarla ilişkili olabilir.',
      observations: [
        'Belirgin koyu kahverengi / çay tonu seçildi.',
      ],
      recommendations: [
        'Kısa sürede Dahiliye veya Üroloji uzmanına başvurarak idrar ve kan tahlili yaptırın.',
        'Göz akında sararma veya halsizlik eşlik ediyorsa gecikmeyin.',
      ],
      warningFlags: [
        'Koyu çay/kola rengi idrar mutlaka hekim değerlendirmesi gerektirir.',
      ],
      canBeBenignFoodOrMed: true,
    ),
    QuickColorSwatch(
      id: 'urine_pink_red',
      title: 'Pembe / Kırmızımsı',
      subtitle: 'Hekim değerlendirmesi önerilir',
      color: Color(0xFFC94B57),
      riskLevel: RiskLevel.urgent,
      summaryDetail:
          'Pembe veya kırmızımsı idrar pancar/böğürtlen gibi gıdalardan kaynaklanabilse de idrarda kan (hematüri) olasılığının dışlanması için doktor kontrolü önemlidir.',
      observations: [
        'Pembe / kırmızımsı renk tonu seçildi.',
      ],
      recommendations: [
        'Yakın zamanda renk veren gıda tüketmediyseniz vakit kaybetmeden Üroloji veya Dahiliye uzmanına başvurun.',
        'Ağrı, yanma veya pıhtı varsa acil değerlendirme alın.',
      ],
      warningFlags: [
        'Gıda/ilaç kaynaklı değilse idrarda kan olasılığı mutlaka araştırılmalıdır.',
      ],
      canBeBenignFoodOrMed: true,
    ),
  ];

  static const List<QuickContextOption> _urineContextOptions = [
    QuickContextOption(
      id: 'urine_food_med',
      label: 'Pancar / B vitamini / renk veren ilaç kullandım',
      note: 'Ek bilgi: Renk değiştirebilen gıda, vitamin veya ilaç kullanımı işaretlendi.',
      isFoodOrMedication: true,
    ),
    QuickContextOption(
      id: 'urine_low_water',
      label: 'Bugün normalden az su içtim',
      note: 'Ek bilgi: Gün içinde düşük su tüketimi belirtildi.',
    ),
    QuickContextOption(
      id: 'urine_burning',
      label: 'Yanma, ağrı veya sık idrar var',
      note: 'Ek bilgi: İdrar yaparken yanma/ağrı veya sık idrar belirtisi işaretlendi.',
      isRedFlagSymptom: true,
    ),
  ];

  static const List<QuickColorSwatch> _stoolSwatches = [
    QuickColorSwatch(
      id: 'stool_brown',
      title: 'Normal Kahverengi',
      subtitle: 'Olağan görünüm',
      color: Color(0xFF7B4F2C),
      riskLevel: RiskLevel.normal,
      summaryDetail:
          'Açık ile koyu kahverengi arası tonlar normal sindirim ve safra akışına uyumlu olağan görünümdür.',
      observations: [
        'Standart kahverengi skalaya uyumlu seçim.',
      ],
      recommendations: [
        'Eşlik eden şikayet yoksa olağan takibe devam edebilirsiniz.',
      ],
    ),
    QuickColorSwatch(
      id: 'stool_green',
      title: 'Yeşilimsi',
      subtitle: 'Diyet veya hızlı bağırsak geçişi',
      color: Color(0xFF567346),
      riskLevel: RiskLevel.attention,
      summaryDetail:
          'Yeşil yapraklı sebzeler, demir takviyeleri veya ishal gibi hızlı bağırsak geçişi geçici yeşil tona yol açabilir.',
      observations: [
        'Yeşilimsi ton seçildi.',
      ],
      recommendations: [
        'Diyet kaynaklı değilse ve birkaç günden uzun sürerse Gastroenteroloji veya Dahiliye uzmanına danışın.',
      ],
      canBeBenignFoodOrMed: true,
    ),
    QuickColorSwatch(
      id: 'stool_yellow',
      title: 'Sarı / Yağlı Görünüm',
      subtitle: 'Sürerse sindirim değerlendirmesi',
      color: Color(0xFFC8A03E),
      riskLevel: RiskLevel.attention,
      summaryDetail:
          'Tekrarlayan sarı, kötü kokulu veya yağlı görünüm emilim/sindirim değerlendirmesi gerektirebilir.',
      observations: [
        'Sarımsı / yağlı görünüm tonu seçildi.',
      ],
      recommendations: [
        'Birkaç gün içinde düzelmezse veya kilo kaybı/şişkinlik eşlik ediyorsa Gastroenteroloji uzmanına başvurun.',
      ],
    ),
    QuickColorSwatch(
      id: 'stool_pale_clay',
      title: 'Açık Kil / Beyazımsı',
      subtitle: 'Safra akışı için doktor kontrolü',
      color: Color(0xFFD5CCB8),
      riskLevel: RiskLevel.urgent,
      summaryDetail:
          'Açık kil, macun veya beyazımsı dışkı safra akışında azalma olasılığı açısından tıbbi değerlendirme gerektirir.',
      observations: [
        'Açık kil / soluk ton seçildi.',
      ],
      recommendations: [
        'Koyu idrar veya ciltte/gözde sararma eşlik ediyorsa vakit kaybetmeden bir sağlık kuruluşuna başvurun.',
      ],
      warningFlags: [
        'Açık kil veya beyazımsı dışkı safra/karaciğer değerlendirmesi gerektirir.',
      ],
    ),
    QuickColorSwatch(
      id: 'stool_black_tar',
      title: 'Siyah / Katran Rengi',
      subtitle: 'Demir/bizmut yoksa acil kontrol',
      color: Color(0xFF232020),
      riskLevel: RiskLevel.urgent,
      summaryDetail:
          'Demir takviyesi veya bizmut içeren mide ilacı kullanmıyorsanız siyah, yapışkan (katranımsı) dışkı üst sindirim sistemi kanaması açısından acil tıbbi değerlendirme gerektirir.',
      observations: [
        'Çok koyu siyah / katran rengi seçildi.',
      ],
      recommendations: [
        'Demir veya bizmut ilacı kullanmıyorsanız aynı gün içinde acil veya Gastroenteroloji değerlendirmesi alın.',
        'Baş dönmesi, halsizlik veya karın ağrısı varsa acil servise başvurun.',
      ],
      warningFlags: [
        'İlaç kaynaklı olmayan siyah/katran dışkı acil tıbbi değerlendirme gerektirir.',
      ],
      canBeBenignFoodOrMed: true,
    ),
    QuickColorSwatch(
      id: 'stool_red',
      title: 'Parlak Kırmızı / Kanlı',
      subtitle: 'Doktor değerlendirmesi önerilir',
      color: Color(0xFFA82C32),
      riskLevel: RiskLevel.urgent,
      summaryDetail:
          'Parlak kırmızı görünüm pancar gibi gıdalardan kaynaklanabilse de hemoroid, çatlak veya alt sindirim sistemi kanamasının değerlendirilmesi için doktor muayenesi gerekir.',
      observations: [
        'Parlak kırmızı / kanlı görünüm tonu seçildi.',
      ],
      recommendations: [
        'Gıda kaynaklı olduğundan emin değilseniz Gastroenteroloji veya Genel Cerrahi uzmanına başvurun.',
        'Aktif kanama, baygınlık hissi veya şiddetli ağrıda acil servise gidin.',
      ],
      warningFlags: [
        'Kırmızı/kanlı dışkı göz ardı edilmemeli ve hekim tarafından değerlendirilmelidir.',
      ],
      canBeBenignFoodOrMed: true,
    ),
  ];

  static const List<QuickContextOption> _stoolContextOptions = [
    QuickContextOption(
      id: 'stool_iron_bismuth',
      label: 'Demir veya bizmut (mide) ilacı kullandım',
      note: 'Ek bilgi: Demir veya bizmut içeren ilaç kullanımı işaretlendi.',
      isFoodOrMedication: true,
    ),
    QuickContextOption(
      id: 'stool_food',
      label: 'Pancar, ıspanak veya koyu renkli gıda tükettim',
      note: 'Ek bilgi: Renk değiştirebilen gıda tüketimi işaretlendi.',
      isFoodOrMedication: true,
    ),
    QuickContextOption(
      id: 'stool_pain_dizzy',
      label: 'Karın ağrısı, halsizlik veya baş dönmesi var',
      note: 'Ek bilgi: Karın ağrısı, halsizlik veya baş dönmesi belirtisi işaretlendi.',
      isRedFlagSymptom: true,
    ),
  ];

  static const List<QuickColorSwatch> _urineSwatchesEn = [
    QuickColorSwatch(
      id: 'urine_clear',
      title: 'Very Pale / Clear',
      subtitle: 'Very high fluid intake',
      color: Color(0xFFF6F8E8),
      riskLevel: RiskLevel.normal,
      summaryDetail:
          'Very pale and clear urine typically indicates generous water intake.',
      observations: [
        'Color is nearly transparent / very pale.',
        'Fluid intake appears high.',
      ],
      recommendations: [
        'Continue balanced hydration according to thirst and avoid over-drinking.',
      ],
    ),
    QuickColorSwatch(
      id: 'urine_straw',
      title: 'Pale Straw Yellow',
      subtitle: 'Ideal hydration range',
      color: Color(0xFFF3E49A),
      riskLevel: RiskLevel.normal,
      summaryDetail:
          'Pale straw yellow is the expected healthy appearance indicating balanced daily hydration.',
      observations: [
        'Light yellow tone aligned with ideal hydration range.',
      ],
      recommendations: [
        'Maintain your current water intake habit.',
      ],
    ),
    QuickColorSwatch(
      id: 'urine_amber',
      title: 'Dark Yellow / Amber',
      subtitle: 'Fluid intake may be low',
      color: Color(0xFFDCA62A),
      riskLevel: RiskLevel.attention,
      summaryDetail:
          'Deep yellow or amber urine is commonly linked to low water intake or B-vitamin supplements.',
      observations: [
        'Concentrated yellow / amber tone selected.',
      ],
      recommendations: [
        'Drink 2–3 glasses of water over the next hours and recheck if color lightens.',
        'If dark color persists despite hydration, consult Internal Medicine or Urology.',
      ],
      canBeBenignFoodOrMed: true,
    ),
    QuickColorSwatch(
      id: 'urine_cloudy',
      title: 'Cloudy / Foamy',
      subtitle: 'Checkup advised if persistent',
      color: Color(0xFFE0D5A6),
      riskLevel: RiskLevel.attention,
      summaryDetail:
          'Persistent cloudiness or lasting foam may warrant a simple urinalysis for UTI or protein leakage.',
      observations: [
        'Cloudy or persistent foamy appearance selected.',
      ],
      recommendations: [
        'If repeated over several voids, see a doctor for a complete urinalysis.',
        'Seek prompt care if burning, fever, or flank pain is present.',
      ],
      warningFlags: [
        'Urinalysis is advised if persistent cloudiness or heavy foam continues.',
      ],
    ),
    QuickColorSwatch(
      id: 'urine_tea',
      title: 'Tea / Cola Brown',
      subtitle: 'Medical evaluation advised',
      color: Color(0xFF8B4F24),
      riskLevel: RiskLevel.urgent,
      summaryDetail:
          'Tea- or cola-colored dark brown urine can be associated with severe dehydration, liver/bile duct issues, or muscle breakdown requiring medical evaluation.',
      observations: [
        'Distinct dark brown / tea tone selected.',
      ],
      recommendations: [
        'Consult Internal Medicine or Urology promptly for urine and blood testing.',
        'Do not delay if accompanied by yellowing eyes (jaundice) or marked fatigue.',
      ],
      warningFlags: [
        'Dark tea/cola-colored urine requires prompt medical evaluation.',
      ],
      canBeBenignFoodOrMed: true,
    ),
    QuickColorSwatch(
      id: 'urine_pink_red',
      title: 'Pink / Reddish',
      subtitle: 'Doctor evaluation advised',
      color: Color(0xFFC94B57),
      riskLevel: RiskLevel.urgent,
      summaryDetail:
          'Although foods like beets or berries can tint urine pink/red, medical review is important to rule out blood in the urine (hematuria).',
      observations: [
        'Pink / reddish color tone selected.',
      ],
      recommendations: [
        'If not explained by recent pigment-rich foods, consult Urology or Internal Medicine promptly.',
        'Seek urgent care if accompanied by pain, burning, fever, or clots.',
      ],
      warningFlags: [
        'Unless clearly food/medication-related, blood in urine should be evaluated promptly.',
      ],
      canBeBenignFoodOrMed: true,
    ),
  ];

  static const List<QuickContextOption> _urineContextOptionsEn = [
    QuickContextOption(
      id: 'urine_food_med',
      label: 'I took beets, B-vitamins, or color-altering medication',
      note: 'Context: Pigment-altering food, vitamin, or medication reported.',
      isFoodOrMedication: true,
    ),
    QuickContextOption(
      id: 'urine_low_water',
      label: 'I drank less water than usual today',
      note: 'Context: Lower fluid intake today reported.',
    ),
    QuickContextOption(
      id: 'urine_burning',
      label: 'Burning, pain, or frequent urination',
      note: 'Context: Urinary burning, pain, or frequency symptom selected.',
      isRedFlagSymptom: true,
    ),
  ];

  static const List<QuickColorSwatch> _stoolSwatchesEn = [
    QuickColorSwatch(
      id: 'stool_brown',
      title: 'Normal Brown',
      subtitle: 'Expected appearance',
      color: Color(0xFF7B4F2C),
      riskLevel: RiskLevel.normal,
      summaryDetail:
          'Shades from light to dark brown are normal and consistent with healthy digestion and bile flow.',
      observations: [
        'Selected shade aligns with the standard brown range.',
      ],
      recommendations: [
        'Continue routine monitoring if there are no accompanying symptoms.',
      ],
    ),
    QuickColorSwatch(
      id: 'stool_green',
      title: 'Greenish',
      subtitle: 'Diet or fast bowel transit',
      color: Color(0xFF567346),
      riskLevel: RiskLevel.attention,
      summaryDetail:
          'Leafy green vegetables, iron supplements, or rapid bowel transit such as diarrhea can temporarily cause greenish stool.',
      observations: [
        'Greenish tone selected.',
      ],
      recommendations: [
        'If not diet-related and lasting more than a few days, consult Gastroenterology or Internal Medicine.',
      ],
      canBeBenignFoodOrMed: true,
    ),
    QuickColorSwatch(
      id: 'stool_yellow',
      title: 'Yellow / Greasy Look',
      subtitle: 'Digestive check if persistent',
      color: Color(0xFFC8A03E),
      riskLevel: RiskLevel.attention,
      summaryDetail:
          'Repeated pale yellow, foul-smelling, or greasy stool may warrant digestive/absorption evaluation.',
      observations: [
        'Yellowish / greasy tone selected.',
      ],
      recommendations: [
        'If persistent beyond a few days or accompanied by weight loss/bloating, see a Gastroenterologist.',
      ],
    ),
    QuickColorSwatch(
      id: 'stool_pale_clay',
      title: 'Pale Clay / Whitish',
      subtitle: 'Check bile flow with doctor',
      color: Color(0xFFD5CCB8),
      riskLevel: RiskLevel.urgent,
      summaryDetail:
          'Pale clay, putty, or whitish stool may indicate reduced bile flow and requires medical evaluation.',
      observations: [
        'Pale clay / chalky tone selected.',
      ],
      recommendations: [
        'Seek prompt medical care, especially if accompanied by dark urine or yellow skin/eyes.',
      ],
      warningFlags: [
        'Pale clay or whitish stool requires liver/bile duct evaluation.',
      ],
    ),
    QuickColorSwatch(
      id: 'stool_black_tar',
      title: 'Black / Tarry',
      subtitle: 'Urgent check if not on iron/bismuth',
      color: Color(0xFF232020),
      riskLevel: RiskLevel.urgent,
      summaryDetail:
          'If you are not taking iron supplements or bismuth medication, black tarry stool requires urgent medical evaluation for upper GI bleeding.',
      observations: [
        'Very dark black / tarry shade selected.',
      ],
      recommendations: [
        'Seek same-day Urgent Care or Gastroenterology review unless clearly caused by iron/bismuth.',
        'Go to emergency care immediately if dizziness, weakness, or abdominal pain occurs.',
      ],
      warningFlags: [
        'Non-medication black/tarry stool requires urgent medical evaluation.',
      ],
      canBeBenignFoodOrMed: true,
    ),
    QuickColorSwatch(
      id: 'stool_red',
      title: 'Bright Red / Bloody',
      subtitle: 'Doctor evaluation advised',
      color: Color(0xFFA82C32),
      riskLevel: RiskLevel.urgent,
      summaryDetail:
          'While red foods like beets can tint stool, bright red appearance needs medical evaluation to assess hemorrhoids, fissures, or lower GI bleeding.',
      observations: [
        'Bright red / bloody tone selected.',
      ],
      recommendations: [
        'If not clearly from red food, consult Gastroenterology or General Surgery promptly.',
        'Seek emergency care for active bleeding, faintness, or severe pain.',
      ],
      warningFlags: [
        'Red or bloody-appearing stool must not be ignored and requires medical review.',
      ],
      canBeBenignFoodOrMed: true,
    ),
  ];

  static const List<QuickContextOption> _stoolContextOptionsEn = [
    QuickContextOption(
      id: 'stool_iron_bismuth',
      label: 'I took iron or bismuth medication',
      note: 'Context: Iron or bismuth medication use reported.',
      isFoodOrMedication: true,
    ),
    QuickContextOption(
      id: 'stool_food',
      label: 'I ate beets, spinach, or dark-colored foods',
      note: 'Context: Pigment-altering food intake reported.',
      isFoodOrMedication: true,
    ),
    QuickContextOption(
      id: 'stool_pain_dizzy',
      label: 'Abdominal pain, weakness, or dizziness',
      note: 'Context: Abdominal pain, fatigue, or dizziness symptom selected.',
      isRedFlagSymptom: true,
    ),
  ];
}
