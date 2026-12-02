import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:visualcheckup/core/l10n/l10n_extensions.dart';
import 'package:visualcheckup/features/admin/data/admin_repository.dart';
import 'package:visualcheckup/features/admin/domain/admin_models.dart';
import 'package:visualcheckup/features/contests/data/contest_repository.dart';
import 'package:visualcheckup/features/contests/domain/contest_models.dart';
import 'package:visualcheckup/features/contests/presentation/screens/contest_gameplay_screen.dart';
import 'package:visualcheckup/features/contests/presentation/screens/contest_history_screen.dart';

/// Admin Panel Contests Tab ported from Social Formula Bank's
/// `AdminContestsScreen` — supports publishing all 4 contest modes, 1-click
/// pause/resume & stop, live participants leaderboard, `showResultsOnHome`
/// toggle, quick test creators, and past contests management in all 15 languages.
class AdminContestsTab extends StatefulWidget {
  const AdminContestsTab({
    super.key,
    required this.repository,
    this.adminRepository,
  });

  final ContestRepository repository;
  final AdminRepository? adminRepository;

  @override
  State<AdminContestsTab> createState() => _AdminContestsTabState();
}

class _AdminContestsTabState extends State<AdminContestsTab> {
  final _titleController = TextEditingController();
  final _descController = TextEditingController();
  final _limitController = TextEditingController(text: '10');
  final _itemsCountController = TextEditingController(text: '5');
  final _keywordController = TextEditingController();
  final _passwordController = TextEditingController();
  final _interactionEmojiController = TextEditingController(text: '✋');
  final _interactionTextController = TextEditingController();

  ContestType _selectedType = ContestType.firstClick;
  String _selectedLogo = 'star';
  DateTime? _startTime;
  DateTime? _endTime;

  bool _loading = true;
  bool _publishing = false;
  List<ContestModel> _contests = const [];
  Map<String, List<ContestParticipant>> _participantsById = const {};

  AdminRepository get _adminRepository =>
      widget.adminRepository ??
      AdminRepository(useFirebase: widget.repository.useFirebase);

  static const List<String> _logoOptions = [
    'star',
    'trophy',
    'heart',
    'rocket',
    'diamond',
    'fire',
    'lightning',
    'cake',
    'smile',
    'gift',
    'flower',
    'coffee',
  ];

  @override
  void initState() {
    super.initState();
    ContestRepository.revisionNotifier.addListener(_refresh);
    _refresh();
  }

  @override
  void dispose() {
    ContestRepository.revisionNotifier.removeListener(_refresh);
    _titleController.dispose();
    _descController.dispose();
    _limitController.dispose();
    _itemsCountController.dispose();
    _keywordController.dispose();
    _passwordController.dispose();
    _interactionEmojiController.dispose();
    _interactionTextController.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    final list = await widget.repository.loadContests();
    final map = <String, List<ContestParticipant>>{};
    for (final c in list) {
      map[c.id] = await widget.repository.loadParticipants(c.id);
    }
    if (!mounted) return;
    setState(() {
      _contests = list;
      _participantsById = map;
      _loading = false;
    });
  }

  String _typeLabel(BuildContext context, ContestType type) {
    final l10n = context.l10n;
    return switch (type) {
      ContestType.firstClick => l10n.contestTypeFirstClick,
      ContestType.dartThrow => l10n.contestTypeDartThrow,
      ContestType.password => l10n.contestTypePassword,
      ContestType.interaction => l10n.contestTypeInteraction,
    };
  }

