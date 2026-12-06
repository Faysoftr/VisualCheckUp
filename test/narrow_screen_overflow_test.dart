import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:visualcheckup/app.dart';
import 'package:visualcheckup/core/ads/rewarded_ad_service.dart';
import 'package:visualcheckup/features/admin/data/admin_repository.dart';
import 'package:visualcheckup/features/admin/domain/admin_models.dart';
import 'package:visualcheckup/features/admin/presentation/screens/admin_panel_screen.dart';
import 'package:visualcheckup/features/auth/domain/auth_user.dart';
import 'package:visualcheckup/features/community/data/community_image_upload_service.dart';
import 'package:visualcheckup/features/community/data/health_community_repository.dart';
import 'package:visualcheckup/features/contests/data/contest_repository.dart';
import 'package:visualcheckup/features/diet/data/ai_meal_calorie_analyzer.dart';
import 'package:visualcheckup/features/diet/data/diet_repository.dart';
import 'package:visualcheckup/features/diet/presentation/screens/diet_hub_screen.dart';
import 'package:visualcheckup/features/doctors/data/doctor_repository.dart';
import 'package:visualcheckup/features/growth/data/growth_repository.dart';
import 'package:visualcheckup/features/growth/domain/growth_models.dart';
import 'package:visualcheckup/features/growth/presentation/screens/growth_bmi_screen.dart';
import 'package:visualcheckup/features/labs_vitals/data/gemini_lab_report_extractor.dart';
import 'package:visualcheckup/features/labs_vitals/data/lab_document_picker.dart';
import 'package:visualcheckup/features/labs_vitals/data/labs_vitals_repository.dart';
import 'package:visualcheckup/features/labs_vitals/presentation/screens/lab_reports_screen.dart';
import 'package:visualcheckup/l10n/generated/app_localizations.dart';

Widget _wrapNarrow(Widget child, {double textScale = 1.0}) {
  return MaterialApp(
    locale: const Locale('tr'),
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    builder: (context, w) => MediaQuery(
      data: MediaQuery.of(context).copyWith(
        textScaler: TextScaler.linear(textScale),
      ),
      child: w!,
    ),
    home: child,
  );
}

Uint8List _samplePlateJpeg() {
  final image = img.Image(width: 40, height: 40);
  return Uint8List.fromList(img.encodeJpg(image, quality: 80));
}

class _FakeLabPicker implements LabDocumentPicker {
  @override
  Future<PickedLabDocument?> pickCameraPhoto() async => null;

  @override
  Future<PickedLabDocument?> pickPdfOrImage() async => PickedLabDocument(
        fileName: 'kan_tahlili_foto.jpg',
        mimeType: 'image/jpeg',
        bytes: Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xE0]),
      );
}

class _FakeLabAi implements LabDocumentAiExtractor {
  @override
  bool get isAvailable => true;

