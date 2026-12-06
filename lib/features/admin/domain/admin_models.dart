import 'package:flutter/material.dart';
import 'package:visualcheckup/features/community/domain/health_community_models.dart';

/// Role & authorization helper for VisualCheckUp Admin Control Panel.
class AdminUtils {
  AdminUtils._();

  static const String adminEmail = 'f.s.yuksek@gmail.com';

  static bool isAdmin({
    String? email,
    String? uid,
    Map<String, dynamic>? userData,
  }) {
    if (userData != null) {
      if (userData['isAdmin'] == true || userData['role'] == 'admin') {
        return true;
      }
      final userEmail = userData['email']?.toString().trim().toLowerCase();
      if (userEmail == adminEmail) return true;
    }
    // Legacy migration fallback only. New admins must use server custom claims.
    if (email != null &&
        email.trim().toLowerCase() == adminEmail) {
      return true;
    }
    return false;
  }
}

/// Visual tone for global announcements broadcast by admins.
enum AnnouncementType {
  info,
  healthTip,
  warning,
  campaign,
}

extension AnnouncementTypeX on AnnouncementType {
  static AnnouncementType fromId(String? value) {
    for (final t in AnnouncementType.values) {
      if (t.name == value) return t;
    }
    return AnnouncementType.info;
  }

  IconData get icon {
    switch (this) {
      case AnnouncementType.info:
        return Icons.campaign_rounded;
      case AnnouncementType.healthTip:
        return Icons.health_and_safety_rounded;
      case AnnouncementType.warning:
        return Icons.warning_amber_rounded;
      case AnnouncementType.campaign:
        return Icons.auto_awesome_rounded;
    }
  }

  Color get accentColor {
    switch (this) {
      case AnnouncementType.info:
        return const Color(0xFF0B6E6E);
      case AnnouncementType.healthTip:
        return const Color(0xFF16A34A);
      case AnnouncementType.warning:
        return const Color(0xFFD97706);
      case AnnouncementType.campaign:
        return const Color(0xFF7C3AED);
    }
  }
}

/// Global announcement banner published from the VisualCheckUp Admin Panel.
class GlobalAnnouncement {
  const GlobalAnnouncement({
    required this.id,
    required this.title,
    required this.message,
    this.type = AnnouncementType.info,
    this.effectShape = 'Konfeti',
    this.colorHex,
    this.linkUrl = '',
    this.showAsPopup = false,
    this.isActive = true,
    required this.createdAt,
  });

  final String id;
  final String title;
  final String message;
  final AnnouncementType type;
  final String effectShape;
  final String? colorHex;
  final String linkUrl;
  final bool showAsPopup;
  final bool isActive;
  final DateTime createdAt;

  Color? get customColor {
    if (colorHex == null || colorHex!.trim().isEmpty) return null;
    final cleaned = colorHex!.trim().replaceAll('#', '');
    final val =
        int.tryParse(cleaned.length == 6 ? 'FF$cleaned' : cleaned, radix: 16);
    return val != null ? Color(val) : null;
  }

  static const List<Map<String, String>> presetColors = [
    {'name': 'Varsayılan (Uygulama Teması)', 'hex': ''},
    {'name': 'Teal Klasik', 'hex': '#0B6E6E'},
    {'name': 'Camgöbeği (Cyan)', 'hex': '#00F2FE'},
    {'name': 'Yakut / Pembe', 'hex': '#FF1E56'},
    {'name': 'Zümrüt Yeşili', 'hex': '#10B981'},
    {'name': 'Amber / Altın', 'hex': '#F59E0B'},
    {'name': 'Mor / Violet', 'hex': '#8B5CF6'},
    {'name': 'Kraliyet Mavisi', 'hex': '#3B82F6'},
    {'name': 'Mercan Kırmızı', 'hex': '#EF4444'},
  ];

  static const List<String> availableEffectShapes = [
    'Kalp',
    'Konfeti',
    'Ünlem',
    'Yıldız',
    'Megafon',
    'Soru İşareti',
    'Roket',
    'Doğum Günü',
    'Sağlık',
    'Karışık',
    'Gülücükler',
    'Sadece Neon Işık',
  ];

