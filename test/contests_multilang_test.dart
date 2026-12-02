import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:visualcheckup/core/theme/theme_controller.dart';
import 'package:visualcheckup/features/admin/data/admin_repository.dart';
import 'package:visualcheckup/features/admin/presentation/screens/admin_panel_screen.dart';
import 'package:visualcheckup/features/admin/presentation/widgets/global_announcement_and_promo_banners.dart';
import 'package:visualcheckup/features/auth/domain/auth_user.dart';
import 'package:visualcheckup/features/checkup/data/color_health_analyzer.dart';
import 'package:visualcheckup/features/checkup/data/history_repository.dart';
import 'package:visualcheckup/features/checkup/presentation/screens/home_screen.dart';
import 'package:visualcheckup/features/checkup/presentation/widgets/home_social_showcase.dart';
import 'package:visualcheckup/features/contests/data/contest_repository.dart';
import 'package:visualcheckup/features/contests/domain/contest_models.dart';
import 'package:visualcheckup/features/contests/presentation/screens/contest_gameplay_screen.dart';
import 'package:visualcheckup/features/contests/presentation/screens/contest_history_screen.dart';
import 'package:visualcheckup/features/contests/presentation/widgets/admin_contests_tab.dart';
import 'package:visualcheckup/features/contests/presentation/widgets/dart_board_painter.dart';
import 'package:visualcheckup/features/contests/presentation/widgets/home_contest_widgets.dart';
import 'package:visualcheckup/l10n/generated/app_localizations.dart';

