import 'package:flutter/material.dart';
import 'package:visualcheckup/features/checkup/domain/analysis_result.dart';
import 'package:visualcheckup/features/checkup/domain/check_category.dart';
import 'package:visualcheckup/features/checkup/domain/module_reference.dart';

/// Structured visual reference catalog for all 7 VisualCheckUp modules.
///
/// Serves two purposes:
/// 1. In-app visual guide comparing healthy vs. abnormal findings.
/// 2. Ground-truth visual rubric injected into background Vision AI prompts.
class ModuleReferenceCatalog {
  ModuleReferenceCatalog._();

  static ModuleReferenceSpec forCategory(
    CheckCategory category, {
    bool isTr = true,
  }) {
    if (isTr) return _specs[category]!;
    return _specsEn[category] ?? _specs[category]!;
  }

  /// Looks up a [ReferenceFinding] by its stable snake_case [id] across all
  /// modules (or optionally scoped to [category]).
  static ReferenceFinding? findById(
    String id, {
    CheckCategory? category,
    bool isTr = true,
  }) {
    if (category != null) {
      for (final f in forCategory(category, isTr: isTr).findings) {
        if (f.id == id) return f;
      }
      return null;
    }
    final map = isTr ? _specs : _specsEn;
    for (final spec in map.values) {
      for (final f in spec.findings) {
        if (f.id == id) return f;
      }
    }
    return null;
  }

  static List<ModuleReferenceSpec> get all =>
      CheckCategory.values.map((c) => forCategory(c)).toList();

  static List<ModuleReferenceSpec> allFor({bool isTr = true}) =>
      CheckCategory.values.map((c) => forCategory(c, isTr: isTr)).toList();