  static String shapeEmoji(String shape) {
    switch (shape.toLowerCase()) {
      case 'kalp':
        return '❤️';
      case 'konfeti':
        return '🎉';
      case 'ünlem':
        return '❗';
      case 'yıldız':
        return '⭐';
      case 'megafon':
        return '📢';
      case 'soru işareti':
      case 'soru':
        return '❓';
      case 'roket':
        return '🚀';
      case 'doğum günü':
        return '🎂';
      case 'sağlık':
        return '🩺';
      case 'karışık':
        return '🎨';
      case 'gülücükler':
        return '😊';
      case 'sadece neon ışık':
      case 'neon':
        return '✨';
      default:
        return '🎉';
    }
  }

  static String shapeLabel(String shape) {
    switch (shape.toLowerCase()) {
      case 'kalp':
        return '❤️ Kalp (Sevgi & Kalp Yağmuru)';
      case 'konfeti':
        return '🎉 Konfeti (Kutlama & Neşe)';
      case 'ünlem':
        return '❗ Ünlem (Önemli Uyarı)';
      case 'yıldız':
        return '⭐ Yıldız (Işıltı & Başarı)';
      case 'megafon':
        return '📢 Megafon (Resmi Duyuru)';
      case 'soru işareti':
      case 'soru':
        return '❓ Soru İşareti (Bilgi & Merak)';
      case 'roket':
        return '🚀 Roket (Yenilik & Hız)';
      case 'doğum günü':
        return '🎂 Doğum Günü (Parti & Kutlama)';
      case 'sağlık':
        return '🩺 Sağlık (Stetoskop & Vitamin)';
      case 'karışık':
        return '🎨 Karışık (Renkli Karnaval)';
      case 'gülücükler':
        return '😊 Gülücükler (Pozitif Yaşam)';
      case 'sadece neon ışık':
      case 'neon':
        return '✨ Sadece Neon Işık (Kenar Glow)';
      default:
        return '🎉 $shape';
    }
  }

  GlobalAnnouncement copyWith({
    String? title,
    String? message,
    AnnouncementType? type,
    String? effectShape,
    String? colorHex,
    bool clearColorHex = false,
    String? linkUrl,
    bool? showAsPopup,
    bool? isActive,
  }) {
    return GlobalAnnouncement(
      id: id,
      title: title ?? this.title,
      message: message ?? this.message,
      type: type ?? this.type,
      effectShape: effectShape ?? this.effectShape,
      colorHex: clearColorHex ? null : (colorHex ?? this.colorHex),
      linkUrl: linkUrl ?? this.linkUrl,
      showAsPopup: showAsPopup ?? this.showAsPopup,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title.trim(),
        'message': message.trim(),
        'type': type.name,
        'effectShape': effectShape,
        'colorHex': colorHex?.trim() ?? '',
        if (linkUrl.trim().isNotEmpty) 'linkUrl': linkUrl.trim(),
        'showAsPopup': showAsPopup,
        'isActive': isActive,
        'createdAt': createdAt.toIso8601String(),
      };

  factory GlobalAnnouncement.fromJson(
    Map<String, dynamic> json, {
    String? fallbackId,
  }) {
    final rawColor = json['colorHex']?.toString().trim();
    return GlobalAnnouncement(
      id: (json['id'] as String?) ?? fallbackId ?? '',
      title: (json['title'] as String?) ?? '',
      message: (json['message'] as String?) ?? '',
      type: AnnouncementTypeX.fromId(json['type'] as String?),
      effectShape: (json['effectShape'] as String?) ??
          (json['shape'] as String?) ??
          'Konfeti',
      colorHex: (rawColor != null && rawColor.isNotEmpty && rawColor != 'default')
          ? rawColor
          : null,
      linkUrl: (json['linkUrl'] as String?) ?? '',
      showAsPopup: json['showAsPopup'] == true,
      isActive: (json['isActive'] as bool?) ?? true,
      createdAt: DateTime.tryParse((json['createdAt'] as String?) ?? '') ??
          DateTime.now(),
    );
  }
}

/// Placement slots where promotional cards / ads can be displayed.
enum PromotionPlacement {
  // Home screen (top to bottom)
  homeTop,
  homeSlot1,
  homeAfterDailyTip,
  homeBeforeCategories,
  homeAfterCategories,
  homeSlot2,
  homeSlot3,
  // Home bottom navigation sub-tabs
  visualScanTabTop,
  trackingCenterTop,
  // Feature screens
  dietPlanTop,
  dietCaloriesTop,
  labReportsTop,
  vitalsTrackerTop,
  growthBmiTop,
  medicationsTop,
  pedometerTop,
  waterTrackerTop,
  sobrietyTop,
  breathLungTop,
  historyTop,
  checkupResultBottom,
  doctorSearchTop,
  communityTop,
  profileTop,
  // Full-screen & rewarded placements
  interstitialTransition,
  rewardedAiUnlock,
}

extension PromotionPlacementX on PromotionPlacement {
  static PromotionPlacement fromId(String? value) {
    for (final p in PromotionPlacement.values) {
      if (p.name == value) return p;
    }
    return PromotionPlacement.homeTop;
  }
}

enum PromotionFormat {
  banner,
  featuredCard,
  image,
  html,
  youtube,
  adMobBanner,
  adMobMrec,
  adMobNative,
  adMobInterstitial,
  adMobRewarded,
  adMobAppOpen,
  adSense,
}

extension PromotionFormatX on PromotionFormat {
  static PromotionFormat fromId(String? value) {
    for (final f in PromotionFormat.values) {
      if (f.name == value) return f;
    }
    return PromotionFormat.banner;
  }

