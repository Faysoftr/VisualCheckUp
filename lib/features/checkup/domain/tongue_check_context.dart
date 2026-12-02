/// Optional symptom & clinical context collected alongside a tongue photo so
/// visual findings (coating, redness, fissures) are interpreted with relevant
/// medical awareness rather than in isolation.
enum TongueCoatingDuration {
  unknown,
  under3Days,
  days3To14,
  over2Weeks,
}

extension TongueCoatingDurationX on TongueCoatingDuration {
  String get labelTr {
    return switch (this) {
      TongueCoatingDuration.unknown => 'Belirtilmedi',
      TongueCoatingDuration.under3Days => 'Yeni (< 3 gün)',
      TongueCoatingDuration.days3To14 => '3–14 gün',
      TongueCoatingDuration.over2Weeks => '2 haftadan uzun',
    };
  }

  String get labelEn {
    return switch (this) {
      TongueCoatingDuration.unknown => 'Unspecified',
      TongueCoatingDuration.under3Days => 'Recent (< 3 days)',
      TongueCoatingDuration.days3To14 => '3–14 days',
      TongueCoatingDuration.over2Weeks => 'Over 2 weeks',
    };
  }
}

class TongueCheckContext {
  const TongueCheckContext({
    this.isChild = false,
    this.hasFever = false,
    this.hasSoreThroat = false,
    this.hasDryMouth = false,
    this.recentAntibiotics = false,
    this.duration = TongueCoatingDuration.unknown,
  });

  /// Whether the subject is a child/pediatric user (prompts pediatrician guidance).
  final bool isChild;
  final bool hasFever;
  final bool hasSoreThroat;
  final bool hasDryMouth;
  final bool recentAntibiotics;
  final TongueCoatingDuration duration;

  bool get hasAnyInput =>
      isChild ||
      hasFever ||
      hasSoreThroat ||
      hasDryMouth ||
      recentAntibiotics ||
      duration != TongueCoatingDuration.unknown;

  int get activeCount =>
      (isChild ? 1 : 0) +
      (hasFever ? 1 : 0) +
      (hasSoreThroat ? 1 : 0) +
      (hasDryMouth ? 1 : 0) +
      (recentAntibiotics ? 1 : 0) +
      (duration != TongueCoatingDuration.unknown ? 1 : 0);

  /// Clinical escalation cues independent of color severity.
  bool get hasPediatricFeverFlag => isChild && hasFever;
  bool get hasPersistentDurationFlag =>
      duration == TongueCoatingDuration.over2Weeks;

  TongueCheckContext copyWith({
    bool? isChild,
    bool? hasFever,
    bool? hasSoreThroat,
    bool? hasDryMouth,
    bool? recentAntibiotics,
    TongueCoatingDuration? duration,
  }) {
    return TongueCheckContext(
      isChild: isChild ?? this.isChild,
      hasFever: hasFever ?? this.hasFever,
      hasSoreThroat: hasSoreThroat ?? this.hasSoreThroat,
      hasDryMouth: hasDryMouth ?? this.hasDryMouth,
      recentAntibiotics: recentAntibiotics ?? this.recentAntibiotics,
      duration: duration ?? this.duration,
    );
  }

  Map<String, dynamic> toJson() => {
    'isChild': isChild,
    'hasFever': hasFever,
    'hasSoreThroat': hasSoreThroat,
    'hasDryMouth': hasDryMouth,
    'recentAntibiotics': recentAntibiotics,
    'duration': duration.name,
  };

  String toCompactTelemetry() {
    final parts = <String>[];
    if (isChild) parts.add('age_group=child');
    if (hasFever) parts.add('fever=yes');
    if (hasSoreThroat) parts.add('sore_throat=yes');
    if (hasDryMouth) parts.add('dry_mouth=yes');
    if (recentAntibiotics) parts.add('recent_antibiotics=yes');
    if (duration != TongueCoatingDuration.unknown) {
      parts.add('duration=${duration.name}');
    }
    return parts.join(',');
  }
}
