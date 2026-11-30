class MedicationUsage {
  const MedicationUsage({
    required this.id,
    required this.name,
    required this.condition,
    required this.amountPerDose,
    required this.unit,
    required this.dosesPerDay,
    required this.createdAt,
    this.linkedAlarmId,
    this.showOnCommunityProfile = false,
    this.active = true,
  });

  final String id;
  final String name;
  final String condition;
  final double amountPerDose;
  final String unit;
  final int dosesPerDay;
  final DateTime createdAt;
  final String? linkedAlarmId;
  final bool showOnCommunityProfile;
  final bool active;

  double get dailyQuantity => amountPerDose * dosesPerDay;
  double get monthlyQuantity => dailyQuantity * 30;

  MedicationUsage copyWith({
    String? id,
    String? name,
    String? condition,
    double? amountPerDose,
    String? unit,
    int? dosesPerDay,
    DateTime? createdAt,
    String? linkedAlarmId,
    bool clearLinkedAlarm = false,
    bool? showOnCommunityProfile,
    bool? active,
  }) {
    return MedicationUsage(
      id: id ?? this.id,
      name: name ?? this.name,
      condition: condition ?? this.condition,
      amountPerDose: amountPerDose ?? this.amountPerDose,
      unit: unit ?? this.unit,
      dosesPerDay: dosesPerDay ?? this.dosesPerDay,
      createdAt: createdAt ?? this.createdAt,
      linkedAlarmId: clearLinkedAlarm
          ? null
          : (linkedAlarmId ?? this.linkedAlarmId),
      showOnCommunityProfile:
          showOnCommunityProfile ?? this.showOnCommunityProfile,
      active: active ?? this.active,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name.trim(),
    'condition': condition.trim(),
    'amountPerDose': amountPerDose,
    'unit': unit.trim(),
    'dosesPerDay': dosesPerDay,
    'createdAt': createdAt.toIso8601String(),
    if (linkedAlarmId != null) 'linkedAlarmId': linkedAlarmId,
    'showOnCommunityProfile': showOnCommunityProfile,
    'active': active,
  };

  Map<String, dynamic> toPublicJson() => {
    'name': name.trim(),
    'condition': condition.trim(),
    'dailyQuantity': dailyQuantity,
    'monthlyQuantity': monthlyQuantity,
    'unit': unit.trim(),
  };

  factory MedicationUsage.fromJson(Map<String, dynamic> json) {
    return MedicationUsage(
      id: (json['id'] as String?) ?? '',
      name: (json['name'] as String?) ?? '',
      condition: (json['condition'] as String?) ?? '',
      amountPerDose: (json['amountPerDose'] as num?)?.toDouble() ?? 1,
      unit: (json['unit'] as String?) ?? 'adet',
      dosesPerDay: ((json['dosesPerDay'] as num?)?.toInt() ?? 1).clamp(1, 12),
      createdAt:
          DateTime.tryParse((json['createdAt'] as String?) ?? '') ??
          DateTime.now(),
      linkedAlarmId: json['linkedAlarmId'] as String?,
      showOnCommunityProfile:
          (json['showOnCommunityProfile'] as bool?) ?? false,
      active: (json['active'] as bool?) ?? true,
    );
  }
}
