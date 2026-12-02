import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:visualcheckup/core/l10n/l10n_extensions.dart';
import 'package:visualcheckup/features/auth/domain/auth_user.dart';
import 'package:visualcheckup/features/contests/data/contest_repository.dart';
import 'package:visualcheckup/features/contests/domain/contest_models.dart';
import 'package:visualcheckup/features/contests/presentation/widgets/dart_board_painter.dart';

/// Shared icon resolver for contest target badges & banners.
IconData resolveContestIcon(ContestModel contest) {
  switch (contest.type) {
    case ContestType.dartThrow:
      return Icons.gps_fixed_rounded;
    case ContestType.password:
      return Icons.vpn_key_rounded;
    case ContestType.interaction:
      return Icons.pan_tool_rounded;
    case ContestType.firstClick:
      return resolveContestLogoIcon(contest.logo);
  }
}

IconData resolveContestLogoIcon(String logo) {
  return switch (logo) {
    'cake' => Icons.cake,
    'smile' => Icons.sentiment_very_satisfied,
    'heart' => Icons.favorite,
    'rocket' => Icons.rocket_launch,
    'diamond' => Icons.diamond,
    'trophy' => Icons.emoji_events,
    'fire' => Icons.local_fire_department,
    'lightning' => Icons.flash_on,
    'moon' => Icons.nightlight_round,
    'sun' => Icons.wb_sunny,
    'cloud' => Icons.cloud,
    'music' => Icons.music_note,
    'game' => Icons.sports_esports,
    'gift' => Icons.card_giftcard,
    'flower' => Icons.local_florist,
    'coffee' => Icons.coffee,
    _ => Icons.star,
  };
}

/// Interactive gameplay screen supporting all 4 Social Formula Bank contest
/// modes (`first_click`, `dart_throw`, `password`, `interaction`), fully
/// localized across all 15 supported languages.
class ContestGameplayScreen extends StatefulWidget {
  const ContestGameplayScreen({
    super.key,
    required this.contest,
    required this.currentUser,
    this.repository,
  });

  final ContestModel contest;
  final AuthUser? currentUser;
  final ContestRepository? repository;

  @override
  State<ContestGameplayScreen> createState() => _ContestGameplayScreenState();
}

class _ContestGameplayScreenState extends State<ContestGameplayScreen> {
  late final ContestRepository _repository;
  final Random _random = Random();

  bool _isWinner = false;
  bool _isFull = false;
  bool _isLoading = false;
  bool _submittingDart = false;
  String? _error;
  List<ContestParticipant> _leaderboard = const [];

  // Speed Tap (`first_click`) state
  int _clicksCount = 0;
  double _itemX = 0.5;
  double _itemY = 0.5;
  Timer? _moveTimer;

  // Password (`password`) state
  final TextEditingController _answerController = TextEditingController();