  static const Map<CheckCategory, ModuleReferenceSpec> _specs = {
    CheckCategory.eye: ModuleReferenceSpec(
      category: CheckCategory.eye,
      clinicalMethodSummary:
          'BiliScreen benzeri CIE L*a*b* b* sklera sarılık indeksi, 2D kılcal damar / subkonjonktival kanama ayrımı ve alt göz kapağı içi (palpebral konjonktiva) Collings Eritem İndeksi ile anemi ön farkındalığı.',
      healthySummary:
          'Sağlıklı göz akı (sklera) pürüzsüz, parlak, nötr porselen beyazı tondadır; yaygın sarılık, belirgin kanlanma veya odaklanmış kanama lekesi bulunmaz. Alt göz kapağı içi ise canlı pembe-kırmızıdır.',
      captureQualityChecklist: [
        'Doğal gün ışığında çekim yapın; sarı ampul altında sklera olduğundan sarı görünebilir.',
        'Flaş kullanmayın; göz kapağını nazikçe aralayarak skleranın net görünmesini sağlayın.',
        'Anemi ön kontrolü için kamera üst çubuğundan "Alt Göz Kapağı (Anemi)" modunu seçip alt kapağı nazikçe aşağı çekin.',
      ],
      selfTests: [
        ClinicalSelfTest(
          id: 'eye_lower_eyelid_pallor',
          title: 'Alt Göz Kapağı İçi (Konjonktiva) Anemi Kontrolü',
          purpose:
              'Palpebral konjonktiva melanin pigmenti içermediği için tüm ten renklerinde kansızlık (anemi) solukluğunu en objektif gösteren bölgelerden biridir.',
          steps: [
            'Doğal gün ışığı alan bir ayna karşısına geçin.',
            'Temiz bir parmakla alt göz kapağınızı nazikçe aşağı doğru çekin ve yukarı bakın.',
            'Kamera ekranında "Alt Göz Kapağı" modunu açıp iç mukozayı çerçeveleyin.',
          ],
          normalResult:
              'İç mukoza canlı pembe-kırmızı ve ince damarlı görünür (Eritem İndeksi ≥ 13).',
          warningResult:
              'Belirgin soluk pembe veya beyazımsı görünüm kansızlık (HGB/Ferritin düşüklüğü) ipucu olabilir; tam kan sayımı önerilir.',
          icon: Icons.visibility_outlined,
        ),
        ClinicalSelfTest(
          id: 'eye_pediatric_red_reflex',
          title: 'Çocuklarda Kırmızı Göz Reflesi (Lökokori) Farkındalığı',
          purpose:
              'Flaşlı normal fotoğraflarda gözbebeğinde beyaz/sarı parlama görülmesi (lökokori) erken göz muayenesi gerektirir.',
          steps: [
            'Çocuğunuzun flaşlı normal fotoğraflarında iki gözbebeğinin simetrik göründüğüne dikkat edin.',
            'Bir gözbebeğinde tekrarlayıcı biçimde parlak beyaz veya sarımsı yansıma varsa not alın.',
          ],
          normalResult:
              'Her iki gözbebeği koyu veya simetrik kırmızı refle verir.',
          warningResult:
              'Tek veya iki gözde tekrarlayan beyaz gözbebeği yansıması görürseniz gecikmeden Çocuk Göz Hastalıkları uzmanına başvurun.',
          icon: Icons.child_care_outlined,
        ),
      ],
      findings: [
        ReferenceFinding(
          id: 'eye_healthy_white',
          title: 'Sağlıklı Beyaz Sklera',
          isHealthyReference: true,
          riskLevel: RiskLevel.normal,
          swatchColor: Color(0xFFF3F4F2),
          visualSignature:
              'Porselen/nötr beyaz zemin, minimal ince kılcal damar, sarılaşma veya koyu kızarıklık yok.',
          possibleAssociations: 'Olağan göz yüzeyi görünümü.',
        ),
        ReferenceFinding(
          id: 'eye_mild_redness',
          title: 'Hafif Kızarıklık / Damarlanma',
          isHealthyReference: false,
          riskLevel: RiskLevel.attention,
          swatchColor: Color(0xFFE8A2A2),
          visualSignature:
              'Sklerada belirginleşmiş pembe-kırmızı ince damar ağı veya hafif yaygın kızarıklık.',
          possibleAssociations:
              'Göz kuruluğu, uzun ekran süresi, uykusuzluk, alerjik konjonktivit veya kontakt lens tahrişi.',
          redFlagNote:
              'Ağrı, bulanık görme, ışığa hassasiyet veya çapaklanma varsa göz hekimine başvurun.',
        ),
        ReferenceFinding(
          id: 'eye_conjunctiva_pallor',
          title: 'Alt Göz Kapağı İçi Solukluğu',
          isHealthyReference: false,
          riskLevel: RiskLevel.attention,
          swatchColor: Color(0xFFF1D4D4),
          visualSignature:
              'Alt göz kapağı iç mukozasının canlı pembe-kırmızı yerine belirgin soluk pembe/beyazımsı görünmesi.',
          possibleAssociations:
              'Demir eksikliği veya kansızlık (anemi) açısından ön farkındalık işareti olabilir.',
        ),
        ReferenceFinding(
          id: 'eye_healthy_pink_conjunctiva',
          title: 'Canlı Pembe Alt Göz Kapağı İçi',
          isHealthyReference: true,
          riskLevel: RiskLevel.normal,
          swatchColor: Color(0xFFD8797B),
          visualSignature:
              'Alt göz kapağının iç mukozası net ve canlı pembe-kırmızı görünür; yalnızca bu görünüm anemiyi dışlamaz.',
          possibleAssociations:
              'Olağan görsel görünüm; anemi yalnızca fotoğrafla dışlanamaz.',
        ),
        ReferenceFinding(
          id: 'eye_localized_yellow_spot',
          title: 'Lokalize Sarımsı Kabartı (Pinguekula İpucu)',
          isHealthyReference: false,
          riskLevel: RiskLevel.attention,
          swatchColor: Color(0xFFE7DA9C),
          visualSignature:
              'Skleranın tamamı beyazken yalnızca kornea kenarında küçük, sınırlı sarımsı bir leke/kabartı.',
          possibleAssociations:
              'Güneş (UV), rüzgâr veya toz maruziyetiyle ilişkili iyi huylu pinguekula/pterjium ön ipucu.',
        ),
        ReferenceFinding(
          id: 'eye_jaundice_sclera',
          title: 'Yaygın Sarımsı Sklera (Sarılık / İkter)',
          isHealthyReference: false,
          riskLevel: RiskLevel.urgent,
          swatchColor: Color(0xFFEAD776),
          visualSignature:
              'Göz akının geniş alanında belirgin limon/saman sarısı renk değişimi (gün ışığında doğrulanmış).',
          possibleAssociations:
              'Kanda bilirubin yükselmesi, karaciğer veya safra yolu hassasiyetleri açısından tıbbi değerlendirme gerekir.',
          redFlagNote:
              'Koyu idrar, açık renkli dışkı, ciltte sararma veya halsizlik eşlik ediyorsa gecikmeden doktora başvurun.',
        ),
        ReferenceFinding(
          id: 'eye_subconjunctival_hemorrhage',
          title: 'Parlak Kırmızı Kanama Lekesi / Şiddetli Kızarıklık',
          isHealthyReference: false,
          riskLevel: RiskLevel.urgent,
          swatchColor: Color(0xFFC93232),
          visualSignature:
              'Sklera üzerinde keskin sınırlı parlak kırmızı kan birikimi veya yoğun koyu kırmızı inflamasyon.',
          possibleAssociations:
              'Subkonjonktival kanama, tansiyon yükselmesi, göz travması veya akut enfeksiyon/üveit.',
          redFlagNote:
              'Travma, görme kaybı, şiddetli ağrı veya yüksek tansiyon öyküsü varsa acil değerlendirme alın.',
        ),
        ReferenceFinding(
          id: 'eye_pediatric_leukocoria',
          title: 'Gözbebeğinde Beyaz Refle (Lökokori Farkındalığı)',
          isHealthyReference: false,
          riskLevel: RiskLevel.urgent,
          swatchColor: Color(0xFFEFECE0),
          visualSignature:
              'Flaşlı fotoğraflarda bir veya iki gözbebeğinin siyah/kırmızı yerine parlak beyaz veya sarımsı görünmesi.',
          possibleAssociations:
              'Çocuklarda doğumsal katarakt, retina hassasiyetleri veya erken göz muayenesi gerektiren durumların önemli uyarı bulgusudur.',
          redFlagNote:
              'Fotoğraflarda tekrarlayan beyaz gözbebeği yansıması görülürse gecikmeden Göz Hastalıkları uzmanına başvurun.',
        ),
      ],
    ),
    CheckCategory.nail: ModuleReferenceSpec(
      category: CheckCategory.nail,
      clinicalMethodSummary:
          'Mannino (Nature Comm.) tırnak yatağı Eritem İndeksi ile anemi ön taraması, beyaz kağıt Von Kries kalibrasyonu, 2D dikey melanoniki bandı, Beau enine oluk, Terry/Lindsay ayrım ve kıymık kanama analizi.',
      healthySummary:
          'Sağlıklı tırnak plağı pürüzsüz, yarı saydam, esnek ve hafif kavisli yapıdadır; altındaki tırnak yatağı canlı doğal pembe tondadır, belirgin sararma, yeşerme, morarma, yaygın beyazlaşma, çökme, saat camı bombeleşmesi, ayrılma veya koyu dikey bant içermez. Kesin tanı için dermatoloji muayenesi ve kan testleri gerekir.',
      captureQualityChecklist: [
        'Tırnakta oje, cila veya kalıcı jel bulunmamalıdır.',
        'Eller oda sıcaklığındayken (üşümemişken) beyaz bir kâğıt/zemin üzerinde, doğal gün ışığında çekin.',
        'Çomak parmak (bombeleşme) veya kaşık tırnak şüphesinde tırnağı hem üstten hem yandan inceleyin.',
      ],
      selfTests: [
        ClinicalSelfTest(
          id: 'nail_schamroth_window',
          title: 'Schamroth Pencere Testi (Çomak Parmak Kontrolü)',
          purpose:
              'Tırnak taban açısındaki (Lovibond açısı) artışı ve erken evre çomaklaşmayı (kalp/akciğer bulgusu) 5 saniyede kontrol eder.',
          steps: [
            'Her iki elinizin işaret parmaklarının tırnak yüzeylerini sırt sırta birleştirin.',
            'Tırnak köklerinin birleştiği noktaya ışık önünde yandan bakın.',
          ],
          normalResult:
              'İki tırnak dibi arasında küçük, elmas (baklava) şeklinde ince bir ışık boşluğu ("Schamroth penceresi") görünür.',
          warningResult:
              'Elmas şeklindeki boşluk tamamen kaybolmuşsa ve tırnaklar saat camı gibi bombeliyse Dahiliye veya Göğüs Hastalıkları uzmanına başvurun.',
          icon: Icons.back_hand_outlined,
        ),
        ClinicalSelfTest(
          id: 'nail_abcdef_melanoma',
          title: 'Tırnak Altı Koyu Çizgi — ABCDEF Kuralı',
          purpose:
              'Tek tırnaktaki dikey kahverengi/siyah çizginin (melanoniki) dermatoloji (dermoskopi) aciliyetini değerlendirir.',
          steps: [
            'A (Age): 50 yaş üzeri erişkinlerde yeni oluşan koyu bantlar daha dikkatli izlenir.',
            'B (Band): Kahverengi-siyah bant genişliği >3 mm veya düzensiz bulanık kenarlı mı?',
            'C (Change): Bant zamanla genişliyor veya koyulaşıyor mu?',
            'D (Digit): Tek bir tırnakta (özellikle başparmak, işaret veya ayak başparmağı) mı?',
            'E (Extension): Koyu pigment tırnak dibi etine taşıyor mu? (Hutchinson işareti)',
            'F (Family): Kişisel veya ailede melanom öyküsü var mı?',
          ],
          normalResult:
              'Bilinen darbe sonrası oluşan hematom tırnak uzadıkça uca doğru ilerleyip 4–6 ayda kaybolur.',
          warningResult:
              'Darbesiz, tek tırnakta >3 mm genişlikte, büyüyen veya tırnak etine taşan çizgilerde gecikmeden Dermatoloji muayenesi gerekir.',
          icon: Icons.biotech_outlined,
        ),
        ClinicalSelfTest(
          id: 'nail_capillary_refill',
          title: 'Kapiller Dolum Süresi (Periferik Dolaşım Testi)',
          purpose:
              'Parmak ucu mikro dolaşımını ve soğuk kaynaklı geçici solukluğu hızlıca test eder.',
          steps: [
            'Oda sıcaklığında tırnak plağının ortasına 3 saniye hafifçe bastırın (tırnak beyazlar).',
            'Parmağınızı bırakın ve pembe rengin tamamen geri gelme süresini sayın.',
          ],
          normalResult: 'Pembe renk 2 saniye veya daha kısa sürede geri döner.',
          warningResult:
              'Sıcak ortamda 3 saniyeden uzun süren gecikme veya morarma kalıcıysa dolaşım değerlendirmesi için doktora danışın.',
          icon: Icons.timer_outlined,
        ),
      ],
      findings: [
        ReferenceFinding(
          id: 'nail_healthy_pink',
          title: 'Sağlıklı Pembe Tırnak',
          isHealthyReference: true,
          riskLevel: RiskLevel.normal,
          swatchColor: Color(0xFFE7B6B2),
          visualSignature:
              'Pürüzsüz yüzey, eşit canlı pembe tırnak yatağı, düzenli beyaz uç ve hafif yarımay (lunula).',
          possibleAssociations: 'Olağan tırnak ve dolaşım görünümü.',
        ),
        ReferenceFinding(
          id: 'nail_pale_bed',
          title: 'Soluk Tırnak Yatağı',
          isHealthyReference: false,
          riskLevel: RiskLevel.attention,
          swatchColor: Color(0xFFEEE4E2),
          visualSignature:
              'Normal pembe tona kıyasla belirgin derecede soluk, kansız görünümlü tırnak yatağı.',
          possibleAssociations:
              'Demir eksikliği anemisi (kansızlık), periferik dolaşım yavaşlığı veya beslenme eksiklikleri açısından kan sayımıyla değerlendirilebilir.',
        ),
        ReferenceFinding(
          id: 'nail_terry_or_half_and_half',
          title: 'Yaygın Beyaz (Terry) veya Yarım-Yarım (Lindsay) Tırnak',
          isHealthyReference: false,
          riskLevel: RiskLevel.attention,
          swatchColor: Color(0xFFF3EFEA),
          visualSignature:
              'Tırnağın büyük kısmının opak beyaz olup ucunda ince pembe şerit kalması (Terry), yarı beyaz / yarı kahverengi-pembe görünüm (Lindsay) veya enine beyaz bantlar (Muehrcke/Mees çizgileri).',
          possibleAssociations:
              'Karaciğer hastalıkları (siroz), kronik böbrek yetmezliği, kandaki albümin/protein düşüklüğü, diyabet veya kalp yetmezliği açısından dahiliye değerlendirmesi önerilir.',
        ),
        ReferenceFinding(
          id: 'nail_yellow_thickened',
          title: 'Sararma ve Kalınlaşma',
          isHealthyReference: false,
          riskLevel: RiskLevel.attention,
          swatchColor: Color(0xFFD8BE67),
          visualSignature:
              'Tırnak plağında sarımsı-mat renklenme, kalınlaşma, ufalanma veya yavaş büyüme.',
          possibleAssociations:
              'En sık tırnak mantarı (onikomikoz) veya sürekli oje/sigara kullanımı; nadiren lenfödem, kronik akciğer hastalıkları, sedef veya tiroid sorunları.',
        ),
        ReferenceFinding(
          id: 'nail_green_pseudomonas',
          title: 'Yeşilimsi Tırnak (Kloronişi / Yeşil Tırnak Sendromu)',
          isHealthyReference: false,
          riskLevel: RiskLevel.attention,
          swatchColor: Color(0xFF8CA66B),
          visualSignature:
              'Tırnak plağında lokalize veya yaygın sarı-yeşil ya da koyu yeşil renk değişimi.',
          possibleAssociations:
              'Pseudomonas bakteriyel enfeksiyonu veya mantar enfeksiyonu (özellikle sık su/nem teması ve tırnak ayrılması sonrası).',
          redFlagNote:
              'Ağrı, akıntı veya yayılma varsa dermatoloji muayenesi ile uygun tedavi gerekir.',
        ),
        ReferenceFinding(
          id: 'nail_white_spots_leukonychia',
          title: 'Beyaz Noktalar (Lökonişi)',
          isHealthyReference: false,
          riskLevel: RiskLevel.attention,
          swatchColor: Color(0xFFF4F1EC),
          visualSignature:
              'Tırnak plağı içinde küçük, noktasal beyaz bulutlanmalar.',
          possibleAssociations:
              'Çoğunlukla tırnağa alınan hafif darbeler (mikro travma) veya manikür kaynaklıdır; yaygın olduğunda çinko/protein dengesi değerlendirilebilir.',
        ),
        ReferenceFinding(
          id: 'nail_pitting_or_ridges',
          title:
              'Yüzük Yüksüğü Çukurları (Pitting) & Enine Oluklar (Beau Çizgileri)',
          isHealthyReference: false,
          riskLevel: RiskLevel.attention,
          swatchColor: Color(0xFFD6B4AE),
          visualSignature:
              'Tırnak yüzeyinde toplu iğne başı gibi küçük çukurcuklar (pitting) veya tırnağı enine kesen derin çöküntüler (Beau çizgileri).',
          possibleAssociations:
              'Çukurcuklar sedef (psöriyazis), egzama veya alopesi areata ile; enine Beau çizgileri ağır enfeksiyon, yüksek ateş, kontrolsüz diyabet veya kemoterapi sonrası geçici büyüme duraksamasıyla ilişkilidir.',
        ),
        ReferenceFinding(
          id: 'nail_spoon_koilonychia',
          title: 'Kaşık Tırnak (Koilonişi)',
          isHealthyReference: false,
          riskLevel: RiskLevel.attention,
          swatchColor: Color(0xFFE3C9C4),
          visualSignature:
              'Tırnak orta kısmının içe doğru çukurlaşıp kenarlarının yukarı kalkması ve plağın incelmesi.',
          possibleAssociations:
              'Klasik olarak demir eksikliği anemisi ve hipotiroidi (tiroid bezinin az çalışması) ile ilişkilendirilir.',
        ),
        ReferenceFinding(
          id: 'nail_onycholysis',
          title: 'Tırnak Yatağından Ayrılma (Onikoliz)',
          isHealthyReference: false,
          riskLevel: RiskLevel.attention,
          swatchColor: Color(0xFFEBD9B7),
          visualSignature:
              'Tırnağın uç kısmından başlayarak alttaki pembe yataktan boşalması ve ayrılan alanın beyaz/sarımsı görünmesi.',
          possibleAssociations:
              'Travma, tırnak mantarı, sedef hastalığı (psöriyazis), kimyasal/su teması veya tiroid (özellikle hipertiroidi) hastalıkları.',
        ),
        ReferenceFinding(
          id: 'nail_brittle_splitting_vertical',
          title: 'Kırılma, Soyulma, İncelme & Dikey Çizgiler',
          isHealthyReference: false,
          riskLevel: RiskLevel.attention,
          swatchColor: Color(0xFFE2C6BF),
          visualSignature:
              'Tırnak ucunda katman katman soyulma, kolay kırılma, kuruluk veya tırnak boyunca ince dikey çizgilenmeler.',
          possibleAssociations:
              'Sık su/deterjan teması ve yaşlanma dışında demir, çinko, biyotin, B12 eksikliği ve tiroid hormon bozukluklarında sık görülür.',
        ),
        ReferenceFinding(
          id: 'nail_clubbing_hippocratic',
          title: 'Çomak Parmak (Hipokrat Tırnağı / Saat Camı Bombeleşmesi)',
          isHealthyReference: false,
          riskLevel: RiskLevel.urgent,
          swatchColor: Color(0xFFDCA69E),
          visualSignature:
              'Tırnakların saat camı gibi belirgin bombeli hâle gelmesi ve parmak uçlarının genişleyip yumuşaması.',
          possibleAssociations:
              'Kronik akciğer hastalıkları, doğumsal kalp rahatsızlıkları, kalp yetmezliği, karaciğer veya inflamatuvar bağırsak hastalıklarının önemli bir bulgusudur.',
          redFlagNote:
              'Nefes darlığı, kronik öksürük veya çabuk yorulma eşlik ediyorsa gecikmeden Dahiliye, Göğüs Hastalıkları veya Kardiyoloji değerlendirmesi alın.',
        ),
        ReferenceFinding(
          id: 'nail_cyanotic_blue',
          title: 'Morumsu / Mavimsi Tırnak (Siyanoz)',
          isHealthyReference: false,
          riskLevel: RiskLevel.urgent,
          swatchColor: Color(0xFF7B85B8),
          visualSignature:
              'Tırnak yatağında soğuk ortam dışı kalıcı mavi-mor veya kurşuni renk değişimi.',
          possibleAssociations:
              'Düşük kan oksijen düzeyi (hipoksemi), Raynaud fenomeni, kalp-akciğer veya periferik dolaşım sorunları açısından değerlendirme gerekir.',
          redFlagNote:
              'Nefes darlığı, göğüs ağrısı, dudak morarması veya baş dönmesi varsa acil tıbbi yardım alın.',
        ),
        ReferenceFinding(
          id: 'nail_dark_vertical_band',
          title: 'Koyu Kahverengi / Siyah Dikey Bant veya Leke (Melanoniki)',
          isHealthyReference: false,
          riskLevel: RiskLevel.urgent,
          swatchColor: Color(0xFF42312C),
          visualSignature:
              'Tırnak kökünden ucuna uzanan koyu kahverengi/siyah dikey şerit (özellikle tek tırnakta, 3 mm’den geniş, düzensiz koyulaşan veya tırnak dibine taşan — Hutchinson işareti) ya da travmasız koyu tırnak altı lekesi.',
          possibleAssociations:
              'Darbe sonrası kanama (hematom) veya ilaç yan etkisi olabileceği gibi cilt kanseri (subungual melanom) açısından acil dermoskopik dermatoloji muayenesi gerekir.',
          redFlagNote:
              'Bilinen darbe yoksa, tek tırnakta >3 mm genişlikteyse, giderek koyulaşıyorsa veya tırnak etine taşıyorsa vakit kaybetmeden dermatoloğa başvurun.',
        ),
        ReferenceFinding(
          id: 'nail_splinter_hemorrhage',
          title: 'Kıymık Şeklinde İnce Kırmızı/Kahverengi Çizgiler',
          isHealthyReference: false,
          riskLevel: RiskLevel.urgent,
          swatchColor: Color(0xFF8B3434),
          visualSignature:
              'Tırnak altında uzunlamasına uzanan çok ince, kıymık benzeri koyu kırmızı veya kahverengi çizgiler.',
          possibleAssociations:
              'Tek tırnakta darbe kaynaklı olabilir; birden fazla tırnakta travmasız görülüyorsa sedef, damar iltihabı veya kalp kapak enfeksiyonu (endokardit) açısından tıbbi değerlendirme gerekir.',
          redFlagNote:
              'Ateş, halsizlik veya birden fazla tırnakta kendiliğinden oluşuyorsa gecikmeden hekime başvurun.',
        ),
        ReferenceFinding(
          id: 'nail_paronychia_inflamed',
          title: 'Tırnak Çevresinde Kızarıklık, Şişlik veya Akıntı (Paronişi)',
          isHealthyReference: false,
          riskLevel: RiskLevel.urgent,
          swatchColor: Color(0xFFC94A5A),
          visualSignature:
              'Tırnak etinde (katlantıda) parlak kırmızı şişlik, hassasiyet, sıcaklık veya iltihaplı akıntı.',
          possibleAssociations:
              'Bakteriyel veya mantar kaynaklı tırnak eti enfeksiyonu (paronişi), batık tırnak ya da nadiren bağ dokusu hastalıkları.',
          redFlagNote:
              'Şiddetli ağrı, zonklama, iltihap akıntısı veya diyabet öykünüz varsa vakit kaybetmeden dermatoloji/sağlık kuruluşuna başvurun.',
        ),
      ],
    ),
    CheckCategory.tongue: ModuleReferenceSpec(
      category: CheckCategory.tongue,
      clinicalMethodSummary:
          '2D yarık/fissür derinlik analizi, beyaz vs. sarı pas ayrımı, coğrafi dil kırmızı-beyaz sınır kontrastı ve mukoza Eritem İndeksi ile kanıta dayalı oral mukoza ön değerlendirmesi.',
      healthySummary:
          'Sağlıklı dil nemli, esnek, doğal canlı pembe tonda ve üzerinde çok ince şeffaf/hafif beyazımsı fizyolojik bir tabaka bulunur; kalın pas, yoğun kızarıklık, morarma, pürüzsüz parlaklık veya 2 haftadan uzun süren yara/plak yoktur. (Kanıta dayalı modern tıbbi değerlendirme esas alınır; geleneksel organ haritası yaklaşımları tanı aracı değildir.)',
      captureQualityChecklist: [
        'Kahve, çay, renkli yiyecek, sigara veya ağız gargarası sonrası en az 30 dakika bekleyin.',
        'Doğal gün ışığında dilinizi aşırı germeden dışarı çıkararak üst yüzeyi ve mümkünse kenarları net çerçeveleyin.',
        'Sarı ampul altında dil olduğundan daha sarı/turuncu görünebilir; mümkünse beyaz referans kalibrasyonu kullanın.',
      ],
      selfTests: [
        ClinicalSelfTest(
          id: 'tongue_gentle_wipe_test',
          title: 'Nazik Silme Testi (Pamukçuk vs. Lökoplaki Ayrımı)',
          purpose:
              'Beyaz tabakanın ağız kuruluğu/pamukçuk mu yoksa silinmeyen sabit beyaz plak (lökoplaki) mı olduğunu anlamaya yardımcı olur.',
          steps: [
            'Temiz bir gazlı bez veya yumuşak dil fırçasıyla beyaz alanı zorlamadan nazikçe silin.',
            'Tabakanın çıkıp çıkmadığını ve altındaki dokunun rengini gözlemleyin.',
          ],
          normalResult:
              'İnce fizyolojik pas su tüketimi ve nazik fırçalamayla kolayca azalır, altta sağlıklı pembe doku görünür.',
          warningResult:
              'Silinince altı kızarık/kanamalı kalıyorsa mantar (kandida); hiç silinmeyen sert beyaz plak varsa (lökoplaki riski) diş hekimi veya KBB muayenesi gerekir.',
          icon: Icons.cleaning_services_outlined,
        ),
        ClinicalSelfTest(
          id: 'tongue_two_week_rule',
          title: '2 Hafta Kuralı (Dil Kenarı & Yara Kontrolü)',
          purpose:
              'İyileşmeyen oral ülserlerin ve yan kenar lezyonlarının erken KBB/diş hekimi değerlendirmesini sağlar.',
          steps: [
            'Dilinizi sağa ve sola doğru uzatarak iki yan kenarını ve alt yüzeyini de aynada kontrol edin.',
            'Herhangi bir yara, sertlik veya kırmızı-beyaz yamanın başlangıç tarihini not alın.',
          ],
          normalResult:
              'Basit ısırma veya aftlar 7–14 gün içinde tamamen iyileşir.',
          warningResult:
              '14 günü geçen iyileşmeyen yara, sertleşmiş kenar, kanama veya geçmeyen beyaz/kırmızı plak varsa gecikmeden KBB veya Diş Hekimine başvurun.',
          icon: Icons.event_available_outlined,
        ),
      ],
      findings: [
        ReferenceFinding(
          id: 'tongue_healthy_pink',
          title: 'Sağlıklı Pembe Dil',
          isHealthyReference: true,
          riskLevel: RiskLevel.normal,
          swatchColor: Color(0xFFDC8D96),
          visualSignature:
              'Nemli, eşit doğal pembe yüzey, düzenli ince papilla dokusu; kalın tabaka, belirgin renk kayması veya yara yok.',
          possibleAssociations: 'Olağan ağız ve dil mukozası görünümü.',
        ),
        ReferenceFinding(
          id: 'tongue_thick_white_coating',
          title: 'Beyaz Dil / Kalın Beyaz Tabaka (Pamukçuk & Ağız Kuruluğu)',
          isHealthyReference: false,
          riskLevel: RiskLevel.attention,
          swatchColor: Color(0xFFECE6E2),
          visualSignature:
              'Dil sırtını kaplayan kalın beyazımsı-kremsi tabaka veya fırçalama/silme ile kısmen kalkabilen peynirimsi beyaz plaklar.',
          possibleAssociations:
              'Ağız kuruluğu, yetersiz su tüketimi, ağız hijyeni yetersizliği, sigara, reflü/gastrit kaynaklı ağız ortamı değişimi veya oral mantar enfeksiyonu (kandida/pamukçuk).',
          redFlagNote:
              'Silinmeyen beyaz plaklar 2 haftadan uzun sürüyorsa veya yutma güçlüğü/ağrı eşlik ediyorsa diş hekimi ya da KBB uzmanına başvurun.',
        ),
        ReferenceFinding(
          id: 'tongue_leukoplakia_plaque',
          title: 'Silinmeyen Kalın Beyaz Plak (Lökoplaki / Liken Planus İpucu)',
          isHealthyReference: false,
          riskLevel: RiskLevel.urgent,
          swatchColor: Color(0xFFF3F0EB),
          visualSignature:
              'Dil üstünde veya özellikle yan kenarlarında kazınmakla/silinmekle çıkmayan kalın, sertleşmiş beyaz plak veya dantel görünümlü beyaz çizgiler.',
          possibleAssociations:
              'Lökoplaki (sigara/kronik tahriş ile ilişkili, bazı formları premalign olabileceğinden izlem gerekir) veya oral liken planus.',
          redFlagNote:
              'Silinmeyen beyaz veya kırmızı-beyaz karışık lezyonlar 2 haftadan uzun sürüyorsa kesin değerlendirme için diş hekimi/KBB muayenesi gerekir.',
        ),
        ReferenceFinding(
          id: 'tongue_yellow_orange_coating',
          title: 'Sarı / Turuncu Kaplama',
          isHealthyReference: false,
          riskLevel: RiskLevel.attention,
          swatchColor: Color(0xFFD9B65B),
          visualSignature:
              'Özellikle dil arka-orta bölgesinde sarımsı veya turuncuya çalan pas tabakası ve belirginleşmiş papillalar.',
          possibleAssociations:
              'Ağız kuruluğu, ağız hijyeni yetersizliği, bakteri/keratin birikimi, sigara, çay/kahve, antibiyotik kullanımı, beta-karoten içeren gıdalar veya reflü/sindirim hassasiyeti.',
        ),
        ReferenceFinding(
          id: 'tongue_greenish_coating',
          title: 'Yeşilimsi Kaplama',
          isHealthyReference: false,
          riskLevel: RiskLevel.attention,
          swatchColor: Color(0xFFA2B986),
          visualSignature:
              'Dil yüzeyinde soluk yeşil veya sarı-yeşil renkte birikim/tabaka.',
          possibleAssociations:
              'Bakteri veya mantar biyofilm artışı, ağız hijyeni yetersizliği, tütün kullanımı, antibiyotik sonrası oral flora değişimi veya gıda boyaları.',
          redFlagNote:
              'Düzenli dil fırçalama ve sıvı alımına rağmen 1–2 hafta içinde düzelmiyorsa hekime danışın.',
        ),
        ReferenceFinding(
          id: 'tongue_black_hairy',
          title: 'Siyah / Koyu Kahverengi Kıllı Dil (Lingua Villosa Nigra)',
          isHealthyReference: false,
          riskLevel: RiskLevel.attention,
          swatchColor: Color(0xFF4B3D36),
          visualSignature:
              'Dil ortasında ve arkasında uzamış filiform papillalara bağlı tüylü/halımsı koyu kahverengi veya siyah görünüm.',
          possibleAssociations:
              'Çoğunlukla iyi huylu keratin birikimi; bizmut içeren mide ilaçları, antibiyotikler, yoğun kahve/çay, sigara veya ağız kuruluğu ile ilişkilidir.',
        ),
        ReferenceFinding(
          id: 'tongue_pale_anemic',
          title: 'Soluk / Mat Dil',
          isHealthyReference: false,
          riskLevel: RiskLevel.attention,
          swatchColor: Color(0xFFE5C4C8),
          visualSignature:
              'Canlı doğal pembe yerine belirgin soluk, mat veya kansız görünümlü dil mukozası.',
          possibleAssociations:
              'Demir, B12 vitamini veya folik asit eksikliğine bağlı kansızlık (anemi) ve genel beslenme eksiklikleri açısından kan sayımıyla değerlendirilebilir.',
        ),
        ReferenceFinding(
          id: 'tongue_strawberry_or_atrophic_red',
          title:
              'Kırmızı, Çilek Görünümlü veya Pürüzsüz Parlak Dil (Atrofik Glossit)',
          isHealthyReference: false,
          riskLevel: RiskLevel.attention,
          swatchColor: Color(0xFFC93D4C),
          visualSignature:
              'Parlak-koyu kırmızı renk; papillaların silinmesiyle pürüzsüz ve parlak yüzey (atrofik glossit) ya da belirgin kabarcıklı "çilek" görünümü.',
          possibleAssociations:
              'Demir, B12 veya folik asit eksikliği (atrofik glossit), kızıl, Kawasaki hastalığı, ateşli enfeksiyonlar, alerjik reaksiyon veya sıcak yiyecek tahrişi.',
          redFlagNote:
              'Yüksek ateş, döküntü, şiddetli yanma veya dil şişliği eşlik ediyorsa gecikmeden doktora başvurun.',
        ),
        ReferenceFinding(
          id: 'tongue_geographic_patches',
          title: 'Coğrafi Dil (Benign Migrator Glossit)',
          isHealthyReference: false,
          riskLevel: RiskLevel.attention,
          swatchColor: Color(0xFFD26D7B),
          visualSignature:
              'Yükseltili beyazımsı/gri kenarlı, ortası pürüzsüz pembe-kırmızı, günler içinde yer değiştirebilen harita benzeri düzensiz adacıklar.',
          possibleAssociations:
              'Genellikle tamamen iyi huylu (benign) kronik varyasyon; bazen sedef hastalığı (psöriyazis), stres veya baharatlı/asitli gıdalara yanma hassasiyeti eşlik edebilir.',
        ),
        ReferenceFinding(
          id: 'tongue_fissured_grooves',
          title: 'Çatlak / Yarık Dil (Lingua Plicata)',
          isHealthyReference: false,
          riskLevel: RiskLevel.attention,
          swatchColor: Color(0xFFD47B86),
          visualSignature:
              'Dil sırtında ve kenarlarında tek orta hat veya çoklu derin oluklar/yarıklar.',
          possibleAssociations:
              'Çoğunlukla doğuştan veya yaşla belirginleşen iyi huylu anatomik varyasyondur; nadiren B vitamini/demir/çinko eksikliği, sedef hastalığı, sindirim hassasiyetleri veya Melkersson-Rosenthal sendromu ile birlikte görülebilir. Olukların nazikçe temizlenmesi tahrişi önler.',
        ),
        ReferenceFinding(
          id: 'tongue_cyanotic_purple_blue',
          title: 'Mor / Mavi Dil (Siyanoz / Dolaşım Uyarısı)',
          isHealthyReference: false,
          riskLevel: RiskLevel.urgent,
          swatchColor: Color(0xFF7B5B8C),
          visualSignature:
              'Gıda boyası olmaksızın dil mukozasında belirgin mor, eflatun veya mavimsi renk değişimi (santral siyanoz).',
          possibleAssociations:
              'Kanda düşük oksijen düzeyi (hipoksemi), kalp-akciğer veya dolaşım sistemi sorunları ya da ileri B2/B12 eksikliği açısından tıbbi değerlendirme gerekir.',
          redFlagNote:
              'Ani başlayan mavi/mor dil, nefes darlığı, göğüs ağrısı veya baş dönmesi acil tıbbi müdahale gerektirir.',
        ),
        ReferenceFinding(
          id: 'tongue_swelling_or_nonhealing_ulcer',
          title: 'Belirgin Şişlik, Sert Kitle veya İyileşmeyen Yara',
          isHealthyReference: false,
          riskLevel: RiskLevel.urgent,
          swatchColor: Color(0xFF9C3B4F),
          visualSignature:
              'Dilde belirgin ödem/büyüme, kenarlarda derin diş izleriyle şişlik, kanamalı/sert kenarlı ülser veya 2 haftadan uzun süren yara/kitle.',
          possibleAssociations:
              'Alerjik reaksiyon/anjiyoödem, travma/sürtünme, aft, viral enfeksiyonlar, tiroid/sistemik ödem veya erken tanı gerektiren oral mukoza lezyonları.',
          redFlagNote:
              'Dil şişmesi, yutma/konuşma veya nefes alma güçlüğü varsa derhal acil servise; 2 haftadan uzun süren yara, kanama veya sertlik varsa KBB/diş hekimine başvurun.',
        ),
      ],
    ),
    CheckCategory.face: ModuleReferenceSpec(
      category: CheckCategory.face,
      clinicalMethodSummary:
          'ISO-24444 Individual Typology Angle (ITA°) ile Fitzpatrick I–VI fototip uyarlamalı renk dengesi, Eritem İndeksi ve kişisel normal (bazal ΔE) karşılaştırması.',
      healthySummary:
          'Sağlıklı yüz cildi kişinin doğal ten alt tonuyla uyumlu, dengeli renktedir; ani sararma, belirgin solgunluk, yaygın kızarıklık veya dudak çevresi morarması yoktur.',
      captureQualityChecklist: [
        'Makyajsız, filtresiz ve doğrudan gün ışığı alan bir ortamda çekim yapın.',
        'Kişisel normal (bazal) kaydınız varsa aynı ışıkta kıyaslama çok daha doğru olur.',
      ],
      selfTests: [
        ClinicalSelfTest(
          id: 'face_daylight_baseline',
          title: 'Doğal Gün Işığı & Kişisel Bazal Kıyas Protokolü',
          purpose:
              'Her bireyin doğal cilt alt tonu (Fitzpatrick I–VI) farklıdır; en doğru değerlendirme sağlıklı gününüzde kaydettiğiniz bazal ton ile ΔE farkıdır.',
          steps: [
            'Pencere kenarında, makyajsız ve filtresiz olarak yüzünüzün doğal bir fotoğrafını kaydedin.',
            'Sonuç ekranından "Kişisel Normalim Olarak Kaydet" seçeneğini işaretleyin.',
            'Şüpheli günlerde göz akı ve dudak rengiyle birlikte tekrar çekin.',
          ],
          normalResult:
              'Bazal kaydınıza göre renk sapması ΔE < 8 aralığında kalır.',
          warningResult:
              'Ani sararma (özellikle göz akıyla birlikte), belirgin solgunluk veya dudak morarması görülürse hekime başvurun.',
          icon: Icons.face_retouching_natural_outlined,
        ),
      ],
      findings: [
        ReferenceFinding(
          id: 'face_healthy_balanced',
          title: 'Dengeli Doğal Cilt Tonu',
          isHealthyReference: true,
          riskLevel: RiskLevel.normal,
          swatchColor: Color(0xFFE4B99B),
          visualSignature:
              'Kişinin doğal alt tonuyla uyumlu, aşırı kızarıklık veya sarı/gri kayma göstermeyen görünüm.',
          possibleAssociations: 'Olağan cilt görünümü.',
        ),
        ReferenceFinding(
          id: 'face_pallor',
          title: 'Belirgin Solgunluk / Matlık',
          isHealthyReference: false,
          riskLevel: RiskLevel.attention,
          swatchColor: Color(0xFFEDE0D6),
          visualSignature:
              'Kişinin olağan ten rengine kıyasla dudak ve yanaklarda belirgin solukluk/renk kaybı.',
          possibleAssociations:
              'Kansızlık (anemi), yorgunluk, düşük tansiyon, sıvı eksikliği veya vitamin eksiklikleri.',
        ),
        ReferenceFinding(
          id: 'face_flushing_erythema',
          title: 'Yaygın Yüz Kızarıklığı / Sıcaklık',
          isHealthyReference: false,
          riskLevel: RiskLevel.attention,
          swatchColor: Color(0xFFDF7E72),
          visualSignature:
              'Yanaklarda, burun köprüsünde veya tüm yüzde belirgin pembe-kırmızı ton artışı.',
          possibleAssociations:
              'Ateş, güneş maruziyeti, egzersiz, rozasea/hassas cilt, alerji veya tansiyon dalgalanması.',
        ),
        ReferenceFinding(
          id: 'face_jaundice_tint',
          title: 'Ciltte Sarımsı Ton (Sarılık Şüphesi)',
          isHealthyReference: false,
          riskLevel: RiskLevel.urgent,
          swatchColor: Color(0xFFE3C968),
          visualSignature:
              'Gün ışığında yüz ve ciltte belirgin sarı/sarı-yeşil renk değişimi.',
          possibleAssociations:
              'Sklera sarılığı da eşlik ediyorsa bilirubin artışı, karaciğer veya safra yolu değerlendirmesi gerekir.',
          redFlagNote:
              'Göz akında sararma, koyu idrar veya halsizlik varsa gecikmeden doktora başvurun.',
        ),
        ReferenceFinding(
          id: 'face_perioral_cyanosis',
          title: 'Dudak / Ağız Çevresi Morarması',
          isHealthyReference: false,
          riskLevel: RiskLevel.urgent,
          swatchColor: Color(0xFF8C7BA6),
          visualSignature:
              'Dudaklarda veya ağız çevresinde soğuk dışı mavimsi-morumsu renk değişimi.',
          possibleAssociations:
              'Solunum veya dolaşım kaynaklı oksijen düşüklüğü uyarısı.',
          redFlagNote:
              'Nefes darlığı veya göğüs ağrısı varsa acil tıbbi destek alın.',
        ),
      ],
    ),
    CheckCategory.skinCondition: ModuleReferenceSpec(
      category: CheckCategory.skinCondition,
      clinicalMethodSummary:
          'CIE ΔE lezyon segmentasyonu, kantitatif ABCDE (Asimetri, Sınır kompaktlık indeksi P²/4πA, 6-renkli dermoskopik palet), çevre deri Fitzpatrick ITA° uyarlaması ve anüler halka (mantar) analizi.',
      healthySummary:
          'Sağlıklı cilt yüzeyi homojen renkli, pürüzsüz ve bütünlüğü korunmuş durumdadır; çevre ciltten keskin biçimde ayrılan kızarık plak, pullanma, akıntı veya asimetrik çok renkli lezyon bulunmaz.',
      captureQualityChecklist: [
        'Lezyonu 10–15 cm mesafeden net odaklayın ve çevresinde sağlıklı deriden küçük bir alan bırakın.',
        'Doğal gün ışığında çekin; krem/merhem sürülü değilken görüntü alın.',
        'Ben çapını izlemek için yanına küçük bir cetvel veya 6 mm kurşun kalem silgisi koyarak karşılaştırma yapabilirsiniz.',
      ],
      selfTests: [
        ClinicalSelfTest(
          id: 'skin_glass_diascopy_test',
          title: 'Şeffaf Bardak (Diaskopi) Testi — Döküntü Aciliyet Kontrolü',
          purpose:
              'Kızarıklığın basit damar genişlemesi/alerji mi yoksa cilt altı kanaması (peteşi/purpura) mı olduğunu ayırt eder.',
          steps: [
            'Temiz, şeffaf bir cam bardağın kenarını kızarık/mor döküntünün üzerine hafifçe bastırın.',
            'Camın içinden bakarak kızarıklığın baskı altında solup solmadığını izleyin.',
          ],
          normalResult:
              'Döküntü baskı altında beyazlaşıp soluyorsa ("blanching") genellikle basit kızarıklık, egzama veya ürtikerdir.',
          warningResult:
              'Baskıya rağmen hiç solmayan toplu iğne başı kırmızı-mor noktacıklar (peteşi/purpura) — özellikle ateş veya halsizlik varsa — ACİL tıbbi değerlendirme gerektirir!',
          icon: Icons.science_outlined,
        ),
        ClinicalSelfTest(
          id: 'skin_abcde_ugly_duckling',
          title: 'ABCDE + "Çirkin Ördek Yavrusu" & EFG Kuralı',
          purpose:
              'Benlerde melanom ve melanom dışı nodüler cilt kanserleri açısından dermoskopi önceliğini belirler.',
          steps: [
            'A-B-C-D-E: Asimetri, düzensiz sınır (Border), 2+ renk (Color), >6 mm çap (Diameter) veya değişim (Evolving) var mı?',
            'Çirkin Ördek Yavrusu: Bu ben vücudunuzdaki diğer tüm benlerden belirgin şekilde farklı mı?',
            'EFG (Nodüler Lezyon): Kabarık (Elevated), sert (Firm) ve 1 aydan uzun süredir büyüyor (Growing) mu?',
          ],
          normalResult:
              'Simetrik, keskin düzgün sınırlı, tek tonlu ve yıllardır değişmeyen benler genellikle olağan nevüs görünümündedir.',
          warningResult:
              'Herhangi bir ABCDE, EFG, "Çirkin Ördek" bulgusu veya 4+ haftadır iyileşmeyen kanamalı yara varsa gecikmeden Dermatoloji (dermoskopi) muayenesi alın.',
          icon: Icons.biotech_outlined,
        ),
      ],
      findings: [
        ReferenceFinding(
          id: 'skin_healthy_intact',
          title: 'Sağlıklı Bütün Cilt Yüzeyi',
          isHealthyReference: true,
          riskLevel: RiskLevel.normal,
          swatchColor: Color(0xFFE2B89B),
          visualSignature:
              'Çevre deriyle uyumlu renk, kızarık plak, pullanma, kabarcık veya düzensiz pigment yok.',
          possibleAssociations: 'Olağan cilt bariyeri.',
        ),
        ReferenceFinding(
          id: 'skin_eczema_dermatitis_cue',
          title: 'Kızarık, Kuru / Kaşıntılı Döküntü (Dermatit / Egzama İpucu)',
          isHealthyReference: false,
          riskLevel: RiskLevel.attention,
          swatchColor: Color(0xFFD87A6D),
          visualSignature:
              'Çevre cilde göre daha kırmızı/pembe, hafif pütürlü veya kuru, kaşıntı eşlik eden düzensiz yamalar.',
          possibleAssociations:
              'Atopik egzama, kontakt dermatit (deterjan/kozmetik/metal teması) veya tahriş.',
        ),
        ReferenceFinding(
          id: 'skin_scaly_plaque_psoriasis_cue',
          title: 'Gümüşi-Beyaz Pullu Sınırları Belirgin Plak',
          isHealthyReference: false,
          riskLevel: RiskLevel.attention,
          swatchColor: Color(0xFFDAA49A),
          visualSignature:
              'Kızarık taban üzerinde parlak beyaz/gümüşi pullanma gösteren belirgin sınırlı plaklar (dirsek, diz, saçlı deri).',
          possibleAssociations:
              'Sedef (psöriyazis), seboreik dermatit veya kronik kuru egzama açısından dermatolog değerlendirmesi.',
        ),
        ReferenceFinding(
          id: 'skin_ring_fungal_cue',
          title: 'Halka Şeklinde Kenarı Kızarık Lezyon (Mantar İpucu)',
          isHealthyReference: false,
          riskLevel: RiskLevel.attention,
          swatchColor: Color(0xFFC96F5E),
          visualSignature:
              'Kenarları hafif kabarık, pullu ve kırmızı; orta kısmı daha soluk/açık halka şeklinde lezyon.',
          possibleAssociations:
              'Yüzeysel mantar enfeksiyonu (tinea) ön ipucu; kortizonlu krem sürmeden cildiye uzmanına gösterilmelidir.',
        ),
        ReferenceFinding(
          id: 'skin_urticaria_hives_cue',
          title: 'Kabarık, Gezici Pembe Plaklar (Ürtiker / Kurdeşen İpucu)',
          isHealthyReference: false,
          riskLevel: RiskLevel.attention,
          swatchColor: Color(0xFFE88F8B),
          visualSignature:
              'Cilt yüzeyinden hafif kabarık, ortası soluklaşabilen pembe-kırmızı, şiddetli kaşıntılı kabartılar.',
          possibleAssociations:
              'Alerjik reaksiyon, gıda/ilaç duyarlılığı, ısı/stres kaynaklı ürtiker.',
          redFlagNote:
              'Dudak/dil şişmesi, ses kısıklığı veya nefes darlığı varsa acil servise başvurun.',
        ),
        ReferenceFinding(
          id: 'skin_pustule_yellow_crust_cue',
          title: 'Sarımsı Kabuklanma / İltihaplı Kabarcık',
          isHealthyReference: false,
          riskLevel: RiskLevel.attention,
          swatchColor: Color(0xFFD9A74A),
          visualSignature:
              'Kızarık zemin üzerinde bal rengi sarı kabuklanma, içi sıvı/irinli kabarcık veya folikül çevresi şişlik.',
          possibleAssociations:
              'Akne, folikülit, impetigo veya viral kabarcık (uçuk/zona) açısından hekim değerlendirmesi.',
        ),
        ReferenceFinding(
          id: 'skin_abcde_suspicious_mole',
          title: 'ABCDE Şüpheli Koyu / Çok Renkli veya Asimetrik Ben',
          isHealthyReference: false,
          riskLevel: RiskLevel.urgent,
          swatchColor: Color(0xFF47302A),
          visualSignature:
              'Asimetrik şekil, girintili/bulanık sınır, tek lezyon içinde birden fazla koyu/kahverengi/siyah/kırmızı ton, >6 mm çap veya hızlı değişim/kanama.',
          possibleAssociations:
              'Atipik nevüs veya melanom dışlanması için dermoskopik dermatoloji muayenesi şarttır.',
          redFlagNote:
              'Büyüyen, rengi değişen, kabuklanan veya kanayan benlerde gecikmeden dermatoloğa başvurun.',
        ),
        ReferenceFinding(
          id: 'skin_spreading_cellulitis_warning',
          title: 'Hızla Yayılan Sıcak, Ağrılı, Parlak Kızarıklık',
          isHealthyReference: false,
          riskLevel: RiskLevel.urgent,
          swatchColor: Color(0xFFC23934),
          visualSignature:
              'Sınırları hızla genişleyen parlak kırmızı, gergin, dokunmakla sıcak ve ağrılı cilt alanı.',
          possibleAssociations:
              'Selülit veya bakteriyel derin cilt enfeksiyonu açısından acil tıbbi değerlendirme gerekir.',
          redFlagNote:
              'Ateş, titreme veya kırmızı çizgilenme eşlik ediyorsa acil servise başvurun.',
        ),
        ReferenceFinding(
          id: 'skin_non_healing_cancer_cue',
          title:
              'İyileşmeyen Kabuklu Yara / İnci Parlaklığında Nodül (BCC/SCC Uyarı)',
          isHealthyReference: false,
          riskLevel: RiskLevel.urgent,
          swatchColor: Color(0xFFB75D57),
          visualSignature:
              '4 haftadan uzun süredir iyileşmeyen, tekrarlayan kanamalı/kabuklu yara veya kenarı inci parlaklığında kabarık nodül (özellikle güneşe açık yüz/kulak/elde).',
          possibleAssociations:
              'Melanom dışı cilt kanserleri (bazal hücreli veya skuamöz hücreli karsinom) dışlanması için dermoskopik dermatoloji muayenesi gerekir.',
          redFlagNote:
              '4 haftayı aşan iyileşmeyen veya kanayan her cilt yarası dermatolog tarafından incelenmelidir.',
        ),
        ReferenceFinding(
          id: 'skin_wart_rough_dots_cue',
          title: 'Pütürlü Kabartı & Küçük Siyah Noktacıklar (Siğil İpucu)',
          isHealthyReference: false,
          riskLevel: RiskLevel.attention,
          swatchColor: Color(0xFFCCB29A),
          visualSignature:
              'Cilt tonunda veya hafif grimsi-sarı sert, pütürlü/karnabahar benzeri kabartı; merkezinde toplu iğne başı kadar siyah noktalar (pıhtılaşmış kapiller).',
          possibleAssociations:
              'Yaygın/plantar siğil (HPV) veya nasır/keratoz ön ipucu; yüz, genital bölge ve diyabetik ayakta kendi kendine asit uygulanmamalıdır.',
        ),
        ReferenceFinding(
          id: 'skin_bruise_ecchymosis_cue',
          title: 'Morluk / Ekimoz Renk Evreleri (Mor → Lacivert → Yeşil-Sarı)',
          isHealthyReference: false,
          riskLevel: RiskLevel.attention,
          swatchColor: Color(0xFF66538A),
          visualSignature:
              'Taze evrede kırmızı-mor, orta evrede lacivert-mor, iyileşme evresinde (7–14 gün) yeşilimsi-sarı renk değişimi gösteren cilt altı kanama alanı.',
          possibleAssociations:
              'Darbe sonrası olağan ekimoz; ancak darbe olmadan sık ve kendiliğinden çıkıyorsa trombosit/pıhtılaşma veya kan sulandırıcı açısından Dahiliye değerlendirmesi gerekir.',
          redFlagNote:
              'Darbesiz çoklu morluklar veya diş eti/burun kanaması eşlik ediyorsa hekime başvurun.',
        ),
        ReferenceFinding(
          id: 'skin_facial_hyperpigmentation_cue',
          title: 'Yüzde Güneş Lekesi / Melazma / Akne Sonrası Pigmentasyon',
          isHealthyReference: false,
          riskLevel: RiskLevel.attention,
          swatchColor: Color(0xFFB8845B),
          visualSignature:
              'Yanak, alın veya üst dudakta çevre cilde göre daha koyu açık-koyu kahverengi yamalar veya sivilce sonrası pembe-kahverengi izler.',
          possibleAssociations:
              'Güneş lekesi (solar lentigo), melazma veya post-inflamatuar hiperpigmentasyon. Asimetrik/çok renkli veya değişen lekelerde önce dermoskopi yapılmalıdır.',
        ),
        ReferenceFinding(
          id: 'skin_non_blanching_petechiae',
          title:
              'Baskıyla Solmayan Mor Noktacıklar (Peteşi / Purpura — Cam Testi)',
          isHealthyReference: false,
          riskLevel: RiskLevel.urgent,
          swatchColor: Color(0xFF8C1E35),
          visualSignature:
              'Cilt yüzeyinden kabarık olmayan, şeffaf cam bardakla bastırıldığında dahi beyazlamayan toplu iğne başı kırmızı-mor noktacıklar.',
          possibleAssociations:
              'Trombosit düşüklüğü, damar duvarı hassasiyeti veya ateşli durumlarda acil tıbbi değerlendirme gerektiren cilt altı mikro kanamaları.',
          redFlagNote:
              'Ateş, ense sertliği, şiddetli halsizlik veya hızla yayılan solmayan mor döküntüler varsa DERHAL acil servise başvurun.',
        ),
      ],
    ),
    CheckCategory.urine: ModuleReferenceSpec(
      category: CheckCategory.urine,
      clinicalMethodSummary:
          'Armstrong hidrasyon renk skalası, beyaz referans kutulu Von Kries renk kalibrasyonu ve gıda/ilaç/semptom bağlam filtrelemesi.',
      healthySummary:
          'Sağlıklı idrar berrak ve açık saman sarısı tondadır; bu görünüm yeterli sıvı alımını (iyi hidrasyon) gösterir.',
      captureQualityChecklist: [
        'Beyaz bir zemin/kap veya beyaz klozet kenarını "Beyaz Referans" kutusuna hizalayın.',
        'Sarı banyo ışığı idrarı olduğundan daha koyu gösterebilir; Beyaz Referans modunu açık tutun.',
      ],
      selfTests: [
        ClinicalSelfTest(
          id: 'urine_armstrong_hydration',
          title: 'Armstrong Hidrasyon & Gıda/İlaç Kontrolü',
          purpose:
              'İdrar rengindeki koyulaşmanın basit susuzluk mu yoksa tıbbi değerlendirme gerektiren bir bulgu mu olduğunu hızla ayırır.',
          steps: [
            'Son 24 saatte B vitamini, pancar, böğürtlen veya rifampisin/fenazopiridin gibi renk veren ilaç alıp almadığınızı kontrol edin.',
            'Koyu sarı idrar gördüyseniz 2 saat içinde 2–3 bardak su içip bir sonraki idrar rengini gözlemleyin.',
          ],
          normalResult:
              'Su içtikten sonra 1–2 idrarda rengin açık saman sarısına açılması olağan sıvı ihtiyacını gösterir.',
          warningResult:
              'Su içmenize rağmen çay/kola rengi sürüyorsa, pembe/kırmızı renk varsa veya yanma/ateş eşlik ediyorsa hekime başvurun.',
          icon: Icons.water_drop_outlined,
        ),
      ],
      findings: [
        ReferenceFinding(
          id: 'urine_healthy_pale_straw',
          title: 'Açık Saman Sarısı (İdeal Hidrasyon)',
          isHealthyReference: true,
          riskLevel: RiskLevel.normal,
          swatchColor: Color(0xFFF3EBAC),
          visualSignature:
              'Berrak, şeffaf açık saman/limonata sarısı ton; bulanıklık veya koyu tortu yok.',
          possibleAssociations: 'Yeterli ve dengeli sıvı tüketimi.',
        ),
        ReferenceFinding(
          id: 'urine_clear_overhydrated',
          title: 'Tamamen Renksiz / Su Gibi',
          isHealthyReference: false,
          riskLevel: RiskLevel.normal,
          swatchColor: Color(0xFFF6F8F5),
          visualSignature:
              'Neredeyse tamamen şeffaf, sarı pigmenti yok denecek kadar az.',
          possibleAssociations:
              'Kısa sürede yüksek miktarda su içildiğini gösterir; çok sık idrar ve aşırı susama eşlik ediyorsa takip edilmelidir.',
        ),
        ReferenceFinding(
          id: 'urine_dark_yellow_dehydration',
          title: 'Koyu Sarı / Bal Rengi',
          isHealthyReference: false,
          riskLevel: RiskLevel.attention,
          swatchColor: Color(0xFFE1B836),
          visualSignature: 'Yoğun, doygun sarı veya parlak neon sarı renk.',
          possibleAssociations:
              'Hafif-orta sıvı eksikliği (dehidrasyon) veya B vitamini / multivitamin takviyesi.',
        ),
        ReferenceFinding(
          id: 'urine_cloudy_foamy',
          title: 'Bulanık veya Kalıcı Aşırı Köpüklü',
          isHealthyReference: false,
          riskLevel: RiskLevel.attention,
          swatchColor: Color(0xFFDCD39E),
          visualSignature:
              'Berraklığını kaybetmiş bulanık görünüm veya hızla dağılmayan yoğun beyaz köpük tabakası.',
          possibleAssociations:
              'Sıvı eksikliği, idrar yolu enfeksiyonu (yanma/koku eşlik ediyorsa) veya kalıcı köpükte proteinüri/böbrek kontrolü.',
        ),
        ReferenceFinding(
          id: 'urine_pink_red_hematuria',
          title: 'Pembe / Kırmızımsı İdrar',
          isHealthyReference: false,
          riskLevel: RiskLevel.urgent,
          swatchColor: Color(0xFFD15B68),
          visualSignature:
              'Açık pembeden parlak kırmızıya uzanan kan/pancar benzeri renklenme.',
          possibleAssociations:
              'Son 24 saatte pancar, böğürtlen veya renk veren ilaç tüketilmediyse idrarda kan (hematüri), böbrek taşı veya enfeksiyon açısından mutlaka doktor muayenesi gerekir.',
          redFlagNote:
              'Yanma, yan/kasık ağrısı, ateş veya pıhtı varsa acil tıbbi değerlendirme alın.',
        ),
        ReferenceFinding(
          id: 'urine_dark_amber_tea',
          title: 'Koyu Kehribar / Çay-Kola Rengi',
          isHealthyReference: false,
          riskLevel: RiskLevel.urgent,
          swatchColor: Color(0xFF8B5723),
          visualSignature:
              'Koyu kahverengi, demli çay veya kola benzeri düşük parlaklıklı koyu ton.',
          possibleAssociations:
              'Ciddi dehidrasyon, karaciğer/safra yolu bilirubin artışı veya yoğun egzersiz sonrası kas yıkımı açısından değerlendirilmelidir.',
          redFlagNote:
              'Su içmenize rağmen rengi açılmıyorsa veya gözlerde sararma eşlik ediyorsa gecikmeden doktora başvurun.',
        ),
      ],
    ),
    CheckCategory.stool: ModuleReferenceSpec(
      category: CheckCategory.stool,
      clinicalMethodSummary:
          'Standart dışkı renk uyarı skalası (melena, akolik kil rengi, hematokezya) + Bristol Dışkı Kıvam Skalası (Tip 1–7) ve ilaç/diyet bağlamı.',
      healthySummary:
          'Sağlıklı dışkı açık, orta veya koyu kahverengi tonlardadır; siyah katran, beyaz/kil rengi veya belirgin kırmızı kan rengi içermez.',
      captureQualityChecklist: [
        'Gölge düşmeyecek doğrudan aydınlatma altında çekin; Beyaz Referans kutusunu beyaz klozet kenarına hizalayın.',
        'Son 48 saatteki gıda (pancar, ıspanak) ve ilaç (demir, bizmut) kullanımınızı dikkate alın.',
      ],
      selfTests: [
        ClinicalSelfTest(
          id: 'stool_bristol_scale',
          title: 'Bristol Dışkı Kıvam Skalası (Tip 1–7)',
          purpose:
              'Renk kontrolüne ek olarak bağırsak geçiş hızını (kabızlık vs. ideal vs. ishal) gastroenteroloji standardıyla takip etmenizi sağlar.',
          steps: [
            'Tip 1–2 (Sert topak / çatlaklı sert): Kabızlık eğilimi — lif ve su alımını artırın.',
            'Tip 3–4 (Pürüzsüz, yumuşak şekilli): İdeal bağırsak geçişi.',
            'Tip 5–7 (Yumuşak parçalar / lapa / tamamen sulu): Hızlı geçiş veya ishal — sıvı/elektrolit desteği önemlidir.',
          ],
          normalResult: 'Kahverengi ton ve Bristol Tip 3–4 aralığı olağandır.',
          warningResult:
              'Demir/bizmut olmadan siyah katran, kil/beyaz renk, parlak kırmızı kan veya 3 günden uzun sulu ishal varsa hekime başvurun.',
          icon: Icons.health_and_safety_outlined,
        ),
      ],
      findings: [
        ReferenceFinding(
          id: 'stool_healthy_brown',
          title: 'Sağlıklı Kahverengi Ton',
          isHealthyReference: true,
          riskLevel: RiskLevel.normal,
          swatchColor: Color(0xFF7D5333),
          visualSignature:
              'Açık-orta-koyu kahverengi aralığında doğal safra pigmentli görünüm.',
          possibleAssociations: 'Olağan sindirim ve safra akışı görünümü.',
        ),
        ReferenceFinding(
          id: 'stool_greenish',
          title: 'Yeşilimsi Dışkı',
          isHealthyReference: false,
          riskLevel: RiskLevel.attention,
          swatchColor: Color(0xFF5D7A47),
          visualSignature: 'Zeytin yeşili veya koyu yeşil ağırlıklı renk tonu.',
          possibleAssociations:
              'Ispanak/yeşil sebzeler, demir takviyesi, yeşil gıda boyaları veya ishal nedeniyle hızlı bağırsak geçişi.',
        ),
        ReferenceFinding(
          id: 'stool_yellow_greasy',
          title: 'Sarımsı / Yağlı Görünüm',
          isHealthyReference: false,
          riskLevel: RiskLevel.attention,
          swatchColor: Color(0xFFC9A641),
          visualSignature:
              'Parlak sarı, soluk sarı veya yüzeyde yağlı/köpüklü görünüm.',
          possibleAssociations:
              'Beslenme değişimi, bağırsak enfeksiyonu veya kalıcıysa yağ emilimi/safra/pankreas hassasiyeti.',
        ),
        ReferenceFinding(
          id: 'stool_black_tarry_melena',
          title: 'Çok Koyu / Siyah Katran Rengi (Melena Uyarısı)',
          isHealthyReference: false,
          riskLevel: RiskLevel.urgent,
          swatchColor: Color(0xFF211E1D),
          visualSignature:
              'Koyu kahverengiden belirgin şekilde ayrılan simsiyah, parlak/katran görünümlü ton.',
          possibleAssociations:
              'Demir hapı, bizmut veya aktif kömür kullanılmıyorsa üst sindirim sistemi kanaması açısından acil tıbbi değerlendirme gerekir.',
          redFlagNote:
              'Baş dönmesi, baygınlık, halsizlik veya karın ağrısı eşlik ediyorsa acil servise başvurun.',
        ),
        ReferenceFinding(
          id: 'stool_pale_clay_white',
          title: 'Çok Açık / Kil Rengi / Beyazımsı',
          isHealthyReference: false,
          riskLevel: RiskLevel.urgent,
          swatchColor: Color(0xFFD9D5C9),
          visualSignature:
              'Kahverengi pigmentini kaybetmiş gri, krem, tebeşir veya kil rengi görünüm.',
          possibleAssociations:
              'Safra akışında azalma veya tıkanıklık (karaciğer/safra kesesi/pankreas) açısından doktor değerlendirmesi gerekir.',
          redFlagNote:
              'Koyu idrar, gözlerde sararma veya karın ağrısı eşlik ediyorsa gecikmeden doktora başvurun.',
        ),
        ReferenceFinding(
          id: 'stool_bright_red_blood',
          title: 'Parlak Kırmızı / Kanlı Görünüm',
          isHealthyReference: false,
          riskLevel: RiskLevel.urgent,
          swatchColor: Color(0xFFB8322E),
          visualSignature:
              'Dışkı yüzeyinde veya karışık halde parlak kırmızı kan rengi.',
          possibleAssociations:
              'Pancar, domates sosu veya kırmızı gıda boyası değilse hemoroid, anal fissür veya alt sindirim sistemi kanaması açısından değerlendirilmelidir.',
          redFlagNote:
              'Aktif kanama, şiddetli karın ağrısı veya baş dönmesi varsa acil yardım alın.',
        ),
      ],
    ),
  };

