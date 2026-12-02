import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:visualcheckup/app.dart';
import 'package:visualcheckup/features/auth/domain/auth_user.dart';

void main() {
  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({
      'visualcheckup_disclaimer_v1': true,
    });
  });

  Widget buildApp({required Future<bool> Function() internetChecker}) {
    return VisualCheckUpApp(
      initialUser: const AuthUser(
        id: 'guest',
        displayName: 'Test',
        provider: AuthProviderType.guest,
      ),
      showSplash: false,
      autoShowFeatureWizard: false,
      internetChecker: internetChecker,
    );
  }

  group('Offline Connection Toast', () {
    testWidgets(
      'displays sleek non-red bottom floating toast on offline startup and allows manual dismiss',
      (tester) async {
        tester.platformDispatcher.localesTestValue = const [Locale('tr')];
        addTearDown(tester.platformDispatcher.clearLocalesTestValue);

        await tester.pumpWidget(buildApp(internetChecker: () async => false));
        await tester.pumpAndSettle();

        final toastFinder = find.byKey(const Key('offline_connection_toast'));
        expect(toastFinder, findsOneWidget);

        // Must have a Material ancestor so text never renders with debug yellow underline
        expect(
          find.ancestor(
            of: find.byKey(const Key('offline_toast_dismiss_button')),
            matching: find.byType(Material),
          ),
          findsWidgets,
        );

        final opacityWidget = tester.widget<AnimatedOpacity>(
          find.descendant(
            of: toastFinder,
            matching: find.byType(AnimatedOpacity),
          ),
        );
        expect(opacityWidget.opacity, 1.0);

        // Toast is positioned near bottom (not a top full-screen banner)
        final toastRect = tester.getRect(toastFinder);
        expect(toastRect.top, greaterThan(300.0));
        expect(toastRect.height, lessThan(120.0));

        // Dismiss button hides the toast smoothly
        await tester.tap(find.byKey(const Key('offline_toast_dismiss_button')));
        await tester.pumpAndSettle();

        final hiddenOpacity = tester.widget<AnimatedOpacity>(
          find.descendant(
            of: toastFinder,
            matching: find.byType(AnimatedOpacity),
          ),
        );
        expect(hiddenOpacity.opacity, 0.0);
      },
    );

    testWidgets(
      'auto-dismisses after ~4.5 seconds and stays hidden while still offline',
      (tester) async {
        tester.platformDispatcher.localesTestValue = const [Locale('tr')];
        addTearDown(tester.platformDispatcher.clearLocalesTestValue);

        await tester.pumpWidget(buildApp(internetChecker: () async => false));
        await tester.pumpAndSettle();

        final toastFinder = find.byKey(const Key('offline_connection_toast'));
        expect(
          tester
              .widget<AnimatedOpacity>(
                find.descendant(
                  of: toastFinder,
                  matching: find.byType(AnimatedOpacity),
                ),
              )
              .opacity,
          1.0,
        );

        // Advance past auto-dismiss timer (4.5s) + fade duration
        await tester.pump(const Duration(seconds: 5));
        await tester.pumpAndSettle();

        expect(
          tester
              .widget<AnimatedOpacity>(
                find.descendant(
                  of: toastFinder,
                  matching: find.byType(AnimatedOpacity),
                ),
              )
              .opacity,
          0.0,
        );

        // Periodic poll while still offline does not re-pop the dismissed toast
        await tester.pump(const Duration(seconds: 50));
        await tester.pumpAndSettle();
        expect(
          tester
              .widget<AnimatedOpacity>(
                find.descendant(
                  of: toastFinder,
                  matching: find.byType(AnimatedOpacity),
                ),
              )
              .opacity,
          0.0,
        );
      },
    );
  });
}