  bool get isAdMobFormat =>
      this == PromotionFormat.adMobBanner ||
      this == PromotionFormat.adMobMrec ||
      this == PromotionFormat.adMobNative ||
      this == PromotionFormat.adMobInterstitial ||
      this == PromotionFormat.adMobRewarded ||
      this == PromotionFormat.adMobAppOpen;

  bool get isAdNetworkFormat =>
      isAdMobFormat || this == PromotionFormat.adSense;
}

/// Managed promotion / advertisement item controlled from Admin Panel.
class HealthPromotion {
  const HealthPromotion({
    required this.id,
    required this.title,
    this.subtitle = '',
    this.placement = PromotionPlacement.homeTop,
    this.placements = const [],
    this.format = PromotionFormat.banner,
    this.imageUrl,
    this.imageKey,
    this.linkUrl = '',
    this.htmlContent = '',
    this.youtubeUrl = '',
    this.adUnitIdAndroid = '',
    this.adUnitIdIos = '',
    this.adCode = '',
    this.frequencyMinutes = 15,
    this.sortOrder = 0,
    this.showForProUsers = false,
    this.isActive = true,
    required this.createdAt,
  });

  final String id;
  final String title;
  final String subtitle;
  final PromotionPlacement placement;
  final List<PromotionPlacement> placements;

  /// All selected placements in display order, defaulting to `[placement]`
  /// for legacy single-placement promotions.
  List<PromotionPlacement> get effectivePlacements {
    if (placements.isEmpty) return <PromotionPlacement>[placement];
    final seen = <PromotionPlacement>{};
    final ordered = <PromotionPlacement>[];
    for (final p in placements) {
      if (seen.add(p)) ordered.add(p);
    }
    return ordered.isEmpty ? <PromotionPlacement>[placement] : ordered;
  }

  /// Whether this promotion targets [target].
  bool matchesPlacement(PromotionPlacement target) =>
      effectivePlacements.contains(target);
  final PromotionFormat format;
  final String? imageUrl;
  final String? imageKey;
  final String linkUrl;
  final String htmlContent;
  final String youtubeUrl;
  final String adUnitIdAndroid;
  final String adUnitIdIos;
  final String adCode;
  final int frequencyMinutes;
  final int sortOrder;
  final bool showForProUsers;
  final bool isActive;
  final DateTime createdAt;

  String effectiveAdUnitId({required bool isIos}) {
    final primary = (isIos ? adUnitIdIos : adUnitIdAndroid).trim();
    if (primary.isNotEmpty) return primary;
    final secondary = (isIos ? adUnitIdAndroid : adUnitIdIos).trim();
    return secondary;
  }

  static final RegExp _youtubeIdPattern = RegExp(r'^[A-Za-z0-9_-]{11}$');