  // Dart Throw (`dart_throw`) state
  late int _remainingAttempts;
  int _totalScore = 0;
  int? _lastScore;
  double _dartX = 0.5;
  double _dartY = 0.9;
  bool _canThrow = true;

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? ContestRepository();
    _remainingAttempts =
        widget.contest.itemsCount > 0 ? widget.contest.itemsCount : 3;
    _initStateChecks();
    if (widget.contest.type == ContestType.firstClick) {
      _moveTimer = Timer.periodic(const Duration(milliseconds: 1200), (_) {
        if (!mounted || _isWinner || _isFull) return;
        setState(() {
          _itemX = _random.nextDouble() * 0.75 + 0.12;
          _itemY = _random.nextDouble() * 0.65 + 0.15;
        });
      });
    }
  }

  Future<void> _initStateChecks() async {
    final latest = await _repository.loadContestById(widget.contest.id);
    if (!mounted) return;
    if (latest != null && !latest.isLiveAt(DateTime.now())) {
      final uid = widget.currentUser?.id;
      final existing = uid != null
          ? await _repository.findUserParticipation(widget.contest.id, uid)
          : null;
      if (!mounted) return;
      if (existing != null) {
        final board = await _repository.loadParticipants(widget.contest.id);
        if (!mounted) return;
        setState(() {
          _totalScore = existing.score ?? 0;
          _leaderboard = board;
          _isWinner = true;
        });
      } else {
        setState(() => _isFull = true);
      }
      return;
    }

    final uid = widget.currentUser?.id;
    if (uid != null && uid.isNotEmpty) {
      final existing = await _repository.findUserParticipation(
        widget.contest.id,
        uid,
      );
      if (existing != null && mounted) {
        final board = await _repository.loadParticipants(widget.contest.id);
        if (!mounted) return;
        setState(() {
          _totalScore = existing.score ?? 0;
          _leaderboard = board;
          _isWinner = true;
        });
      }
    }
  }

  @override
  void dispose() {
    _moveTimer?.cancel();
    _answerController.dispose();
    super.dispose();
  }

  Future<void> _submitParticipation({int? score}) async {
    final l10n = context.l10n;
    final user = widget.currentUser;
    if (_isLoading || _isWinner) return;

    if (user == null || user.id.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n.contestLoginRequired),
          backgroundColor: Colors.orangeAccent,
        ),
      );
      return;
    }

    setState(() {
      _isLoading = true;
      _error = null;
    });

    final displayName = user.displayName.trim().isNotEmpty
        ? user.displayName.trim()
        : l10n.contestAnonymousUser;
    final joinRes = await _repository.joinContest(
      contestId: widget.contest.id,
      userId: user.id,
      userName: displayName,
      score: score,
    );

    if (!mounted) return;
    if (joinRes.outcome == ContestJoinOutcome.error) {
      setState(() {
        _isLoading = false;
        _error = joinRes.errorMessage;
      });
      return;
    }

    final board = await _repository.loadParticipants(widget.contest.id);
    if (!mounted) return;
    setState(() {
      _isLoading = false;
      _isWinner = joinRes.isWinnerView;
      _isFull = joinRes.isFullView;
      if (joinRes.savedScore != null) _totalScore = joinRes.savedScore!;
      _leaderboard = board;
    });
  }

  Future<void> _throwDart() async {
    if (_submittingDart || _isLoading || !_canThrow || _remainingAttempts <= 0) {
      return;
    }
    _submittingDart = true;
    final l10n = context.l10n;

    try {
      final rx = _random.nextDouble() * 0.7 + 0.15;
      final ry = _random.nextDouble() * 0.7 + 0.15;
      setState(() {
        _canThrow = false;
        _dartX = rx;
        _dartY = ry;
      });

      final score = DartBoardPainter.scoreForNormalizedPoint(rx, ry);
      await Future<void>.delayed(const Duration(milliseconds: 300));
      if (!mounted) return;

      setState(() {
        _lastScore = score;
        _totalScore += score;
        _remainingAttempts--;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n.contestScoreToast(score)),
          backgroundColor: score >= 50
              ? Colors.green
              : (score > 0 ? Colors.blueAccent : Colors.orange),
          duration: const Duration(milliseconds: 800),
        ),
      );

      await Future<void>.delayed(const Duration(milliseconds: 700));
      if (!mounted) return;

      if (_remainingAttempts > 0) {
        setState(() {
          _canThrow = true;
          _dartX = 0.5;
          _dartY = 0.9;
          _lastScore = null;
        });
      } else {
        await _submitParticipation(score: _totalScore);
      }
    } finally {
      _submittingDart = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isWinner) return _buildSuccessView(context);
    if (_isFull) return _buildFullView(context);

    final theme = Theme.of(context);
    final l10n = context.l10n;

    Widget content;
    switch (widget.contest.type) {
      case ContestType.firstClick:
        content = _buildFirstClickBody(context);
      case ContestType.dartThrow:
        content = _buildDartThrowBody(context);
      case ContestType.password:
        content = _buildPasswordBody(context);
      case ContestType.interaction:
        content = _buildInteractionBody(context);
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.contest.title.isNotEmpty
              ? widget.contest.title
              : l10n.contestDefaultTitle,
        ),
      ),
      body: _error == null
          ? content
          : Column(
              children: [
                Container(
                  width: double.infinity,
                  color: theme.colorScheme.errorContainer,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.error_outline,
                        color: theme.colorScheme.onErrorContainer,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _error!,
                          style: TextStyle(
                            color: theme.colorScheme.onErrorContainer,
                            fontSize: 13,
                          ),
                        ),
                      ),
                      IconButton(
                        icon: Icon(
                          Icons.close,
                          color: theme.colorScheme.onErrorContainer,
                          size: 18,
                        ),
                        onPressed: () => setState(() => _error = null),
                      ),
                    ],
                  ),
                ),
                Expanded(child: content),
              ],
            ),
    );
  }

  Widget _buildFirstClickBody(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final l10n = context.l10n;
    final icon = resolveContestLogoIcon(widget.contest.logo);
    final targetClicks =
        widget.contest.itemsCount > 0 ? widget.contest.itemsCount : 5;
    final remaining = max(0, targetClicks - _clicksCount);

    return LayoutBuilder(
      builder: (context, constraints) {
        final maxW = max(120.0, constraints.maxWidth - 76);
        final maxH = max(120.0, constraints.maxHeight - 76);
        final leftPos = (maxW * _itemX).clamp(16.0, maxW);
        final topPos = (maxH * _itemY).clamp(16.0, maxH);

        return Stack(
          children: [
            Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (widget.contest.description.isNotEmpty) ...[
                      Text(
                        widget.contest.description,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                    Text(
                      l10n.contestCatchTarget(targetClicks),
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      l10n.contestRemainingCount(remaining),
                      style: theme.textTheme.titleLarge?.copyWith(
                        color: colorScheme.primary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    if (_isLoading) ...[
                      const SizedBox(height: 16),
                      const CircularProgressIndicator(),
                    ],
                  ],
                ),
              ),
            ),
            AnimatedPositioned(
              duration: const Duration(milliseconds: 450),
              curve: Curves.easeOutCubic,
              left: leftPos,
              top: topPos,
              child: GestureDetector(
                key: const Key('contest_moving_target_btn'),
                onTap: () {
                  if (_isLoading || _isWinner || _clicksCount >= targetClicks) {
                    return;
                  }
                  setState(() {
                    _clicksCount++;
                    if (_clicksCount >= targetClicks) {
                      _moveTimer?.cancel();
                      _submitParticipation();
                    } else {
                      _itemX = _random.nextDouble() * 0.75 + 0.12;
                      _itemY = _random.nextDouble() * 0.65 + 0.15;
                    }
                  });
                },
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: colorScheme.primary.withValues(alpha: 0.22),
                    shape: BoxShape.circle,
                    border: Border.all(color: colorScheme.primary, width: 2),
                    boxShadow: [
                      BoxShadow(
                        color: colorScheme.primary.withValues(alpha: 0.35),
                        blurRadius: 15,
                      ),
                    ],
                  ),
                  child: Icon(icon, color: colorScheme.primary, size: 36),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildDartThrowBody(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final l10n = context.l10n;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          Icon(Icons.sports_score, color: colorScheme.primary, size: 54),
          const SizedBox(height: 10),
          Text(
            l10n.contestDartTitle,
            style: theme.textTheme.headlineSmall?.copyWith(
              color: colorScheme.primary,
              fontWeight: FontWeight.w900,
            ),
          ),
          if (widget.contest.description.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              widget.contest.description,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ],
          const SizedBox(height: 10),
          Text(
            l10n.contestRemainingAttempts(_remainingAttempts),
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            l10n.contestTotalScore(_totalScore),
            style: theme.textTheme.titleMedium?.copyWith(
              color: const Color(0xFF1B8A5A),
              fontWeight: FontWeight.w800,
            ),
          ),
          if (_lastScore != null) ...[
            const SizedBox(height: 6),
            Text(
              l10n.contestLastThrowScore(_lastScore!),
              style: TextStyle(
                color: _lastScore! >= 50
                    ? const Color(0xFF1B8A5A)
                    : const Color(0xFFD9822B),
                fontSize: 20,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
          const SizedBox(height: 20),
          Container(
            width: 268,
            height: 268,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: colorScheme.primary.withValues(alpha: 0.35),
                  blurRadius: 18,
                  spreadRadius: 2,
                ),
              ],
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                CustomPaint(
                  size: const Size(268, 268),
                  painter: DartBoardPainter(primaryColor: colorScheme.primary),
                ),
                AnimatedAlign(
                  duration: const Duration(milliseconds: 350),
                  curve: Curves.easeOutBack,
                  alignment: Alignment(_dartX * 2 - 1, _dartY * 2 - 1),
                  child: AnimatedScale(
                    duration: const Duration(milliseconds: 180),
                    scale: _canThrow ? 1.3 : 0.9,
                    child: Transform.rotate(
                      angle: _canThrow ? -0.7 : -0.25,
                      child: Icon(
                        Icons.navigation_rounded,
                        color: _canThrow ? Colors.amber : Colors.white,
                        size: 34,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 28),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: FilledButton.icon(
              key: const Key('contest_throw_dart_btn'),
              onPressed: _canThrow && !_isLoading ? _throwDart : null,
              icon: const Icon(Icons.gps_fixed_rounded),
              label: Text(
                '${l10n.contestThrowDartBtn} 🎯',
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 16,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPasswordBody(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final l10n = context.l10n;
    final desc = widget.contest.description.trim();
    final clueWord = widget.contest.currentWord.trim();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          Icon(Icons.psychology_outlined, color: colorScheme.primary, size: 72),
          const SizedBox(height: 16),
          if (desc.isNotEmpty) ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: colorScheme.primary.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: colorScheme.primary.withValues(alpha: 0.30),
                ),
              ),
              child: Column(
                children: [
                  Text(
                    l10n.contestClueHeader,
                    style: TextStyle(
                      color: colorScheme.primary,
                      fontSize: 12,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.0,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    desc,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      height: 1.4,
                    ),
                  ),
                  if (clueWord.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: colorScheme.surface,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        l10n.contestKeywordLabel(clueWord),
                        style: TextStyle(
                          color: colorScheme.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 20),
          ],
          Text(
            l10n.contestEnterAnswerPrompt,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            key: const Key('contest_password_input'),
            controller: _answerController,
            textAlign: TextAlign.center,
            decoration: InputDecoration(
              hintText: l10n.contestAnswerHint,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
          const SizedBox(height: 22),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: FilledButton(
              key: const Key('contest_password_submit_btn'),
              onPressed: _isLoading
                  ? null
                  : () {
                      final userAns = normalizeContestAnswer(
                        _answerController.text,
                      );
                      final expected = normalizeContestAnswer(
                        widget.contest.correctAnswer,
                      );
                      if (userAns.isNotEmpty && userAns == expected) {
                        _submitParticipation();
                      } else {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(l10n.contestWrongAnswer)),
                        );
                      }
                    },
              child: _isLoading
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2.5),
                    )
                  : Text(
                      l10n.contestSubmitAnswerBtn,
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInteractionBody(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final l10n = context.l10n;
    final emoji = widget.contest.interactionEmoji.isNotEmpty
        ? widget.contest.interactionEmoji
        : '✋';
    final buttonText = widget.contest.interactionText.trim().isNotEmpty
        ? widget.contest.interactionText.trim()
        : l10n.contestInteractionDefaultBtn;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: colorScheme.primary.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: colorScheme.primary.withValues(alpha: 0.30),
              ),
            ),
            child: Column(
              children: [
                Text(
                  '${l10n.contestAttentionHeader} 👋',
                  style: TextStyle(
                    color: colorScheme.primary,
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.1,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  widget.contest.description.isNotEmpty
                      ? widget.contest.description
                      : l10n.contestInteractionDefaultDesc,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyLarge?.copyWith(height: 1.45),
                ),
              ],
            ),
          ),
          const Spacer(),
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0.4, end: 1.0),
            duration: const Duration(milliseconds: 700),
            curve: Curves.elasticOut,
            builder: (_, value, child) =>
                Transform.scale(scale: value, child: child),
            child: Text(emoji, style: const TextStyle(fontSize: 104)),
          ),
          const SizedBox(height: 32),
          SizedBox(
            width: double.infinity,
            height: 64,
            child: FilledButton.icon(
              key: const Key('contest_interaction_join_btn'),
              onPressed: _isLoading ? null : () => _submitParticipation(),
              icon: _isLoading
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2.5),
                    )
                  : const Icon(Icons.touch_app_outlined, size: 26),
              label: Text(
                buttonText.toUpperCase(),
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.1,
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            l10n.contestTapNowHint,
            style: theme.textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
              fontStyle: FontStyle.italic,
            ),
          ),
          const Spacer(),
        ],
      ),
    );
  }

  Widget _buildSuccessView(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final l10n = context.l10n;
    final targetCount = widget.contest.targetCount;
    final uid = widget.currentUser?.id;
    final userRank = uid != null
        ? _leaderboard.indexWhere((p) => p.userId == uid)
        : -1;
    final isTopWinner =
        userRank != -1 && (targetCount <= 0 || userRank < targetCount);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.contestResultTitle)),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            const Icon(Icons.emoji_events, color: Color(0xFFFFD700), size: 84),
            const SizedBox(height: 14),
            Text(
              '${l10n.contestCongratsTitle} 🎉',
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w900,
                letterSpacing: 1.1,
              ),
            ),
            if (_totalScore > 0) ...[
              const SizedBox(height: 8),
              Text(
                l10n.contestYourScore(_totalScore),
                style: const TextStyle(
                  color: Color(0xFF1B8A5A),
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
            const SizedBox(height: 20),
            if (userRank != -1)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: isTopWinner
                      ? const Color(0xFFFFD700).withValues(alpha: 0.16)
                      : colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isTopWinner
                        ? const Color(0xFFFFD700)
                        : colorScheme.outlineVariant,
                  ),
                ),
                child: Text(
                  isTopWinner
                      ? '🏆 ${l10n.contestRankWinnerBanner(userRank + 1)}'
                      : '📍 ${l10n.contestRankParticipantBanner(userRank + 1)}',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            if (_leaderboard.isNotEmpty) ...[
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  l10n.contestLiveLeaderboard,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Card(
                child: ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: min(5, _leaderboard.length),
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (context, idx) {
                    final p = _leaderboard[idx];
                    final isWinner = targetCount > 0 && idx < targetCount;
                    return ListTile(
                      dense: true,
                      leading: CircleAvatar(
                        radius: 16,
                        backgroundColor: isWinner
                            ? const Color(0xFFFFD700)
                            : colorScheme.surfaceContainerHighest,
                        child: Text(
                          '${idx + 1}',
                          style: TextStyle(
                            color: isWinner ? Colors.black : colorScheme.primary,
                            fontWeight: FontWeight.w800,
                            fontSize: 13,
                          ),
                        ),
                      ),
                      title: Text(
                        p.userName.isNotEmpty
                            ? p.userName
                            : l10n.contestAnonymousUser,
                        style: TextStyle(
                          fontWeight:
                              isWinner ? FontWeight.w700 : FontWeight.normal,
                        ),
                      ),
                      trailing: p.score != null
                          ? Text(
                              l10n.contestPointsUnit(p.score!),
                              style: TextStyle(
                                color: colorScheme.primary,
                                fontWeight: FontWeight.w800,
                              ),
                            )
                          : null,
                    );
                  },
                ),
              ),
            ],
            const SizedBox(height: 28),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: FilledButton(
                onPressed: () => Navigator.of(context).pop(true),
                child: Text(
                  l10n.contestBackToHomeBtn,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFullView(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.timer_off_outlined,
                color: Colors.redAccent,
                size: 88,
              ),
              const SizedBox(height: 20),
              Text(
                l10n.contestFullTitle,
                style: theme.textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                l10n.contestFullBody,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 32),
              FilledButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: Text(l10n.contestGoBackBtn),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
