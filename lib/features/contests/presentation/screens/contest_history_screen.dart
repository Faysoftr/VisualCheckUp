import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:visualcheckup/core/l10n/l10n_extensions.dart';
import 'package:visualcheckup/features/contests/data/contest_repository.dart';
import 'package:visualcheckup/features/contests/domain/contest_models.dart';

/// Displays completed / participated contests and their Top 5 ranked winners,
/// styled after Social Formula Bank's ContestHistoryScreen and localized in
/// all 15 supported languages.
class ContestHistoryScreen extends StatefulWidget {
  const ContestHistoryScreen({super.key, this.repository});

  final ContestRepository? repository;

  @override
  State<ContestHistoryScreen> createState() => _ContestHistoryScreenState();
}

class _ContestHistoryScreenState extends State<ContestHistoryScreen> {
  late final ContestRepository _repository;
  bool _loading = true;
  List<ContestModel> _contests = const [];
  Map<String, List<ContestParticipant>> _participantsByContest = const {};

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? ContestRepository();
    ContestRepository.revisionNotifier.addListener(_load);
    _load();
  }

  @override
  void dispose() {
    ContestRepository.revisionNotifier.removeListener(_load);
    super.dispose();
  }

  Future<void> _load() async {
    final all = await _repository.loadContests();
    final withParticipants = all.where((c) => c.currentCount > 0).toList();
    final map = <String, List<ContestParticipant>>{};
    for (final c in withParticipants) {
      map[c.id] = await _repository.loadParticipants(c.id);
    }
    if (!mounted) return;
    setState(() {
      _contests = withParticipants;
      _participantsByContest = map;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final l10n = context.l10n;

    return Scaffold(
      appBar: AppBar(
        centerTitle: true,
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                gradient: LinearGradient(
                  colors: [
                    theme.colorScheme.primary.withValues(
                      alpha: isDark ? 0.22 : 0.16,
                    ),
                    const Color(0xFF00E5FF).withValues(
                      alpha: isDark ? 0.20 : 0.12,
                    ),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                border: Border.all(
                  color: theme.colorScheme.primary.withValues(alpha: 0.40),
                  width: 1.2,
                ),
              ),
              child: Icon(
                Icons.emoji_events_rounded,
                size: 20,
                color: isDark
                    ? const Color(0xFF00E5FF)
                    : theme.colorScheme.primary,
              ),
            ),
            const SizedBox(width: 10),
            Flexible(
              child: ShaderMask(
                shaderCallback: (bounds) => LinearGradient(
                  colors: isDark
                      ? [
                          const Color(0xFF00E5FF),
                          theme.colorScheme.primary,
                          const Color(0xFFFF2A8D),
                        ]
                      : [
                          const Color(0xFF0284C7),
                          theme.colorScheme.primary,
                          const Color(0xFFBE185D),
                        ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ).createShader(bounds),
                child: Text(
                  l10n.contestMenuResults,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.3,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _contests.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.emoji_events_outlined,
                      size: 56,
                      color: theme.colorScheme.onSurfaceVariant.withValues(
                        alpha: 0.5,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      l10n.contestNoCompletedYet,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            )
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: _contests.length,
                itemBuilder: (context, idx) {
                  final contest = _contests[idx];
                  final winners =
                      (_participantsByContest[contest.id] ?? const [])
                          .take(5)
                          .toList();
                  return _ContestResultCard(
                    contest: contest,
                    topWinners: winners,
                  );
                },
              ),
            ),
    );
  }
}

class _ContestResultCard extends StatelessWidget {
  const _ContestResultCard({
    required this.contest,
    required this.topWinners,
  });

  final ContestModel contest;
  final List<ContestParticipant> topWinners;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final l10n = context.l10n;
    final formattedDate = DateFormat('dd.MM.yyyy HH:mm').format(
      contest.publishTime,
    );

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    contest.title.isNotEmpty
                        ? contest.title
                        : l10n.contestDefaultTitle,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: colorScheme.primary,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: colorScheme.primary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.people_outline,
                        size: 14,
                        color: colorScheme.primary,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        l10n.contestParticipantsCount(contest.currentCount),
                        style: TextStyle(
                          fontSize: 12,
                          color: colorScheme.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Icon(
                  Icons.calendar_today,
                  size: 13,
                  color: colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: 6),
                Text(
                  formattedDate,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              '🏆 ${l10n.contestTop5Winners}',
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: Color(0xFFD9822B),
              ),
            ),
            const Divider(),
            if (topWinners.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  l10n.contestNoWinnersFound,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              )
            else
              for (var i = 0; i < topWinners.length; i++)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  leading: _rankBadge(i + 1, colorScheme),
                  title: Text(
                    topWinners[i].userName.isNotEmpty
                        ? topWinners[i].userName
                        : l10n.contestAnonymousUser,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  trailing: topWinners[i].score != null
                      ? Text(
                          l10n.contestPointsUnit(topWinners[i].score!),
                          style: TextStyle(
                            color: colorScheme.primary,
                            fontWeight: FontWeight.w800,
                          ),
                        )
                      : Text(
                          '⚡ ${DateFormat('HH:mm:ss').format(topWinners[i].timestamp)}',
                          style: TextStyle(
                            color: colorScheme.primary,
                            fontWeight: FontWeight.w700,
                            fontSize: 12,
                          ),
                        ),
                ),
          ],
        ),
      ),
    );
  }

  Widget _rankBadge(int rank, ColorScheme colorScheme) {
    if (rank == 1) {
      return const Icon(Icons.workspace_premium, color: Colors.amber, size: 28);
    }
    if (rank == 2) {
      return const Icon(
        Icons.workspace_premium,
        color: Color(0xFFC0C0C0),
        size: 26,
      );
    }
    if (rank == 3) {
      return const Icon(
        Icons.workspace_premium,
        color: Color(0xFFCD7F32),
        size: 24,
      );
    }
    return CircleAvatar(
      radius: 12,
      backgroundColor: colorScheme.surfaceContainerHighest,
      child: Text(
        '$rank',
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}