  Future<void> _pickDateTime(bool isStart) async {
    final now = DateTime.now();
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: now,
      firstDate: now.subtract(const Duration(days: 1)),
      lastDate: now.add(const Duration(days: 60)),
    );
    if (pickedDate == null || !mounted) return;
    final pickedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );
    final t = pickedTime ??
        (isStart
            ? const TimeOfDay(hour: 0, minute: 0)
            : const TimeOfDay(hour: 23, minute: 59));
    final combined = DateTime(
      pickedDate.year,
      pickedDate.month,
      pickedDate.day,
      t.hour,
      t.minute,
    );
    if (!mounted) return;
    setState(() {
      if (isStart) {
        _startTime = combined;
      } else {
        _endTime = combined;
      }
    });
  }

  Future<void> _publishContest() async {
    final l10n = context.l10n;
    final title = _titleController.text.trim();
    final desc = _descController.text.trim();
    final limit = int.tryParse(_limitController.text.trim());

    if (title.isEmpty || desc.isEmpty || limit == null || limit <= 0) {
      _toast(l10n.contestFillRequired);
      return;
    }

    if (_selectedType == ContestType.password &&
        _passwordController.text.trim().isEmpty) {
      _toast(l10n.contestEnterCorrectAnswerErr);
      return;
    }

    setState(() => _publishing = true);
    final parsedItems = int.tryParse(_itemsCountController.text.trim());
    final itemsCount = (parsedItems != null && parsedItems > 0)
        ? parsedItems
        : (_selectedType == ContestType.dartThrow ? 3 : 5);

    final model = ContestModel(
      id: 'contest_${DateTime.now().microsecondsSinceEpoch}',
      title: title,
      description: desc,
      type: _selectedType,
      isEnabled: true,
      logo: _selectedLogo,
      itemsCount: itemsCount,
      currentWord: _keywordController.text.trim(),
      correctAnswer: _passwordController.text.trim(),
      targetCount: limit,
      currentCount: 0,
      publishTime: DateTime.now(),
      startTime: _startTime,
      endTime: _endTime,
      interactionEmoji: _interactionEmojiController.text.trim().isEmpty
          ? '✋'
          : _interactionEmojiController.text.trim(),
      interactionText: _interactionTextController.text.trim().isEmpty
          ? l10n.contestInteractionDefaultBtn
          : _interactionTextController.text.trim(),
    );

    await widget.repository.publishContest(model);
    if (!mounted) return;
    _titleController.clear();
    _descController.clear();
    _keywordController.clear();
    _passwordController.clear();
    setState(() {
      _startTime = null;
      _endTime = null;
      _publishing = false;
    });
    _toast(l10n.contestPublishedToast);
    await _refresh();
  }

  Future<void> _createQuickTestContest(ContestType type) async {
    final l10n = context.l10n;
    final model = ContestModel(
      id: 'contest_${DateTime.now().microsecondsSinceEpoch}',
      title: _typeLabel(context, type),
      description: l10n.contestLiveStarted,
      type: type,
      isEnabled: true,
      logo: 'star',
      itemsCount: type == ContestType.dartThrow ? 3 : 5,
      targetCount: 10,
      currentCount: 0,
      publishTime: DateTime.now(),
      interactionEmoji: '✋',
      interactionText: l10n.contestInteractionDefaultBtn,
      currentWord: type == ContestType.password ? 'health' : '',
      correctAnswer: type == ContestType.password ? 'health' : '',
    );
    await widget.repository.publishContest(model);
    if (!mounted) return;
    _toast(l10n.contestPublishedToast);
    await _refresh();
  }

  Future<void> _clearAllContests() async {
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.contestClearAllTitle),
        content: Text(l10n.contestClearAllBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(l10n.contestClearAllBtn),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await widget.repository.clearAllContests();
    await _refresh();
  }

  void _toast(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), behavior: SnackBarBehavior.floating),
    );
  }

  Future<void> _publishResultsAsPopup(ContestModel contest) async {
    final l10n = context.l10n;
    final participants =
        _participantsById[contest.id] ??
        await widget.repository.loadParticipants(contest.id);
    if (!mounted) return;
    final contestTitle = contest.title.isNotEmpty
        ? contest.title
        : l10n.contestDefaultTitle;
    final title = '🏆 ${l10n.contestResultsSuffix(contestTitle)}';

    final String message;
    if (participants.isEmpty) {
      message = l10n.contestNoWinnersFound;
    } else {
      const medals = ['🥇', '🥈', '🥉'];
      final lines = <String>[];
      final topCount = participants.length > 5 ? 5 : participants.length;
      for (var i = 0; i < topCount; i++) {
        final p = participants[i];
        final rank = i < 3 ? medals[i] : '${i + 1}.';
        final name = p.userName.isNotEmpty
            ? p.userName
            : l10n.contestAnonymousUser;
        final scorePart = p.score != null
            ? ' — ${l10n.contestPointsUnit(p.score!)}'
            : '';
        lines.add('$rank $name$scorePart');
      }
      message = lines.join('\n');
    }

    await _adminRepository.saveAnnouncement(
      GlobalAnnouncement(
        id: 'contest_popup_${contest.id}_${DateTime.now().millisecondsSinceEpoch}',
        title: title,
        message: message,
        type: AnnouncementType.campaign,
        effectShape: 'Konfeti',
        colorHex: '#F59E0B',
        showAsPopup: true,
        isActive: true,
        createdAt: DateTime.now(),
      ),
    );
    if (!mounted) return;
    _toast(l10n.contestPublishedAsPopupToast);
  }

  Future<void> _toggleHomeResultsCard(ContestModel contest) async {
    final l10n = context.l10n;
    final next = !contest.showResultsOnHome;
    await widget.repository.toggleShowResultsOnHome(contest.id, next);
    if (!mounted) return;
    _toast(
      next ? l10n.contestHomeCardAddedToast : l10n.contestHomeCardRemovedToast,
    );
    await _refresh();
  }

  Widget _buildResultsShareActions(BuildContext context, ContestModel contest) {
    final l10n = context.l10n;
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        FilledButton.tonalIcon(
          key: Key('admin_contest_publish_popup_${contest.id}'),
          onPressed: () => _publishResultsAsPopup(contest),
          icon: const Icon(Icons.campaign_rounded, size: 18),
          label: Text(l10n.contestPublishPopupBtn),
        ),
        OutlinedButton.icon(
          key: Key('admin_contest_toggle_card_${contest.id}'),
          onPressed: () => _toggleHomeResultsCard(contest),
          icon: Icon(
            contest.showResultsOnHome
                ? Icons.check_circle_rounded
                : Icons.dashboard_customize_rounded,
            size: 18,
            color: contest.showResultsOnHome
                ? const Color(0xFF16A34A)
                : null,
          ),
          label: Text(
            contest.showResultsOnHome
                ? l10n.contestRemoveHomeCardBtn
                : l10n.contestAddHomeCardBtn,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    if (_loading) return const Center(child: CircularProgressIndicator());

    final activeContest = _contests.where((c) => c.isEnabled).firstOrNull;
    final pastContests =
        _contests.where((c) => c.id != activeContest?.id).toList();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Top shortcut to public Contest Results screen
        Align(
          alignment: Alignment.centerRight,
          child: TextButton.icon(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) =>
                    ContestHistoryScreen(repository: widget.repository),
              ),
            ),
            icon: const Icon(Icons.emoji_events_outlined, size: 18),
            label: Text(l10n.contestMenuResults),
          ),
        ),

        // Quick Test Tools (matching Social Formula Bank)
        _buildQuickTestToolsCard(context),
        const SizedBox(height: 16),

        if (activeContest != null) ...[
          _buildActiveContestCard(context, activeContest),
          const SizedBox(height: 20),
        ] else ...[
          _buildCreateContestCard(context),
          const SizedBox(height: 20),
        ],

        // Past Contests Section
        Text(
          '${l10n.contestTabPast} (${pastContests.length})',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 8),
        if (pastContests.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                l10n.contestNoResultsYet,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          )
        else
          for (final c in pastContests) _buildPastContestTile(context, c),
      ],
    );
  }

  Widget _buildQuickTestToolsCard(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.flash_on_rounded,
                  color: Color(0xFFD9822B),
                  size: 20,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    l10n.contestTestToolsTitle,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton.tonal(
                  key: const Key('admin_quick_dart_btn'),
                  onPressed: () =>
                      _createQuickTestContest(ContestType.dartThrow),
                  child: Text(l10n.contestTestDart),
                ),
                FilledButton.tonal(
                  key: const Key('admin_quick_click_btn'),
                  onPressed: () =>
                      _createQuickTestContest(ContestType.firstClick),
                  child: Text(l10n.contestTestClick),
                ),
                FilledButton.tonal(
                  key: const Key('admin_quick_interaction_btn'),
                  onPressed: () =>
                      _createQuickTestContest(ContestType.interaction),
                  child: Text(l10n.contestTestInteraction),
                ),
                OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.redAccent,
                  ),
                  onPressed: _contests.isEmpty ? null : _clearAllContests,
                  child: Text(l10n.contestClearAllBtn),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActiveContestCard(BuildContext context, ContestModel contest) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final df = DateFormat('dd/MM HH:mm');
    final participants = _participantsById[contest.id] ?? const [];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          key: const Key('admin_active_contest_card'),
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFFE74C3C), Color(0xFFC0392B)],
            ),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    l10n.contestActiveCardLabel,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.85),
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      _typeLabel(context, contest.type),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                contest.title,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                '${contest.startTime != null ? df.format(contest.startTime!) : l10n.contestStartImmediate} — ${contest.endTime != null ? df.format(contest.endTime!) : l10n.contestEndUnlimited}',
                style: TextStyle(color: Colors.white.withValues(alpha: 0.9)),
              ),
              const SizedBox(height: 4),
              Text(
                l10n.contestQuotaProgress(
                  contest.currentCount,
                  contest.targetCount,
                ),
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  fontSize: 15,
                ),
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  key: const Key('admin_stop_contest_btn'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: const Color(0xFFC0392B),
                  ),
                  onPressed: () async {
                    await widget.repository.toggleContestEnabled(
                      contest.id,
                      false,
                    );
                    _toast(l10n.contestStoppedToast);
                    await _refresh();
                  },
                  child: Text(
                    l10n.contestStopBtn,
                    style: const TextStyle(fontWeight: FontWeight.w900),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        _buildResultsShareActions(context, contest),
        const SizedBox(height: 14),
        Text(
          '${l10n.contestParticipantsHeader} (${participants.length})',
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 6),
        if (participants.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Text(l10n.contestNoParticipantsYet),
            ),
          )
        else
          Card(
            child: ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: participants.length,
              separatorBuilder: (_, _) => const Divider(height: 1),
              itemBuilder: (ctx, i) {
                final p = participants[i];
                final isWinner =
                    contest.targetCount > 0 && i < contest.targetCount;
                return ListTile(
                  dense: true,
                  leading: CircleAvatar(
                    radius: 15,
                    backgroundColor: isWinner
                        ? const Color(0xFFFFD700)
                        : theme.colorScheme.surfaceContainerHighest,
                    child: Text(
                      '${i + 1}',
                      style: TextStyle(
                        color: isWinner
                            ? Colors.black
                            : theme.colorScheme.primary,
                        fontWeight: FontWeight.w800,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  title: Text(
                    p.userName.isNotEmpty
                        ? p.userName
                        : l10n.contestAnonymousUser,
                  ),
                  subtitle: Text(
                    DateFormat('dd/MM/yyyy HH:mm:ss').format(p.timestamp),
                  ),
                  trailing: p.score != null
                      ? Text(
                          l10n.contestPointsUnit(p.score!),
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        )
                      : (isWinner
                            ? Chip(
                                label: Text(
                                  l10n.contestWinnerBadge,
                                  style: const TextStyle(fontSize: 11),
                                ),
                              )
                            : null),
                );
              },
            ),
          ),
      ],
    );
  }

  Widget _buildCreateContestCard(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final df = DateFormat('dd/MM/yyyy HH:mm');

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.contestTabActiveOrCreate,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<ContestType>(
              initialValue: _selectedType,
              decoration: InputDecoration(
                labelText: l10n.contestFieldType,
                border: const OutlineInputBorder(),
              ),
              items: ContestType.values
                  .map(
                    (t) => DropdownMenuItem(
                      value: t,
                      child: Text(_typeLabel(context, t)),
                    ),
                  )
                  .toList(),
              onChanged: (v) {
                if (v == null) return;
                setState(() {
                  _selectedType = v;
                  _itemsCountController.text =
                      v == ContestType.dartThrow ? '3' : '5';
                });
              },
            ),
            const SizedBox(height: 10),
            TextField(
              key: const Key('admin_contest_title_field'),
              controller: _titleController,
              decoration: InputDecoration(
                labelText: l10n.contestFieldTitle,
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              key: const Key('admin_contest_desc_field'),
              controller: _descController,
              maxLines: 2,
              decoration: InputDecoration(
                labelText: l10n.contestFieldDescription,
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    key: const Key('admin_contest_limit_field'),
                    controller: _limitController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: l10n.contestFieldLimit,
                      border: const OutlineInputBorder(),
                    ),
                  ),
                ),
                if (_selectedType == ContestType.firstClick ||
                    _selectedType == ContestType.dartThrow) ...[
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: _itemsCountController,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: l10n.contestFieldItemsCount,
                        border: const OutlineInputBorder(),
                      ),
                    ),
                  ),
                ],
              ],
            ),
            if (_selectedType == ContestType.firstClick) ...[
              const SizedBox(height: 12),
              Text(
                l10n.contestFieldIcon,
                style: theme.textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _logoOptions.map((logo) {
                  final selected = _selectedLogo == logo;
                  return ChoiceChip(
                    selected: selected,
                    label: Icon(resolveContestLogoIcon(logo), size: 18),
                    onSelected: (_) => setState(() => _selectedLogo = logo),
                  );
                }).toList(),
              ),
            ],
            if (_selectedType == ContestType.password) ...[
              const SizedBox(height: 10),
              TextField(
                controller: _keywordController,
                decoration: InputDecoration(
                  labelText: l10n.contestFieldKeyword,
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                key: const Key('admin_contest_answer_field'),
                controller: _passwordController,
                decoration: InputDecoration(
                  labelText: l10n.contestFieldCorrectAnswer,
                  border: const OutlineInputBorder(),
                ),
              ),
            ],
            if (_selectedType == ContestType.interaction) ...[
              const SizedBox(height: 10),
              Row(
                children: [
                  SizedBox(
                    width: 84,
                    child: TextField(
                      controller: _interactionEmojiController,
                      textAlign: TextAlign.center,
                      decoration: InputDecoration(
                        labelText: l10n.contestFieldEmoji,
                        border: const OutlineInputBorder(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: _interactionTextController,
                      decoration: InputDecoration(
                        labelText: l10n.contestFieldButtonText,
                        hintText: l10n.contestInteractionDefaultBtn,
                        border: const OutlineInputBorder(),
                      ),
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _pickDateTime(true),
                    icon: const Icon(Icons.play_circle_outline, size: 16),
                    label: Text(
                      _startTime == null
                          ? '${l10n.contestStartLabel}: ${l10n.contestStartImmediate}'
                          : df.format(_startTime!),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _pickDateTime(false),
                    icon: const Icon(Icons.stop_circle_outlined, size: 16),
                    label: Text(
                      _endTime == null
                          ? '${l10n.contestEndLabel}: ${l10n.contestEndUnlimited}'
                          : df.format(_endTime!),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: FilledButton.icon(
                key: const Key('admin_publish_contest_btn'),
                onPressed: _publishing ? null : _publishContest,
                icon: const Icon(Icons.rocket_launch_outlined),
                label: Text(
                  l10n.contestPublishBtn,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPastContestTile(BuildContext context, ContestModel contest) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(12),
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
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                ActionChip(
                  label: Text(
                    contest.isEnabled
                        ? l10n.contestStatusLive
                        : l10n.contestStatusPaused,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  onPressed: () async {
                    final next = !contest.isEnabled;
                    await widget.repository.toggleContestEnabled(
                      contest.id,
                      next,
                    );
                    _toast(
                      next
                          ? l10n.contestToggleLiveToast
                          : l10n.contestTogglePausedToast,
                    );
                    await _refresh();
                  },
                ),
                IconButton(
                  icon: const Icon(
                    Icons.delete_outline,
                    color: Colors.redAccent,
                    size: 20,
                  ),
                  onPressed: () async {
                    await widget.repository.deleteContest(contest.id);
                    await _refresh();
                  },
                ),
              ],
            ),
            Text(
              '${_typeLabel(context, contest.type)} • ${l10n.contestQuotaProgress(contest.currentCount, contest.targetCount)}',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 10),
            _buildResultsShareActions(context, contest),
          ],
        ),
      ),
    );
  }
}