  @override
  Future<AiLabExtractionResult> extractFromDocument(
    PickedLabDocument document,
  ) async =>
      const AiLabExtractionResult(items: []);
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({
      'visualcheckup_disclaimer_v1': true,
    });
  });

  void configure360Viewport(WidgetTester tester) {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
  }

  testWidgets('GrowthBmiScreen has zero overflows at 360x640', (tester) async {
    configure360Viewport(tester);
    final repo = GrowthRepository();
    await repo.saveAdultMeasurement(
      AdultBodyMeasurement(
        id: 'a1',
        recordedAt: DateTime(2026, 12, 1),
        heightCm: 175,
        weightKg: 74.5,
      ),
    );
    await repo.saveChild(
      ChildProfile(
        id: 'c1',
        name: 'Zeynep Nur',
        birthDate: DateTime(2021, 5, 10),
        gender: ChildGender.girl,
      ),
    );
    await repo.saveChildMeasurement(
      ChildGrowthMeasurement(
        id: 'cg1',
        childId: 'c1',
        recordedAt: DateTime(2026, 12, 1),
        heightCm: 112,
        weightKg: 19.4,
      ),
    );

    await tester.pumpWidget(
      _wrapNarrow(GrowthBmiScreen(repository: repo), textScale: 1.15),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Çocuklarım'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await tester.tap(find.byKey(const Key('edit_child_button')));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('DietHubScreen & rewarded/quota sheets have zero overflows at 360x640', (
    tester,
  ) async {
    configure360Viewport(tester);
    final repo = DietRepository(profileId: 'narrow_diet');
    final rewarded = RewardedAiUnlockService(
      adminRepository: AdminRepository(useFirebase: false),
      adPresenter: ({
        required String adUnitId,
        required RewardedAiPurpose purpose,
        String? userId,
      }) async =>
          false,
    );

    await tester.pumpWidget(
      _wrapNarrow(
        DietHubScreen(
          repository: repo,
          calorieAnalyzer: const LocalMealCalorieEstimator(),
          platePhotoPicker: (_) async => _samplePlateJpeg(),
          rewardedAdService: rewarded,
          userEmail: 'free@example.com',
          initialTabIndex: 3,
        ),
        textScale: 1.15,
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    final cameraBtn = find.byKey(const Key('diet_snap_plate_camera_button'));
    await tester.ensureVisible(cameraBtn);
    await tester.pumpAndSettle();
    await tester.tap(cameraBtn);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    final localEstBtn =
        find.byKey(const Key('diet_use_local_estimate_button'));
    await tester.ensureVisible(localEstBtn);
    await tester.pumpAndSettle();
    await tester.tap(localEstBtn);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('LabReportsScreen & rewarded dialog have zero overflows at 360x640', (
    tester,
  ) async {
    configure360Viewport(tester);
    final repo = LabsVitalsRepository();
    final rewarded = RewardedAiUnlockService(
      adminRepository: AdminRepository(useFirebase: false),
      adPresenter: ({
        required String adUnitId,
        required RewardedAiPurpose purpose,
        String? userId,
      }) async =>
          false,
    );

    await tester.pumpWidget(
      _wrapNarrow(
        LabReportsScreen(
          repository: repo,
          documentPicker: _FakeLabPicker(),
          aiExtractor: _FakeLabAi(),
          rewardedAdService: rewarded,
        ),
        textScale: 1.15,
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Rapor / Kan Testi Ekle'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('PDF veya JPG Yükle'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('AdminPanelScreen Promotions tab & sheet have zero overflows at 360x640', (
    tester,
  ) async {
    configure360Viewport(tester);
    final adminRepo = AdminRepository(
      useFirebase: false,
      communityRepository: HealthCommunityRepository(useFirebase: false),
    );
    await adminRepo.savePromotion(
      HealthPromotion(
        id: 'p_narrow_1',
        title: 'Çok Uzun Ödüllü Reklam Başlığı Testi',
        subtitle: 'Diyet & Tabak Kalori Üstü',
        placement: PromotionPlacement.rewardedAiUnlock,
        format: PromotionFormat.adMobRewarded,
        isActive: true,
        createdAt: DateTime(2026, 12, 6),
      ),
    );

    await tester.pumpWidget(
      _wrapNarrow(
        AdminPanelScreen(
          repository: adminRepo,
          doctorRepository: DoctorRepository(useFirebase: false),
          contestRepository: ContestRepository(useFirebase: false),
          uploadService: MockCommunityImageUploadService(),
          initialTabIndex: 2,
        ),
        textScale: 1.15,
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    final addPromoBtn = find.byKey(const Key('admin_add_promo_button'));
    final promoScrollable = find
        .ancestor(
          of: find.byKey(const Key('admin_ad_network_summary_card')),
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.scrollUntilVisible(
      addPromoBtn,
      200,
      scrollable: promoScrollable,
    );
    await tester.pumpAndSettle();
    await tester.tap(addPromoBtn);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('HomeScreen has zero overflows at 360x640', (tester) async {
    configure360Viewport(tester);
    tester.platformDispatcher.localesTestValue = const [Locale('tr')];
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);

    await tester.pumpWidget(
      VisualCheckUpApp(
        labsVitalsRepository: LabsVitalsRepository(),
        initialUser: const AuthUser(
          id: 'u1',
          displayName: 'Test Kullanıcı',
          email: 'test@example.com',
          provider: AuthProviderType.google,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
