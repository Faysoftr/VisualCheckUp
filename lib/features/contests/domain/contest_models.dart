import 'package:cloud_firestore/cloud_firestore.dart';

/// Supported interactive contest modes mirrored from Social Formula Bank.
enum ContestType {
  firstClick('first_click'),
  dartThrow('dart_throw'),
  password('password'),
  interaction('interaction');

  const ContestType(this.id);
  final String id;

  static ContestType fromId(String? raw) {
    return ContestType.values.firstWhere(
      (t) => t.id == raw,
      orElse: () => ContestType.firstClick,
    );
  }
}

class ContestParticipant {
  const ContestParticipant({
    required this.userId,
    required this.userName,
    this.score,
    required this.timestamp,
  });

  final String userId;
  final String userName;
  final int? score;
  final DateTime timestamp;

  Map<String, dynamic> toJson() => {
    'userId': userId,
    'userName': userName,
    if (score != null) 'score': score,
    'timestamp': timestamp.toIso8601String(),
  };

  factory ContestParticipant.fromMap(
    Map<String, dynamic> data, {
    String fallbackId = '',
  }) {
    final rawScore = data['score'];
    return ContestParticipant(
      userId: (data['userId'] ?? data['uid'] ?? fallbackId).toString(),
      userName: (data['userName'] ?? '').toString(),
      score: rawScore is num ? rawScore.toInt() : null,
      timestamp: parseContestDateTime(data['timestamp']) ??
          DateTime.fromMillisecondsSinceEpoch(0),
    );
  }

  /// Ranks participants by highest score first (for Dart Throw), then earliest
  /// submission timestamp ascending (for Speed Tap, Password, Interaction).
  static List<ContestParticipant> sortLeaderboard(
    Iterable<ContestParticipant> items,
  ) {
    final sorted = List<ContestParticipant>.from(items);
    sorted.sort((a, b) {
      final aScore = a.score ?? 0;
      final bScore = b.score ?? 0;
      if (aScore != bScore) return bScore.compareTo(aScore);
      return a.timestamp.compareTo(b.timestamp);
    });
    return sorted;
  }
}

class ContestModel {
  const ContestModel({
    required this.id,
    required this.title,
    required this.description,
    required this.type,
    required this.isEnabled,
    this.logo = 'star',
    this.itemsCount = 5,
    this.currentWord = '',
    this.correctAnswer = '',
    this.targetCount = 10,
    this.currentCount = 0,
    required this.publishTime,
    this.startTime,
    this.endTime,
    this.interactionEmoji = '✋',
    this.interactionText = '',
    this.showResultsOnHome = false,
  });

  final String id;
  final String title;
  final String description;
  final ContestType type;
  final bool isEnabled;
  final String logo;
  final int itemsCount;
  final String currentWord;
  final String correctAnswer;
  final int targetCount;
  final int currentCount;
  final DateTime publishTime;
  final DateTime? startTime;
  final DateTime? endTime;
  final String interactionEmoji;
  final String interactionText;
  final bool showResultsOnHome;

  bool get isFull => targetCount > 0 && currentCount >= targetCount;

  bool isStartedAt(DateTime now) =>
      startTime == null || !now.isBefore(startTime!);

  bool isEndedAt(DateTime now) => endTime != null && now.isAfter(endTime!);

  bool isLiveAt(DateTime now) =>
      isEnabled && !isFull && isStartedAt(now) && !isEndedAt(now);

