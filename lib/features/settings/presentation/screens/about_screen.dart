import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:visualcheckup/core/l10n/l10n_extensions.dart';
import 'package:visualcheckup/core/theme/app_theme.dart';
import 'package:visualcheckup/features/checkup/presentation/widgets/disclaimer_dialog.dart';
import 'package:visualcheckup/features/settings/presentation/screens/privacy_policy_screen.dart';

/// Displays app identity, developer contact email, official website,
/// and quick access to Privacy Policy & Medical Disclaimer.
class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  static const String supportEmail = 'mycomputerwebtr@gmail.com';
  static const String websiteUrl = 'https://visualcheckup.blogspot.com';
  static const String appVersion = '1.0.0';
  static const String developerName = 'Faysoft';

  static Future<void> open(BuildContext context) {
    return Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const AboutScreen()),
    );
  }

  Future<void> _launchExternal(Uri uri) async {
    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      // Ignore launcher unavailability on headless/test hosts.
    }
  }

  Future<void> _copyEmail(BuildContext context) async {
    final l10n = context.l10n;
    await Clipboard.setData(const ClipboardData(text: supportEmail));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(l10n.aboutEmailCopied),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final l10n = context.l10n;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.menuAbout)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(
                      color: AppTheme.primaryTeal.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: const Icon(
                      Icons.health_and_safety_outlined,
                      size: 36,
                      color: AppTheme.primaryTeal,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    l10n.appTitle,
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    l10n.aboutSubtitle,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: colorScheme.primaryContainer.withValues(alpha: 0.5),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      'v$appVersion',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: colorScheme.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Column(
              children: [
                ListTile(
                  key: const Key('about_email_tile'),
                  leading: Icon(
                    Icons.mail_outline_rounded,
                    color: colorScheme.primary,
                  ),
                  title: Text(
                    l10n.aboutContactEmailLabel,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: const Text(supportEmail),
                  trailing: IconButton(
                    key: const Key('about_copy_email_btn'),
                    tooltip: l10n.aboutEmailCopied,
                    icon: const Icon(Icons.copy_rounded, size: 20),
                    onPressed: () => _copyEmail(context),
                  ),
                  onTap: () => _launchExternal(
                    Uri(scheme: 'mailto', path: supportEmail),
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  key: const Key('about_website_tile'),
                  leading: Icon(
                    Icons.language_rounded,
                    color: colorScheme.primary,
                  ),
                  title: Text(
                    l10n.aboutWebsiteLabel,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: const Text(websiteUrl),
                  trailing: const Icon(Icons.open_in_new_rounded, size: 18),
                  onTap: () => _launchExternal(Uri.parse(websiteUrl)),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: Icon(
                    Icons.code_rounded,
                    color: colorScheme.primary,
                  ),
                  title: Text(
                    l10n.aboutDeveloperLabel,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  trailing: Text(
                    developerName,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: Icon(
                    Icons.verified_outlined,
                    color: colorScheme.primary,
                  ),
                  title: Text(
                    l10n.aboutVersionLabel,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  trailing: Text(
                    appVersion,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: Icon(
                    Icons.privacy_tip_outlined,
                    color: colorScheme.primary,
                  ),
                  title: Text(
                    context.l10n.localeName == 'tr'
                        ? 'Gizlilik Politikası & KVKK'
                        : 'Privacy Policy & Data Protection',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => PrivacyPolicyScreen.open(context),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: Icon(
                    Icons.info_outline_rounded,
                    color: colorScheme.primary,
                  ),
                  title: Text(
                    l10n.menuDisclaimer,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () =>
                      DisclaimerDialog.show(context, initiallyAgreed: true),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Card(
            color: colorScheme.tertiaryContainer.withValues(alpha: 0.35),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.medical_information_outlined,
                    color: colorScheme.tertiary,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      l10n.disclaimerShort,
                      style: theme.textTheme.bodySmall?.copyWith(height: 1.45),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