  /// Extracts an 11-character YouTube video ID from common YouTube URL formats
  /// (`watch?v=`, `youtu.be/`, `/shorts/`, `/embed/`, `/live/`) or bare IDs.
  static String? extractYoutubeVideoId(String rawUrl) {
    final trimmed = rawUrl.trim();
    if (trimmed.isEmpty) return null;
    if (_youtubeIdPattern.hasMatch(trimmed)) return trimmed;

    final uri = Uri.tryParse(trimmed);
    if (uri == null) return null;
    final host = uri.host.toLowerCase();
    if (!host.contains('youtube.com') &&
        !host.contains('youtu.be') &&
        !host.contains('youtube-nocookie.com')) {
      return null;
    }

    if (host.contains('youtu.be')) {
      final seg = uri.pathSegments.isNotEmpty ? uri.pathSegments.first : '';
      return _youtubeIdPattern.hasMatch(seg) ? seg : null;
    }

    final vParam = uri.queryParameters['v'] ?? '';
    if (_youtubeIdPattern.hasMatch(vParam)) return vParam;

    final segs = uri.pathSegments;
    for (var i = 0; i < segs.length - 1; i++) {
      if (segs[i] == 'embed' ||
          segs[i] == 'shorts' ||
          segs[i] == 'live' ||
          segs[i] == 'v') {
        final candidate = segs[i + 1];
        if (_youtubeIdPattern.hasMatch(candidate)) return candidate;
      }
    }
    return null;
  }

  String? get youtubeVideoId => extractYoutubeVideoId(youtubeUrl);

  String? get youtubeThumbnailUrl {
    final vid = youtubeVideoId;
    if (vid == null) return null;
    return 'https://img.youtube.com/vi/$vid/hqdefault.jpg';
  }

  HealthPromotion copyWith({
    String? title,
    String? subtitle,
    PromotionPlacement? placement,
    List<PromotionPlacement>? placements,
    PromotionFormat? format,
    String? imageUrl,
    String? imageKey,
    String? linkUrl,
    String? htmlContent,
    String? youtubeUrl,
    String? adUnitIdAndroid,
    String? adUnitIdIos,
    String? adCode,
    int? frequencyMinutes,
    int? sortOrder,
    bool? showForProUsers,
    bool? isActive,
  }) {
    final List<PromotionPlacement> nextPlacements;
    if (placements != null) {
      nextPlacements = placements;
    } else if (placement != null && this.placements.length <= 1) {
      nextPlacements = <PromotionPlacement>[placement];
    } else {
      nextPlacements = this.placements;
    }
    final nextPrimary = placement ??
        (nextPlacements.isNotEmpty ? nextPlacements.first : this.placement);
    return HealthPromotion(
      id: id,
      title: title ?? this.title,
      subtitle: subtitle ?? this.subtitle,
      placement: nextPrimary,
      placements: nextPlacements,
      format: format ?? this.format,
      imageUrl: imageUrl ?? this.imageUrl,
      imageKey: imageKey ?? this.imageKey,
      linkUrl: linkUrl ?? this.linkUrl,
      htmlContent: htmlContent ?? this.htmlContent,
      youtubeUrl: youtubeUrl ?? this.youtubeUrl,
      adUnitIdAndroid: adUnitIdAndroid ?? this.adUnitIdAndroid,
      adUnitIdIos: adUnitIdIos ?? this.adUnitIdIos,
      adCode: adCode ?? this.adCode,
      frequencyMinutes: frequencyMinutes ?? this.frequencyMinutes,
      sortOrder: sortOrder ?? this.sortOrder,
      showForProUsers: showForProUsers ?? this.showForProUsers,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt,
    );
  }

