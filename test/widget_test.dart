import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:visualcheckup/app.dart';
import 'package:visualcheckup/core/l10n/locale_controller.dart';
import 'package:visualcheckup/features/auth/domain/auth_user.dart';
import 'package:visualcheckup/features/sobriety/data/sobriety_repository.dart';
import 'package:visualcheckup/features/sobriety/domain/sobriety_models.dart';

void main() {
  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
  });

  testWidgets('Home flame follows the smoking tracker only', (tester) async {
    tester.platformDispatcher.localesTestValue = const [Locale('tr')];
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);
    SharedPreferences.setMockInitialValues({
      'visualcheckup_disclaimer_v1': true,
    });
    final repo = SobrietyRepository();
    await repo.saveState(
      SobrietyState(
        alcoholQuitAt: DateTime.now().subtract(const Duration(days: 8)),
      ),
    );
    await tester.pumpWidget(
      const VisualCheckUpApp(
        initialUser: AuthUser(
          id: 'guest',
          displayName: 'Guest',
          provider: AuthProviderType.guest,
        ),
        showSplash: false,
        autoShowFeatureWizard: false,
      ),
    );
    await tester.pumpAndSettle();

    final badge = find.byKey(const Key('home_smoking_streak'));
    expect(badge, findsNothing);

    await repo.saveState(
      SobrietyState(
        smokeQuitAt: DateTime.now().subtract(
          const Duration(days: 2, hours: 1),
        ),
        alcoholQuitAt: DateTime.now().subtract(const Duration(days: 8)),
      ),
    );
    await tester.pumpAndSettle();
    expect(badge, findsOneWidget);
    expect(
      find.descendant(of: badge, matching: find.text('3 Gün')),
      findsOneWidget,
    );

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(
      const VisualCheckUpApp(
        initialUser: AuthUser(
          id: 'guest',
          displayName: 'Guest',
          provider: AuthProviderType.guest,
        ),
        showSplash: false,
        autoShowFeatureWizard: false,
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.descendant(of: badge, matching: find.text('3 Gün')),
      findsOneWidget,
    );

    await repo.saveState(
      SobrietyState(
        alcoholQuitAt: DateTime.now().subtract(const Duration(days: 8)),
      ),
    );
    await tester.pumpAndSettle();
    expect(badge, findsNothing);
  });

  testWidgets(
    'SplashScreen dynamically localizes tagline by phone locale and selected app language',
    (tester) async {
      SharedPreferences.setMockInitialValues({});

      // 1. Phone system language = English -> "AI-Powered\nHealth Tracking"
      tester.platformDispatcher.localesTestValue = const [Locale('en')];
      addTearDown(tester.platformDispatcher.clearLocalesTestValue);

      await tester.pumpWidget(const VisualCheckUpApp(showSplash: true));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byKey(const Key('splash_tagline_text')), findsOneWidget);
      expect(find.text('AI-Powered\nHealth Tracking'), findsOneWidget);

      // Finish splash timer cleanly
      await tester.pump(const Duration(milliseconds: 2500));
      await tester.pumpAndSettle();

      // 2. App-selected language = German overrides English phone locale
      final deController = LocaleController(const Locale('de'));
      addTearDown(deController.dispose);
      await tester.pumpWidget(
        VisualCheckUpApp(
          key: const ValueKey('de_app'),
          localeController: deController,
          showSplash: true,
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('KI-gestützte\nGesundheitsverfolgung'), findsOneWidget);

      await tester.pump(const Duration(milliseconds: 2500));
      await tester.pumpAndSettle();
    },
  );

  testWidgets(
    'VisualCheckUpApp boots to login, enters home screen with 7 categories, and opens skin module',
    (tester) async {
      tester.platformDispatcher.localesTestValue = const [Locale('tr')];
      addTearDown(tester.platformDispatcher.clearLocalesTestValue);
      SharedPreferences.setMockInitialValues({
        'visualcheckup_disclaimer_v1': true,
      });

      await tester.pumpWidget(const VisualCheckUpApp());
      await tester.pumpAndSettle();

      // Login screen shows Apple, Google, Guest options and mandatory terms checkbox.
      expect(find.text('Apple ile Devam Et'), findsOneWidget);
      expect(find.text('Google ile Devam Et'), findsOneWidget);
      expect(find.text('Misafir Olarak Devam Et'), findsOneWidget);
      expect(find.byKey(const Key('login_terms_checkbox')), findsOneWidget);

      // Attempting sign-in before accepting terms stays on LoginScreen.
      await tester.ensureVisible(find.text('Misafir Olarak Devam Et'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Misafir Olarak Devam Et'));
      await tester.pumpAndSettle();
      expect(find.text('Misafir Olarak Devam Et'), findsOneWidget);

      // Accept mandatory Terms of Use & Medical Notice, then enter as Guest.
      await tester.ensureVisible(find.byKey(const Key('login_terms_checkbox')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('login_terms_checkbox')));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Misafir Olarak Devam Et'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Misafir Olarak Devam Et'));
      await tester.pumpAndSettle();

      expect(find.text('VisualCheckUp'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('Göz (Sklera)'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Göz (Sklera)'), findsOneWidget);
      expect(find.text('Tırnak'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('Dil'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Dil'), findsOneWidget);
      expect(find.text('Yüz & Cilt'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('Dışkı Rengi'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Cilt Hastalıkları'), findsOneWidget);
      expect(find.text('İdrar Rengi'), findsOneWidget);
      expect(find.text('Dışkı Rengi'), findsOneWidget);

      await tester.ensureVisible(find.text('Cilt Hastalıkları'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cilt Hastalıkları'));
      await tester.pumpAndSettle();

      // CategoryHubScreen opens first with Start New Scan + Past Scans table.
      expect(find.text('Yeni Tarama Başlat'), findsOneWidget);
      await tester.tap(find.text('Yeni Tarama Başlat'));
      await tester.pumpAndSettle();

      expect(find.text('Cilt Hastalıkları Ön Kontrol'), findsOneWidget);
      expect(find.text('Ben & Cilt Kanseri Risk'), findsOneWidget);
      expect(find.text('Siğil Ön Kontrol'), findsOneWidget);
      expect(find.text('Morluk Takibi'), findsOneWidget);
      expect(find.text('Yüz Lekesi'), findsOneWidget);

      final skinListScrollable = find
          .descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          )
          .first;
      await tester.scrollUntilVisible(
        find.text('Kamera ile Cilt Kontrolünü Başlat'),
        300,
        scrollable: skinListScrollable,
      );
      expect(find.text('Benler İçin ABCDE Kontrol Rehberi'), findsOneWidget);
      expect(find.text('Kamera ile Cilt Kontrolünü Başlat'), findsOneWidget);
    },
  );
}
