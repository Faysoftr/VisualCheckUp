import 'package:flutter/material.dart';
import 'package:visualcheckup/core/l10n/l10n_extensions.dart';

class PublicMedicationProfileCard extends StatelessWidget {
  const PublicMedicationProfileCard({super.key, required this.medications});

  final List<Map<String, dynamic>> medications;

  String _formatQuantity(dynamic raw) {
    final value = (raw as num?)?.toDouble();
    if (value == null || !value.isFinite) return '—';
    return value == value.roundToDouble()
        ? value.toInt().toString()
        : value.toStringAsFixed(2);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.medication_rounded, color: scheme.primary),
                const SizedBox(width: 8),
                Text(
                  l10n.medUsageTab,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const Spacer(),
                const Icon(Icons.public_rounded, size: 16),
              ],
            ),
            const SizedBox(height: 10),
            for (final medication in medications) ...[
              if (medications.indexOf(medication) > 0)
                const Divider(height: 18),
              Text(
                (medication['name'] as String?) ?? '',
                style: theme.textTheme.bodyLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              if ((medication['condition'] as String? ?? '').trim().isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text(
                    medication['condition'] as String,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ),
              const SizedBox(height: 4),
              Text(
                '${l10n.medUsageDaily}: '
                '${_formatQuantity(medication['dailyQuantity'])} '
                '${medication['unit'] ?? ''} • '
                '${l10n.medUsageMonthly}: '
                '${_formatQuantity(medication['monthlyQuantity'])} '
                '${medication['unit'] ?? ''}',
                style: theme.textTheme.bodySmall,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
