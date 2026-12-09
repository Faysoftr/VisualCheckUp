import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:visualcheckup/app.dart';
import 'package:visualcheckup/features/auth/data/auth_service.dart';
import 'package:visualcheckup/features/auth/data/firebase_social_auth_adapter.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  FlutterError.onError = (details) {
    FlutterError.presentError(details);
    try {
      FirebaseCrashlytics.instance.recordFlutterFatalError(details);
    } catch (_) {}
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    try {
      FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
    } catch (_) {}
    return true;
  };

  // Initialize Firebase asynchronously with a safety timeout so it never blocks
  // runApp or causes the native splash screen to hang/freeze.
  unawaited(
    Firebase.initializeApp()
        .timeout(const Duration(seconds: 8))
        .then<void>(
          (_) {},
          onError: (Object error, StackTrace stackTrace) {
            debugPrint('Firebase initialization skipped/failed: $error');
          },
        ),
  );

  runApp(
    ProviderScope(
      child: VisualCheckUpApp(
        authService: LocalAuthService(
          socialAdapter: FirebaseSocialAuthAdapter(
            serverClientId:
                '913513035294-j15rpm5rsldng6rm60gse2cf660ighmb.apps.googleusercontent.com',
            iosClientId:
                '913513035294-j8khu3gljmh61fe5kbup2b1jkbt2u9ab.apps.googleusercontent.com',
          ),
        ),
      ),
    ),
  );
}