  Map<String, dynamic> toJson() {
    final list = effectivePlacements;
    return {
      'id': id,
      'title': title.trim(),
      'subtitle': subtitle.trim(),
      'placement': list.first.name,
      'placements': list.map((p) => p.name).toList(),
      'format': format.name,
      if (imageUrl != null && imageUrl!.trim().isNotEmpty)
        'imageUrl': imageUrl!.trim(),
      if (imageKey != null && imageKey!.trim().isNotEmpty)
        'imageKey': imageKey!.trim(),
      if (linkUrl.trim().isNotEmpty) 'linkUrl': linkUrl.trim(),
      if (htmlContent.trim().isNotEmpty) 'htmlContent': htmlContent.trim(),
      if (youtubeUrl.trim().isNotEmpty) 'youtubeUrl': youtubeUrl.trim(),
      if (adUnitIdAndroid.trim().isNotEmpty)
        'adUnitIdAndroid': adUnitIdAndroid.trim(),
      if (adUnitIdIos.trim().isNotEmpty) 'adUnitIdIos': adUnitIdIos.trim(),
      if (adCode.trim().isNotEmpty) 'adCode': adCode.trim(),
      'frequencyMinutes': frequencyMinutes,
      'sortOrder': sortOrder,
      'showForProUsers': showForProUsers,
      'isActive': isActive,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory HealthPromotion.fromJson(
    Map<String, dynamic> json, {
    String? fallbackId,
  }) {
    final parsedPlacements = <PromotionPlacement>[];
    final seen = <PromotionPlacement>{};
    final rawList = json['placements'];
    if (rawList is List) {
      for (final item in rawList) {
        if (item != null) {
          final parsed = PromotionPlacementX.fromId(item.toString());
          if (seen.add(parsed)) parsedPlacements.add(parsed);
        }
      }
    }
    if (parsedPlacements.isEmpty) {
      parsedPlacements.add(
        PromotionPlacementX.fromId(json['placement'] as String?),
      );
    }
    return HealthPromotion(
      id: (json['id'] as String?) ?? fallbackId ?? '',
      title: (json['title'] as String?) ?? '',
      subtitle: (json['subtitle'] as String?) ?? '',
      placement: parsedPlacements.first,
      placements: parsedPlacements,
      format: PromotionFormatX.fromId(json['format'] as String?),
      imageUrl: json['imageUrl'] as String?,
      imageKey: json['imageKey'] as String?,
      linkUrl: (json['linkUrl'] as String?) ?? '',
      htmlContent: (json['htmlContent'] as String?) ?? '',
      youtubeUrl: (json['youtubeUrl'] as String?) ?? '',
      adUnitIdAndroid: (json['adUnitIdAndroid'] as String?) ?? '',
      adUnitIdIos: (json['adUnitIdIos'] as String?) ?? '',
      adCode: (json['adCode'] as String?) ?? '',
      frequencyMinutes: (json['frequencyMinutes'] as num?)?.toInt() ?? 15,
      sortOrder: (json['sortOrder'] as num?)?.toInt() ?? 0,
      showForProUsers: (json['showForProUsers'] as bool?) ?? false,
      isActive: (json['isActive'] as bool?) ?? true,
      createdAt: DateTime.tryParse((json['createdAt'] as String?) ?? '') ??
          DateTime.now(),
    );
  }
}

/// Moderation report submitted against a community profile or chat message.
class AdminReportItem {
  const AdminReportItem({
    required this.id,
    required this.reporterId,
    required this.targetType,
    required this.targetId,
    required this.reason,
    this.note = '',
    this.status = 'pending',
    required this.createdAt,
  });

  final String id;
  final String reporterId;
  final String targetType;
  final String targetId;
  final String reason;
  final String note;
  final String status;
  final DateTime createdAt;

  AdminReportItem copyWith({String? status}) {
    return AdminReportItem(
      id: id,
      reporterId: reporterId,
      targetType: targetType,
      targetId: targetId,
      reason: reason,
      note: note,
      status: status ?? this.status,
      createdAt: createdAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'reporterId': reporterId,
        'targetType': targetType,
        'targetId': targetId,
        'reason': reason,
        'note': note,
        'status': status,
        'createdAt': createdAt.toIso8601String(),
      };

  factory AdminReportItem.fromJson(
    Map<String, dynamic> json, {
    String? fallbackId,
  }) {
    return AdminReportItem(
      id: (json['id'] as String?) ?? fallbackId ?? '',
      reporterId: (json['reporterId'] as String?) ?? '',
      targetType: (json['targetType'] as String?) ?? 'profile',
      targetId: (json['targetId'] as String?) ?? '',
      reason: (json['reason'] as String?) ?? 'other',
      note: (json['note'] as String?) ?? '',
      status: (json['status'] as String?) ?? 'pending',
      createdAt: DateTime.tryParse((json['createdAt'] as String?) ?? '') ??
          DateTime.now(),
    );
  }
}

/// Live overview KPIs computed for the VisualCheckUp Admin Dashboard.
class AdminDashboardStats {
  const AdminDashboardStats({
    required this.totalMembers,
    required this.onlineMembers,
    required this.discoverableMembers,
    required this.suspendedMembers,
    required this.totalLikes,
    required this.totalConversations,
    required this.pendingReports,
    required this.activeAnnouncements,
    required this.activePromotions,
    required this.conditionCounts,
  });

  final int totalMembers;
  final int onlineMembers;
  final int discoverableMembers;
  final int suspendedMembers;
  final int totalLikes;
  final int totalConversations;
  final int pendingReports;
  final int activeAnnouncements;
  final int activePromotions;
  final Map<ChronicCondition, int> conditionCounts;
}