  static const Map<CheckCategory, ModuleReferenceSpec> _specsEn = {
    CheckCategory.eye: ModuleReferenceSpec(
      category: CheckCategory.eye,
      clinicalMethodSummary:
          'BiliScreen-style CIE L*a*b* b* sclera jaundice index, 2D vessel/subconjunctival hemorrhage separation, and Collings Erythema Index on the inner lower eyelid (palpebral conjunctiva) for anemia awareness.',
      healthySummary:
          'A healthy sclera is smooth, bright, and neutral porcelain white without generalized yellowing, pronounced engorged redness, or localized hemorrhage spots. The inner lower eyelid is vivid pink-red.',
      captureQualityChecklist: [
        'Capture in natural daylight; warm yellow bulbs can make the sclera look artificially yellowish.',
        'Do not use flash; gently part the eyelids so the sclera is clearly visible.',
        'For anemia pre-screening, switch to "Lower Eyelid (Anemia)" in the top camera bar and gently pull down the lower lid.',
      ],
      selfTests: [
        ClinicalSelfTest(
          id: 'eye_lower_eyelid_pallor',
          title: 'Lower Eyelid Inner Mucosa (Conjunctiva) Pallor Check',
          purpose:
              'Because the palpebral conjunctiva lacks melanin pigment, it provides an objective cue for anemia pallor across all skin tones.',
          steps: [
            'Stand before a mirror in natural daylight.',
            'With a clean finger, gently pull down your lower eyelid while looking upward.',
            'Select "Lower Eyelid" mode on the camera screen and frame the inner mucosa.',
          ],
          normalResult:
              'Inner mucosa appears vivid pink-red with fine vessels (Erythema Index ≥ 13).',
          warningResult:
              'Marked pale pink or whitish inner lid may suggest anemia (low HGB/ferritin); a complete blood count (CBC) is recommended.',
          icon: Icons.visibility_outlined,
        ),
        ClinicalSelfTest(
          id: 'eye_pediatric_red_reflex',
          title: 'Pediatric White Pupil Reflex (Leukocoria) Awareness',
          purpose:
              'Noticing a white or yellow glow in a child\'s pupil in normal flash photos (leukocoria) warrants prompt eye examination.',
          steps: [
            'Check normal flash photos of your child to ensure both pupils reflect symmetrically.',
            'Note if one pupil repeatedly shows a bright white or yellowish reflex instead of dark/red.',
          ],
          normalResult:
              'Both pupils appear dark or show symmetric red-eye reflex.',
          warningResult:
              'If a recurring white pupil reflection appears in one or both eyes, consult a Pediatric Ophthalmologist without delay.',
          icon: Icons.child_care_outlined,
        ),
      ],
      findings: [
        ReferenceFinding(
          id: 'eye_healthy_white',
          title: 'Healthy White Sclera',
          isHealthyReference: true,
          riskLevel: RiskLevel.normal,
          swatchColor: Color(0xFFF3F4F2),
          visualSignature:
              'Neutral porcelain-white surface with minimal fine capillaries and no yellowing or dark redness.',
          possibleAssociations: 'Normal healthy ocular surface appearance.',
        ),
        ReferenceFinding(
          id: 'eye_mild_redness',
          title: 'Mild Redness / Fine Vessel Injection',
          isHealthyReference: false,
          riskLevel: RiskLevel.attention,
          swatchColor: Color(0xFFE8A2A2),
          visualSignature:
              'More prominent fine pink-red vessels or mild diffuse redness over the sclera.',
          possibleAssociations:
              'Dry eyes, prolonged screen exposure, lack of sleep, allergic conjunctivitis, or contact lens irritation.',
          redFlagNote:
              'See an eye doctor if accompanied by pain, blurred vision, light sensitivity, or discharge.',
        ),
        ReferenceFinding(
          id: 'eye_conjunctiva_pallor',
          title: 'Inner Lower Eyelid Pallor',
          isHealthyReference: false,
          riskLevel: RiskLevel.attention,
          swatchColor: Color(0xFFF1D4D4),
          visualSignature:
              'Inner lower eyelid mucosa appears distinctly pale pink or whitish instead of vivid pink-red.',
          possibleAssociations:
              'May serve as an early visual cue for iron deficiency or anemia; cannot confirm without blood work.',
        ),
        ReferenceFinding(
          id: 'eye_healthy_pink_conjunctiva',
          title: 'Vivid Pink Inner Lower Eyelid',
          isHealthyReference: true,
          riskLevel: RiskLevel.normal,
          swatchColor: Color(0xFFD8797B),
          visualSignature:
              'Inner lower eyelid mucosa looks clear and vivid pink-red; visual inspection alone cannot rule out anemia.',
          possibleAssociations:
              'Normal healthy mucosal appearance (blood count needed to rule out anemia).',
        ),
        ReferenceFinding(
          id: 'eye_localized_yellow_spot',
          title: 'Localized Yellowish Bump (Pinguecula Cue)',
          isHealthyReference: false,
          riskLevel: RiskLevel.attention,
          swatchColor: Color(0xFFE7DA9C),
          visualSignature:
              'Small focal yellowish spot or raised patch near the cornea edge while the rest of the sclera remains white.',
          possibleAssociations:
              'Commonly benign pinguecula/pterygium cue related to UV sun, wind, or dust exposure.',
        ),
        ReferenceFinding(
          id: 'eye_jaundice_sclera',
          title: 'Diffuse Yellowish Sclera (Jaundice / Icterus)',
          isHealthyReference: false,
          riskLevel: RiskLevel.urgent,
          swatchColor: Color(0xFFEAD776),
          visualSignature:
              'Noticeable lemon or straw-yellow coloration across broad areas of the sclera confirmed in daylight.',
          possibleAssociations:
              'Elevated blood bilirubin requiring medical evaluation of liver or biliary tract function.',
          redFlagNote:
              'Consult a doctor promptly if accompanied by dark urine, pale stool, skin yellowing, or fatigue.',
        ),
        ReferenceFinding(
          id: 'eye_subconjunctival_hemorrhage',
          title: 'Bright Red Blood Patch / Severe Inflammation',
          isHealthyReference: false,
          riskLevel: RiskLevel.urgent,
          swatchColor: Color(0xFFC93232),
          visualSignature:
              'Sharply bordered bright-red blood patch on the sclera or intense deep red inflammation.',
          possibleAssociations:
              'Subconjunctival hemorrhage, blood pressure spike, eye trauma, or acute infection/uveitis.',
          redFlagNote:
              'Seek urgent care if linked with trauma, vision loss, severe pain, or high blood pressure.',
        ),
        ReferenceFinding(
          id: 'eye_pediatric_leukocoria',
          title: 'White Pupil Reflex (Leukocoria Awareness)',
          isHealthyReference: false,
          riskLevel: RiskLevel.urgent,
          swatchColor: Color(0xFFEFECE0),
          visualSignature:
              'One or both pupils glow bright white or yellowish instead of dark/red in flash photos.',
          possibleAssociations:
              'Important warning sign in children requiring urgent evaluation for congenital cataract or retinal conditions.',
          redFlagNote:
              'See an Ophthalmologist without delay if repeated white pupil reflections are observed in photos.',
        ),
      ],
    ),
    CheckCategory.nail: ModuleReferenceSpec(
      category: CheckCategory.nail,
      clinicalMethodSummary:
          'Mannino (Nature Comm.) nail-bed Erythema Index for anemia pre-screening, white-paper Von Kries calibration, 2D longitudinal melanonychia band, Beau\'s groove, Terry/Lindsay split, and splinter hemorrhage analysis.',
      healthySummary:
          'A healthy nail plate is smooth, semi-translucent, flexible, and gently curved over a natural pink nail bed without marked yellowing, green discoloration, cyanosis, generalized whitening, spooning, clubbing, lifting, or dark vertical bands.',
      captureQualityChecklist: [
        'Remove all nail polish, gel, or lacquer before scanning.',
        'Keep hands at room temperature over white paper or a bright neutral surface in daylight.',
        'Check both top and side profiles when assessing nail clubbing or spooning.',
      ],
      selfTests: [
        ClinicalSelfTest(
          id: 'nail_schamroth_window',
          title: 'Schamroth Window Test (Clubbing Check)',
          purpose:
              'Checks Lovibond nail-base angle increase and early digital clubbing (heart/lung sign) in 5 seconds.',
          steps: [
            'Press the dorsal nail surfaces of both index fingers back-to-back together.',
            'Inspect the gap where both nail bases meet against a bright light.',
          ],
          normalResult:
              'A small, diamond-shaped gap ("Schamroth window") is visible between the two nail bases.',
          warningResult:
              'If the diamond gap disappears completely and nails curve like a watch glass, consult Internal Medicine or Pulmonology.',
          icon: Icons.back_hand_outlined,
        ),
        ClinicalSelfTest(
          id: 'nail_abcdef_melanoma',
          title: 'Dark Vertical Nail Line — ABCDEF Rule',
          purpose:
              'Assesses urgency for dermoscopic Dermatology review of a single-nail dark brown/black band (melanonychia).',
          steps: [
            'A (Age): New dark bands in adults over 50 warrant closer attention.',
            'B (Band): Is the brown-black band >3 mm wide or does it have blurred, irregular borders?',
            'C (Change): Has the band widened or darkened over time?',
            'D (Digit): Is it on a single nail (especially thumb, index finger, or great toe)?',
            'E (Extension): Does pigment extend onto the cuticle or surrounding skin (Hutchinson sign)?',
            'F (Family): Any personal or family history of melanoma?',
          ],
          normalResult:
              'Trauma-related hematoma grows outward toward the nail tip and clears within 4–6 months.',
          warningResult:
              'Prompt Dermatology exam is required for spontaneous single-nail bands >3 mm wide, changing bands, or pigment spreading onto the cuticle.',
          icon: Icons.biotech_outlined,
        ),
        ClinicalSelfTest(
          id: 'nail_capillary_refill',
          title: 'Capillary Refill Time (Peripheral Circulation Test)',
          purpose:
              'Quickly tests fingertip microcirculation and distinguishes cold-induced pallor.',
          steps: [
            'At room temperature, gently press the center of the nail plate for 3 seconds until it blanches white.',
            'Release and count how many seconds it takes for the pink color to return.',
          ],
          normalResult: 'Pink color returns within 2 seconds or less.',
          warningResult:
              'If refill takes over 3 seconds in a warm room or bluish tint persists, consult a doctor for circulation evaluation.',
          icon: Icons.timer_outlined,
        ),
      ],
      findings: [
        ReferenceFinding(
          id: 'nail_healthy_pink',
          title: 'Healthy Pink Nail Bed',
          isHealthyReference: true,
          riskLevel: RiskLevel.normal,
          swatchColor: Color(0xFFE7B6B2),
          visualSignature:
              'Smooth nail plate, even vivid pink bed, clean white tip, and subtle half-moon lunula.',
          possibleAssociations: 'Normal nail and peripheral circulation appearance.',
        ),
        ReferenceFinding(
          id: 'nail_pale_bed',
          title: 'Pale Nail Bed',
          isHealthyReference: false,
          riskLevel: RiskLevel.attention,
          swatchColor: Color(0xFFEEE4E2),
          visualSignature:
              'Noticeably pale or blanched nail bed compared with normal pink coloration.',
          possibleAssociations:
              'Iron-deficiency anemia, reduced peripheral perfusion, or nutritional deficiencies; confirm with CBC blood test.',
        ),
        ReferenceFinding(
          id: 'nail_terry_or_half_and_half',
          title: 'Terry\'s White Nails or Half-and-Half (Lindsay\'s) Nails',
          isHealthyReference: false,
          riskLevel: RiskLevel.attention,
          swatchColor: Color(0xFFF3EFEA),
          visualSignature:
              'Mostly opaque white nail bed with a thin pink distal band (Terry\'s), 50/50 white and brown-pink split (Lindsay\'s), or transverse white bands.',
          possibleAssociations:
              'Liver disease, chronic kidney disease, low serum albumin/protein, diabetes, or heart failure — Internal Medicine evaluation recommended.',
        ),
        ReferenceFinding(
          id: 'nail_yellow_thickened',
          title: 'Yellowing & Thickening',
          isHealthyReference: false,
          riskLevel: RiskLevel.attention,
          swatchColor: Color(0xFFD8BE67),
          visualSignature:
              'Dull yellowish discoloration, thickened/brittle plate, crumbling edges, or slow growth.',
          possibleAssociations:
              'Most commonly nail fungus (onychomycosis) or frequent polish/smoking; rarely lymphedema, chronic lung conditions, psoriasis, or thyroid issues.',
        ),
        ReferenceFinding(
          id: 'nail_green_pseudomonas',
          title: 'Greenish Nail (Chloronychia / Green Nail Syndrome)',
          isHealthyReference: false,
          riskLevel: RiskLevel.attention,
          swatchColor: Color(0xFF8CA66B),
          visualSignature:
              'Localized or diffuse yellow-green to dark-green discoloration under or within the nail plate.',
          possibleAssociations:
              'Pseudomonas bacterial colonization or mixed fungal infection, often after moisture exposure or nail lifting.',
          redFlagNote:
              'Consult Dermatology for targeted treatment if spreading, painful, or accompanied by drainage.',
        ),
        ReferenceFinding(
          id: 'nail_white_spots_leukonychia',
          title: 'White Spots (Leukonychia)',
          isHealthyReference: false,
          riskLevel: RiskLevel.attention,
          swatchColor: Color(0xFFF4F1EC),
          visualSignature:
              'Small pinpoint or cloud-like white spots embedded within the nail plate.',
          possibleAssociations:
              'Usually benign minor nail matrix trauma or manicures; if widespread, zinc/protein status may be reviewed.',
        ),
        ReferenceFinding(
          id: 'nail_pitting_or_ridges',
          title: 'Nail Pitting & Horizontal Grooves (Beau\'s Lines)',
          isHealthyReference: false,
          riskLevel: RiskLevel.attention,
          swatchColor: Color(0xFFD6B4AE),
          visualSignature:
              'Pinpoint thimble-like surface pits or deep horizontal grooves across the width of the nail plate.',
          possibleAssociations:
              'Pitting relates to psoriasis, eczema, or alopecia areata; Beau\'s lines reflect temporary growth arrest after high fever, illness, or metabolic stress.',
        ),
        ReferenceFinding(
          id: 'nail_spoon_koilonychia',
          title: 'Spoon Nails (Koilonychia)',
          isHealthyReference: false,
          riskLevel: RiskLevel.attention,
          swatchColor: Color(0xFFE3C9C4),
          visualSignature:
              'Central nail depression with upturned edges and thinning of the nail plate.',
          possibleAssociations:
              'Classically associated with iron-deficiency anemia and hypothyroidism.',
        ),
        ReferenceFinding(
          id: 'nail_onycholysis',
          title: 'Nail Plate Separation (Onycholysis)',
          isHealthyReference: false,
          riskLevel: RiskLevel.attention,
          swatchColor: Color(0xFFEBD9B7),
          visualSignature:
              'Painless separation of the nail plate from the pink bed starting at the tip, leaving an opaque white/yellowish air pocket.',
          possibleAssociations:
              'Trauma, fungal infection, psoriasis, chemical/water exposure, or thyroid dysfunction (hyperthyroidism).',
        ),
        ReferenceFinding(
          id: 'nail_brittle_splitting_vertical',
          title: 'Brittle Splitting, Peeling & Vertical Ridges',
          isHealthyReference: false,
          riskLevel: RiskLevel.attention,
          swatchColor: Color(0xFFE2C6BF),
          visualSignature:
              'Layered tip peeling, easy breakage, dryness, or fine longitudinal striations along the nail.',
          possibleAssociations:
              'Beyond frequent hand-washing and aging, commonly seen with iron, zinc, biotin, B12, or thyroid imbalances.',
        ),
        ReferenceFinding(
          id: 'nail_clubbing_hippocratic',
          title: 'Digital Clubbing (Watch-Glass Curvature)',
          isHealthyReference: false,
          riskLevel: RiskLevel.urgent,
          swatchColor: Color(0xFFDCA69E),
          visualSignature:
              'Prominent convex watch-glass nail curvature with bulbous, spongy fingertip enlargement.',
          possibleAssociations:
              'Significant sign associated with chronic lung, congenital heart, heart failure, liver, or inflammatory bowel conditions.',
          redFlagNote:
              'Seek prompt Internal Medicine, Pulmonology, or Cardiology review, especially with shortness of breath or chronic cough.',
        ),
        ReferenceFinding(
          id: 'nail_cyanotic_blue',
          title: 'Bluish / Purplish Nail Bed (Cyanosis)',
          isHealthyReference: false,
          riskLevel: RiskLevel.urgent,
          swatchColor: Color(0xFF7B85B8),
          visualSignature:
              'Persistent blue-violet or dusky slate tint in the nail bed even in warm environments.',
          possibleAssociations:
              'Low blood oxygen (hypoxemia), Raynaud\'s phenomenon, or cardiopulmonary/peripheral circulation disorders.',
          redFlagNote:
              'Seek emergency care if accompanied by shortness of breath, chest pain, lip blueness, or dizziness.',
        ),
        ReferenceFinding(
          id: 'nail_dark_vertical_band',
          title: 'Dark Brown / Black Vertical Band (Melanonychia)',
          isHealthyReference: false,
          riskLevel: RiskLevel.urgent,
          swatchColor: Color(0xFF42312C),
          visualSignature:
              'Dark vertical band extending from cuticle to tip — especially on a single digit, >3 mm wide, widening, or spilling onto cuticle skin (Hutchinson sign).',
          possibleAssociations:
              'May reflect benign trauma hematoma or drug effect, but requires urgent dermoscopy to rule out subungual melanoma.',
          redFlagNote:
              'Consult a Dermatologist promptly if there is no clear trauma or if a single band widens or darkens.',
        ),
        ReferenceFinding(
          id: 'nail_splinter_hemorrhage',
          title: 'Splinter-Shaped Thin Red/Brown Streaks',
          isHealthyReference: false,
          riskLevel: RiskLevel.urgent,
          swatchColor: Color(0xFF8B3434),
          visualSignature:
              'Tiny linear dark red or brown streaks resembling splinters beneath the nail plate.',
          possibleAssociations:
              'On a single nail, often minor trauma; when spontaneous across multiple nails, requires review for psoriasis, vasculitis, or infective endocarditis.',
          redFlagNote:
              'Consult a physician promptly if multiple nails are affected spontaneously or with fever/fatigue.',
        ),
        ReferenceFinding(
          id: 'nail_paronychia_inflamed',
          title: 'Redness, Swelling, or Pus Around Nail Fold (Paronychia)',
          isHealthyReference: false,
          riskLevel: RiskLevel.urgent,
          swatchColor: Color(0xFFC94A5A),
          visualSignature:
              'Bright red swelling, tenderness, warmth, or purulent discharge around the nail fold.',
          possibleAssociations:
              'Bacterial or fungal paronychia infection, ingrown nail, or localized inflammation.',
          redFlagNote:
              'Seek prompt care if throbbing pain, pus, spreading redness, or diabetes is present.',
        ),
      ],
    ),
    CheckCategory.tongue: ModuleReferenceSpec(
      category: CheckCategory.tongue,
      clinicalMethodSummary:
          '2D fissure depth analysis, white vs. yellow coating differentiation, geographic tongue border contrast, and mucosal Erythema Index for evidence-based oral screening.',
      healthySummary:
          'A healthy tongue is moist, flexible, and natural pink with a very thin translucent physiological layer—free of thick coating, intense redness, cyanosis, glossy atrophy, or non-healing sores.',
      captureQualityChecklist: [
        'Wait at least 30 minutes after coffee, tea, colored foods, smoking, or mouthwash.',
        'Extend the tongue gently without overstraining in natural daylight and frame top surface and margins clearly.',
        'Warm yellow indoor bulbs can tint the tongue yellow/orange; use White Reference calibration when possible.',
      ],
      selfTests: [
        ClinicalSelfTest(
          id: 'tongue_gentle_wipe_test',
          title: 'Gentle Wipe Check (Thrush vs. Leukoplakia)',
          purpose:
              'Helps distinguish removable coating/thrush from fixed non-removable white plaques (leukoplakia).',
          steps: [
            'Gently wipe the white area with clean gauze or a soft tongue brush without forcing.',
            'Observe whether the coating lifts off and inspect the tissue underneath.',
          ],
          normalResult:
              'Thin physiological coating clears easily with hydration and gentle brushing, revealing healthy pink mucosa.',
          warningResult:
              'If wiping leaves a raw/red bleeding surface (possible thrush) or the firm white plaque does not wipe off (leukoplakia risk), see a dentist or ENT.',
          icon: Icons.cleaning_services_outlined,
        ),
        ClinicalSelfTest(
          id: 'tongue_two_week_rule',
          title: '2-Week Rule (Lateral Margin & Ulcer Check)',
          purpose:
              'Ensures early ENT/dental evaluation of persistent oral ulcers or side-border lesions.',
          steps: [
            'Extend your tongue to both left and right in a mirror to inspect side borders and undersurface.',
            'Record the start date of any sore, firm spot, or red-white patch.',
          ],
          normalResult:
              'Simple accidental bites or minor aphthous ulcers heal completely within 7–14 days.',
          warningResult:
              'Any ulcer, firm lump, bleeding spot, or white/red patch lasting beyond 14 days requires prompt ENT or Dental examination.',
          icon: Icons.event_available_outlined,
        ),
      ],
      findings: [
        ReferenceFinding(
          id: 'tongue_healthy_pink',
          title: 'Healthy Pink Tongue',
          isHealthyReference: true,
          riskLevel: RiskLevel.normal,
          swatchColor: Color(0xFFDC8D96),
          visualSignature:
              'Moist, even natural pink mucosa with fine regular papillae and no thick coating, color shift, or ulceration.',
          possibleAssociations: 'Normal healthy oral and tongue mucosa appearance.',
        ),
        ReferenceFinding(
          id: 'tongue_thick_white_coating',
          title: 'White Tongue / Thick White Coating (Dryness or Thrush)',
          isHealthyReference: false,
          riskLevel: RiskLevel.attention,
          swatchColor: Color(0xFFECE6E2),
          visualSignature:
              'Thick white/creamy surface film or cottage-cheese-like plaques that partially lift when wiped.',
          possibleAssociations:
              'Dry mouth, dehydration, oral hygiene gaps, smoking, reflux-related mucosal changes, or oral candidiasis (thrush).',
          redFlagNote:
              'See a Dentist or ENT if white plaques do not wipe away or persist beyond 2 weeks.',
        ),
        ReferenceFinding(
          id: 'tongue_leukoplakia_plaque',
          title: 'Non-Removable Thick White Plaque (Leukoplakia / Lichen Cue)',
          isHealthyReference: false,
          riskLevel: RiskLevel.urgent,
          swatchColor: Color(0xFFF3F0EB),
          visualSignature:
              'Thickened white plaque or lacy white lines on the tongue top or lateral margins that cannot be scraped or wiped off.',
          possibleAssociations:
              'Leukoplakia (linked to tobacco/chronic irritation; requires biopsy/monitoring) or oral lichen planus.',
          redFlagNote:
              'Non-removable white or mixed red-white patches lasting >2 weeks require definitive Dental/ENT examination.',
        ),
        ReferenceFinding(
          id: 'tongue_yellow_orange_coating',
          title: 'Yellow / Orange Coating',
          isHealthyReference: false,
          riskLevel: RiskLevel.attention,
          swatchColor: Color(0xFFD9B65B),
          visualSignature:
              'Yellowish to orange-tinted coating over elongated papillae, especially in the mid-posterior tongue.',
          possibleAssociations:
              'Dry mouth, bacteria/keratin buildup, smoking, coffee/tea staining, recent antibiotics, beta-carotene foods, or reflux.',
        ),
        ReferenceFinding(
          id: 'tongue_greenish_coating',
          title: 'Greenish Coating',
          isHealthyReference: false,
          riskLevel: RiskLevel.attention,
          swatchColor: Color(0xFFA2B986),
          visualSignature:
              'Pale green or yellow-green surface accumulation on the tongue.',
          possibleAssociations:
              'Bacterial/fungal biofilm overgrowth, poor oral hygiene, tobacco, post-antibiotic flora shift, or food dyes.',
          redFlagNote:
              'Consult a physician if it fails to clear after 1–2 weeks of gentle brushing and hydration.',
        ),
        ReferenceFinding(
          id: 'tongue_black_hairy',
          title: 'Black / Dark Brown Hairy Tongue (Lingua Villosa Nigra)',
          isHealthyReference: false,
          riskLevel: RiskLevel.attention,
          swatchColor: Color(0xFF4B3D36),
          visualSignature:
              'Carpet-like dark brown or black appearance over the mid/posterior tongue caused by elongated filiform papillae.',
          possibleAssociations:
              'Usually benign keratin retention linked to bismuth stomach medications, antibiotics, heavy coffee/tea, smoking, or dry mouth.',
        ),
        ReferenceFinding(
          id: 'tongue_pale_anemic',
          title: 'Pale / Dull Tongue Mucosa',
          isHealthyReference: false,
          riskLevel: RiskLevel.attention,
          swatchColor: Color(0xFFE5C4C8),
          visualSignature:
              'Notably pale or washed-out tongue tone instead of healthy vivid pink.',
          possibleAssociations:
              'May accompany iron, vitamin B12, or folate deficiency anemia; confirm with a blood count.',
        ),
        ReferenceFinding(
          id: 'tongue_strawberry_or_atrophic_red',
          title: 'Beefy Red, Strawberry, or Smooth Glossy Tongue (Atrophic Glossitis)',
          isHealthyReference: false,
          riskLevel: RiskLevel.attention,
          swatchColor: Color(0xFFC93D4C),
          visualSignature:
              'Bright/dark red surface with either flattened smooth glossy papillae (atrophic glossitis) or bumpy "strawberry" appearance.',
          possibleAssociations:
              'Iron, B12, or folate deficiency, scarlet fever, Kawasaki disease, febrile infections, allergy, or thermal irritation.',
          redFlagNote:
              'Consult a doctor promptly if accompanied by high fever, rash, burning pain, or tongue swelling.',
        ),
        ReferenceFinding(
          id: 'tongue_geographic_patches',
          title: 'Geographic Tongue (Benign Migratory Glossitis)',
          isHealthyReference: false,
          riskLevel: RiskLevel.attention,
          swatchColor: Color(0xFFD26D7B),
          visualSignature:
              'Map-like smooth pink-red patches bordered by slightly raised white/gray rims that migrate over days.',
          possibleAssociations:
              'Typically a completely benign chronic variation; occasionally accompanied by sensitivity to spicy/acidic foods or psoriasis.',
        ),
        ReferenceFinding(
          id: 'tongue_fissured_grooves',
          title: 'Fissured / Grooved Tongue (Lingua Plicata)',
          isHealthyReference: false,
          riskLevel: RiskLevel.attention,
          swatchColor: Color(0xFFD47B86),
          visualSignature:
              'Single central or multiple branching deep grooves across the upper surface and sides of the tongue.',
          possibleAssociations:
              'Most often a benign anatomical variant; keeping grooves gently brushed prevents food trapping and irritation.',
        ),
        ReferenceFinding(
          id: 'tongue_cyanotic_purple_blue',
          title: 'Purple / Blue Tongue (Cyanosis / Circulation Alert)',
          isHealthyReference: false,
          riskLevel: RiskLevel.urgent,
          swatchColor: Color(0xFF7B5B8C),
          visualSignature:
              'Distinct purplish, plum, or bluish mucosal tone without food dyes (central cyanosis).',
          possibleAssociations:
              'Requires prompt evaluation for low blood oxygen (hypoxemia) or cardiopulmonary/circulatory conditions.',
          redFlagNote:
              'Sudden blue/purple tongue with shortness of breath, chest pain, or dizziness is a medical emergency.',
        ),
        ReferenceFinding(
          id: 'tongue_swelling_or_nonhealing_ulcer',
          title: 'Marked Swelling, Firm Lump, or Non-Healing Ulcer',
          isHealthyReference: false,
          riskLevel: RiskLevel.urgent,
          swatchColor: Color(0xFF9C3B4F),
          visualSignature:
              'Noticeable tongue edema, deep scalloped tooth impressions, bleeding/indurated ulcer, or sore lasting >2 weeks.',
          possibleAssociations:
              'Allergic angioedema, trauma, severe aphthae, viral infection, thyroid edema, or oral mucosal lesions requiring prompt evaluation.',
          redFlagNote:
              'Go to emergency care immediately for tongue swelling affecting breathing or swallowing; see ENT/Dentist for any sore lasting >2 weeks.',
        ),
      ],
    ),
    CheckCategory.face: ModuleReferenceSpec(
      category: CheckCategory.face,
      clinicalMethodSummary:
          'ISO-24444 Individual Typology Angle (ITA°) Fitzpatrick I–VI phototype-aware balance, Erythema Index, and personal baseline (ΔE) comparison.',
      healthySummary:
          'Healthy facial skin maintains a balanced tone aligned with your natural undertone without sudden yellowing, marked pallor, widespread flushing, or bluish lip tint.',
      captureQualityChecklist: [
        'Capture without makeup or filters in direct natural daylight.',
        'Using the same window light makes comparisons with your personal baseline much more accurate.',
      ],
      selfTests: [
        ClinicalSelfTest(
          id: 'face_daylight_baseline',
          title: 'Natural Daylight & Personal Baseline Protocol',
          purpose:
              'Every individual has a unique natural skin tone (Fitzpatrick I–VI); ΔE shifts from your healthy baseline are most meaningful.',
          steps: [
            'Save a bare-skin daylight photo beside a window on a healthy day.',
            'Select "Save as My Baseline" on the result screen.',
            'On off days, recheck alongside eye sclera and lip tone.',
          ],
          normalResult:
              'Color deviation stays within ΔE < 8 of your healthy baseline.',
          warningResult:
              'Consult a doctor for sudden yellowing (especially with sclera), marked pallor, or bluish lip discoloration.',
          icon: Icons.face_retouching_natural_outlined,
        ),
      ],
      findings: [
        ReferenceFinding(
          id: 'face_healthy_balanced',
          title: 'Balanced Natural Skin Tone',
          isHealthyReference: true,
          riskLevel: RiskLevel.normal,
          swatchColor: Color(0xFFE4B99B),
          visualSignature:
              'Matches natural skin undertone with no excess redness or yellow/gray shift.',
          possibleAssociations: 'Normal healthy facial skin appearance.',
        ),
        ReferenceFinding(
          id: 'face_pallor',
          title: 'Marked Pallor / Dullness',
          isHealthyReference: false,
          riskLevel: RiskLevel.attention,
          swatchColor: Color(0xFFEDE0D6),
          visualSignature:
              'Noticeably paler or washed-out cheeks and lips compared with your baseline.',
          possibleAssociations:
              'Anemia, fatigue, low blood pressure, dehydration, or vitamin deficiency.',
        ),
        ReferenceFinding(
          id: 'face_flushing_erythema',
          title: 'Generalized Facial Redness / Flushing',
          isHealthyReference: false,
          riskLevel: RiskLevel.attention,
          swatchColor: Color(0xFFDF7E72),
          visualSignature:
              'Pronounced pink-red warmth over the cheeks, nose bridge, or entire face.',
          possibleAssociations:
              'Fever, sun exposure, exercise, rosacea/sensitive skin, allergy, or blood pressure fluctuations.',
        ),
        ReferenceFinding(
          id: 'face_jaundice_tint',
          title: 'Yellowish Skin Tone (Jaundice Check)',
          isHealthyReference: false,
          riskLevel: RiskLevel.urgent,
          swatchColor: Color(0xFFE3C968),
          visualSignature:
              'Noticeable yellow or yellow-green shift across facial skin in daylight.',
          possibleAssociations:
              'Especially if accompanied by sclera yellowing, requires evaluation for elevated bilirubin / liver function.',
          redFlagNote:
              'Seek prompt care if accompanied by yellow eyes, dark urine, or fatigue.',
        ),
        ReferenceFinding(
          id: 'face_perioral_cyanosis',
          title: 'Lip / Perioral Cyanosis (Bluish Tint)',
          isHealthyReference: false,
          riskLevel: RiskLevel.urgent,
          swatchColor: Color(0xFF8C7BA6),
          visualSignature:
              'Bluish-purplish tint on the lips or around the mouth outside cold exposure.',
          possibleAssociations:
              'Respiratory or circulatory oxygen saturation alert.',
          redFlagNote:
              'Seek emergency medical support if shortness of breath or chest pain is present.',
        ),
      ],
    ),
    CheckCategory.skinCondition: ModuleReferenceSpec(
      category: CheckCategory.skinCondition,
      clinicalMethodSummary:
          'CIE ΔE lesion segmentation, quantitative ABCDE (Asymmetry, Border compactness P²/4πA, 6-color dermoscopic palette), perilesional Fitzpatrick ITA° calibration, and annular ring analysis.',
      healthySummary:
          'Healthy intact skin is smooth and evenly toned without sharply demarcated red plaques, scaling, oozing, or asymmetric multi-colored lesions.',
      captureQualityChecklist: [
        'Focus sharply on the lesion from 10–15 cm away and include a small margin of healthy surrounding skin.',
        'Capture in natural daylight before applying creams or ointments.',
        'Optionally place a small ruler or 6 mm pencil eraser beside a mole at the same plane to track diameter.',
      ],
      selfTests: [
        ClinicalSelfTest(
          id: 'skin_glass_diascopy_test',
          title: 'Clear Glass (Diascopy) Rash Urgency Check',
          purpose:
              'Distinguishes simple blanching vessel dilation/allergy from non-blanching subcutaneous bleeding (petechiae/purpura).',
          steps: [
            'Gently press the side of a clean, clear drinking glass firmly against the red/purple rash.',
            'Look through the glass to see whether the redness fades white under pressure.',
          ],
          normalResult:
              'If the rash fades/blanches white under pressure, it is typically ordinary flushing, eczema, or hives.',
          warningResult:
              'Pinpoint red-purple spots that DO NOT fade under glass pressure (petechiae/purpura) — especially with fever or malaise — require URGENT medical care!',
          icon: Icons.science_outlined,
        ),
        ClinicalSelfTest(
          id: 'skin_abcde_ugly_duckling',
          title: 'ABCDE + "Ugly Duckling" & EFG Rule',
          purpose:
              'Prioritizes moles and nodular skin lesions for dermoscopic Dermatology review.',
          steps: [
            'A-B-C-D-E: Any Asymmetry, irregular Border, 2+ Colors, >6 mm Diameter, or Evolving change?',
            'Ugly Duckling: Does this mole look clearly different from all other moles on your body?',
            'EFG (Nodules): Is it Elevated, Firm to the touch, and Growing for over 1 month?',
          ],
          normalResult:
              'Symmetric, even-bordered, uniform single-tone moles stable for years are usually benign.',
          warningResult:
              'Any positive ABCDE, EFG, Ugly Duckling sign, or bleeding sore lasting 4+ weeks warrants prompt Dermatology dermoscopy.',
          icon: Icons.biotech_outlined,
        ),
      ],
      findings: [
        ReferenceFinding(
          id: 'skin_healthy_intact',
          title: 'Healthy Intact Skin Surface',
          isHealthyReference: true,
          riskLevel: RiskLevel.normal,
          swatchColor: Color(0xFFE2B89B),
          visualSignature:
              'Consistent tone with surrounding skin; no red plaques, scaling, blisters, or irregular pigment.',
          possibleAssociations: 'Normal intact skin barrier.',
        ),
        ReferenceFinding(
          id: 'skin_eczema_dermatitis_cue',
          title: 'Red, Dry / Itchy Rash (Dermatitis / Eczema Cue)',
          isHealthyReference: false,
          riskLevel: RiskLevel.attention,
          swatchColor: Color(0xFFD87A6D),
          visualSignature:
              'Pink-red, slightly rough or dry patches with irregular edges, often accompanied by itching.',
          possibleAssociations:
              'Atopic eczema, contact dermatitis (detergent/cosmetic/metal exposure), or irritation.',
        ),
        ReferenceFinding(
          id: 'skin_scaly_plaque_psoriasis_cue',
          title: 'Well-Demarcated Silvery-White Scaly Plaque',
          isHealthyReference: false,
          riskLevel: RiskLevel.attention,
          swatchColor: Color(0xFFDAA49A),
          visualSignature:
              'Sharply bordered plaques with bright white/silvery scales over a red base (common on elbows, knees, scalp).',
          possibleAssociations:
              'Dermatologist review recommended for psoriasis, seborrheic dermatitis, or chronic dry eczema.',
        ),
        ReferenceFinding(
          id: 'skin_ring_fungal_cue',
          title: 'Ring-Shaped Red-Bordered Lesion (Fungal Tinea Cue)',
          isHealthyReference: false,
          riskLevel: RiskLevel.attention,
          swatchColor: Color(0xFFC96F5E),
          visualSignature:
              'Annular plaque with a raised, scaly, red outer edge and clearer/paler center.',
          possibleAssociations:
              'Superficial fungal skin infection (tinea); show a Dermatologist before applying steroid creams.',
        ),
        ReferenceFinding(
          id: 'skin_urticaria_hives_cue',
          title: 'Raised, Migratory Pink Welts (Urticaria / Hives Cue)',
          isHealthyReference: false,
          riskLevel: RiskLevel.attention,
          swatchColor: Color(0xFFE88F8B),
          visualSignature:
              'Slightly raised, intensely itchy pink-red welts with central clearing that shift locations.',
          possibleAssociations:
              'Allergic reaction, food/medication sensitivity, heat/stress urticaria.',
          redFlagNote:
              'Go to emergency care immediately if lip/tongue swelling, hoarseness, or breathing trouble occurs.',
        ),
        ReferenceFinding(
          id: 'skin_pustule_yellow_crust_cue',
          title: 'Yellowish Crusting / Pus-Filled Blister',
          isHealthyReference: false,
          riskLevel: RiskLevel.attention,
          swatchColor: Color(0xFFD9A74A),
          visualSignature:
              'Honey-colored crusting, fluid/pus vesicles, or inflamed hair follicles on a red base.',
          possibleAssociations:
              'Acne, folliculitis, impetigo, or viral blisters (cold sore/shingles); consult a doctor for targeted care.',
        ),
        ReferenceFinding(
          id: 'skin_abcde_suspicious_mole',
          title: 'ABCDE Suspicious Dark / Multi-Colored or Asymmetric Mole',
          isHealthyReference: false,
          riskLevel: RiskLevel.urgent,
          swatchColor: Color(0xFF47302A),
          visualSignature:
              'Asymmetric silhouette, notched/blurred edges, multiple brown/black/red hues, >6 mm diameter, or rapid evolution/bleeding.',
          possibleAssociations:
              'Dermoscopic Dermatology evaluation required to rule out atypical nevus or melanoma.',
          redFlagNote:
              'Consult a Dermatologist without delay for any growing, color-changing, crusted, or bleeding mole.',
        ),
        ReferenceFinding(
          id: 'skin_spreading_cellulitis_warning',
          title: 'Rapidly Spreading Warm, Painful Bright Redness',
          isHealthyReference: false,
          riskLevel: RiskLevel.urgent,
          swatchColor: Color(0xFFC23934),
          visualSignature:
              'Expanding area of tense, warm, tender, bright-red skin.',
          possibleAssociations:
              'Requires urgent evaluation for cellulitis or deep bacterial skin infection.',
          redFlagNote:
              'Seek emergency care if accompanied by fever, chills, or red streaking.',
        ),
        ReferenceFinding(
          id: 'skin_non_healing_cancer_cue',
          title: 'Non-Healing Crusted Sore / Pearly Nodule (BCC/SCC Alert)',
          isHealthyReference: false,
          riskLevel: RiskLevel.urgent,
          swatchColor: Color(0xFFB75D57),
          visualSignature:
              'Skin sore failing to heal beyond 4 weeks with recurrent crusting/bleeding, or pearly translucent raised nodule.',
          possibleAssociations:
              'Dermoscopic exam required to rule out basal cell or squamous cell carcinoma.',
          redFlagNote:
              'Any non-healing or recurrently bleeding sore lasting >4 weeks must be evaluated by a Dermatologist.',
        ),
        ReferenceFinding(
          id: 'skin_wart_rough_dots_cue',
          title: 'Rough Papule with Tiny Black Dots (Wart Cue)',
          isHealthyReference: false,
          riskLevel: RiskLevel.attention,
          swatchColor: Color(0xFFCCB29A),
          visualSignature:
              'Firm, rough, cauliflower-like skin-toned papule with pinpoint black thrombosed capillaries at the center.',
          possibleAssociations:
              'Common/plantar wart (HPV) or callus; avoid self-treating with acid on face, genital skin, or diabetic feet.',
        ),
        ReferenceFinding(
          id: 'skin_bruise_ecchymosis_cue',
          title: 'Bruise / Ecchymosis Color Stages (Purple → Blue → Green-Yellow)',
          isHealthyReference: false,
          riskLevel: RiskLevel.attention,
          swatchColor: Color(0xFF66538A),
          visualSignature:
              'Subcutaneous blood patch evolving from red-purple to dark blue, then green-yellow over 7–14 days.',
          possibleAssociations:
              'Expected bruise after bump; frequent spontaneous bruising warrants Internal Medicine / clotting review.',
          redFlagNote:
              'See a doctor if multiple unexplained bruises or gum/nose bleeds occur.',
        ),
        ReferenceFinding(
          id: 'skin_facial_hyperpigmentation_cue',
          title: 'Facial Sun Spot / Melasma / Post-Acne Pigment',
          isHealthyReference: false,
          riskLevel: RiskLevel.attention,
          swatchColor: Color(0xFFB8845B),
          visualSignature:
              'Light-to-dark brown patches on cheeks, forehead, or upper lip, or post-inflammatory marks.',
          possibleAssociations:
              'Solar lentigo, melasma, or post-inflammatory hyperpigmentation; asymmetric or evolving spots should receive dermoscopy.',
        ),
        ReferenceFinding(
          id: 'skin_non_blanching_petechiae',
          title: 'Non-Blanching Purple Pinpoint Spots (Petechiae — Glass Test)',
          isHealthyReference: false,
          riskLevel: RiskLevel.urgent,
          swatchColor: Color(0xFF8C1E35),
          visualSignature:
              'Flat pinpoint red-purple dots that fail to blanch when pressed with a clear glass.',
          possibleAssociations:
              'Subcutaneous micro-bleeding requiring urgent evaluation for low platelets, vasculitis, or infection.',
          redFlagNote:
              'Go to emergency care IMMEDIATELY if accompanied by fever, stiff neck, severe lethargy, or rapid spread.',
        ),
      ],
    ),
    CheckCategory.urine: ModuleReferenceSpec(
      category: CheckCategory.urine,
      clinicalMethodSummary:
          'Armstrong hydration color scale, Von Kries white-reference calibration, and food/medication/symptom context filtering.',
      healthySummary:
          'Healthy urine is clear and pale straw yellow, indicating adequate daily fluid hydration.',
      captureQualityChecklist: [
        'Align a white container/surface or white porcelain edge inside the "White Reference" box.',
        'Warm yellow bathroom lighting can make urine look darker; keep White Reference enabled.',
      ],
      selfTests: [
        ClinicalSelfTest(
          id: 'urine_armstrong_hydration',
          title: 'Armstrong Hydration & Food/Medication Check',
          purpose:
              'Quickly separates simple dehydration or dietary tints from findings needing medical review.',
          steps: [
            'Check whether you consumed B-vitamins, beets, blackberries, or color-altering drugs in the past 24 hours.',
            'If dark yellow, drink 2–3 glasses of water over 2 hours and observe whether the next void lightens.',
          ],
          normalResult:
              'Color clearing back to pale straw within 1–2 voids confirms simple fluid need.',
          warningResult:
              'See a doctor if tea/cola color persists despite water, if pink/red tint appears, or if burning/fever is present.',
          icon: Icons.water_drop_outlined,
        ),
      ],
      findings: [
        ReferenceFinding(
          id: 'urine_healthy_pale_straw',
          title: 'Pale Straw Yellow (Ideal Hydration)',
          isHealthyReference: true,
          riskLevel: RiskLevel.normal,
          swatchColor: Color(0xFFF3EBAC),
          visualSignature:
              'Clear, pale straw or light lemonade yellow with no cloudiness or dark sediment.',
          possibleAssociations: 'Adequate and well-balanced daily fluid intake.',
        ),
        ReferenceFinding(
          id: 'urine_clear_overhydrated',
          title: 'Completely Colorless / Water-Clear',
          isHealthyReference: false,
          riskLevel: RiskLevel.normal,
          swatchColor: Color(0xFFF6F8F5),
          visualSignature:
              'Nearly transparent urine with minimal yellow pigment.',
          possibleAssociations:
              'Indicates high recent water intake; monitor if accompanied by extreme thirst or frequent voids.',
        ),
        ReferenceFinding(
          id: 'urine_dark_yellow_dehydration',
          title: 'Dark Yellow / Honey Amber',
          isHealthyReference: false,
          riskLevel: RiskLevel.attention,
          swatchColor: Color(0xFFE1B836),
          visualSignature: 'Concentrated deep yellow or bright neon yellow hue.',
          possibleAssociations:
              'Mild-to-moderate dehydration or B-vitamin / multivitamin supplement intake.',
        ),
        ReferenceFinding(
          id: 'urine_cloudy_foamy',
          title: 'Cloudy or Persistent Heavy Foam',
          isHealthyReference: false,
          riskLevel: RiskLevel.attention,
          swatchColor: Color(0xFFDCD39E),
          visualSignature:
              'Turbid cloudy look or thick white surface foam that persists instead of dissipating.',
          possibleAssociations:
              'Dehydration, urinary tract infection (with burning/odor), or persistent proteinuria requiring a urinalysis.',
        ),
        ReferenceFinding(
          id: 'urine_pink_red_hematuria',
          title: 'Pink / Reddish Urine',
          isHealthyReference: false,
          riskLevel: RiskLevel.urgent,
          swatchColor: Color(0xFFD15B68),
          visualSignature:
              'Pink to bright red discoloration resembling blood or beet tint.',
          possibleAssociations:
              'Unless clearly linked to beets/berries or medication, requires prompt medical evaluation for hematuria, kidney stones, or infection.',
          redFlagNote:
              'Seek urgent care if burning, flank/groin pain, fever, or clots are present.',
        ),
        ReferenceFinding(
          id: 'urine_dark_amber_tea',
          title: 'Dark Amber / Tea-Cola Brown',
          isHealthyReference: false,
          riskLevel: RiskLevel.urgent,
          swatchColor: Color(0xFF8B5723),
          visualSignature:
              'Low-brightness dark brown hue resembling brewed tea or cola.',
          possibleAssociations:
              'Severe dehydration, elevated bilirubin (liver/bile duct), or rhabdomyolysis after intense exertion.',
          redFlagNote:
              'Consult a physician promptly if color does not lighten with water or if eye yellowing accompanies it.',
        ),
      ],
    ),
    CheckCategory.stool: ModuleReferenceSpec(
      category: CheckCategory.stool,
      clinicalMethodSummary:
          'Standard stool color alert chart (melena, acholic pale clay, hematochezia) + Bristol Stool Form Scale (Types 1–7) and food/medication context.',
      healthySummary:
          'Healthy stool ranges from light to dark brown, free of black tarry, white/clay-pale, or bright red blood discoloration.',
      captureQualityChecklist: [
        'Capture under direct glare-free lighting; align the White Reference box with a white toilet rim.',
        'Consider foods (beets, spinach) and medications (iron, bismuth) taken in the last 48 hours.',
      ],
      selfTests: [
        ClinicalSelfTest(
          id: 'stool_bristol_scale',
          title: 'Bristol Stool Consistency Scale (Types 1–7)',
          purpose:
              'Tracks bowel transit speed (constipation vs. ideal vs. diarrhea) alongside color using standard gastroenterology criteria.',
          steps: [
            'Types 1–2 (Hard lumps / lumpy sausage): Constipation tendency — increase fiber and water.',
            'Types 3–4 (Cracked or smooth soft sausage): Ideal healthy bowel transit.',
            'Types 5–7 (Soft blobs / mushy / entirely liquid): Fast transit or diarrhea — maintain fluid/electrolyte replacement.',
          ],
          normalResult: 'Brown coloration and Bristol Types 3–4 are within normal range.',
          warningResult:
              'Seek medical evaluation for black tarry stool (without iron/bismuth), pale clay/white stool, bright red blood, or watery diarrhea lasting >3 days.',
          icon: Icons.health_and_safety_outlined,
        ),
      ],
      findings: [
        ReferenceFinding(
          id: 'stool_healthy_brown',
          title: 'Healthy Brown Tone',
          isHealthyReference: true,
          riskLevel: RiskLevel.normal,
          swatchColor: Color(0xFF7D5333),
          visualSignature:
              'Natural light-to-dark brown bile pigment coloration.',
          possibleAssociations: 'Normal digestion and bile flow appearance.',
        ),
        ReferenceFinding(
          id: 'stool_greenish',
          title: 'Greenish Stool',
          isHealthyReference: false,
          riskLevel: RiskLevel.attention,
          swatchColor: Color(0xFF5D7A47),
          visualSignature: 'Olive green or deep green-tinted stool.',
          possibleAssociations:
              'Spinach/leafy greens, iron supplements, food dyes, or rapid intestinal transit during diarrhea.',
        ),
        ReferenceFinding(
          id: 'stool_yellow_greasy',
          title: 'Yellowish / Greasy Appearance',
          isHealthyReference: false,
          riskLevel: RiskLevel.attention,
          swatchColor: Color(0xFFC9A641),
          visualSignature:
              'Bright or pale yellow tone, sometimes appearing greasy or floating.',
          possibleAssociations:
              'Dietary changes, GI infection, or if persistent, fat malabsorption / gallbladder-pancreatic evaluation.',
        ),
        ReferenceFinding(
          id: 'stool_black_tarry_melena',
          title: 'Black / Tarry Stool (Melena Alert)',
          isHealthyReference: false,
          riskLevel: RiskLevel.urgent,
          swatchColor: Color(0xFF211E1D),
          visualSignature:
              'Jet-black, shiny, tar-like appearance distinct from dark brown.',
          possibleAssociations:
              'Unless taking iron tablets, bismuth, or activated charcoal, requires urgent evaluation for upper GI bleeding.',
          redFlagNote:
              'Go to emergency care immediately if dizziness, fainting, weakness, or abdominal pain occurs.',
        ),
        ReferenceFinding(
          id: 'stool_pale_clay_white',
          title: 'Pale Clay / Chalky White Stool',
          isHealthyReference: false,
          riskLevel: RiskLevel.urgent,
          swatchColor: Color(0xFFD9D5C9),
          visualSignature:
              'Loss of brown bile pigment resulting in gray, putty, chalk, or pale clay color.',
          possibleAssociations:
              'Reduced bile flow or biliary obstruction requiring liver/gallbladder/pancreatic evaluation.',
          redFlagNote:
              'Seek prompt medical care, especially with dark urine, yellow eyes, or abdominal pain.',
        ),
        ReferenceFinding(
          id: 'stool_bright_red_blood',
          title: 'Bright Red / Bloody Appearance',
          isHealthyReference: false,
          riskLevel: RiskLevel.urgent,
          swatchColor: Color(0xFFB8322E),
          visualSignature:
              'Bright red streaks on the stool surface or mixed throughout.',
          possibleAssociations:
              'Unless caused by beets or red food dye, warrants evaluation for hemorrhoids, anal fissure, or lower GI bleeding.',
          redFlagNote:
              'Seek urgent medical attention for active bleeding, severe abdominal pain, or dizziness.',
        ),
      ],
    ),
  };
}
