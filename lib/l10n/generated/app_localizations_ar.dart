// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get appTitle => 'VisualCheckUp';

  @override
  String get disclaimerShort =>
      'هذا التطبيق لا يقدم تشخيصًا طبيًا؛ وهو مخصص للمعلومات والوعي البصري المبدئي فقط.';

  @override
  String get disclaimerTitle => 'تنبيه طبي مهم';

  @override
  String get disclaimerFull =>
      'يقدم VisualCheckUp تقييمًا بصريًا مبدئيًا يعتمد على إشارات اللون والمظهر. إنه ليس جهازًا طبيًا ولا يغني أبدًا عن فحص الطبيب أو التحاليل المخبرية.\n\n• الإضاءة المحيطة وحساس الكاميرا يؤثران على دقة الألوان.\n• راجع الطبيب فورًا عند وجود ألم شديد أو نزيف أو حمى مرتفعة أو اصفرار أو براز أسود/شاحب أو ضيق تنفس.\n• الخصوصية: تتم معالجة الصور على جهازك افتراضيًا.';

  @override
  String get disclaimerAccept => 'فهمت ذلك';

  @override
  String get loginTagline =>
      'مساعدك الشخصي لمتابعة تغيرات الجلد والشامات والعلامات البصرية والاستعداد لزيارة الطبيب.';

  @override
  String get featureColorCalibration => 'معايرة الألوان';

  @override
  String get featurePrivacyFirst => 'الخصوصية أولاً';

  @override
  String get featureOptionalAi => 'ذكاء اصطناعي اختياري';

  @override
  String get loginCardTitle => 'تابع باستخدام حسابك';

  @override
  String get loginCardSubtitle =>
      'احفظ مراجع الألوان الشخصية وسجل الفحوصات بشكل منظم.';

  @override
  String get continueWithApple => 'المتابعة باستخدام Apple';

  @override
  String get continueWithGoogle => 'المتابعة باستخدام Google';

  @override
  String get orDivider => 'أو';

  @override
  String get continueAsGuest => 'المتابعة كضيف';

  @override
  String get guestGreeting => 'متابعة الجلد والصحة البصرية';

  @override
  String userGreeting(String name) {
    return 'مرحبًا، $name';
  }

  @override
  String accountTypeLabel(String provider) {
    return 'حساب $provider';
  }

  @override
  String get localOnlyLabel => 'محفوظ على هذا الجهاز فقط';

  @override
  String get menuHome => 'الرئيسية';

  @override
  String get menuSectionVisualChecks => 'الفحوصات البصرية';

  @override
  String get menuSkinGroup => 'الجلد (شامة، ثؤلول، كدمة، بقعة)';

  @override
  String get menuSkinGeneral => 'الجلد العام والطفح';

  @override
  String get menuSectionTracking => 'المتابعة والتحاليل والمؤشرات';

  @override
  String get menuFollowUpPlan => 'خطة المتابعة الشخصية';

  @override
  String get menuVitalsTracker => 'ضغط الدم والسكر';

  @override
  String get menuLabReports => 'التحاليل وتقارير المستشفى';

  @override
  String get menuQuickColorCard => 'بطاقة الألوان بدون كاميرا';

  @override
  String get menuHistory => 'سجل الفحوصات';

  @override
  String get menuReferenceGuide => 'دليل المراجع البصرية';

  @override
  String get menuSectionSettings => 'الإعدادات والخصوصية';

  @override
  String get menuAiSettings => 'الذكاء الاصطناعي والخصوصية';

  @override
  String get menuDisclaimer => 'التنبيه الطبي';

  @override
  String get menuTheme => 'مظهر التطبيق';

  @override
  String get themeSystem => 'النظام';

  @override
  String get themeLight => 'فاتح';

  @override
  String get themeDark => 'داكن';

  @override
  String get menuLanguage => 'لغة التطبيق';

  @override
  String get languageSystem => 'لغة النظام';

  @override
  String get signInGoogleOrApple => 'تسجيل الدخول عبر Google أو Apple';

  @override
  String get signOut => 'تسجيل الخروج';

  @override
  String get deleteAccount => 'حذف الحساب';

  @override
  String get deleteAccountTitle => 'حذف الحساب والبيانات المحلية';

  @override
  String get deleteAccountBody =>
      'سيتم تسجيل خروجك وحذف سجل الفحوصات ومراجع الألوان على هذا الجهاز نهائيًا. هل تريد المتابعة؟';

  @override
  String get cancel => 'إلغاء';

  @override
  String get followUpCardTitle => 'خطة المتابعة الشخصية';

  @override
  String get followUpSelectEdit => 'اختيار / تعديل';

  @override
  String get followUpStart => 'ابدأ';

  @override
  String get followUpEmptyHint =>
      'اضغط لاختيار متابعة العين والبول والضغط والسكر وغيرها.';

  @override
  String get followUpSheetSubtitle =>
      'تابع العين واللسان والأظافر والجلد والبول والبراز وضغط الدم والسكر والتحاليل في خطة واحدة.';

  @override
  String followUpSummaryCounts(int active, int completed, int due) {
    return '$active نشط • $completed محدث • $due مستحق';
  }

  @override
  String get homeCategoriesTitle => 'فئات الفحص';

  @override
  String get homeCategoriesSubtitle =>
      'تابع التغيرات البصرية بالكاميرا أو ببطاقة الألوان بدون كاميرا.';

  @override
  String get homeLabsVitalsTitle => 'التحاليل والضغط والسكر';

  @override
  String get homeLabsVitalsSubtitle =>
      'اقرأ تقارير تحاليل الدم وتابع مؤشرات الضغط والسكر بالتاريخ.';

  @override
  String get homeLabsCardTitle => 'التحاليل والتقارير';

  @override
  String get homeLabsCardEmpty => 'قراءة ومراجعة تحاليل الدم';

  @override
  String homeLabsCardCount(int count) {
    return '$count تقارير محفوظة';
  }

  @override
  String get homeVitalsCardTitle => 'الضغط والسكر';

  @override
  String get homeVitalsCardEmpty => 'إدخال القراءات ومتابعة الاتجاه';

  @override
  String homeVitalsCardCount(int count) {
    return '$count قراءات محفوظة';
  }

  @override
  String get homeRecentChecks => 'أحدث الفحوصات';

  @override
  String get seeAll => 'عرض الكل';

  @override
  String get catEyeTitle => 'العين (الصلبة)';

  @override
  String get catEyeSubtitle => 'الاحمرار والاصفرار ولون بياض العين';

  @override
  String get catNailTitle => 'الأظافر';

  @override
  String get catNailSubtitle => 'الشحوب والازرقاق والاصفرار والشكل';

  @override
  String get catTongueTitle => 'اللسان';

  @override
  String get catTongueSubtitle => 'اللون والطبقة البيضاء/الصفراء والملمس';

  @override
  String get catFaceTitle => 'الوجه والبشرة';

  @override
  String get catFaceSubtitle => 'لون البشرة والشحوب والاحمرار';

  @override
  String get catSkinTitle => 'حالات الجلد';

  @override
  String get catSkinSubtitle => 'الشامات والثآليل والكدمات وبقع الوجه والطفح';

  @override
  String get catUrineTitle => 'لون البول';

  @override
  String get catUrineSubtitle => 'فحص الترطيب ومقياس الألوان';

  @override
  String get catStoolTitle => 'لون البراز';

  @override
  String get catStoolSubtitle => 'فحص الهضم وعلامات التحذير اللونية';

  @override
  String get tooltipHistory => 'السجل';

  @override
  String get tooltipAccountMenu => 'الحساب والقائمة';

  @override
  String get menuSettings => 'الإعدادات (الأذونات واللغة)';

  @override
  String get settingsTitle => 'الإعدادات';

  @override
  String get settingsLanguageDesc =>
      'تُستخدم لغة الهاتف تلقائيًا افتراضيًا، ويمكنك اختيار أي لغة أدناه.';

  @override
  String get settingsPermissionsTitle => 'أذونات التطبيق';

  @override
  String get settingsPermissionsDesc =>
      'تحقق من أذونات الكاميرا والمعرض وأدرها من هنا.';

  @override
  String get settingsCameraPermission => 'إذن الكاميرا';

  @override
  String get settingsCameraPermissionDesc =>
      'للالتقاط البصري للعين واللسان والأظافر والجلد';

  @override
  String get settingsPhotosPermission => 'إذن المعرض والصور';

  @override
  String get settingsPhotosPermissionDesc =>
      'لرفع الصور وتقارير التحاليل المخبرية';

  @override
  String get settingsOpenSystemPermissions => 'فتح أذونات التطبيق في الهاتف';

  @override
  String get permChecking => 'جارٍ التحقق...';

  @override
  String get permGranted => 'تم السماح';

  @override
  String get permDenied => 'الإذن مطلوب';

  @override
  String get permPermanent => 'التفعيل من إعدادات النظام';

  @override
  String get permUnavailable => 'يُدار عبر الجهاز';

  @override
  String get permGrantBtn => 'سماح';

  @override
  String get permOpenSettingsBtn => 'فتح الإعدادات';

  @override
  String get skinCancerRisk => 'الشامة ومخاطر سرطان الجلد';

  @override
  String get skinWart => 'فحص مبدئي للثؤلول';

  @override
  String get skinBruise => 'متابعة الكدمات';

  @override
  String get skinFacialSpot => 'بقع الوجه';

  @override
  String get trackEyeTitle => 'فحص العين الأسبوعي';

  @override
  String get trackEyeSubtitle => 'تابع احمرار أو اصفرار بياض العين';

  @override
  String get trackTongueTitle => 'فحص اللسان الأسبوعي';

  @override
  String get trackTongueSubtitle => 'تابع لون اللسان والطبقة السطحية';

  @override
  String get trackNailTitle => 'فحص الأظافر الأسبوعي';

  @override
  String get trackNailSubtitle => 'راقب الشحوب أو الازرقاق أو الاصفرار';

  @override
  String get trackFaceTitle => 'فحص الوجه كل أسبوعين';

  @override
  String get trackFaceSubtitle => 'قارن الشحوب والاحمرار ولون البشرة';

  @override
  String get trackSkinTitle => 'فحص الجلد والشامات الشهري';

  @override
  String get trackSkinSubtitle =>
      'قارن تغيرات الشامات والثآليل والبقع كل 30 يومًا';

  @override
  String get trackHydrationTitle => 'متابعة الترطيب اليومية (البول)';

  @override
  String get trackHydrationSubtitle => 'سجّل الترطيب في ثانيتين ببطاقة الألوان';

  @override
  String get trackStoolTitle => 'فحص لون البراز الأسبوعي';

  @override
  String get trackStoolSubtitle => 'تابع الهضم وعلامات التحذير اللونية';

  @override
  String get trackBpTitle => 'قياس ضغط الدم اليومي';

  @override
  String get trackBpSubtitle => 'سجّل الضغط الانقباضي/الانبساطي والنبض';

  @override
  String get trackSugarTitle => 'قياس سكر الدم اليومي';

  @override
  String get trackSugarSubtitle => 'تابع قراءات السكر صائمًا أو بعد الأكل';

  @override
  String get trackLabTitle => 'تحليل الدم والتقارير كل 3 أشهر';

  @override
  String get trackLabSubtitle => 'ارفع تقارير المستشفى وقارنها دوريًا';

  @override
  String get statusFirstPending => 'بانتظار أول سجل';

  @override
  String get statusDueNow => 'حان وقت الفحص';

  @override
  String get statusDoneToday => 'اكتمل اليوم';

  @override
  String statusNextDays(int days) {
    return 'الفحص القادم بعد $days يوم';
  }

  @override
  String get actionCheckNow => 'افحص الآن';

  @override
  String get actionLogReading => 'إدخال قراءة';

  @override
  String get actionAddReport => 'إضافة تقرير';

  @override
  String checkMethodTitle(String category) {
    return '$category • طريقة الفحص';
  }

  @override
  String get checkMethodSubtitle =>
      'اختر من بطاقة الألوان خلال ثانيتين دون تصوير أو استخدم الكاميرا.';

  @override
  String get colorCardRecommendedTitle => 'بطاقة الألوان بدون كاميرا (موصى به)';

  @override
  String get colorCardRecommendedSubtitle =>
      'تسجيل سريع وخاص دون صورة (ثانيتان)';

  @override
  String get cameraMeasureTitle => 'القياس بالكاميرا';

  @override
  String get cameraMeasureSubtitle => 'قياس تلقائي مع معايرة توازن الأبيض';

  @override
  String get referenceGuideSubtitle =>
      'اختر وحدة لعرض المراجع البصرية السليمة وغير الطبيعية.';

  @override
  String get historyEmpty => 'لا توجد فحوصات محفوظة بعد.';

  @override
  String get filterAll => 'الكل';

  @override
  String get aiSettingsTitle => 'الذكاء الاصطناعي والخصوصية';

  @override
  String get vitalsBpTab => 'ضغط الدم';

  @override
  String get vitalsSugarTab => 'سكر الدم';

  @override
  String get skinScreenTitle => 'فحص مبدئي لحالات الجلد';

  @override
  String get providerGuest => 'ضيف';

  @override
  String signInFailed(String error) {
    return 'فشل تسجيل الدخول: $error';
  }

  @override
  String get riskNormal => 'مظهر طبيعي';

  @override
  String get riskAttention => 'يُنصح بالمتابعة';

  @override
  String get riskUrgent => 'يُنصح بمراجعة الطبيب';

  @override
  String recentSummaryFallback(String category, String status) {
    return '$category • $status';
  }

  @override
  String latestSummaryPrefix(String value) {
    return 'الأحدث: $value';
  }

  @override
  String latestLabValuesSummary(int count, int abnormal) {
    return 'الأحدث: $count قيمة ($abnormal خارج النطاق)';
  }

  @override
  String latestLabAllNormal(int count) {
    return 'الأحدث: $count قيمة (الكل طبيعي)';
  }

  @override
  String get labStatusCriticalLow => 'منخفض بشكل حرج';

  @override
  String get labStatusLow => 'منخفض';

  @override
  String get labStatusNormal => 'طبيعي';

  @override
  String get labStatusHigh => 'مرتفع';

  @override
  String get labStatusCriticalHigh => 'مرتفع بشكل حرج';

  @override
  String get labSourceManual => 'إدخال يدوي';

  @override
  String get labSourcePasted => 'مقروء من نص التقرير';

  @override
  String get labSourcePhoto => 'تقرير صورة / JPG';

  @override
  String get labSourcePdf => 'تقرير PDF';

  @override
  String get bpLow => 'انخفاض ضغط الدم';

  @override
  String get bpNormal => 'نطاق طبيعي';

  @override
  String get bpElevated => 'مرتفع قليلاً';

  @override
  String get bpStage1 => 'ارتفاع المرحلة 1';

  @override
  String get bpStage2 => 'ارتفاع ملحوظ';

  @override
  String get bpCrisis => 'أزمة ارتفاع ضغط حاد';

  @override
  String get sugarLow => 'انخفاض سكر الدم';

  @override
  String get sugarNormal => 'نطاق طبيعي';

  @override
  String get sugarBorderline => 'مرتفع على الحدود';

  @override
  String get sugarHigh => 'ارتفاع سكر الدم';

  @override
  String get sugarVeryHigh => 'ارتفاع حاد في السكر';

  @override
  String get sugarTypeFasting => 'صائم';

  @override
  String get sugarTypePostMeal => 'بعد الأكل (ساعتين)';

  @override
  String get sugarTypeRandom => 'عشوائي';

  @override
  String get specialtyEye => 'طب العيون أو الباطنية';

  @override
  String get specialtyNail => 'الجلدية أو الباطنية';

  @override
  String get specialtyTongue => 'الأنف والأذن أو صحة الفم أو الباطنية';

  @override
  String get specialtySkin => 'الأمراض الجلدية';

  @override
  String get specialtyUrine => 'المسالك البولية أو الباطنية';

  @override
  String get specialtyStool => 'الجهاز الهضمي أو الباطنية';

  @override
  String get cloudBackupTitle => 'النسخ الاحتياطي السحابي (اختياري • Firebase)';

  @override
  String get cloudBackupDesc =>
      'افتراضياً، تبقى جميع تقاريرك وقياساتك على هذا الجهاز فقط. يمكنك تفعيل النسخ الاحتياطي الخاص بحساب Google/Apple لحماية بياناتك عند تغيير الهاتف.';

  @override
  String get cloudBackupToggleTitle => 'تفعيل النسخ الاحتياطي السحابي';

  @override
  String cloudBackupLastSync(String date) {
    return 'آخر نسخة احتياطية: $date';
  }

  @override
  String get cloudBackupEnabledReady => 'مفعّل • جاهز للمزامنة';

  @override
  String get cloudBackupDisabledLocal => 'متوقف • التخزين على الجهاز فقط';

  @override
  String get cloudBackupSignInRequired =>
      'يلزم تسجيل الدخول بحساب Google أو Apple لاستخدام النسخ السحابي.';

  @override
  String get cloudBackupNowBtn => 'نسخ احتياطي الآن';

  @override
  String get cloudRestoreBtn => 'استعادة من السحابة';

  @override
  String get cloudConsentTitle => 'موافقة النسخ الاحتياطي السحابي';

  @override
  String get cloudConsentBody =>
      'تُحفظ تحاليلك وقياساتك وفحوصاتك افتراضياً على جهازك فقط.\n\nعند تفعيل النسخ السحابي، تُخزن بياناتك بشكل خاص ضمن حساب Google/Apple الخاص بك وتُحذف نهائياً عند حذف حسابك.\n\nهل توافق؟';

  @override
  String get cloudConsentConfirm => 'نعم، تفعيل';

  @override
  String cloudBackupSuccess(int count) {
    return 'اكتمل النسخ السحابي: تمت مزامنة $count سجل.';
  }

  @override
  String cloudBackupFailed(String error) {
    return 'فشل النسخ الاحتياطي: $error';
  }

  @override
  String cloudRestoreSuccess(int count) {
    return 'تمت الاستعادة من السحابة: تم استيراد $count سجل.';
  }

  @override
  String cloudRestoreFailed(String error) {
    return 'فشلت الاستعادة: $error';
  }

  @override
  String get cloudBackupDisabledNotice =>
      'تم إيقاف النسخ السحابي. ستُحفظ السجلات الجديدة على الجهاز فقط.';

  @override
  String get aiCloudToggleTitle => 'تحليل الذكاء الاصطناعي السحابي (Gemini)';

  @override
  String get aiCloudOnDesc =>
      'مفعّل: تُصغّر الصور الواضحة وتُحلّل عبر اتصال آمن، مع التحليل المحلي عند عدم توفر الإنترنت.';

  @override
  String get aiCloudOffDesc =>
      'متوقف (0 توكن): يتم كل التحليل محلياً على جهازك فقط؛ لا تُرسل أي صور للخارج.';

  @override
  String get aiBackendOfflineNote =>
      'عند ربط مفتاح Gemini / Firebase AI يتفعّل التحليل السحابي تلقائياً وفق هذا الخيار؛ المحرك المحلي نشط حالياً.';

  @override
  String get aiOptimizationsTitle => 'ضوابط توفير البيانات والتوكن النشطة';

  @override
  String get aiOptQualityGate =>
      'فحص تلقائي للضبابية والظلام والوهج بدون تكلفة';

  @override
  String get aiOptCompression => 'قص تلقائي وضغط JPEG بدقة 512/768 بكسل';

  @override
  String get aiOptTieredModel =>
      'اختيار ذكي للنموذج (Flash-Lite / Flash) لتقليل الاستهلاك';

  @override
  String get aiOptHashCache => 'ذاكرة تخزين محلية للصور المكررة (0 توكن)';

  @override
  String get aiClearCacheBtn => 'مسح ذاكرة الذكاء الاصطناعي';

  @override
  String get aiCacheCleared => 'تم مسح ذاكرة الذكاء الاصطناعي.';

  @override
  String resultScreenTitle(String category) {
    return 'نتيجة $category';
  }

  @override
  String get tooltipDoctorSummary => 'ملخص لزيارة الطبيب';

  @override
  String get tooltipReferenceGuide => 'دليل المراجع';

  @override
  String get calibratedColorTone => 'درجة اللون المعايرة';

  @override
  String get sampledColorTone => 'درجة اللون السائدة';

  @override
  String confidenceLabel(int percent) {
    return 'ثقة الفحص المبدئي: $percent%';
  }

  @override
  String get whiteBalanceDefaultNote => 'تمت موازنة اللون بالمرجع الأبيض.';

  @override
  String recommendedSpecialtyLabel(String specialty) {
    return 'التخصص المقترح: $specialty';
  }

  @override
  String get timelineComparisonTitle => 'المقارنة عبر الزمن';

  @override
  String get todayLabel => 'اليوم';

  @override
  String previousRecordSummary(String title, String status, int count) {
    return 'السجل السابق: \"$title\" ($status). تتم متابعة $count سجل.';
  }

  @override
  String get personalBaselineComparisonTitle => 'مقارنة مع المعدل الشخصي';

  @override
  String get yourBaselineLabel => 'المعدل';

  @override
  String get warningFlagsTitle => 'علامات تحذيرية تستدعي الانتباه';

  @override
  String get observationsTitle => 'الملاحظات';

  @override
  String get recommendationsTitle => 'التوصيات';

  @override
  String get personalBaselineCardTitle => 'معايرة المعدل الشخصي';

  @override
  String get personalBaselineCardDesc =>
      'احفظ قياساً في يوم تشعر فيه بصحة جيدة كمرجعك الشخصي لتقليل اختلافات كاميرا الهاتف.';

  @override
  String get saveBaselineBtn => 'حفظ كمرجعي الشخصي';

  @override
  String get updateBaselineBtn => 'تحديث مرجعي الشخصي';

  @override
  String get clearBaselineBtn => 'حذف';

  @override
  String baselineSavedMsg(String category) {
    return 'تم حفظ المرجع الشخصي لـ $category.';
  }

  @override
  String baselineClearedMsg(String category) {
    return 'تم حذف المرجع الشخصي لـ $category.';
  }

  @override
  String get doctorSummaryBtn => 'عرض على الطبيب • تحضير الملخص';

  @override
  String get returnHomeBtn => 'العودة للرئيسية';

  @override
  String get doctorSheetTitle => 'عرض على الطبيب • ملخص الزيارة';

  @override
  String colorLabel(String hex, String status) {
    return 'اللون: $hex • $status';
  }

  @override
  String get timelineHistoryTitle => 'التسلسل الزمني مع السجلات السابقة';

  @override
  String get questionsForDoctorTitle => 'أسئلة يمكنك طرحها على طبيبك';

  @override
  String get copyShareSummaryBtn => 'نسخ ومشاركة الملخص';

  @override
  String get doctorSummaryCopied => 'تم نسخ ملخص الزيارة إلى الحافظة.';

  @override
  String referenceSheetTitle(String category) {
    return '$category — المراجع البصرية';
  }

  @override
  String get healthyReferenceLabel => 'المرجع السليم';

  @override
  String get captureChecklistTitle => 'نصائح التصوير الدقيق';

  @override
  String get abnormalFindingsTitle => 'العلامات غير الطبيعية / التحذيرية';

  @override
  String get cameraPermPermanentMsg =>
      'تم تعطيل إذن الكاميرا في الإعدادات. يمكنك تفعيله أو اختيار صورة من المعرض.';

  @override
  String get cameraPermRequiredMsg =>
      'يلزم إذن الكاميرا لإجراء الفحص البصري. تُعالج الصور محلياً على جهازك.';

  @override
  String get cameraGrantPermTitle => 'يلزم الوصول إلى الكاميرا';

  @override
  String get cameraRequestPermBtn => 'منح إذن الكاميرا';

  @override
  String get cameraPickGalleryBtn => 'اختيار من المعرض';

  @override
  String get cameraWhiteRefOn => 'المرجع الأبيض: مفعّل';

  @override
  String get cameraWhiteRefOff => 'المرجع الأبيض: متوقف';

  @override
  String get cameraBaselineActive => 'المرجع الشخصي محفوظ';

  @override
  String get cameraAnalyzing => 'جارٍ التحليل...';

  @override
  String get cameraCaptureBtn => 'التقاط وتحليل';

  @override
  String cameraAnalysisFailed(String error) {
    return 'فشل التحليل: $error';
  }

  @override
  String quickCardTitle(String category) {
    return '$category • بطاقة الألوان';
  }

  @override
  String get quickCardPrivacyBanner =>
      'لا حاجة للكاميرا: اختر أقرب درجة لون لتسجيل سريع وخاص خلال ثانيتين.';

  @override
  String get quickCardChooseShade => 'اختر أقرب درجة لون';

  @override
  String get quickCardExtraContext => 'معلومات إضافية (اختياري)';

  @override
  String get quickCardSaveViewBtn => 'حفظ وعرض التقييم';

  @override
  String get quickCardUseCameraBtn => 'استخدام الكاميرا بدلاً من ذلك';

  @override
  String get skinIntroTitle => 'فحص جلدي بصري مبدئي';

  @override
  String get skinIntroDesc =>
      'يقارن الشامات والثآليل والكدمات وبقع الوجه بالجلد المحيط. ليس تشخيصاً طبياً؛ يهدف للتحضير لزيارة طبيب الجلدية.';

  @override
  String get skinStep1Title => '1. اختر وحدة الفحص الجلدي';

  @override
  String get skinOtherConcernsLabel => 'حالات جلدية أخرى';

  @override
  String get skinStep2Title => '2. الأعراض المصاحبة (اختياري)';

  @override
  String get skinStep3Title => '3. منطقة الجسم (اختياري)';

  @override
  String get skinStartCameraBtn => 'بدء فحص الجلد بالكاميرا';

  @override
  String get skinConcernRash => 'احمرار / طفح جلدي';

  @override
  String get skinConcernMole => 'شامة / بقعة داكنة';

  @override
  String get skinConcernScaly => 'قشور / جفاف';

  @override
  String get skinConcernBlister => 'بثور / حب الشباب';

  @override
  String get skinConcernGeneral => 'فحص جلدي عام';

  @override
  String get bodyAreaFaceNeck => 'الوجه / الرقبة';

  @override
  String get bodyAreaArmHand => 'الذراع / اليد';

  @override
  String get bodyAreaTorso => 'الجذع';

  @override
  String get bodyAreaLegFoot => 'الساق / القدم';

  @override
  String get bodyAreaScalp => 'فروة الرأس';

  @override
  String get bodyAreaOther => 'أخرى';

  @override
  String get symptomItching => 'حكة';

  @override
  String get symptomPainWarmth => 'ألم / سخونة';

  @override
  String get symptomRapidChange => 'نمو سريع / تغير الشكل';

  @override
  String get symptomBleeding => 'نزيف / إفرازات';

  @override
  String get symptomSpreading => 'ينتشر بسرعة';

  @override
  String get symptomFever => 'ترافقه حمى';

  @override
  String get symptomNewOrDifferent => 'جديد أو مختلف عن الشامات الأخرى';

  @override
  String get symptomNonHealing => 'جرح لا يلتئم (+4 أسابيع)';

  @override
  String get symptomOver6mm => 'أكبر من 6 مم أو حواف غير منتظمة';

  @override
  String get symptomNoTrauma => 'ظهر تلقائياً دون إصابة';

  @override
  String get symptomRoughDots => 'سطح خشن / نقاط سوداء صغيرة';

  @override
  String get symptomSunHormone => 'بقعة شمس أو هرمونات أو بعد حب الشباب';

  @override
  String get bruiseGuideTitle => 'دليل مراحل ألوان الكدمات';

  @override
  String get wartGuideTitle => 'دليل فحص وسلامة الثآليل';

  @override
  String get abcdeGuideTitle => 'دليل ABCDE لفحص الشامات';

  @override
  String get abcdeGuideSubtitle =>
      '5 علامات أساسية يستخدمها أطباء الجلدية في فحص الشامات';

  @override
  String get labScreenTitle => 'التحاليل وتقارير المستشفى';

  @override
  String get labTabReports => 'تقاريري';

  @override
  String get labTabTrends => 'تتبع التغيرات';

  @override
  String get labAddBtn => 'إضافة تقرير / تحليل دم';

  @override
  String get labEmptyTitle => 'لا توجد تحاليل دم محفوظة بعد';

  @override
  String get labEmptyDesc =>
      'ارفع تقرير PDF أو JPG؛ يمكنك اختيارياً إضافة تشخيص المستشفى أو شكواك للحصول على شرح مبسط.';

  @override
  String get labAddFirstBtn => 'إضافة أول تقرير PDF';

  @override
  String get labTrendsEmptyDesc =>
      'احفظ تحاليل بتواريخ مختلفة لعرض رسوم التغير الزمني للهيموغلوبين والفيريتين والغلوكوز وTSH وفيتامين د.';

  @override
  String labParamsCount(int count) {
    return '$count مؤشر';
  }

  @override
  String labOutOfRangeCount(int count) {
    return '$count خارج النطاق';
  }

  @override
  String labDetailParamsTitle(int count) {
    return 'تقييم المؤشرات ($count)';
  }

  @override
  String get labEnteredDiagnosisTitle => 'تشخيص المستشفى / الطبيب';

  @override
  String get labEnteredComplaintTitle => 'شكواك / ملاحظتك';

  @override
  String get labInterpretationTitle => 'تفسير مبسط وواضح';

  @override
  String get labCopyDoctorSummaryBtn => 'عرض على الطبيب • نسخ الملخص';

  @override
  String get labSummaryCopied => 'تم نسخ ملخص التحليل.';

  @override
  String get labExportPdfBtn => 'تصدير تقرير PDF للطبيب';

  @override
  String get labAddSheetTitle => 'إضافة تقرير مستشفى / تحليل دم';

  @override
  String get labReportTitleField => 'عنوان التقرير';

  @override
  String get labDefaultReportTitle => 'نتيجة تحليل الدم';

  @override
  String get labStep1Upload => '1. رفع تقرير PDF أو JPG';

  @override
  String get labUploadPdfJpgBtn => 'رفع PDF أو JPG';

  @override
  String get labCameraCaptureBtn => 'التقاط صورة';

  @override
  String get labStep2Context => '2. تشخيص المستشفى وملاحظتك (اختياري)';

  @override
  String get labStep2ContextHint =>
      'أضف التشخيص الذي ترغب في فهمه أو شكواك؛ يمكنك ترك الحقلين فارغين.';

  @override
  String get labDiagnosisField => 'تشخيص المستشفى / الطبيب (اختياري)';

  @override
  String get labComplaintField => 'شكواك / سؤالك (اختياري)';

  @override
  String get labStep3PasteManual => '3. لصق نص التقرير أو إضافة القيم يدوياً';

  @override
  String get labParseTextBtn => 'قراءة وتحليل النص';

  @override
  String get labParamDropdown => 'مؤشر التحليل';

  @override
  String labValueField(String unit) {
    return 'القيمة ($unit)';
  }

  @override
  String get labAddValueBtn => '+ إضافة';

  @override
  String labParsedValuesTitle(int count) {
    return 'القيم المقروءة ($count)';
  }

  @override
  String get labSaveEvaluateBtn => 'تقييم وحفظ التقرير';

  @override
  String labTrendSummary(int count, String delta, String status) {
    return '$count سجل • التغير: $delta • الأحدث: $status';
  }

  @override
  String get vitalsScreenTitle => 'متابعة الضغط والسكر';

  @override
  String get vitalsCopySummaryTooltip => 'نسخ ملخص الطبيب';

  @override
  String get vitalsCopyEmptyMsg => 'أضف قياس ضغط أو سكر أولاً لإنشاء ملخص.';

  @override
  String get vitalsSummaryCopied => 'تم نسخ ملخص الضغط والسكر.';

  @override
  String get vitalsAddBpBtn => 'إضافة ضغط الدم';

  @override
  String get vitalsAddSugarBtn => 'إضافة سكر الدم';

  @override
  String get vitalsBpEmptyTitle => 'لا توجد قياسات ضغط دم بعد';

  @override
  String get vitalsBpEmptyDesc =>
      'سجّل الضغط الانقباضي والانبساطي والنبض بالتاريخ لمتابعة الرسم البياني.';

  @override
  String get vitalsBpAddFirstBtn => 'إضافة أول قياس ضغط';

  @override
  String get vitalsSugarEmptyTitle => 'لا توجد قياسات سكر دم بعد';

  @override
  String get vitalsSugarEmptyDesc =>
      'سجّل قياسات السكر صائماً أو بعد الأكل أو عشوائياً لمتابعة الاتجاه.';

  @override
  String get vitalsSugarAddFirstBtn => 'إضافة أول قياس سكر';

  @override
  String vitalsBpAverage(int count, int sys, int dia) {
    return 'المتوسط ($count): $sys/$dia mmHg';
  }

  @override
  String vitalsLastPulse(int pulse) {
    return ' • النبض $pulse';
  }

  @override
  String get vitalsBpHistoryTitle => 'سجل قياسات ضغط الدم';

  @override
  String vitalsSugarAverage(int count, int avg) {
    return 'المتوسط ($count): $avg mg/dL';
  }

  @override
  String get vitalsSugarHistoryTitle => 'سجل قياسات سكر الدم';

  @override
  String get vitalsNewBpTitle => 'قياس ضغط دم جديد';

  @override
  String get vitalsSystolicField => 'الانقباضي (الأعلى)';

  @override
  String get vitalsDiastolicField => 'الانبساطي (الأدنى)';

  @override
  String get vitalsPulseField => 'النبض (اختياري)';

  @override
  String get vitalsNoteField => 'ملاحظة (اختياري)';

  @override
  String get vitalsSaveBpBtn => 'حفظ ضغط الدم';

  @override
  String get vitalsNewSugarTitle => 'قياس سكر دم جديد';

  @override
  String get vitalsSugarValueField => 'سكر الدم (mg/dL)';

  @override
  String get vitalsSaveSugarBtn => 'حفظ سكر الدم';

  @override
  String get chartAddReadingHint => 'أضف قياسات لعرض الرسم البياني';

  @override
  String get loginTermsTitle => 'شروط الاستخدام والتنبيه الطبي';

  @override
  String get loginTermsCheckbox =>
      'أفهم أن VisualCheckUp لا يقدم تشخيصًا طبيًا نهائيًا وهو للتوعية الأولية فقط، وأوافق على شروط الاستخدام.';

  @override
  String get loginTermsRequiredMsg =>
      'يرجى الموافقة على شروط الاستخدام والتنبيه الطبي قبل تسجيل الدخول.';

  @override
  String get loginTermsReadMore => 'قراءة الشروط';

  @override
  String get loginTermsModalBody =>
      '• ليس تشخيصًا طبيًا: تطبيق VisualCheckUp ليس جهازًا طبيًا ولا يغني عن فحص الطبيب أو علاجه.\n\n• للتوعية فقط: الفحوصات البصرية وملخصات التحاليل ومؤشر كتلة الجسم والنمو مخصصة للمتابعة الشخصية والتحضير لزيارة الطبيب.\n\n• تنبيه طارئ: عند وجود ألم شديد في الصدر أو ضيق تنفس أو أعراض طارئة، توجه فورًا إلى الطوارئ.\n\n• الخصوصية: تُحفظ بياناتك الصحية افتراضيًا على جهازك فقط.\n\n• سياسة المجتمع وعدم التسامح مطلقاً: لا يُسمح مطلقاً بالمحتوى المسيء أو المضايقة أو السلوك التعسفي. يمكن للمستخدمين الإبلاغ عن المحتوى (تتم المراجعة خلال 24 ساعة) وحظر المستخدمين فوراً.';

  @override
  String get loginTermsAcceptBtn => 'قرأت وأوافق';

  @override
  String atlasFilterAll(int count) {
    return 'الأطلس المصور ($count)';
  }

  @override
  String atlasFilterUrgent(int count) {
    return 'علامات عاجلة ($count)';
  }

  @override
  String atlasFilterSelfTests(int count) {
    return 'اختبارات سريرية منزلية ($count)';
  }

  @override
  String get atlasUrgentSectionTitle => 'علامات تتطلب تقييماً طبياً عاجلاً';

  @override
  String get atlasTapToCompareHint =>
      'اضغط على أي بطاقة لتكبيرها جنباً إلى جنب مع المرجع السليم.';

  @override
  String get atlasVisualCueLabel => 'العلامة البصرية';

  @override
  String get atlasClinicalContextLabel => 'السياق السريري المحتمل';

  @override
  String get atlasPossibleContextShort => 'السياق المحتمل';

  @override
  String get atlasWarningPrefix => 'تنبيه';

  @override
  String get atlasCloseBtn => 'إغلاق';

  @override
  String get atlasCaptureProtocolTitle => 'أفضل بروتوكول للتصوير';

  @override
  String get atlasHomeSelfTestsSectionTitle =>
      'اختبارات فحص سريرية أولية يمكنك إجراؤها في المنزل';

  @override
  String get atlasSelfTestNormalPrefix => 'طبيعي';

  @override
  String get atlasSelfTestWarningPrefix => 'انتباه';

  @override
  String get fitzpatrickScaleTitle =>
      'أنماط بشرة فيتزباتريك ومقياس معايرة ITA°';

  @override
  String get fitzpatrickScaleSubtitle =>
      'يقيس التطبيق زاوية ITA° للبشرة السليمة المحيطة لموازنة عتبات التحليل وفقاً لنمط بشرتك.';

  @override
  String get resultVisualCompareTitle => 'مقارنة المرجع السريري المصور';

  @override
  String get resultHealthyShort => 'سليم';

  @override
  String get resultMatchedShort => 'متطابق';

  @override
  String get resultViewFullAtlasBtn => 'عرض الأطلس المصور الكامل';

  @override
  String get resultHomeSelfTestsBtn => 'اختبارات سريرية منزلية';

  @override
  String get resultClinicalBiomarkersTitle => 'القياسات السريرية الكمية';

  @override
  String get cameraEyeModeSclera => 'الوضع: بياض العين (اليرقان)';

  @override
  String get cameraEyeModeConjunctiva => 'الجفن السفلي (فقر الدم)';

  @override
  String get cameraClinicalAtlasChip => 'الاختبارات والأطلس';

  @override
  String get bristolScaleTitle =>
      'مقياس بريستول لقوام البراز (اختياري • الأنواع 1–7)';

  @override
  String get bristolType1Title => 'النوع 1 • كتل صلبة';

  @override
  String get bristolType2Title => 'النوع 2 • متكتل';

  @override
  String get bristolType3Title => 'النوع 3 • متشقق السطح';

  @override
  String get bristolType4Title => 'النوع 4 • ناعم (مثالي)';

  @override
  String get bristolType5Title => 'النوع 5 • قطع لينة';

  @override
  String get bristolType6Title => 'النوع 6 • طري / مفكك';

  @override
  String get bristolType7Title => 'النوع 7 • سائل تماماً';

  @override
  String get metricFitzpatrickPhototype => 'نمط فيتزباتريك للبشرة';

  @override
  String get metricAbcdeAsymmetry => 'A — عدم التماثل';

  @override
  String get metricAbcdeBorder => 'B — عدم انتظام الحواف';

  @override
  String get metricAbcdeColors => 'C — الألوان الجلدية';

  @override
  String get metricErythemaDelta => 'فرق مؤشر الحمامى Δ';

  @override
  String get metricAnnularClearing => 'تفتح المركز الحلقي';

  @override
  String get metricErythemaIndex => 'مؤشر الحمامى (EI)';

  @override
  String get metricScleraBilirubin => 'مؤشر بيليروبين الصلبة';

  @override
  String get metricHemorrhagePatch => 'منطقة النزف الموضعي';

  @override
  String get metricNailErythema => 'مؤشر حمامى سرير الظفر';

  @override
  String get metricBeauGroove => 'أخدود بو العرضي';

  @override
  String get metricTerryLindsaySplit => 'الانقسام القريب/البعيد';

  @override
  String get metricSplinterStreak => 'نسبة خطوط النزف الشظوي';

  @override
  String get metricGeographicTongue => 'مؤشر اللسان الجغرافي';

  @override
  String get metricYellowCoating => 'نسبة الطبقة الصفراء';

  @override
  String get metricBristolScale => 'مقياس بريستول';

  @override
  String get hubStartNewScan => 'بدء فحص جديد';

  @override
  String get hubPickFromGallery => 'المعرض';

  @override
  String hubPastScansTitle(int count) {
    return 'الفحوصات السابقة ($count)';
  }

  @override
  String get hubTotalScansLabel => 'إجمالي الفحوصات';

  @override
  String get hubLastScanLabel => 'آخر فحص';

  @override
  String get hubLatestStatusLabel => 'آخر حالة';

  @override
  String get hubFilterAll => 'الكل';

  @override
  String get hubFilterAttention => 'متابعة / عاجل';

  @override
  String get hubFilterWithPhoto => 'بصورة';

  @override
  String get hubColPhoto => 'الصورة';

  @override
  String get hubColDate => 'التاريخ';

  @override
  String get hubColFinding => 'النتيجة والملخص';

  @override
  String get hubColStatus => 'الحالة';

  @override
  String get hubCompareModeBtn => 'مقارنة فحصين';

  @override
  String hubCompareSelectHint(int count) {
    return 'اختر فحصين من الجدول للمقارنة جنباً إلى جنب ($count/2)';
  }

  @override
  String get hubCompareActionBtn => 'مقارنة جنباً إلى جنب';

  @override
  String get hubCompareCancelBtn => 'إلغاء';

  @override
  String get hubCompareSheetTitle => 'مقارنة الفحوصات جنباً إلى جنب';

  @override
  String get hubCompareOlderLabel => 'الأقدم';

  @override
  String get hubCompareNewerLabel => 'الأحدث';

  @override
  String get hubCompareMetricsTitle => 'مقارنة القياسات السريرية';

  @override
  String hubEmptyTitle(String category) {
    return 'لا توجد فحوصات $category بعد';
  }

  @override
  String get hubEmptySubtitle =>
      'ابدأ أول فحص من الأعلى. يُحفظ كل فحص هنا مرتباً بالتاريخ مع صورته المصغرة وتقرير التحليل الكامل.';

  @override
  String get hubDoctorSummaryBtn => 'ملخص الطبيب';

  @override
  String get photoTapToZoomHint => 'اضغط على الصورة للتكبير بملء الشاشة';

  @override
  String get photoZoomTitle => 'الصورة الملتقطة';

  @override
  String get resultDeleteRecordTooltip => 'حذف السجل';

  @override
  String get resultDeleteConfirmTitle => 'حذف هذا الفحص؟';

  @override
  String get resultDeleteConfirmBody =>
      'سيتم حذف سجل الفحص هذا نهائياً من سجلك المحلي.';

  @override
  String get resultDeleteBtn => 'حذف';

  @override
  String get labLargeTextBtn => 'خط كبير';

  @override
  String get labLargeTextOnBtn => 'خط كبير: مفعّل';

  @override
  String get labSeniorOverviewTitle => 'ملخص حالتك ببساطة';

  @override
  String labSeniorNormalBullet(int count) {
    return '$count من نتائجك ضمن النطاق الطبيعي.';
  }

  @override
  String labSeniorAbnormalBullet(int count) {
    return '$count من نتائجك خارج النطاق المرجعي — مشروحة ببساطة أدناه.';
  }

  @override
  String labSeniorCriticalBullet(int count) {
    return '$count من نتائجك خارج الحدود بشكل ملحوظ — يُنصح بعرضها على الطبيب قريباً.';
  }

  @override
  String labSeniorMissingBullet(int count) {
    return '$count من الفحوصات الأساسية غير مدرجة في هذا التقرير.';
  }

  @override
  String get labAttentionSectionTitle => 'قيم تحتاج إلى انتباهك';

  @override
  String get labNormalSectionTitle => 'القيم الطبيعية (مطمئنة)';

  @override
  String get labMissingSectionTitle => 'فحوصات غير مدرجة في هذا التقرير';

  @override
  String get labMissingSectionExplain =>
      'لا يشمل كل تحليل دم جميع الفحوصات. الفحوصات الأساسية أدناه غير موجودة في هذا التقرير لذا لم يتم تقييمها.';

  @override
  String get labNotInReportBadge => 'غير مدرج في التقرير';

  @override
  String get labWhatItMeansLabel => 'ماذا يعني ذلك؟';

  @override
  String get labWhatToDoLabel => 'ماذا يمكنك فعله؟';

  @override
  String get labAddAnotherPageBtn => 'تصوير صفحة أخرى';

  @override
  String labPagesReadBadge(int count) {
    return 'تمت قراءة $count صفحة';
  }

  @override
  String get labPhotoOfflineHint =>
      'تم إرفاق صورة التقرير. فعّل الذكاء السحابي من الإعدادات لقراءة الصور تلقائياً أو أدخل القيم يدوياً أدناه.';

  @override
  String get labAllValuesNormalMsg =>
      'جميع القيم المسجلة في هذا التقرير ضمن النطاق المرجعي.';

  @override
  String get medTitle => 'منبّه الأدوية والجرعات';

  @override
  String get medSubtitle => 'تابع الحبوب والإنسولين والمنبهات بالصور';

  @override
  String get medMenuTitle => 'منبّهات الأدوية';

  @override
  String get medHomeCardEmpty => 'لا توجد منبهات بعد — أضف أول تذكير';

  @override
  String medHomeCardTodaySummary(int taken, int total) {
    return 'تم أخذ $taken/$total اليوم';
  }

  @override
  String medHomeCardActiveCount(int count) {
    return '$count منبهات نشطة';
  }

  @override
  String get medTabToday => 'اليوم';

  @override
  String get medTabAll => 'كل المنبهات';

  @override
  String get medAddAlarm => 'إضافة منبه جديد';

  @override
  String get medEditAlarm => 'تعديل المنبه';

  @override
  String get medCatPill => 'دواء / حبة';

  @override
  String get medCatDiabetes => 'دواء السكري / إنسولين';

  @override
  String get medCatBloodPressure => 'دواء الضغط';

  @override
  String get medCatVitamin => 'فيتامين / مكمل';

  @override
  String get medCatDropsCream => 'قطرة عين / كريم';

  @override
  String get medCatCheckup => 'قياس / متابعة';

  @override
  String get medCatOther => 'أخرى';

  @override
  String get medMealAnytime => 'في أي وقت';

  @override
  String get medMealBefore => 'قبل الأكل';

  @override
  String get medMealAfter => 'بعد الأكل';

  @override
  String get medMealWith => 'مع الأكل';

  @override
  String get medMealBedtime => 'قبل النوم';

  @override
  String get medDayMon => 'اثن';

  @override
  String get medDayTue => 'ثلا';

  @override
  String get medDayWed => 'أرب';

  @override
  String get medDayThu => 'خمي';

  @override
  String get medDayFri => 'جمع';

  @override
  String get medDaySat => 'سبت';

  @override
  String get medDaySun => 'أحد';

  @override
  String get medEveryDay => 'كل يوم';

  @override
  String get medWeekdays => 'أيام العمل';

  @override
  String get medWeekends => 'عطلة نهاية الأسبوع';

  @override
  String get medFieldCategory => 'الفئة';

  @override
  String get medFieldName => 'اسم الدواء / التذكير';

  @override
  String get medFieldNameHint => 'مثال: ميتفورمين 1000، إنسولين المساء...';

  @override
  String get medFieldNameRequired => 'يرجى إدخال اسم الدواء أو التذكير.';

  @override
  String get medFieldDosage => 'الجرعة / الكمية (اختياري)';

  @override
  String get medFieldDosageHint => 'مثال: قرص واحد، 12 وحدة، قطرتان';

  @override
  String get medFieldDescription => 'ملاحظة التذكير (تظهر عند المنبه)';

  @override
  String get medFieldDescriptionHint =>
      'مثال: يُؤخذ قبل الإفطار بـ 30 دقيقة مع كوب ماء';

  @override
  String get medFieldMealTiming => 'وقت التناول';

  @override
  String get medFieldTime => 'وقت المنبه';

  @override
  String get medFieldDays => 'أيام التكرار';

  @override
  String get medFieldPhoto => 'صورة الدواء (تظهر عند رنين المنبه)';

  @override
  String get medTakePhoto => 'التقاط صورة';

  @override
  String get medPickGallery => 'من المعرض';

  @override
  String get medRemovePhoto => 'إزالة الصورة';

  @override
  String get medPhotoHint =>
      'صوّر علبة الدواء أو قلم الإنسولين ليظهر بوضوح عند وقت الجرعة.';

  @override
  String get medSoundToggle => 'صوت المنبه';

  @override
  String get medVibrateToggle => 'الاهتزاز';

  @override
  String get medSaveAlarm => 'حفظ المنبه';

  @override
  String get medAlarmSaved => 'تم حفظ المنبه وجدولته.';

  @override
  String get medAlarmDeleted => 'تم حذف المنبه.';

  @override
  String get medDeleteConfirmTitle => 'حذف المنبه';

  @override
  String medDeleteConfirmBody(String title) {
    return 'هل تريد حذف منبه \"$title\" نهائياً؟';
  }

  @override
  String get medStatusTaken => 'تم الأخذ';

  @override
  String get medStatusSnoozed => 'مؤجل';

  @override
  String get medStatusSkipped => 'تم التخطي';

  @override
  String get medStatusPending => 'قيد الانتظار';

  @override
  String get medActionTaken => 'أخذت الجرعة';

  @override
  String get medActionSnooze => 'تأجيل 10 دقائق';

  @override
  String get medActionSkip => 'تخطي اليوم';

  @override
  String get medActionUndo => 'تراجع';

  @override
  String get medActionPreviewAlarm => 'تجربة المنبه';

  @override
  String get medRingHeader => 'موعد الدواء';

  @override
  String get medRingNoteTitle => 'ملاحظة التذكير';

  @override
  String get medRingNoPhoto => 'لم تتم إضافة صورة للدواء';

  @override
  String get medRingTapZoom => 'اضغط على الصورة للتكبير';

  @override
  String get medRingSnoozedToast => 'تم التأجيل لمدة 10 دقائق.';

  @override
  String get medRingTakenToast => 'رائع! تم تسجيل جرعة اليوم.';

  @override
  String get medTodayProgressTitle => 'خطة أدوية اليوم';

  @override
  String medNextAlarmLabel(String time, String title) {
    return 'المنبه القادم: $time • $title';
  }

  @override
  String get medNoTodayAlarms => 'لا توجد منبهات أدوية مجدولة اليوم.';

  @override
  String get medEmptyTitle => 'لا توجد منبهات أدوية بعد';

  @override
  String get medEmptyBody =>
      'أضف منبهات بالصور لأدوية السكري والإنسولين والضغط. عند الموعد تظهر صورة الدواء وملاحظتك بوضوح على الشاشة.';

  @override
  String get medQuickPresetDiabetes => 'سكري / إنسولين';

  @override
  String get medQuickPresetBp => 'دواء الضغط';

  @override
  String get medQuickPresetVitamin => 'فيتامين';

  @override
  String get dietMenuTitle => 'الرجيم وحساب السعرات بالذكاء الاصطناعي';

  @override
  String get dietHomeCardTitle => 'الرجيم والوجبات';

  @override
  String get dietHomeCardEmpty => 'خطط رجيم جاهزة، التزام وتتبع الوزن';

  @override
  String dietHomeCardActive(int day, int total, int percent) {
    return 'اليوم $day/$total • التزام $percent%';
  }

  @override
  String get dietCalorieQuickTitle => 'حساب سعرات الطبق بالذكاء الاصطناعي';

  @override
  String get dietCalorieQuickSubtitle => 'صوّر طبقك لحساب السعرات والمغذيات';

  @override
  String get dietTabActive => 'رجيمي';

  @override
  String get dietTabTemplates => 'خطط جاهزة';

  @override
  String get dietTabWeight => 'الوزن';

  @override
  String get dietTabCalories => 'السعرات AI';

  @override
  String get dietStartDiet => 'ابدأ الرجيم';

  @override
  String get dietRestartOrChange => 'تغيير الرجيم';

  @override
  String get dietEndDiet => 'إنهاء الرجيم';

  @override
  String get dietEndDietConfirm =>
      'هل تريد إنهاء خطة الرجيم الحالية؟ سيتم الاحتفاظ بسجلات الالتزام والوزن.';

  @override
  String get dietNoActiveTitle => 'لا يوجد رجيم نشط بعد';

  @override
  String get dietNoActiveBody =>
      'اختر من قوالب الرجيم الجاهزة (المتوسطي، صديق السكري، داش للضغط، إنقاص الوزن، الصيام 16:8، عالي البروتين) وتابع التزامك ووزنك.';

  @override
  String get dietBrowseTemplates => 'تصفح خطط الرجيم';

  @override
  String get dietStartDate => 'تاريخ البدء';

  @override
  String get dietEndDate => 'تاريخ الانتهاء';

  @override
  String get dietStartWeight => 'وزن البداية (كجم)';

  @override
  String get dietTargetWeight => 'الوزن المستهدف (كجم)';

  @override
  String get dietDailyCalorieTarget => 'هدف السعرات اليومي (سعرة)';

  @override
  String dietDurationDays(int days) {
    return '$days يوماً';
  }

  @override
  String dietDayProgress(int day, int total) {
    return 'اليوم $day من $total';
  }

  @override
  String dietDaysLeft(int days) {
    return 'متبقي $days أيام';
  }

  @override
  String dietComplianceRate(int percent) {
    return 'الالتزام: $percent%';
  }

  @override
  String get dietFollowed => 'التزمت';

  @override
  String get dietNotFollowed => 'لم ألتزم';

  @override
  String get dietPending => 'قيد الانتظار';

  @override
  String get dietSlotBreakfast => 'الإفطار';

  @override
  String get dietSlotMorningSnack => 'وجبة خفيفة صباحية';

  @override
  String get dietSlotLunch => 'الغداء';

  @override
  String get dietSlotAfternoonSnack => 'وجبة خفيفة مسائية';

  @override
  String get dietSlotDinner => 'العشاء';

  @override
  String get dietAlternativesLabel => 'بديل';

  @override
  String dietWaterTarget(String liters) {
    return 'هدف الماء: $liters لتر';
  }

  @override
  String get dietRulesTitle => 'إرشادات الخطة';

  @override
  String get dietSampleMenuTitle => 'نموذج القائمة اليومية';

  @override
  String get dietStartedToast => 'تم بدء خطة الرجيم بنجاح!';

  @override
  String get dietEndedToast => 'تم إنهاء خطة الرجيم النشطة.';

  @override
  String get dietWeightLogTitle => 'تتبع وزن الرجيم';

  @override
  String get dietWeightAdd => 'تسجيل الوزن';

  @override
  String get dietWeightField => 'الوزن الحالي (كجم)';

  @override
  String get dietWeightNote => 'ملاحظة (اختياري)';

  @override
  String get dietWeightNoteHint => 'مثال: الوزن صباحاً قبل الأكل';

  @override
  String get dietWeightEmpty =>
      'لا توجد قياسات وزن بعد. أضف أول قياس لمتابعة التقدم.';

  @override
  String get dietWeightCurrent => 'الحالي';

  @override
  String get dietWeightTarget => 'الهدف';

  @override
  String get dietWeightChange => 'التغيير';

  @override
  String get dietWeightSaved => 'تم حفظ قياس الوزن.';

  @override
  String get dietCalorieTitle => 'حاسبة سعرات الطبق بالذكاء الاصطناعي';

  @override
  String get dietCalorieSubtitle =>
      'تعمل مع الرجيم أو بدونه — صوّر طبقك أو اكتب وجبتك.';

  @override
  String get dietSnapPlateCamera => 'تصوير الطبق';

  @override
  String get dietPickPlateGallery => 'اختيار من المعرض';

  @override
  String get dietFoodDescLabel => 'وصف الوجبة / الكمية (اختياري)';

  @override
  String get dietFoodDescHint => 'مثال: دجاج مشوي، برغل، سلطة خضراء، لبن';

  @override
  String get dietCalculateFromText => 'حساب من النص';

  @override
  String get dietAnalyzingPlate => 'جارٍ تحليل السعرات والمغذيات...';

  @override
  String get dietResultTitle => 'تحليل السعرات والمغذيات';

  @override
  String get dietAiPoweredBadge => 'تحليل Gemini AI البصري';

  @override
  String get dietOnDeviceBadge => 'تقدير ذكي على الجهاز';

  @override
  String get dietProtein => 'بروتين';

  @override
  String get dietCarbs => 'كربوهيدرات';

  @override
  String get dietFat => 'دهون';

  @override
  String get dietFiber => 'ألياف';

  @override
  String get dietPortionScale => 'حجم الحصة';

  @override
  String get dietSaveMealLog => 'حفظ في سجل اليوم';

  @override
  String get dietMealLoggedToast => 'تم حفظ سعرات الوجبة في سجل اليوم.';

  @override
  String get dietTodayTotalCalories => 'إجمالي اليوم';

  @override
  String get dietRecentScans => 'الوجبات المحسوبة';

  @override
  String get dietNoScansYet =>
      'لا توجد وجبات ممسوحة بعد. صوّر طبقك لحساب السعرات.';

  @override
  String dietHealthScore(int score) {
    return 'درجة التوازن: $score/10';
  }

  @override
  String get dietTodayLabel => 'اليوم';

  @override
  String get medCatHerbalTea => 'شاي أعشاب';

  @override
  String get medCatCustom => 'أخرى (إدخال يدوي)';

  @override
  String get medFieldCustomCategory => 'اسم الفئة المخصصة';

  @override
  String get medFieldCustomCategoryHint =>
      'مثال: بروبيوتيك، شرب الماء، علاج طبيعي...';

  @override
  String get medQuickPresetHerbalTea => 'شاي أعشاب';

  @override
  String get dietCreateCustom => 'إنشاء رجيمي الخاص';

  @override
  String get dietCreateCustomSubtitle =>
      'أدخل قائمة أخصائي التغذية أو وجباتك يدوياً';

  @override
  String get dietCustomNameLabel => 'اسم خطة الرجيم';

  @override
  String get dietCustomNameHint => 'مثال: خطة أخصائي التغذية، قائمتي الخاصة...';

  @override
  String get dietCustomNameRequired => 'يرجى إدخال اسم خطة الرجيم.';

  @override
  String get dietCustomMealHint => 'ماذا ستتناول في هذه الوجبة؟';

  @override
  String get dietCustomMealCaloriesHint => 'سعرة (اختياري)';

  @override
  String get dietCustomAtLeastOneMeal => 'يرجى إدخال وجبة واحدة على الأقل.';

  @override
  String get dietCustomTemplatesTitle => 'خططي المخصصة';

  @override
  String get dietReadyTemplatesTitle => 'خطط الرجيم الجاهزة';

  @override
  String get donateTooltip => 'دعم وتبرع';

  @override
  String get donateMenuLabel => 'ادعم VisualCheckUp';

  @override
  String get donateMenuSubtitle =>
      'قهوة أو وجبة أو هدية لدعم الأدوات الصحية المجانية';

  @override
  String get donatePopupTitle => 'ادعم VisualCheckUp';

  @override
  String get donatePopupSubtitle =>
      'يساعدنا دعمك التطوعي في إبقاء أدوات الفحص الصحي وقراءة التحاليل ومنبهات الأدوية والرجيم مجانية ومتطورة.';

  @override
  String get donateTierCoffeeTitle => 'كوب قهوة';

  @override
  String get donateTierCoffeeDesc => 'دعم لطيف لفريق التطوير';

  @override
  String get donateTierMealTitle => 'وجبة غداء';

  @override
  String get donateTierMealDesc => 'دعم رائع لإضافة ميزات صحية جديدة';

  @override
  String get donateTierGiftTitle => 'إرسال هدية';

  @override
  String get donateTierGiftDesc =>
      'يساهم في تغطية تكاليف الذكاء الاصطناعي والخوادم';

  @override
  String get donateTierGoldTitle => 'دعم كبير';

  @override
  String get donateTierGoldDesc => 'يدعم تطوير الوحدات الطبية واللغات القادمة';

  @override
  String get donateTierHeroTitle => 'بطل الصحة';

  @override
  String get donateTierHeroDesc => 'دعم سخي لتتبع الصحة المجاني لجميع العائلات';

  @override
  String get donatePopularBadge => 'الأكثر اختياراً';

  @override
  String donateConfirmButton(String price) {
    return 'تبرع $price';
  }

  @override
  String get donateLaterButton => 'ليس الآن';

  @override
  String get donateThanksTitle => 'شكراً جزيلاً لدعمك!';

  @override
  String donateThanksBody(String tier, String price) {
    return 'دعمك ($tier - $price) يعني لنا الكثير. شكراً لمساهمتك في تطوير VisualCheckUp!';
  }

  @override
  String get donateSupporterBadge => 'داعم • شكراً لك!';

  @override
  String get donateStoreNotice => 'دعم تطوعي لمرة واحدة • ليس اشتراكاً';

  @override
  String get medFieldAlarmSound => 'نغمة المنبّه';

  @override
  String get medAlarmSoundClassic => 'منبّه كلاسيكي';

  @override
  String get medAlarmSoundClassicDesc => 'رنين ساعة منبّه واضح';

  @override
  String get medAlarmSoundGentle => 'لحن هادئ';

  @override
  String get medAlarmSoundGentleDesc => 'نغمة جرس لطيفة ومريحة';

  @override
  String get medAlarmSoundRadar => 'منبّه عصري';

  @override
  String get medAlarmSoundRadarDesc => 'نبضات منبّه إيقاعية واضحة';

  @override
  String get medAlarmSoundBell => 'جرس الصحة';

  @override
  String get medAlarmSoundBellDesc => 'رنين جرس مزدوج كلاسيكي';

  @override
  String get medAlarmSoundUrgent => 'تنبيه عاجل قوي';

  @override
  String get medAlarmSoundUrgentDesc => 'نغمة قوية للجرعات المهمة';

  @override
  String get medAlarmSoundSystem => 'نغمة منبّه الهاتف';

  @override
  String get medAlarmSoundSystemDesc => 'يستخدم نغمة المنبّه الافتراضية للهاتف';

  @override
  String get medSoundPreviewPlay => 'استماع';

  @override
  String get medSoundPreviewStop => 'إيقاف';

  @override
  String get medSoundSilent => 'صامت';

  @override
  String get medPreviewModeBadge => 'معاينة';

  @override
  String get commMenuTitle => 'مجتمع الصحة';

  @override
  String get commHomeSubtitle =>
      'رفقاء صحة عالميون، إعجابات الملف الشخصي ومراسلة آمنة';

  @override
  String get commTabDiscover => 'استكشاف';

  @override
  String get commTabMessages => 'الرسائل';

  @override
  String get commTabMyProfile => 'ملفي';

  @override
  String get commSafetyBanner =>
      'للدعم والتحفيز الصحي فقط — ليس تشخيصاً طبياً. لا تُشارك تحاليلك أو صورك الخاصة أبداً.';

  @override
  String get commSearchHint => 'ابحث بالاسم أو المدينة أو الهدف الصحي...';

  @override
  String get commFilterAllGoals => 'جميع الأهداف';

  @override
  String get commFilterAllCountries => 'حول العالم';

  @override
  String get commEmptyDiscover => 'لا توجد ملفات صحية تطابق البحث حالياً.';

  @override
  String get commGoalDiabetes => 'السكري وسكر الدم';

  @override
  String get commGoalBloodPressure => 'ضغط الدم والقلب';

  @override
  String get commGoalWeightDiet => 'الوزن والغذاء الصحي';

  @override
  String get commGoalHealthyLiving => 'حياة صحية';

  @override
  String get commGoalHerbalWellness => 'شاي الأعشاب والعناية الطبيعية';

  @override
  String get commGoalParentingGrowth => 'الأهل ونمو الأطفال';

  @override
  String get commGoalSkinCare => 'العناية بالبشرة';

  @override
  String get commGoalFitnessWalk => 'المشي والحركة';

  @override
  String get commGoalSleepStress => 'النوم وتوازن التوتر';

  @override
  String commLikesCount(int count) {
    return '$count إعجاب';
  }

  @override
  String get commLikeAction => 'إعجاب بالملف';

  @override
  String get commUnlikeAction => 'أُعجبت به';

  @override
  String get commSendMessage => 'إرسال رسالة';

  @override
  String get commMessagesDisabled => 'أوقف هذا العضو استقبال الرسائل المباشرة.';

  @override
  String get commOptInTitle => 'انضم إلى مجتمع الصحة العالمي';

  @override
  String get commOptInBody =>
      'تواصل مع أشخاص يشاركونك أهدافك الصحية حول العالم. الانضمام اختياري بالكامل وتبقى تقاريرك وصورك سرية 100%.';

  @override
  String get commOptInButton => 'إنشاء ملفي الصحي';

  @override
  String get commFieldDisplayName => 'الاسم المعروض';

  @override
  String get commFieldNickname => 'اسم المستخدم (@)';

  @override
  String get commFieldCountry => 'الدولة';

  @override
  String get commFieldCity => 'المدينة (اختياري)';

  @override
  String get commFieldLanguage => 'اللغة المفضلة';

  @override
  String get commFieldGoals => 'الأهداف الصحية';

  @override
  String get commFieldBio => 'نبذة عني ورحلتي الصحية';

  @override
  String get commFieldDailyFocus => 'تركيزي الصحي اليومي';

  @override
  String get commPrivacySection => 'إعدادات الخصوصية والرسائل';

  @override
  String get commToggleDiscoverable => 'إظهار ملفي في الاستكشاف العالمي';

  @override
  String get commToggleHideRealName =>
      'إخفاء الاسم الحقيقي (إظهار @المعرّف فقط)';

  @override
  String get commToggleHidePhoto => 'إخفاء الصورة الشخصية';

  @override
  String get commToggleAllowMessages => 'السماح بالرسائل المباشرة';

  @override
  String get commToggleRequireApproval =>
      'طلب موافقتي على طلبات الرسائل الجديدة';

  @override
  String get commUploadPhoto => 'رفع صورة';

  @override
  String get commRemovePhoto => 'إزالة الصورة';

  @override
  String get commSaveProfile => 'حفظ الملف الصحي';

  @override
  String get commProfileSaved => 'تم تحديث ملفك في مجتمع الصحة.';

  @override
  String get commLeaveCommunity => 'مغادرة المجتمع وحذف الملف العام';

  @override
  String get commLeftCommunity => 'تمت إزالة ملفك العام من المجتمع.';

  @override
  String get commInboxEmpty =>
      'لا توجد محادثات بعد. اكتشف رفقاء الصحة وأرسل تحية!';

  @override
  String get commMessageRequestBadge => 'طلب رسالة';

  @override
  String get commRequestBannerTitle => 'طلب رسالة جديد';

  @override
  String get commRequestBannerBody =>
      'اقبل لمتابعة المحادثة أو ارفض/احظر هذا العضو.';

  @override
  String get commRequestAccept => 'قبول';

  @override
  String get commRequestDecline => 'رفض';

  @override
  String get commChatPlaceholder => 'اكتب رسالة داعمة...';

  @override
  String get commAttachPhoto => 'إرفاق صورة';

  @override
  String get commPhotoLabel => 'صورة';

  @override
  String get commRateLimited => 'يرجى الانتظار بضع ثوانٍ قبل إرسال رسالة أخرى.';

  @override
  String get commBlockedNotice =>
      'لا يمكن مراسلة هذا المستخدم بسبب إعدادات الحظر.';

  @override
  String get commMuteChat => 'كتم';

  @override
  String get commUnmuteChat => 'إلغاء الكتم';

  @override
  String get commHideChat => 'إخفاء المحادثة';

  @override
  String get commBlockUser => 'حظر المستخدم';

  @override
  String get commUnblockUser => 'إلغاء الحظر';

  @override
  String get commBlockedToast => 'تم حظر المستخدم وإخفاء ملفه ورسائله.';

  @override
  String get commReportUser => 'إبلاغ';

  @override
  String get commReportTitle => 'الإبلاغ عن محتوى أو عضو';

  @override
  String get commReportReasonInappropriate => 'محتوى غير لائق';

  @override
  String get commReportReasonSpam => 'بريد مزعج أو إعلان';

  @override
  String get commReportReasonHarassment => 'مضايقة أو خطاب كراهية';

  @override
  String get commReportReasonMisinfo => 'نصيحة طبية غير آمنة / تضليل';

  @override
  String get commReportReasonOther => 'أخرى';

  @override
  String get commReportNoteHint => 'تفاصيل إضافية (اختياري)...';

  @override
  String get commReportSubmit => 'إرسال البلاغ';

  @override
  String get commReportSent => 'شكراً لك. تم إرسال بلاغ السلامة.';

  @override
  String get commDeleteForMe => 'حذف لديّ';

  @override
  String get commDeleteForEveryone => 'حذف لدى الجميع';

  @override
  String get commOnlineNow => 'متصل الآن';

  @override
  String get commFilterOnlineOnly => 'المتصلون الآن';

  @override
  String get commFilterSameCondition => 'نفس الحالة';

  @override
  String get commFilterAllConditions => 'جميع الحالات';

  @override
  String get commSameConditionPrompt =>
      'أضف حالة مزمنة في ملفي للعثور على أعضاء يشاركونك نفس الحالة.';

  @override
  String get commFieldChronicConditions => 'الأمراض المزمنة (اختياري)';

  @override
  String get commFieldCustomCondition => 'حالة مزمنة أخرى (اختياري)';

  @override
  String get commFieldCustomConditionHint =>
      'مثال: الفيبروميالغيا، تكيس المبايض...';

  @override
  String get commToggleShowConditions => 'إظهار الأمراض المزمنة في ملفي';

  @override
  String get commToggleShowOnline => 'إظهار حالة الاتصال';

  @override
  String get condType1Diabetes => 'السكري النوع 1';

  @override
  String get condType2Diabetes => 'السكري النوع 2';

  @override
  String get condHypertension => 'ارتفاع ضغط الدم';

  @override
  String get condAsthmaCopd => 'الربو / الانسداد الرئوي';

  @override
  String get condThyroidHashimoto => 'الغدة الدرقية / هاشيموتو';

  @override
  String get condMigraine => 'الشقيقة (الصداع النصفي)';

  @override
  String get condHeartCondition => 'أمراض القلب والأوعية';

  @override
  String get condCeliacIbs => 'السيلياك / القولون العصبي';

  @override
  String get condArthritis => 'الروماتيزم / التهاب المفاصل';

  @override
  String get condAnemia => 'فقر الدم';

  @override
  String get condKidneyHealth => 'صحة الكلى';

  @override
  String get condEczemaPsoriasis => 'الأكزيما / الصدفية';

  @override
  String get adminPanelTitle => 'لوحة تحكم الإدارة';

  @override
  String get adminTabStats => 'الإحصاءات';

  @override
  String get adminTabAnnouncements => 'الإعلانات';

  @override
  String get adminTabPromotions => 'الترويج';

  @override
  String get adminTabUsers => 'المستخدمون';

  @override
  String get adminTabReports => 'البلاغات';

  @override
  String get adminStatOnline => 'متصل الآن';

  @override
  String get adminStatMembers => 'الأعضاء';

  @override
  String get adminStatLikes => 'الإعجابات';

  @override
  String get adminStatChats => 'المحادثات';

  @override
  String get adminStatPendingReports => 'بلاغات معلقة';

  @override
  String get adminStatActiveBanners => 'لافتات نشطة';

  @override
  String get adminConditionBreakdown => 'توزيع الحالات المزمنة';

  @override
  String get adminNewAnnouncement => 'إعلان جديد';

  @override
  String get adminNewPromotion => 'بانر / إعلان جديد';

  @override
  String get adminFieldTitle => 'العنوان';

  @override
  String get adminFieldMessage => 'النص / الوصف';

  @override
  String get adminFieldLink => 'رابط URL (اختياري)';

  @override
  String get adminFieldPlacement => 'موضع العرض';

  @override
  String get adminPlacementHome => 'أعلى الرئيسية';

  @override
  String get adminPlacementCommunity => 'أعلى المجتمع';

  @override
  String get adminPlacementProfile => 'أعلى الملف';

  @override
  String get adminTypeInfo => 'إعلان عام';

  @override
  String get adminTypeHealthTip => 'نصيحة صحية';

  @override
  String get adminTypeWarning => 'تنبيه مهم';

  @override
  String get adminTypeCampaign => 'حملة';

  @override
  String get adminSearchUsersHint => 'ابحث بالاسم أو الدولة أو الحالة...';

  @override
  String get adminActionVerify => 'توثيق';

  @override
  String get adminActionUnverify => 'إلغاء التوثيق';

  @override
  String get adminActionSuspend => 'تعليق';

  @override
  String get adminActionUnsuspend => 'تفعيل';

  @override
  String get adminStatusSuspended => 'معلق';

  @override
  String get adminStatusVerified => 'موثق';

  @override
  String get adminReportResolve => 'تم الحل';

  @override
  String get adminReportDismiss => 'تجاهل';

  @override
  String get adminNoReports => 'لا توجد بلاغات حالياً.';

  @override
  String get adminNoAnnouncements => 'لا توجد إعلانات حالياً.';

  @override
  String get adminNoPromotions => 'لا توجد إعلانات ترويجية حالياً.';

  @override
  String get commMusicSectionTitle => 'موسيقى التركيز والهدوء';

  @override
  String get commMusicTitleField => 'اسم المقطع / القائمة (اختياري)';

  @override
  String get commMusicUrlField =>
      'رابط الموسيقى (YouTube، Spotify، SoundCloud)';

  @override
  String get commMusicInvalidUrl =>
      'يرجى إدخال رابط صالح من YouTube أو Spotify أو Apple Music أو SoundCloud.';

  @override
  String get commMusicEmpty => 'لم تتم إضافة موسيقى تركيز بعد.';

  @override
  String get commMusicListenAction => 'استماع';

  @override
  String get commMusicLikeAction => 'إعجاب بالموسيقى';

  @override
  String get commMusicListenersTitle => 'المستمعون للموسيقى';

  @override
  String get commMusicListenersEmpty => 'لم يستمع أحد لهذا المقطع بعد.';

  @override
  String commMusicUniqueListeners(int count) {
    return '$count مستمع';
  }

  @override
  String commMusicTotalPlays(int count) {
    return '$count مرة استماع';
  }

  @override
  String commMusicPlayCountBadge(int count) {
    return '$count×';
  }

  @override
  String get commProfileLikersTitle => 'المعجبون بالملف';

  @override
  String get commProfileLikersEmpty => 'لا توجد إعجابات بالملف بعد.';

  @override
  String get commSocialsSectionTitle => 'حسابات التواصل الاجتماعي';

  @override
  String get commToggleShowSocials => 'إظهار حسابات التواصل الاجتماعي';

  @override
  String get commSocialsHiddenHint => 'مخفي عن الأعضاء الآخرين';

  @override
  String get commSocialsEmpty => 'لم تتم إضافة حسابات تواصل بعد.';

  @override
  String get commPreviewMyProfile => 'معاينة ملفي';

  @override
  String get safetyContentBlocked =>
      'This text contains inappropriate language, insults, or restricted content and cannot be posted.';

  @override
  String get safetyImageBlocked =>
      'This image did not pass safety verification and could not be uploaded.';

  @override
  String get safetyAccountSuspended =>
      'Your community access is temporarily suspended due to safety policy violations.';

  @override
  String get proMenuTitle => 'VisualCheckUp Pro';

  @override
  String get proMenuSubtitle =>
      'Unlimited lab analyses & ad-free health tracking';

  @override
  String get proPaywallTitle => 'Upgrade to VisualCheckUp Pro';

  @override
  String get proPaywallSubtitle =>
      'Unlock unlimited lab report analyses, full health trends, and an ad-free experience.';

  @override
  String get proPlanMonthly => 'Monthly';

  @override
  String get proPlanYearly => 'Yearly';

  @override
  String get proSaveBadge => 'Best Value • Save 42%';

  @override
  String get proPerMonth => '/ month';

  @override
  String get proPerYear => '/ year';

  @override
  String get proBenefitUnlimitedLabs => 'Unlimited blood & lab report analyses';

  @override
  String get proBenefitAiInsights => 'Unlimited AI PDF & photo lab extraction';

  @override
  String get proBenefitAdFree => 'Completely ad-free experience';

  @override
  String get proBenefitDoctorPriority =>
      'Priority verified doctor search & follow-up requests';

  @override
  String get proSubscribeButton => 'Activate VisualCheckUp Pro';

  @override
  String get proRestoreButton => 'Restore Purchases';

  @override
  String get proActiveBadge => 'VisualCheckUp Pro Active';

  @override
  String get proActivatedToast =>
      'VisualCheckUp Pro activated! Unlimited lab analyses unlocked.';

  @override
  String labFreeQuotaBanner(int remaining, int limit) {
    return 'Free Lab Analyses This Month: $remaining / $limit';
  }

  @override
  String get labProUnlimitedBanner =>
      'VisualCheckUp Pro • Unlimited Lab Analyses';

  @override
  String get labLimitReachedTitle => 'Monthly Free Lab Limit Reached';

  @override
  String get labLimitReachedBody =>
      'Free accounts can analyze up to 3 lab reports per month. Upgrade to VisualCheckUp Pro for unlimited analyses.';

  @override
  String get labUpgradeToProBtn => 'Go Pro (Unlimited)';

  @override
  String get doctorSearchTitle => 'البحث عن طبيب حسب البلد';

  @override
  String get doctorSearchSubtitle =>
      'Search licensed doctors by country & specialty for guidance and patient follow-up';

  @override
  String get doctorSearchHomeCta => 'Search Doctors';

  @override
  String get doctorApplyCta => 'تقديم طلب طبيب';

  @override
  String get doctorSearchHint =>
      'Search by doctor name, city, clinic, or specialty...';

  @override
  String get doctorFilterAllSpecialties => 'All Specialties';

  @override
  String get doctorFilterFollowUpOnly => 'Patient Follow-Up Open';

  @override
  String get doctorEmptyResults =>
      'No verified doctors match your selected country or specialty yet.';

  @override
  String get doctorVerifiedBadge => 'Verified Doctor';

  @override
  String get doctorFollowUpBadge => 'Patient Follow-Up';

  @override
  String doctorExperienceYears(int years) {
    return '$years yrs exp.';
  }

  @override
  String get doctorRequestFollowUpBtn => 'Request Follow-Up';

  @override
  String get doctorFollowUpDialogTitle => 'Request Patient Follow-Up';

  @override
  String get doctorFollowUpNoteHint =>
      'Briefly describe your chronic condition or follow-up goal...';

  @override
  String get doctorFollowUpSent =>
      'Your patient follow-up request has been sent to the doctor!';

  @override
  String get doctorApplicationTitle => 'Verified Doctor Application';

  @override
  String get doctorApplicationSubtitle =>
      'Join VisualCheckUp\'s global doctor directory to guide patients and offer structured follow-ups.';

  @override
  String get doctorFieldTitle => 'Medical Title';

  @override
  String get doctorFieldFullName => 'Full Name';

  @override
  String get doctorFieldSpecialty => 'Medical Specialty';

  @override
  String get doctorFieldClinic => 'Hospital / Clinic Name';

  @override
  String get doctorFieldLicense => 'Medical License / Diploma No';

  @override
  String get doctorFieldExperience => 'Years of Experience';

  @override
  String get doctorFieldBio => 'Professional Bio & Clinical Focus';

  @override
  String get doctorToggleFollowUp => 'Accept Patient Follow-Up Requests';

  @override
  String get doctorUploadDocBtn => 'Upload Diploma / License Photo (Optional)';

  @override
  String get doctorPlanSectionTitle => 'Doctor Directory Membership Plan';

  @override
  String get doctorPlanMonthlyTitle => 'Doctor Standard (Monthly)';

  @override
  String get doctorPlanMonthlyDesc =>
      'Verified badge, country & specialty listing, direct patient chat';

  @override
  String get doctorPlanYearlyTitle => 'Doctor Pro + Follow-Up (Yearly)';

  @override
  String get doctorPlanYearlyDesc =>
      'Priority country ranking, structured patient follow-ups, unlimited connections';

  @override
  String get doctorSubmitApplicationBtn => 'Submit Doctor Application';

  @override
  String get doctorApplicationSubmitted =>
      'Your doctor application has been submitted for admin verification!';

  @override
  String get doctorApplicationPendingBadge =>
      'Application Pending Verification';

  @override
  String get adminTabDoctors => 'الأطباء';

  @override
  String get adminApproveDoctor => 'Approve';

  @override
  String get adminRejectDoctor => 'Reject';

  @override
  String get adminNoDoctorApps => 'No doctor applications yet.';

  @override
  String get specInternalMedicine => 'Internal Medicine';

  @override
  String get specCardiology => 'Cardiology';

  @override
  String get specDermatology => 'Dermatology';

  @override
  String get specEndocrinology => 'Endocrinology';

  @override
  String get specNeurology => 'Neurology';

  @override
  String get specOphthalmology => 'Ophthalmology';

  @override
  String get specPediatrics => 'Pediatrics';

  @override
  String get specFamilyMedicine => 'Family Medicine';

  @override
  String get specNutritionDietetics => 'Nutrition & Dietetics';

  @override
  String get specPsychiatry => 'Psychiatry';

  @override
  String get specPulmonology => 'Pulmonology';

  @override
  String get specNephrology => 'Nephrology';

  @override
  String get dailyHealthTipTitle => 'نصيحة اليوم الصحية';

  @override
  String birthdayCardTitle(String name) {
    return 'عيد ميلاد سعيد، $name! 🎉';
  }

  @override
  String get birthdayCardSubtitle => 'نتمنى لك عامًا صحيًا وسعيدًا.';

  @override
  String get commDrawerProfileSubtitle => 'بطاقتك الاجتماعية ومزاجك وإحصائياتك';

  @override
  String get commDrawerCommunitySubtitle =>
      'استكشاف • الحائط • المجموعات • الدردشة';

  @override
  String get commTabWall => 'الحائط';

  @override
  String get commTabGroups => 'المجموعات';

  @override
  String get commEditProfile => 'تعديل الملف';

  @override
  String get commDoneEditing => 'إلغاء';

  @override
  String get commFriendsStat => 'الأصدقاء';

  @override
  String get commAddFriend => 'إضافة صديق';

  @override
  String get commFriendPending => 'تم الإرسال';

  @override
  String get commFriendsConnected => 'أصدقاء';

  @override
  String get commFriendsSheetTitle => 'أصدقاء الصحة';

  @override
  String get commFriendsEmpty => 'لا يوجد أصدقاء بعد. استكشف الأعضاء للتواصل!';

  @override
  String get commMoodSectionTitle => 'مزاج اليوم';

  @override
  String get commMoodEnergetic => 'نشيط';

  @override
  String get commMoodCalm => 'هادئ';

  @override
  String get commMoodGrateful => 'ممتن';

  @override
  String get commMoodFocused => 'مركز';

  @override
  String get commMoodTired => 'متعب';

  @override
  String get commMoodRecovering => 'يتعافى';

  @override
  String get commWallTitle => 'حائط التجارب والأسئلة';

  @override
  String get commWallNewPost => 'نشر تجربة';

  @override
  String get commWallPostTitleHint =>
      'العنوان (مثال: المشي الصباحي وتوازن السكر)';

  @override
  String get commWallPostBodyHint => 'شارك تجربتك أو سؤالك مع المجتمع...';

  @override
  String get commWallPublishBtn => 'نشر';

  @override
  String get commWallDoctorReplyBadge => 'رد طبيب';

  @override
  String get commWallCommentsTitle => 'التعليقات';

  @override
  String get commWallCommentHint => 'اكتب تعليقاً داعماً...';

  @override
  String get commWallEmpty => 'لا توجد منشورات بعد. كن أول من يشارك!';

  @override
  String get commGroupsTitle => 'مجموعات الدعم';

  @override
  String get commGroupsCreate => 'إنشاء مجموعة';

  @override
  String get commGroupsJoin => 'انضمام';

  @override
  String get commGroupsJoined => 'منضم';

  @override
  String get commGroupsOpenChat => 'دردشة المجموعة';

  @override
  String commGroupsMembersCount(int count) {
    return '$count عضو';
  }

  @override
  String get commGroupsNameHint => 'اسم المجموعة';

  @override
  String get commGroupsDescHint => 'وصف المجموعة وموضوعها';

  @override
  String get commGroupsEmpty => 'لا توجد مجموعات لهذا الفلتر.';

  @override
  String get commToggleOnlyFriendsMsg => 'الأصدقاء فقط يمكنهم مراسلتي';

  @override
  String get commOpenCommunityCta => 'المجتمع';

  @override
  String get sfbGoToProfile => 'الذهاب للملف الشخصي';

  @override
  String get sfbMyMessages => 'رسائلي';

  @override
  String get sfbMyFriends => 'أصدقائي';

  @override
  String get sfbSeeAll => 'عرض الكل';

  @override
  String get sfbNewMembersTitle => 'أعضاؤنا الجدد';

  @override
  String get sfbActiveMembersTitle => 'الأعضاء الأكثر نشاطاً';

  @override
  String get sfbLatestPostsTitle => 'أحدث المنشورات';

  @override
  String get sfbViewDetails => 'عرض التفاصيل';

  @override
  String get sfbAdminBadge => 'مشرف';

  @override
  String get sfbAdminConsoleTitle => 'لوحة التحكم السريعة';

  @override
  String get sfbAdminFounderBanner => 'مؤسس المنصة ومدير النظام';

  @override
  String get splashTagline => 'متابعة صحية مدعومة\nبالذكاء الاصطناعي';

  @override
  String get medUsageTab => 'أدويتي';

  @override
  String get medUsageAdd => 'إضافة دواء';

  @override
  String get medUsageEmpty =>
      'سجّل الأدوية التي تستخدمها لمتابعة سبب الاستخدام والكمية اليومية والشهرية.';

  @override
  String get medUsageName => 'اسم الدواء';

  @override
  String get medUsageCondition => 'الحالة / سبب الاستخدام';

  @override
  String get medUsageDose => 'الكمية لكل جرعة';

  @override
  String get medUsageUnit => 'الوحدة (قرص، مل، إلخ)';

  @override
  String get medUsageDosesPerDay => 'عدد المرات يومياً';

  @override
  String get medUsageEdit => 'تعديل الدواء';

  @override
  String get medUsageDelete => 'حذف الدواء';

  @override
  String get medUsageDeleteConfirm =>
      'هل تريد حذف سجل هذا الدواء؟ سيبقى أي منبه مرتبط نشطاً.';

  @override
  String get medUsageDaily => 'الاستخدام اليومي';

  @override
  String get medUsageMonthly => 'الاستخدام الشهري التقديري (30 يوماً)';

  @override
  String get medUsageShareProfile => 'إظهار في ملفي العام بالمجتمع';

  @override
  String get medUsageShareWarning =>
      'يمكن لأي شخص يشاهد ملفك العام رؤية اسم الدواء وسبب الاستخدام والكميات.';

  @override
  String get medUsageSave => 'حفظ الدواء';

  @override
  String get medUsageAlarmLink => 'ربط منبه';

  @override
  String get medUsageChooseAlarm => 'اختيار منبه موجود';

  @override
  String get medUsageNewAlarm => 'إعداد منبه لهذا الدواء';

  @override
  String get medUsageNoAlarm => 'لا يوجد منبه مرتبط';

  @override
  String get medUsageProfileDisclaimer =>
      'تُشارك تفاصيل الأدوية فقط عند تفعيل هذا الخيار.';

  @override
  String get medUsageCalculationDisclaimer =>
      'الكمية الشهرية تقدير لـ 30 يوماً بناءً على جدولك المُدخل، وليست نصيحة طبية أو جرعة موصى بها.';

  @override
  String get medUsageProfileMissing =>
      'أنشئ ملفك في المجتمع أولاً قبل مشاركة تفاصيل الأدوية.';

  @override
  String get medUsageSaved => 'تم حفظ سجل الدواء';

  @override
  String get medUsageAlarmSaved => 'تم إنشاء المنبه اليومي وربطه';

  @override
  String get medUsageInvalidInput => 'أدخل اسم الدواء وكمية صالحة.';

  @override
  String get medUsageActive => 'قيد الاستخدام';

  @override
  String get medLeafletFind => 'البحث عن النشرة وشرحها (Pro)';

  @override
  String get medLeafletReviewTitle => 'ملخص نشرة الدواء';

  @override
  String get medLeafletProRequired => 'تتطلب هذه الميزة اشتراك Pro نشطاً.';

  @override
  String get medLeafletNoResults =>
      'لم يتم العثور على نشرة DailyMed مطابقة لهذا الاسم.';

  @override
  String get medLeafletSelect => 'اختر الدواء والشكل الصيدلاني المطابق';

  @override
  String get medLeafletPublished => 'تاريخ النشرة';

  @override
  String get medLeafletSource => 'عرض نشرة DailyMed الرسمية';

  @override
  String get medLeafletDisclaimer =>
      'هذا الملخص بالذكاء الاصطناعي لأغراض إعلامية فقط وليس استشارة طبية. DailyMed مصدر أمريكي وقد يختلف عن النشرة المرفقة مع دوائك. يُرسل اسم الدواء إلى DailyMed للبحث وتُعالج النشرة بالذكاء الاصطناعي للتلخيص. استشر الصيدلي أو الطبيب قبل تغيير العلاج.';

  @override
  String get medLeafletFailed =>
      'تعذر جلب النشرة أو شرحها. تحقق من اتصالك وحاول مجدداً.';

  @override
  String get medLeafletOpenFailed => 'تعذر فتح المصدر الرسمي.';

  @override
  String get offlineInternetWarning =>
      'لا يوجد اتصال بالإنترنت. تسجيل الدخول والذكاء الاصطناعي والميزات عبر الإنترنت تتطلب اتصالاً؛ سيزول هذا التنبيه عند عودة الاتصال.';

  @override
  String get contestMenuResults => 'نتائج المسابقات';

  @override
  String get contestAdminTab => 'المسابقات';

  @override
  String get contestAdminTitle => 'إدارة المسابقات';

  @override
  String get contestTabActiveOrCreate => 'نشر والنشطة';

  @override
  String get contestTabPast => 'المسابقات السابقة';

  @override
  String get contestDefaultTitle => 'مسابقة';

  @override
  String get contestLiveStarted => 'بدأت المسابقة!';

  @override
  String get contestJoinNow => 'شارك الآن';

  @override
  String get contestLater => 'لاحقاً';

  @override
  String get contestLiveBadge => 'مسابقة مباشرة';

  @override
  String get contestTypeFirstClick => 'النقر السريع';

  @override
  String get contestTypeDartThrow => 'رمي السهام';

  @override
  String get contestTypePassword => 'كلمة السر / لغز';

  @override
  String get contestTypeInteraction => 'تفاعل سريع';

  @override
  String contestCatchTarget(int count) {
    return 'اصطده $count مرات!';
  }

  @override
  String contestRemainingCount(int count) {
    return 'المتبقي: $count';
  }

  @override
  String get contestDartTitle => 'رمي السهام';

  @override
  String contestRemainingAttempts(int count) {
    return 'المحاولات المتبقية: $count';
  }

  @override
  String contestTotalScore(int score) {
    return 'مجموع النقاط: $score';
  }

  @override
  String contestLastThrowScore(int score) {
    return 'آخر رمية: $score نقطة';
  }

  @override
  String get contestThrowDartBtn => 'ارمِ السهم';

  @override
  String contestScoreToast(int score) {
    return 'النتيجة: $score نقطة!';
  }

  @override
  String get contestClueHeader => 'تلميح / سؤال';

  @override
  String contestKeywordLabel(String word) {
    return 'الكلمة المفتاحية: $word';
  }

  @override
  String get contestEnterAnswerPrompt => 'أدخل كلمة السر أو الإجابة الصحيحة';

  @override
  String get contestAnswerHint => 'اكتب إجابتك هنا...';

  @override
  String get contestSubmitAnswerBtn => 'إرسال الإجابة';

  @override
  String get contestWrongAnswer => 'إجابة خاطئة! تحقق وحاول مرة أخرى.';

  @override
  String get contestAttentionHeader => 'انتبه!';

  @override
  String get contestInteractionDefaultDesc => 'بدأت مسابقة تفاعلية!';

  @override
  String get contestInteractionDefaultBtn => 'أنا هنا!';

  @override
  String get contestTapNowHint => 'اضغط فوراً لحجز مكانك!';

  @override
  String get contestResultTitle => 'نتيجة المسابقة';

  @override
  String get contestCongratsTitle => 'تهانينا!';

  @override
  String contestYourScore(int score) {
    return 'نقاطك: $score نقطة';
  }

  @override
  String contestPointsUnit(int score) {
    return '$score نقطة';
  }

  @override
  String contestRankWinnerBanner(int rank) {
    return 'رائع! حصلت على المركز #$rank بين الفائزين!';
  }

  @override
  String contestRankParticipantBanner(int rank) {
    return 'ترتيبك: #$rank. تم تسجيل مشاركتك.';
  }

  @override
  String get contestLiveLeaderboard => 'لوحة الصدارة المباشرة:';

  @override
  String get contestBackToHomeBtn => 'تم / العودة للرئيسية';

  @override
  String get contestFullTitle => 'للأسف...';

  @override
  String get contestFullBody =>
      'اكتمل العدد أو انتهت المسابقة.\nكن أسرع في المرة القادمة!';

  @override
  String get contestGoBackBtn => 'رجوع';

  @override
  String get contestLoginRequired => 'يرجى تسجيل الدخول للمشاركة في المسابقة.';

  @override
  String get contestNoResultsYet => 'لا توجد نتائج مسابقات بعد.';

  @override
  String get contestNoCompletedYet => 'لا توجد مسابقات مكتملة بعد.';

  @override
  String get contestTop5Winners => 'أفضل 5 فائزين';

  @override
  String get contestNoWinnersFound => 'لم يتم العثور على فائزين.';

  @override
  String get contestWinnerBadge => 'فائز';

  @override
  String contestParticipantsCount(int count) {
    return '$count مشارك';
  }

  @override
  String contestQuotaProgress(int current, int target) {
    return 'المشاركة: $current / $target';
  }

  @override
  String contestResultsSuffix(String title) {
    return 'نتائج $title';
  }

  @override
  String get contestActiveCardLabel => 'مسابقة نشطة';

  @override
  String get contestStopBtn => 'إيقاف / إنهاء المسابقة';

  @override
  String get contestParticipantsHeader => 'المشاركون';

  @override
  String get contestNoParticipantsYet => 'لم يشارك أحد بعد.';

  @override
  String get contestFieldTitle => 'عنوان المسابقة';

  @override
  String get contestFieldDescription => 'الوصف / التلميح';

  @override
  String get contestFieldType => 'نوع المسابقة';

  @override
  String get contestFieldLimit => 'حد المشاركين';

  @override
  String get contestFieldItemsCount => 'عدد النقرات / محاولات السهام';

  @override
  String get contestFieldIcon => 'أيقونة الهدف';

  @override
  String get contestFieldKeyword => 'كلمة مفتاحية (اختياري)';

  @override
  String get contestFieldCorrectAnswer => 'الإجابة / كلمة السر الصحيحة';

  @override
  String get contestFieldEmoji => 'إيموجي';

  @override
  String get contestFieldButtonText => 'نص الزر';

  @override
  String get contestStartLabel => 'البداية';

  @override
  String get contestEndLabel => 'النهاية';

  @override
  String get contestStartImmediate => 'فوري';

  @override
  String get contestEndUnlimited => 'بدون حد زمني';

  @override
  String get contestPublishBtn => 'نشر المسابقة';

  @override
  String get contestPublishedToast => 'تم نشر المسابقة!';

  @override
  String get contestStoppedToast => 'تم إنهاء المسابقة.';

  @override
  String get contestStatusLive => 'مباشر';

  @override
  String get contestStatusPaused => 'متوقف';

  @override
  String get contestToggleLiveToast => 'المسابقة متاحة الآن!';

  @override
  String get contestTogglePausedToast => 'تم إيقاف المسابقة مؤقتاً.';

  @override
  String get contestShowOnHome => 'عرض النتائج في الرئيسية';

  @override
  String get contestTestToolsTitle => 'مسابقات اختبار سريعة';

  @override
  String get contestTestDart => 'سهام سريعة';

  @override
  String get contestTestClick => 'نقر سريع';

  @override
  String get contestTestInteraction => 'تفاعل';

  @override
  String get contestClearAllBtn => 'حذف جميع المسابقات';

  @override
  String get contestClearAllTitle => 'حذف جميع المسابقات';

  @override
  String get contestClearAllBody =>
      'سيتم حذف جميع المسابقات النشطة والسابقة نهائياً. هل أنت متأكد؟';

  @override
  String get contestFillRequired =>
      'يرجى إدخال العنوان والوصف وحد مشاركين صالح.';

  @override
  String get contestEnterCorrectAnswerErr => 'يرجى إدخال الإجابة الصحيحة.';

  @override
  String get contestDeleteConfirm => 'حذف هذه المسابقة؟';

  @override
  String get contestAnonymousUser => 'عضو';

  @override
  String get contestPublishPopupBtn => 'نشر كإعلان منبثق';

  @override
  String get contestPublishedAsPopupToast =>
      'تم نشر نتائج المسابقة كإعلان منبثق!';

  @override
  String get contestAddHomeCardBtn => 'إضافة كبطاقة بالرئيسية';

  @override
  String get contestRemoveHomeCardBtn => 'إزالة البطاقة من الرئيسية';

  @override
  String get contestHomeCardAddedToast =>
      'تمت إضافة نتائج المسابقة كبطاقة في الصفحة الرئيسية.';

  @override
  String get contestHomeCardRemovedToast =>
      'تمت إزالة بطاقة نتائج المسابقة من الرئيسية.';

  @override
  String get voiceReadAloudBtn => 'قراءة صوتية';

  @override
  String get voiceStopReadingBtn => 'إيقاف';

  @override
  String get voiceReadProTitle => 'القراءة الصوتية Pro';

  @override
  String get voiceReadProBody =>
      'الاستماع إلى نتائج الفحص وملخصات نشرات الأدوية وتقارير المختبر مخصص لأعضاء VisualCheckUp Pro فقط. قم بالترقية إلى Pro للاستماع بضغطة واحدة.';

  @override
  String get voiceReadProUpgradeBtn => 'الترقية إلى Pro';

  @override
  String get voiceReadUnavailableMsg =>
      'تعذّر بدء القراءة الصوتية على هذا الجهاز.';

  @override
  String get menuAbout => 'من نحن';

  @override
  String get aboutSubtitle => 'مساعد التوعية الصحية الشخصية والمتابعة';

  @override
  String get aboutContactEmailLabel => 'بريد التواصل والدعم';

  @override
  String get aboutWebsiteLabel => 'الموقع الرسمي';

  @override
  String get aboutDeveloperLabel => 'المطور';

  @override
  String get aboutVersionLabel => 'الإصدار';

  @override
  String get aboutEmailCopied => 'تم نسخ عنوان البريد الإلكتروني';

  @override
  String get loginTermsReadFullEula => 'شروط الاستخدام الكاملة (EULA)';
}
