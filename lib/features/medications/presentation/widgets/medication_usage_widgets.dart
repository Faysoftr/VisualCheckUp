import 'package:flutter/material.dart';
import 'package:visualcheckup/features/medications/domain/medication_reminder.dart';
import 'package:visualcheckup/features/medications/domain/medication_usage.dart';
import 'package:visualcheckup/core/l10n/l10n_extensions.dart';

class MedicationUsageCard extends StatelessWidget {
  const MedicationUsageCard({
    super.key,
    required this.medication,
    required this.linkedAlarm,
    required this.isLeafletLoading,
    required this.onFindLeaflet,
    required this.canSharePublicly,
    required this.onEdit,
    required this.onDelete,
    required this.onManageAlarm,
    required this.onShareChanged,
  });

  final MedicationUsage medication;
  final MedicationReminder? linkedAlarm;
  final bool isLeafletLoading;
  final VoidCallback onFindLeaflet;
  final bool canSharePublicly;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onManageAlarm;
  final ValueChanged<bool> onShareChanged;

  String _formatQuantity(double value) => value == value.roundToDouble()
      ? value.toInt().toString()
      : value.toStringAsFixed(2);

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final unit = medication.unit.trim();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: scheme.primaryContainer,
                  child: Icon(Icons.medication_rounded, color: scheme.primary),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        medication.name,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      if (medication.condition.trim().isNotEmpty)
                        Text(
                          medication.condition,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: l10n.medUsageEdit,
                  onPressed: onEdit,
                  icon: const Icon(Icons.edit_outlined),
                ),
                IconButton(
                  tooltip: l10n.medUsageDelete,
                  onPressed: onDelete,
                  icon: const Icon(Icons.delete_outline_rounded),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _UsageAmountChip(
                  label: l10n.medUsageDaily,
                  value: '${_formatQuantity(medication.dailyQuantity)} $unit',
                ),
                _UsageAmountChip(
                  label: l10n.medUsageMonthly,
                  value: '${_formatQuantity(medication.monthlyQuantity)} $unit',
                ),
              ],
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: onManageAlarm,
              icon: const Icon(Icons.alarm_add_rounded),
              label: Text(
                linkedAlarm == null
                    ? l10n.medUsageAlarmLink
                    : '${linkedAlarm!.formattedTime} • ${linkedAlarm!.title}',
              ),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: isLeafletLoading ? null : onFindLeaflet,
              icon: isLeafletLoading
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.menu_book_outlined),
              label: Text(l10n.medLeafletFind),
            ),
            if (canSharePublicly)
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                value: medication.showOnCommunityProfile,
                onChanged: onShareChanged,
                title: Text(l10n.medUsageShareProfile),
                subtitle: Text(l10n.medUsageShareWarning),
              ),
          ],
        ),
      ),
    );
  }
}

class _UsageAmountChip extends StatelessWidget {
  const _UsageAmountChip({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: scheme.secondaryContainer.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: Theme.of(
              context,
            ).textTheme.labelSmall?.copyWith(color: scheme.onSurfaceVariant),
          ),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w800)),
        ],
      ),
    );
  }
}

class MedicationUsageEditor extends StatefulWidget {
  const MedicationUsageEditor({
    super.key,
    required this.allowPublicSharing,
    this.existing,
  });

  final MedicationUsage? existing;
  final bool allowPublicSharing;

  @override
  State<MedicationUsageEditor> createState() => _MedicationUsageEditorState();
}

