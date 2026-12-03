import 'dart:async';

import 'package:flutter/material.dart';
import 'package:visualcheckup/core/l10n/l10n_extensions.dart';
import 'package:visualcheckup/core/services/voice_read_aloud_service.dart';
import 'package:visualcheckup/core/theme/app_theme.dart';
import 'package:visualcheckup/features/subscription/data/subscription_repository.dart';
import 'package:visualcheckup/features/subscription/presentation/screens/pro_paywall_screen.dart';

/// Pro-gated "Read Aloud" button that opens an upgrade popup + paywall for
/// non-Pro users and reads the supplied health content aloud for Pro members.
class ProVoiceReadButton extends StatefulWidget {
  const ProVoiceReadButton({
    super.key,
    required this.sessionId,
    required this.textBuilder,
    this.subscriptionRepository,
    this.userId,
    this.voiceService,
    this.onUpgradedToPro,
    this.compact = false,
    this.buttonKey,
  });

  final String sessionId;
  final String Function() textBuilder;
  final SubscriptionRepository? subscriptionRepository;
  final String? userId;
  final VoiceReadAloudService? voiceService;
  final VoidCallback? onUpgradedToPro;
  final bool compact;
  final Key? buttonKey;

  @override
  State<ProVoiceReadButton> createState() => _ProVoiceReadButtonState();
}

class _ProVoiceReadButtonState extends State<ProVoiceReadButton> {
  late final VoiceReadAloudService _voiceService;
  bool _isPro = false;
  bool _checking = false;

  SubscriptionRepository get _subRepo =>
      widget.subscriptionRepository ?? SubscriptionRepository();

  @override
  void initState() {
    super.initState();
    _voiceService = widget.voiceService ?? VoiceReadAloudService.instance;
    _voiceService.addListener(_onVoiceStateChanged);
    unawaited(_loadProStatus());
  }

  @override
  void dispose() {
    _voiceService.removeListener(_onVoiceStateChanged);
    if (_voiceService.isSpeakingId(widget.sessionId)) {
      unawaited(_voiceService.stop(onlySessionId: widget.sessionId));
    }
    super.dispose();
  }

  void _onVoiceStateChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _loadProStatus() async {
    try {
      final sub = await _subRepo.loadSubscription(uid: widget.userId);
      if (!mounted) return;
      if (_isPro != sub.isPro) {
        setState(() => _isPro = sub.isPro);
      }
    } catch (_) {}
  }

  Future<void> _onPressed() async {
    if (_checking) return;

    if (_voiceService.isSpeakingId(widget.sessionId)) {
      await _voiceService.stop(onlySessionId: widget.sessionId);
      return;
    }

    setState(() => _checking = true);
    bool isPro = false;
    try {
      final sub = await _subRepo.loadSubscription(uid: widget.userId);
      isPro = sub.isPro;
    } finally {
      if (mounted) {
        setState(() {
          _checking = false;
          _isPro = isPro;
        });
      }
    }
    if (!mounted) return;

    if (!isPro) {
      final wantsUpgrade = await _showProPopupDialog();
      if (wantsUpgrade != true || !mounted) return;

      await Navigator.of(context).push<bool>(
        MaterialPageRoute<bool>(
          builder: (_) => ProPaywallScreen(
            repository: _subRepo,
            userId: widget.userId,
          ),
        ),
      );
      if (!mounted) return;

      final refreshed = await _subRepo.loadSubscription(uid: widget.userId);
      if (!mounted) return;
      setState(() => _isPro = refreshed.isPro);
      if (!refreshed.isPro) return;
      widget.onUpgradedToPro?.call();
    }

    await _speakCurrentText();
  }

  Future<bool?> _showProPopupDialog() {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    const gold = Color(0xFFD97706);

    return showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        key: const Key('voice_read_pro_popup_dialog'),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(color: gold.withValues(alpha: 0.45), width: 1.5),
        ),
        icon: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: gold.withValues(alpha: 0.14),
            shape: BoxShape.circle,
          ),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.workspace_premium_rounded, color: gold, size: 28),
              SizedBox(width: 4),
              Icon(Icons.volume_up_rounded, color: gold, size: 26),
            ],
          ),
        ),
        title: Text(
          l10n.voiceReadProTitle,
          textAlign: TextAlign.center,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w900,
          ),
        ),
        content: Text(
          l10n.voiceReadProBody,
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyMedium?.copyWith(
            height: 1.45,
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton.icon(
            key: const Key('voice_read_pro_upgrade_btn'),
            style: FilledButton.styleFrom(
              backgroundColor: gold,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(dialogCtx).pop(true),
            icon: const Icon(Icons.workspace_premium_rounded, size: 18),
            label: Text(l10n.voiceReadProUpgradeBtn),
          ),
        ],
      ),
    );
  }

  Future<void> _speakCurrentText() async {
    final l10n = context.l10n;
    final languageCode = Localizations.localeOf(context).languageCode;
    final text = widget.textBuilder();
    final ok = await _voiceService.toggleSpeak(
      sessionId: widget.sessionId,
      text: text,
      languageCode: languageCode,
    );
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.voiceReadUnavailableMsg)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isSpeaking = _voiceService.isSpeakingId(widget.sessionId);
    final accent = isSpeaking ? const Color(0xFFDC2626) : AppTheme.primaryTeal;

    return OutlinedButton(
      key: widget.buttonKey,
      onPressed: _checking ? null : _onPressed,
      style: OutlinedButton.styleFrom(
        foregroundColor: accent,
        backgroundColor: accent.withValues(alpha: isSpeaking ? 0.12 : 0.06),
        side: BorderSide(color: accent.withValues(alpha: 0.45)),
        padding: EdgeInsets.symmetric(
          horizontal: widget.compact ? 10 : 12,
          vertical: widget.compact ? 6 : 8,
        ),
        visualDensity:
            widget.compact ? VisualDensity.compact : VisualDensity.standard,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (_checking)
            SizedBox(
              width: 15,
              height: 15,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: accent,
              ),
            )
          else
            Icon(
              isSpeaking ? Icons.stop_circle_rounded : Icons.volume_up_rounded,
              size: 18,
            ),
          const SizedBox(width: 6),
          Text(
            isSpeaking ? l10n.voiceStopReadingBtn : l10n.voiceReadAloudBtn,
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5),
          ),
          if (!isSpeaking && !_isPro) ...[
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
              decoration: BoxDecoration(
                color: const Color(0xFFD97706).withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(
                  color: const Color(0xFFD97706).withValues(alpha: 0.45),
                ),
              ),
              child: const Text(
                'PRO',
                style: TextStyle(
                  fontSize: 9.5,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFFB45309),
                  letterSpacing: 0.4,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