  ContestModel copyWith({
    String? id,
    String? title,
    String? description,
    ContestType? type,
    bool? isEnabled,
    String? logo,
    int? itemsCount,
    String? currentWord,
    String? correctAnswer,
    int? targetCount,
    int? currentCount,
    DateTime? publishTime,
    DateTime? startTime,
    DateTime? endTime,
    String? interactionEmoji,
    String? interactionText,
    bool? showResultsOnHome,
  }) {
    return ContestModel(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      type: type ?? this.type,
      isEnabled: isEnabled ?? this.isEnabled,
      logo: logo ?? this.logo,
      itemsCount: itemsCount ?? this.itemsCount,
      currentWord: currentWord ?? this.currentWord,
      correctAnswer: correctAnswer ?? this.correctAnswer,
      targetCount: targetCount ?? this.targetCount,
      currentCount: currentCount ?? this.currentCount,
      publishTime: publishTime ?? this.publishTime,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      interactionEmoji: interactionEmoji ?? this.interactionEmoji,
      interactionText: interactionText ?? this.interactionText,
      showResultsOnHome: showResultsOnHome ?? this.showResultsOnHome,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'description': description,
    'type': type.id,
    'isEnabled': isEnabled,
    'logo': logo,
    'itemsCount': itemsCount,
    'currentWord': currentWord,
    'correctAnswer': correctAnswer,
    'targetCount': targetCount,
    'currentCount': currentCount,
    'publishTime': publishTime.toIso8601String(),
    if (startTime != null) 'startTime': startTime!.toIso8601String(),
    if (endTime != null) 'endTime': endTime!.toIso8601String(),
    'interactionEmoji': interactionEmoji,
    'interactionText': interactionText,
    'showResultsOnHome': showResultsOnHome,
  };

  Map<String, dynamic> toFirestoreMap() => {
    'title': title,
    'description': description,
    'type': type.id,
    'isEnabled': isEnabled,
    'logo': logo,
    'itemsCount': itemsCount,
    'currentWord': currentWord,
    'correctAnswer': correctAnswer,
    'targetCount': targetCount,
    'currentCount': currentCount,
    'publishTime': Timestamp.fromDate(publishTime),
    'startTime': startTime != null ? Timestamp.fromDate(startTime!) : null,
    'endTime': endTime != null ? Timestamp.fromDate(endTime!) : null,
    'interactionEmoji': interactionEmoji,
    'interactionText': interactionText,
    'showResultsOnHome': showResultsOnHome,
  };

  factory ContestModel.fromMap(
    Map<String, dynamic> data, {
    String fallbackId = '',
  }) {
    return ContestModel(
      id: (data['id'] ?? fallbackId).toString(),
      title: (data['title'] ?? '').toString(),
      description: (data['description'] ?? '').toString(),
      type: ContestType.fromId(data['type']?.toString()),
      isEnabled: _parseBool(data['isEnabled']),
      logo: (data['logo'] ?? 'star').toString(),
      itemsCount: _parseInt(data['itemsCount'], fallback: 5),
      currentWord: (data['currentWord'] ?? '').toString(),
      correctAnswer: (data['correctAnswer'] ?? '').toString(),
      targetCount: _parseInt(data['targetCount'] ?? data['limit'], fallback: 10),
      currentCount: _parseInt(data['currentCount'], fallback: 0),
      publishTime: parseContestDateTime(data['publishTime']) ?? DateTime.now(),
      startTime: parseContestDateTime(data['startTime']),
      endTime: parseContestDateTime(data['endTime']),
      interactionEmoji:
          (data['interactionEmoji']?.toString().isNotEmpty ?? false)
              ? data['interactionEmoji'].toString()
              : '✋',
      interactionText: (data['interactionText'] ?? '').toString(),
      showResultsOnHome: _parseBool(data['showResultsOnHome']),
    );
  }

  static bool _parseBool(dynamic input) {
    if (input is bool) return input;
    if (input is String) return input.toLowerCase() == 'true';
    return false;
  }

  static int _parseInt(dynamic input, {int fallback = 0}) {
    if (input is int) return input;
    if (input is num) return input.toInt();
    if (input is String) return int.tryParse(input) ?? fallback;
    return fallback;
  }
}

DateTime? parseContestDateTime(dynamic raw) {
  if (raw == null) return null;
  if (raw is DateTime) return raw;
  if (raw is Timestamp) return raw.toDate();
  if (raw is int) return DateTime.fromMillisecondsSinceEpoch(raw);
  if (raw is String && raw.isNotEmpty) return DateTime.tryParse(raw);
  return null;
}

enum ContestJoinOutcome {
  joined,
  alreadyJoined,
  fullOrClosed,
  error,
}

class ContestJoinResult {
  const ContestJoinResult({
    required this.outcome,
    this.savedScore,
    this.errorMessage,
  });

  final ContestJoinOutcome outcome;
  final int? savedScore;
  final String? errorMessage;

  bool get isWinnerView =>
      outcome == ContestJoinOutcome.joined ||
      outcome == ContestJoinOutcome.alreadyJoined;

  bool get isFullView => outcome == ContestJoinOutcome.fullOrClosed;
}

/// Normalizes Turkish & Unicode text for password/riddle answer verification.
String normalizeContestAnswer(String input) {
  return input
      .replaceAll('İ', 'i')
      .replaceAll('I', 'ı')
      .replaceAll('Ç', 'ç')
      .replaceAll('Ş', 'ş')
      .replaceAll('Ğ', 'ğ')
      .replaceAll('Ü', 'ü')
      .replaceAll('Ö', 'ö')
      .toLowerCase()
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
}