class _MedicationUsageEditorState extends State<MedicationUsageEditor> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _conditionController;
  late final TextEditingController _amountController;
  late final TextEditingController _unitController;
  late int _dosesPerDay;
  late bool _showOnCommunityProfile;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _nameController = TextEditingController(text: existing?.name ?? '');
    _conditionController = TextEditingController(
      text: existing?.condition ?? '',
    );
    _amountController = TextEditingController(
      text: existing?.amountPerDose.toString() ?? '1',
    );
    _unitController = TextEditingController(
      text:
          existing?.unit ??
          (WidgetsBinding.instance.platformDispatcher.locale.languageCode ==
                  'tr'
              ? 'adet'
              : 'tablet'),
    );
    _dosesPerDay = existing?.dosesPerDay ?? 1;
    _showOnCommunityProfile = existing?.showOnCommunityProfile ?? true;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _conditionController.dispose();
    _amountController.dispose();
    _unitController.dispose();
    super.dispose();
  }

  void _save() {
    final l10n = context.l10n;
    final amount = double.tryParse(
      _amountController.text.trim().replaceAll(',', '.'),
    );
    if (!_formKey.currentState!.validate() ||
        amount == null ||
        !amount.isFinite ||
        amount <= 0 ||
        _unitController.text.trim().isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.medUsageInvalidInput)));
      return;
    }

    final existing = widget.existing;
    Navigator.of(context).pop(
      MedicationUsage(
        id: existing?.id ?? 'med_use_${DateTime.now().microsecondsSinceEpoch}',
        name: _nameController.text.trim(),
        condition: _conditionController.text.trim(),
        amountPerDose: amount,
        unit: _unitController.text.trim(),
        dosesPerDay: _dosesPerDay,
        createdAt: existing?.createdAt ?? DateTime.now(),
        linkedAlarmId: existing?.linkedAlarmId,
        showOnCommunityProfile:
            widget.allowPublicSharing && _showOnCommunityProfile,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return AlertDialog(
      title: Text(
        widget.existing == null ? l10n.medUsageAdd : l10n.medUsageEdit,
      ),
      content: SizedBox(
        width: 440,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  key: const Key('med_usage_name_field'),
                  controller: _nameController,
                  autofocus: true,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(labelText: l10n.medUsageName),
                  validator: (value) =>
                      value == null || value.trim().isEmpty ? '' : null,
                ),
                const SizedBox(height: 10),
                TextFormField(
                  key: const Key('med_usage_condition_field'),
                  controller: _conditionController,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(
                    labelText: l10n.medUsageCondition,
                  ),
                ),
                const SizedBox(height: 10),
                TextFormField(
                  key: const Key('med_usage_amount_field'),
                  controller: _amountController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: InputDecoration(labelText: l10n.medUsageDose),
                  validator: (value) {
                    final amount = double.tryParse(
                      (value?.trim() ?? '').replaceAll(',', '.'),
                    );
                    return amount == null || !amount.isFinite || amount <= 0
                        ? ''
                        : null;
                  },
                ),
                const SizedBox(height: 10),
                TextFormField(
                  key: const Key('med_usage_unit_field'),
                  controller: _unitController,
                  decoration: InputDecoration(labelText: l10n.medUsageUnit),
                  validator: (value) =>
                      value == null || value.trim().isEmpty ? '' : null,
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<int>(
                  key: const Key('med_usage_doses_per_day_field'),
                  initialValue: _dosesPerDay,
                  decoration: InputDecoration(
                    labelText: l10n.medUsageDosesPerDay,
                  ),
                  items: [
                    for (int count = 1; count <= 12; count++)
                      DropdownMenuItem(value: count, child: Text('$count')),
                  ],
                  onChanged: (value) {
                    if (value != null) {
                      setState(() => _dosesPerDay = value);
                    }
                  },
                ),
                if (widget.allowPublicSharing) ...[
                  const SizedBox(height: 12),
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    value: _showOnCommunityProfile,
                    onChanged: (value) =>
                        setState(() => _showOnCommunityProfile = value),
                    title: Text(
                      l10n.medUsageShareProfile,
                      style: theme.textTheme.bodyMedium,
                    ),
                    subtitle: Text(
                      l10n.medUsageShareWarning,
                      style: theme.textTheme.bodySmall,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          key: const Key('med_usage_save_button'),
          onPressed: _save,
          child: Text(l10n.medUsageSave),
        ),
      ],
    );
  }
}
