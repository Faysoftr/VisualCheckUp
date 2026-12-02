import 'package:flutter/material.dart';
import 'package:visualcheckup/core/l10n/l10n_extensions.dart';
import 'package:visualcheckup/features/contests/domain/contest_models.dart';
import 'package:visualcheckup/features/contests/presentation/screens/contest_gameplay_screen.dart';

/// Compact gradient banner shown at the top of HomeScreen when an active
/// contest is running and the user previously tapped "Later" on the overlay.
class HomeActiveContestBanner extends StatelessWidget {
  const HomeActiveContestBanner({
    super.key,
    required this.contest,
    required this.onJoin,
  });

  final ContestModel contest;
  final VoidCallback onJoin;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        key: const Key('home_active_contest_banner'),
        borderRadius: BorderRadius.circular(16),
        onTap: onJoin,
        child: Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            gradient: const LinearGradient(
              colors: [Color(0xFF0E8F85), Color(0xFF0B4F6C)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF0E8F85).withValues(alpha: 0.28),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.18),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  resolveContestIcon(contest),
                  color: Colors.white,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.contestLiveBadge,
                      style: TextStyle(
                        color: Colors.amber.shade200,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.8,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      contest.title.isNotEmpty
                          ? contest.title
                          : l10n.contestLiveStarted,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    if (contest.targetCount > 0)
                      Text(
                        l10n.contestQuotaProgress(
                          contest.currentCount,
                          contest.targetCount,
                        ),
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.82),
                          fontSize: 11.5,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  l10n.contestJoinNow,
                  style: const TextStyle(
                    color: Color(0xFF0B4F6C),
                    fontWeight: FontWeight.w900,
                    fontSize: 11.5,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Full-screen floating overlay card presented on HomeScreen when a live
/// contest is active and the user has neither joined nor dismissed it yet.
class HomeContestOverlay extends StatelessWidget {
  const HomeContestOverlay({
    super.key,
    required this.contest,
    required this.onJoin,
    required this.onDismiss,
  });

  final ContestModel contest;
  final VoidCallback onJoin;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;

    return Positioned.fill(
      child: Material(
        color: Colors.black.withValues(alpha: 0.62),
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 380),
              child: Card(
                key: const Key('home_contest_overlay_card'),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24),
                  side: BorderSide(
                    color: theme.colorScheme.primary.withValues(alpha: 0.45),
                    width: 1.5,
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.amber.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          '🏆 ${l10n.contestLiveBadge}',
                          style: const TextStyle(
                            color: Color(0xFFD9822B),
                            fontWeight: FontWeight.w900,
                            fontSize: 12,
                            letterSpacing: 0.8,
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      if (contest.type == ContestType.interaction &&
                          contest.interactionEmoji.isNotEmpty)
                        Text(
                          contest.interactionEmoji,
                          style: const TextStyle(fontSize: 64),
                        )
                      else
                        Container(
                          padding: const EdgeInsets.all(18),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.primary.withValues(
                              alpha: 0.14,
                            ),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            resolveContestIcon(contest),
                            size: 46,
                            color: theme.colorScheme.primary,
                          ),
                        ),
                      const SizedBox(height: 16),
                      Text(
                        contest.title.isNotEmpty
                            ? contest.title
                            : l10n.contestLiveStarted,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      if (contest.description.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text(
                          contest.description,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                            height: 1.4,
                          ),
                        ),
                      ],
                      if (contest.targetCount > 0) ...[
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            l10n.contestQuotaProgress(
                              contest.currentCount,
                              contest.targetCount,
                            ),
                            style: theme.textTheme.labelMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 20),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              key: const Key('home_contest_dismiss_btn'),
                              onPressed: onDismiss,
                              child: Text(l10n.contestLater),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            flex: 2,
                            child: FilledButton(
                              key: const Key('home_contest_join_btn'),
                              onPressed: onJoin,
                              child: Text(
                                l10n.contestJoinNow,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Home screen showcase cards for contests where Admin enabled
/// `showResultsOnHome`.
class HomeContestResultsSection extends StatelessWidget {
  const HomeContestResultsSection({
    super.key,
    required this.contests,
    required this.winnersByContest,
    required this.onOpenAllResults,
  });

  final List<ContestModel> contests;
  final Map<String, List<ContestParticipant>> winnersByContest;
  final VoidCallback onOpenAllResults;

  @override
  Widget build(BuildContext context) {
    if (contests.isEmpty) return const SizedBox.shrink();
    final theme = Theme.of(context);
    final l10n = context.l10n;

    const medals = ['🥇', '🥈', '🥉'];
    return Column(
      key: const Key('home_contest_results_section'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final contest in contests) ...[
          Card(
            key: Key('home_contest_result_card_${contest.id}'),
            margin: const EdgeInsets.only(bottom: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
              side: BorderSide(
                color: const Color(0xFFD9822B).withValues(alpha: 0.35),
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: Colors.amber.withValues(alpha: 0.16),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          resolveContestIcon(contest),
                          color: const Color(0xFFD9822B),
                          size: 18,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          l10n.contestResultsSuffix(
                            contest.title.isNotEmpty
                                ? contest.title
                                : l10n.contestDefaultTitle,
                          ),
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: onOpenAllResults,
                        child: Text(l10n.sfbSeeAll),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  if ((winnersByContest[contest.id] ?? const []).isEmpty)
                    Text(
                      l10n.contestNoWinnersFound,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    )
                  else
                    for (var i = 0;
                        i <
                            (winnersByContest[contest.id]!.length > 5
                                ? 5
                                : winnersByContest[contest.id]!.length);
                        i++)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 3),
                        child: Row(
                          children: [
                            SizedBox(
                              width: 24,
                              child: Text(
                                i < 3 ? medals[i] : '${i + 1}.',
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  color: i == 0
                                      ? const Color(0xFFD9822B)
                                      : theme.colorScheme.primary,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                winnersByContest[contest.id]![i]
                                        .userName
                                        .isNotEmpty
                                    ? winnersByContest[contest.id]![i].userName
                                    : l10n.contestAnonymousUser,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            if (winnersByContest[contest.id]![i].score != null)
                              Text(
                                l10n.contestPointsUnit(
                                  winnersByContest[contest.id]![i].score!,
                                ),
                                style: TextStyle(
                                  color: theme.colorScheme.primary,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 12,
                                ),
                              ),
                          ],
                        ),
                      ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}