Widget _wrapLocalized(Widget child, {Locale locale = const Locale('tr')}) {
  return MaterialApp(
    locale: locale,
    localizationsDelegates: const [
      AppLocalizations.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    supportedLocales: AppLocalizations.supportedLocales,
    home: child,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Contest Domain, Scoring & Repository Lifecycle', () {
    test('DartBoardPainter scoring and Turkish answer normalization work accurately', () {
      expect(DartBoardPainter.scoreForNormalizedPoint(0.5, 0.5), 50); // inner bull
      expect(DartBoardPainter.scoreForNormalizedPoint(0.56, 0.5), 25); // outer bull
      expect(DartBoardPainter.scoreForNormalizedPoint(0.01, 0.01), 0); // miss
      expect(DartBoardPainter.scoreForNormalizedPoint(0.5, 0.30), 20); // top 20 single

      expect(
        normalizeContestAnswer('  İSTANBUL   ÇİÇEĞİ  '),
        normalizeContestAnswer('istanbul çiçeği'),
      );
    });

    test('ContestRepository publishes, enforces quota auto-close, sorts leaderboard, and toggles status', () async {
      final repo = ContestRepository(useFirebase: false);

      final c1 = await repo.publishContest(
        ContestModel(
          id: 'c_first',
          title: 'First Contest',
          description: 'Desc',
          type: ContestType.dartThrow,
          isEnabled: true,
          targetCount: 2,
          itemsCount: 3,
          publishTime: DateTime(2026, 12, 1, 10),
        ),
      );
      expect(c1.isEnabled, isTrue);

      // Join two users with different Dart scores -> auto-closes at targetCount=2
      final j1 = await repo.joinContest(
        contestId: c1.id,
        userId: 'u1',
        userName: 'Ali',
        score: 75,
      );
      expect(j1.outcome, ContestJoinOutcome.joined);

      // Duplicate join is idempotent
      final dup = await repo.joinContest(
        contestId: c1.id,
        userId: 'u1',
        userName: 'Ali',
        score: 99,
      );
      expect(dup.outcome, ContestJoinOutcome.alreadyJoined);
      expect(dup.savedScore, 75);

      final j2 = await repo.joinContest(
        contestId: c1.id,
        userId: 'u2',
        userName: 'Ayşe',
        score: 120,
      );
      expect(j2.outcome, ContestJoinOutcome.joined);

      // Third user should see fullOrClosed because quota=2 was reached
      final j3 = await repo.joinContest(
        contestId: c1.id,
        userId: 'u3',
        userName: 'Mehmet',
        score: 150,
      );
      expect(j3.outcome, ContestJoinOutcome.fullOrClosed);

      // Leaderboard ranks highest score first
      final board = await repo.loadParticipants(c1.id);
      expect(board.map((p) => p.userName).toList(), ['Ayşe', 'Ali']);

      // Toggle showResultsOnHome
      await repo.toggleShowResultsOnHome(c1.id, true);
      final homeResults = await repo.loadHomeResultContests();
      expect(homeResults.length, 1);
      expect(homeResults.first.id, c1.id);
    });
  });

  group('Contest Gameplay, Admin Panel & 15-Language UI Flows', () {
    const testUser = AuthUser(
      id: 'user_42',
      displayName: 'Zeynep',
      email: 'zeynep@example.com',
      provider: AuthProviderType.google,
    );

    testWidgets('Interaction & Password gameplay record participation and display leaderboard', (tester) async {
      final repo = ContestRepository(useFirebase: false);
      final interactionContest = await repo.publishContest(
        ContestModel(
          id: 'c_inter',
          title: 'Sağlık Yoklaması',
          description: 'İlk 5 kişiden biri ol!',
          type: ContestType.interaction,
          isEnabled: true,
          targetCount: 5,
          interactionEmoji: '💧',
          interactionText: 'Burdayım!',
          publishTime: DateTime.now(),
        ),
      );

      await tester.pumpWidget(
        _wrapLocalized(
          ContestGameplayScreen(
            contest: interactionContest,
            currentUser: testUser,
            repository: repo,
          ),
          locale: const Locale('tr'),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('contest_interaction_join_btn')));
      await tester.pumpAndSettle();

      expect(find.textContaining('TEBRİKLER!'), findsOneWidget);
      expect(find.text('Zeynep'), findsOneWidget);

      // Password mode test in English
      final pwdContest = await repo.publishContest(
        ContestModel(
          id: 'c_pwd',
          title: 'Wellness Riddle',
          description: 'Essential daily drink?',
          type: ContestType.password,
          isEnabled: true,
          targetCount: 5,
          currentWord: 'H2O',
          correctAnswer: 'Water',
          publishTime: DateTime.now(),
        ),
      );

      await tester.pumpWidget(
        _wrapLocalized(
          ContestGameplayScreen(
            key: ValueKey(pwdContest.id),
            contest: pwdContest,
            currentUser: testUser,
            repository: repo,
          ),
          locale: const Locale('en'),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('contest_password_input')),
        '  water ',
      );
      await tester.tap(find.byKey(const Key('contest_password_submit_btn')));
      await tester.pumpAndSettle();

      expect(find.textContaining('CONGRATULATIONS!'), findsOneWidget);
    });

    testWidgets('AdminPanelScreen Contests tab publishes quick contest and stops it in 1 click', (tester) async {
      final contestRepo = ContestRepository(useFirebase: false);
      final adminRepo = AdminRepository(useFirebase: false);

      await tester.pumpWidget(
        _wrapLocalized(
          AdminPanelScreen(
            repository: adminRepo,
            contestRepository: contestRepo,
            initialTabIndex: 6,
          ),
          locale: const Locale('tr'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('admin_quick_dart_btn')), findsOneWidget);
      await tester.tap(find.byKey(const Key('admin_quick_dart_btn')));
      await tester.pumpAndSettle();
      // Let floating confirmation SnackBar dismiss so it doesn't obscure the stop button.
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();

      final stopBtn = find.byKey(const Key('admin_stop_contest_btn'));
      expect(find.byKey(const Key('admin_active_contest_card')), findsOneWidget);
      await tester.ensureVisible(stopBtn);
      await tester.pumpAndSettle();
      await tester.tap(stopBtn);
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('admin_active_contest_card')), findsNothing);
    });

    testWidgets('ContestHistoryScreen and HomeContestOverlay localize cleanly in German, Arabic, and Chinese', (tester) async {
      final repo = ContestRepository(useFirebase: false);
      final contest = await repo.publishContest(
        ContestModel(
          id: 'c_i18n',
          title: 'Global Challenge',
          description: 'Fast tap event',
          type: ContestType.firstClick,
          isEnabled: true,
          targetCount: 5,
          itemsCount: 3,
          publishTime: DateTime.now(),
        ),
      );
      await repo.joinContest(
        contestId: contest.id,
        userId: 'u_1',
        userName: 'Dr. Elif',
        score: 90,
      );

      for (final entry in <(Locale, String)>[
        (const Locale('de'), 'Wettbewerbsergebnisse'),
        (const Locale('ar'), 'نتائج المسابقات'),
        (const Locale('zh'), '竞赛结果'),
      ]) {
        await tester.pumpWidget(
          _wrapLocalized(
            ContestHistoryScreen(repository: repo),
            locale: entry.$1,
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text(entry.$2), findsOneWidget);
        expect(find.text('Dr. Elif'), findsOneWidget);
      }

      // Overlay card renders localized Join / Later buttons in Arabic
      await tester.pumpWidget(
        _wrapLocalized(
          Scaffold(
            body: Stack(
              children: [
                HomeContestOverlay(
                  contest: contest,
                  onJoin: () {},
                  onDismiss: () {},
                ),
              ],
            ),
          ),
          locale: const Locale('ar'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('شارك الآن'), findsOneWidget);
      expect(find.text('لاحقاً'), findsOneWidget);
    });

    testWidgets(
      '1-click Publish as Popup creates popup announcement and GlobalAnnouncementBanner displays modal dialog',
      (tester) async {
        final contestRepo = ContestRepository(useFirebase: false);
        final adminRepo = AdminRepository(useFirebase: false);

        final dartContest = await contestRepo.publishContest(
          ContestModel(
            id: 'dart_popup_1',
            title: 'Haftalık Dart Turnuvası',
            description: 'En yüksek puan kazanır',
            type: ContestType.dartThrow,
            isEnabled: false,
            targetCount: 5,
            itemsCount: 3,
            publishTime: DateTime(2026, 12, 2, 10),
          ),
        );
        await contestRepo.toggleContestEnabled(dartContest.id, false);
        await contestRepo.joinContest(
          contestId: dartContest.id,
          userId: 'u_1',
          userName: 'Fatih',
          score: 140,
        );
        await contestRepo.joinContest(
          contestId: dartContest.id,
          userId: 'u_2',
          userName: 'Elif',
          score: 110,
        );
        // Because toggleContestEnabled(false) paused it, join via paused fallback isn't allowed;
        // instead enable, join, then pause — let's ensure enabled during join:
        final liveDart = await contestRepo.publishContest(
          ContestModel(
            id: 'dart_popup_live',
            title: 'Dart Şampiyonası',
            description: '3 ok at',
            type: ContestType.dartThrow,
            isEnabled: true,
            targetCount: 5,
            itemsCount: 3,
            publishTime: DateTime(2026, 12, 2, 11),
          ),
        );
        await contestRepo.joinContest(
          contestId: liveDart.id,
          userId: 'u_1',
          userName: 'Fatih',
          score: 145,
        );
        await contestRepo.joinContest(
          contestId: liveDart.id,
          userId: 'u_2',
          userName: 'Zeynep',
          score: 115,
        );

        await tester.pumpWidget(
          _wrapLocalized(
            AdminPanelScreen(
              repository: adminRepo,
              contestRepository: contestRepo,
              initialTabIndex: 6,
            ),
            locale: const Locale('tr'),
          ),
        );
        await tester.pumpAndSettle();

        final popupBtn = find.byKey(
          Key('admin_contest_publish_popup_${liveDart.id}'),
        );
        await tester.ensureVisible(popupBtn);
        await tester.pumpAndSettle();
        await tester.tap(popupBtn);
        await tester.pumpAndSettle();
        // Allow celebration SnackBar to clear
        await tester.pump(const Duration(seconds: 5));

        final announcements = await adminRepo.loadAnnouncements(activeOnly: true);
        expect(announcements, isNotEmpty);
        final saved = announcements.first;
        expect(saved.showAsPopup, isTrue);
        expect(saved.message, contains('Fatih'));
        expect(saved.message, contains('145'));

        // Mount GlobalAnnouncementBanner and verify popup AlertDialog appears automatically
        await tester.pumpWidget(
          _wrapLocalized(
            Scaffold(
              body: GlobalAnnouncementBanner(repository: adminRepo),
            ),
            locale: const Locale('tr'),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('global_announcement_popup_dialog')),
          findsOneWidget,
        );
        expect(find.textContaining('Dart Şampiyonası'), findsWidgets);
        await tester.tap(
          find.byKey(const Key('global_announcement_popup_close_btn')),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('global_announcement_popup_dialog')),
          findsNothing,
        );
      },
    );

    testWidgets(
      '1-click Add as Home Card places results directly below Daily Health Tip card on HomeScreen for any contest mode',
      (tester) async {
        SharedPreferences.setMockInitialValues({
          'visualcheckup_disclaimer_v1': true,
        });
        tester.view.physicalSize = const Size(430, 932);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final contestRepo = ContestRepository(useFirebase: false);
        final adminRepo = AdminRepository(useFirebase: false);

        final dartContest = await contestRepo.publishContest(
          ContestModel(
            id: 'dart_home_1',
            title: 'Dart Puan Yarışı',
            description: '3 atış',
            type: ContestType.dartThrow,
            isEnabled: true,
            targetCount: 5,
            itemsCount: 3,
            publishTime: DateTime(2026, 12, 2, 12),
          ),
        );
        await contestRepo.joinContest(
          contestId: dartContest.id,
          userId: 'u_1',
          userName: 'Murat',
          score: 160,
        );
        await contestRepo.toggleContestEnabled(dartContest.id, false);

        final clickContest = await contestRepo.publishContest(
          ContestModel(
            id: 'click_home_2',
            title: 'Hızlı Yakalama Etabı',
            description: 'İlk tıklayan kazanır',
            type: ContestType.firstClick,
            isEnabled: true,
            targetCount: 5,
            itemsCount: 3,
            publishTime: DateTime(2026, 12, 2, 11),
          ),
        );
        await contestRepo.joinContest(
          contestId: clickContest.id,
          userId: 'u_2',
          userName: 'Selin',
          score: 95,
        );
        await contestRepo.toggleContestEnabled(clickContest.id, false);

        // Toggle both as Home cards inside AdminContestsTab
        await tester.pumpWidget(
          _wrapLocalized(
            AdminPanelScreen(
              repository: adminRepo,
              contestRepository: contestRepo,
              initialTabIndex: 6,
            ),
            locale: const Locale('tr'),
          ),
        );
        await tester.pumpAndSettle();

        for (final id in [dartContest.id, clickContest.id]) {
          final cardToggle = find.byKey(Key('admin_contest_toggle_card_$id'));
          for (var step = 0; step < 8 && cardToggle.evaluate().isEmpty; step++) {
            await tester.drag(
              find.byType(AdminContestsTab),
              const Offset(0, -400),
            );
            await tester.pumpAndSettle();
          }
          expect(cardToggle, findsOneWidget);
          await tester.ensureVisible(cardToggle);
          await tester.pumpAndSettle();
          await tester.tap(cardToggle);
          await tester.pump();
          ScaffoldMessenger.of(
            tester.element(find.byType(AdminContestsTab)),
          ).clearSnackBars();
          await tester.pumpAndSettle();
        }
        await tester.pump(const Duration(seconds: 5));

        final themeCtrl = ThemeController();
        await themeCtrl.load();

        await tester.pumpWidget(
          _wrapLocalized(
            HomeScreen(
              analyzer: ColorHealthAnalyzer(),
              historyRepository: HistoryRepository(),
              adminRepository: adminRepo,
              contestRepository: contestRepo,
              currentUser: const AuthUser(
                id: 'viewer_1',
                displayName: 'Deniz',
                provider: AuthProviderType.guest,
              ),
              themeController: themeCtrl,
              autoShowFeatureWizard: false,
              onSignOut: () {},
              onDeleteAccount: () {},
            ),
            locale: const Locale('tr'),
          ),
        );
        await tester.pumpAndSettle();

        final dailyTipFinder = find.byType(SfbDailyHealthTipCard);
        final resultsSectionFinder = find.byKey(
          const Key('home_contest_results_section'),
        );
        expect(dailyTipFinder, findsOneWidget);
        expect(resultsSectionFinder, findsOneWidget);
        expect(
          find.byKey(Key('home_contest_result_card_${dartContest.id}')),
          findsOneWidget,
        );
        expect(
          find.byKey(Key('home_contest_result_card_${clickContest.id}')),
          findsOneWidget,
        );

        // Must appear STRICTLY BELOW the Daily Health Tip card
        expect(
          tester.getTopLeft(resultsSectionFinder).dy,
          greaterThan(tester.getTopLeft(dailyTipFinder).dy),
        );
      },
    );

    test('All 15 supported locales resolve contest popup and card strings non-empty', () {
      expect(AppLocalizations.supportedLocales.length, 15);
      for (final locale in AppLocalizations.supportedLocales) {
        final l10n = lookupAppLocalizations(locale);
        expect(l10n.contestPublishPopupBtn, isNotEmpty);
        expect(l10n.contestPublishedAsPopupToast, isNotEmpty);
        expect(l10n.contestAddHomeCardBtn, isNotEmpty);
        expect(l10n.contestRemoveHomeCardBtn, isNotEmpty);
        expect(l10n.contestHomeCardAddedToast, isNotEmpty);
        expect(l10n.contestHomeCardRemovedToast, isNotEmpty);
      }
    });
  });
}
