import 'package:flutter/material.dart';
import 'package:visualcheckup/core/l10n/l10n_extensions.dart';

/// In-app KVKK, GDPR, and Medical Privacy Policy screen required for
/// Google Play & Apple App Store Health category compliance.
class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

  static Future<void> open(BuildContext context) {
    return Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const PrivacyPolicyScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isTr = context.l10n.localeName == 'tr';

    return Scaffold(
      appBar: AppBar(
        title: Text(
          isTr
              ? 'Gizlilik Politikası & KVKK'
              : 'Privacy Policy & Data Protection',
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        children: [
          Card(
            color: colorScheme.primaryContainer.withValues(alpha: 0.35),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.verified_user_outlined,
                    color: colorScheme.primary,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      isTr
                          ? 'VisualCheckUp gizlilik odaklı (Local-First) tasarlanmıştır. Sağlık verileriniz varsayılan olarak cihazınızda saklanır. İsteğe bağlı bulut özellikleri kullanıldığında ilgili veriler bu politikada belirtilen hizmet sağlayıcılarla işlenebilir.'
                          : 'VisualCheckUp is designed Local-First with privacy at its core. Your health data stays on your device by default. When optional cloud features are enabled, only the necessary data for those actions is processed with the service providers listed below.',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          _PolicySection(
            title: isTr
                ? '1. Cihaz İçi Veri Saklama (Varsayılan)'
                : '1. On-Device Storage (Default)',
            body: isTr
                ? 'Kan tahlili sonuçları, tansiyon ve şeker ölçümleri, görsel kontrol geçmişi ve çekilen kontrol fotoğrafları varsayılan olarak yalnızca telefonunuzdaki özel uygulama alanında saklanır. Fotoğraflar cihaz galerisine otomatik eklenmez.'
                : 'Lab test results, blood pressure & glucose logs, visual check history, and captured photos are stored exclusively in your device\'s private app storage by default. Photos are never automatically added to your system photo gallery.',
          ),
          _PolicySection(
            title: isTr
                ? '2. İsteğe Bağlı Bulut Yedekleme (Firebase)'
                : '2. Optional Cloud Backup (Firebase)',
            body: isTr
                ? 'Ayarlar menüsünden açık rızanızla Bulut Yedeklemeyi etkinleştirirseniz, verileriniz yalnızca kendi Google/Apple hesabınıza özel Firebase Firestore alanında saklanır. Güvenlik kuralları (firestore.rules) gereği hesabınız dışındaki hiçbir kullanıcı bu verilere erişemez.'
                : 'If you explicitly enable Cloud Backup in Settings, your records are stored in a private Firebase Firestore space linked solely to your Google/Apple account. Strict Firestore security rules ensure no other user can access your data.',
          ),
          _PolicySection(
            title: isTr
                ? '3. İsteğe Bağlı Yapay Zeka (Gemini Vision) Analizi'
                : '3. Optional Cloud AI Analysis (Gemini Vision)',
            body: isTr
                ? 'Varsayılan analiz 0 maliyetle cihaz içinde çalışır. İsteğe bağlı Bulut Yapay Zeka açık olduğunda yalnızca analiz için seçtiğiniz fotoğraf veya belge güvenli bağlantıyla Google Gemini hizmetinde geçici olarak değerlendirilir; reklam veya profilleme amacıyla kullanılmaz.'
                : 'On-device analysis runs locally by default at zero cost. When optional Cloud AI is turned on, only the photo or document you select for analysis is securely sent to Google Gemini for temporary processing and is never used for advertising or profiling.',
          ),
          _PolicySection(
            title: isTr
                ? '4. Pro İlaç Prospektüsü Özeti'
                : '4. Pro Medication Leaflet Summary',
            body: isTr
                ? 'Bu isteğe bağlı özellikte aradığınız ilaç adı resmi DailyMed kaynağında aranır; bulunan ABD ilaç etiketi, yapay zeka özeti oluşturulması için Google Gemini hizmetine gönderilir. DailyMed etiketi ülkenizdeki kutu içi prospektüsten farklı olabilir. Özet tıbbi tavsiye değildir.'
                : 'When using this optional feature, your medication query searches the official DailyMed database, and the retrieved US drug label is summarized via Google Gemini. DailyMed labels may differ from packaging in your region, and summaries do not constitute medical advice.',
          ),
          _PolicySection(
            title: isTr
                ? '5. KVKK & GDPR Haklarınız (Veri Silme)'
                : '5. GDPR & Data Deletion Rights',
            body: isTr
                ? 'Yan menüdeki "Hesabı Sil" seçeneği ile hem cihazınızdaki hem de (etkinse) Firebase bulutundaki tüm sağlık kayıtlarınızı, fotoğraflarınızı ve oturum bilgilerinizi tek dokunuşla kalıcı olarak silebilirsiniz.'
                : 'You can permanently erase all local health records, photos, session data, and (if enabled) Firebase cloud data with a single tap via "Delete Account" in the side menu.',
          ),
          _PolicySection(
            title: isTr
                ? '6. Tıbbi Sorumluluk Reddi'
                : '6. Medical Disclaimer',
            body: isTr
                ? 'VisualCheckUp tıbbi bir cihaz değildir; kesin tanı koymaz veya tedavi önermez. Tüm görsel ve tahlil özetleri yalnızca kişisel farkındalık ve doktor muayenesine hazırlık amaçlıdır. Acil belirtilerde 112’ye veya en yakın sağlık kuruluşuna başvurun.'
                : 'VisualCheckUp is not a medical device and does not diagnose or prescribe treatments. All visual and lab summaries are for personal wellness awareness and doctor-visit preparation only. In an emergency, contact your local emergency services immediately.',
          ),
        ],
      ),
    );
  }
}

class _PolicySection extends StatelessWidget {
  const _PolicySection({required this.title, required this.body});

  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                body,
                style: theme.textTheme.bodyMedium?.copyWith(
                  height: 1.45,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
