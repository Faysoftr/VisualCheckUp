import 'package:flutter/material.dart';
import 'package:visualcheckup/core/l10n/l10n_extensions.dart';
import 'package:visualcheckup/features/widgets_hub/data/quick_widgets_preferences.dart';

class WidgetsManagerScreen extends StatefulWidget {
  const WidgetsManagerScreen({super.key});

  @override
  State<WidgetsManagerScreen> createState() => _WidgetsManagerScreenState();
}

class _WidgetsManagerScreenState extends State<WidgetsManagerScreen> {
  bool _hubVisible = true;
  List<QuickWidgetType> _enabled = List<QuickWidgetType>.from(
    QuickWidgetsPreferences.defaultEnabled,
  );
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final visible = await QuickWidgetsPreferences.isHubVisible();
    final enabled = await QuickWidgetsPreferences.loadEnabledWidgets();
    if (!mounted) return;
    setState(() {
      _hubVisible = visible;
      _enabled = enabled;
      _loading = false;
    });
  }

  Future<void> _pinToAndroid(String widgetType, String label) async {
    final isTr = context.l10n.localeName == 'tr';
    final pinned = await QuickWidgetsPreferences.requestPinNativeHomeWidget(
      widgetType: widgetType,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          isTr
              ? (pinned
                  ? '📱 "$label" Android ana ekranına eklenmek üzere gönderildi! Açılan sistem penceresinden onaylayın.'
                  : 'Android telefonunuzun ana ekranına basılı tutup "Widget’lar > VisualCheckUp" altından "$label" widget’ını sürükleyip ekleyebilirsiniz.')
              : (pinned
                  ? '📱 "$label" was sent to your Android home screen! Confirm in the system popup.'
                  : 'Long-press your Android home screen and drag "$label" from "Widgets > VisualCheckUp".'),
        ),
      ),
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
              ? 'Widget Merkezi (Android & Uygulama)'
              : 'Widget Hub (Android & In-App)',
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
              children: [
                // 1. Android Home Screen Native Widgets Section
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF0F172A), Color(0xFF0F766E)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(22),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.android_rounded,
                            color: Color(0xFF5EEAD4),
                            size: 24,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              isTr
                                  ? 'Android Telefon Ana Ekran Widget’ları'
                                  : 'Android Home Screen Widgets',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        isTr
                            ? 'Aşağıdaki butonlarla istediğiniz takip widget’ını doğrudan Android telefonunuzun ana ekranına ekleyebilirsiniz. (Kaldırmak istediğinizde telefon ana ekranında widget’a basılı tutup "Kaldır" demeniz yeterlidir.)'
                            : 'Tap below to pin any tracker widget directly to your Android home screen. (To remove one later, long-press it on your home screen and choose "Remove".)',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.88),
                          fontSize: 12.5,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 14),
                      _AndroidWidgetPinTile(
                        key: const Key('android_pin_all_btn'),
                        title: isTr
                            ? 'VisualCheckUp • Tümü Bir Arada (4’lü Özet)'
                            : 'VisualCheckUp • All-in-One (4 Summary)',
                        subtitle: isTr
                            ? 'Yürüyüş, Bırakma Kazancı, Tansiyon/Şeker ve Alarm tek kartta'
                            : 'Steps, Quit Gains, BP/Sugar & Alarms in one card',
                        icon: Icons.dashboard_customize_rounded,
                        accent: const Color(0xFF2DD4BF),
                        addLabel: isTr ? 'Ekle' : 'Add',
                        onPin: () => _pinToAndroid(
                          'all',
                          isTr
                              ? 'VisualCheckUp • Tümü Bir Arada'
                              : 'VisualCheckUp • All-in-One',
                        ),
                      ),
                      const SizedBox(height: 8),
                      _AndroidWidgetPinTile(
                        key: const Key('android_pin_pedometer_btn'),
                        title: isTr
                            ? 'VisualCheckUp • Adım Sayar & Yürüyüş'
                            : 'VisualCheckUp • Step Counter & Walking',
                        subtitle: isTr
                            ? 'Anlık veya sürekli mod adım sayısı ve hedef'
                            : 'Live or continuous mode step count & goal',
                        icon: Icons.directions_walk_rounded,
                        accent: const Color(0xFF38BDF8),
                        addLabel: isTr ? 'Ekle' : 'Add',
                        onPin: () => _pinToAndroid(
                          'pedometer',
                          isTr
                              ? 'VisualCheckUp • Adım Sayar'
                              : 'VisualCheckUp • Step Counter',
                        ),
                      ),
                      const SizedBox(height: 8),
                      _AndroidWidgetPinTile(
                        key: const Key('android_pin_water_btn'),
                        title: isTr
                            ? 'VisualCheckUp • Su Takibi (+250 ml)'
                            : 'VisualCheckUp • Water Tracker (+250 ml)',
                        subtitle: isTr
                            ? 'Günlük su hedefi ve ana ekrandan tek dokunuşla su ekleme'
                            : 'Daily water target & one-tap logging from home screen',
                        icon: Icons.water_drop_rounded,
                        accent: const Color(0xFF06B6D4),
                        addLabel: isTr ? 'Ekle' : 'Add',
                        onPin: () => _pinToAndroid(
                          'water',
                          isTr
                              ? 'VisualCheckUp • Su Takibi'
                              : 'VisualCheckUp • Water Tracker',
                        ),
                      ),
                      const SizedBox(height: 8),
                      _AndroidWidgetPinTile(
                        key: const Key('android_pin_sobriety_btn'),
                        title: isTr
                            ? 'VisualCheckUp • Sigara & Alkol Bırakma'
                            : 'VisualCheckUp • Quit Smoking & Alcohol',
                        subtitle: isTr
                            ? 'Kaçıncı gün, bugünkü kazanç ve kazanılan ömür'
                            : 'Streak day, savings, and life regained',
                        icon: Icons.smoke_free_rounded,
                        accent: const Color(0xFF4ADE80),
                        addLabel: isTr ? 'Ekle' : 'Add',
                        onPin: () => _pinToAndroid(
                          'sobriety',
                          isTr
                              ? 'VisualCheckUp • Sigara & Alkol Bırakma'
                              : 'VisualCheckUp • Quit Tracker',
                        ),
                      ),
                      const SizedBox(height: 8),
                      _AndroidWidgetPinTile(
                        key: const Key('android_pin_vitals_btn'),
                        title: isTr
                            ? 'VisualCheckUp • Şeker & Tansiyon'
                            : 'VisualCheckUp • BP & Blood Sugar',
                        subtitle: isTr
                            ? 'Son tansiyon (mmHg) ve kan şekeri (mg/dL)'
                            : 'Latest blood pressure (mmHg) & glucose (mg/dL)',
                        icon: Icons.monitor_heart_rounded,
                        accent: const Color(0xFFFB7185),
                        addLabel: isTr ? 'Ekle' : 'Add',
                        onPin: () => _pinToAndroid(
                          'vitals',
                          isTr
                              ? 'VisualCheckUp • Şeker & Tansiyon'
                              : 'VisualCheckUp • BP & Sugar',
                        ),
                      ),
                      const SizedBox(height: 8),
                      _AndroidWidgetPinTile(
                        key: const Key('android_pin_alarms_btn'),
                        title: isTr
                            ? 'VisualCheckUp • İlaç & Su Alarmı'
                            : 'VisualCheckUp • Meds & Water Alarms',
                        subtitle: isTr
                            ? 'Sıradaki aktif ilaç veya su hatırlatıcısı'
                            : 'Next upcoming medication or hydration reminder',
                        icon: Icons.alarm_on_rounded,
                        accent: const Color(0xFFFBBF24),
                        addLabel: isTr ? 'Ekle' : 'Add',
                        onPin: () => _pinToAndroid(
                          'alarms',
                          isTr
                              ? 'VisualCheckUp • İlaç & Su Alarmı'
                              : 'VisualCheckUp • Meds & Alarms',
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 20),

                // 2. In-App Home Screen Widgets Toggle & Close Section
                Text(
                  isTr
                      ? 'Uygulama İçi Ana Sayfa Widget Paneli'
                      : 'In-App Home Screen Widget Panel',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Card(
                  margin: EdgeInsets.zero,
                  child: Column(
                    children: [
                      SwitchListTile(
                        key: const Key('manager_hub_master_switch'),
                        secondary: Icon(
                          _hubVisible
                              ? Icons.visibility_rounded
                              : Icons.visibility_off_outlined,
                          color: colorScheme.primary,
                        ),
                        title: Text(
                          isTr
                              ? 'Ana Sayfada Widget Panelini Göster'
                              : 'Show Widget Panel on Home Screen',
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                        subtitle: Text(
                          isTr
                              ? (_hubVisible
                                  ? 'Açık: Seçili hızlı takip widget’ları uygulama ana sayfasında görünür.'
                                  : 'Kapalı: Ana sayfadaki tüm hızlı widget alanı tamamen gizlendi.')
                              : (_hubVisible
                                  ? 'On: Selected quick widgets are visible on the Home screen.'
                                  : 'Off: The quick widget area is hidden on Home.'),
                        ),
                        value: _hubVisible,
                        onChanged: (v) async {
                          setState(() => _hubVisible = v);
                          await QuickWidgetsPreferences.setHubVisible(v);
                        },
                      ),
                      const Divider(height: 1),
                      for (final type in QuickWidgetType.values)
                        SwitchListTile(
                          key: Key('manager_toggle_${type.name}'),
                          dense: true,
                          secondary: CircleAvatar(
                            radius: 16,
                            backgroundColor:
                                type.accentColor.withValues(alpha: 0.14),
                            child: Icon(
                              type.icon,
                              size: 17,
                              color: type.accentColor,
                            ),
                          ),
                          title: Text(
                            type.localizedTitle(isTr),
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          subtitle: Text(type.localizedSubtitle(isTr)),
                          value: _enabled.contains(type),
                          onChanged: !_hubVisible
                              ? null
                              : (checked) async {
                                  final updated =
                                      List<QuickWidgetType>.from(_enabled);
                                  if (checked) {
                                    if (!updated.contains(type)) {
                                      updated.add(type);
                                    }
                                  } else {
                                    updated.remove(type);
                                  }
                                  setState(() => _enabled = updated);
                                  await QuickWidgetsPreferences
                                      .saveEnabledWidgets(updated);
                                },
                        ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}

class _AndroidWidgetPinTile extends StatelessWidget {
  const _AndroidWidgetPinTile({
    super.key,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.accent,
    required this.onPin,
    required this.addLabel,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Color accent;
  final VoidCallback onPin;
  final String addLabel;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.11),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withValues(alpha: 0.15)),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 17,
            backgroundColor: accent.withValues(alpha: 0.2),
            child: Icon(icon, color: accent, size: 19),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  subtitle,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.78),
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          FilledButton.tonalIcon(
            style: FilledButton.styleFrom(
              visualDensity: VisualDensity.compact,
              backgroundColor: accent,
              foregroundColor: const Color(0xFF0F172A),
              padding: const EdgeInsets.symmetric(horizontal: 10),
            ),
            onPressed: onPin,
            icon: const Icon(Icons.add_rounded, size: 17),
            label: Text(
              addLabel,
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}
