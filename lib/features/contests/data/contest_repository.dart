import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' as fb;
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:visualcheckup/features/contests/domain/contest_models.dart';

/// Repository powering VisualCheckUp's live interactive contest system.
///
/// Mirrors Social Formula Bank's Firestore schema (`contests/{id}` and
/// `contests/{id}/participants/{uid}`) with atomic join transactions, while
/// seamlessly persisting locally via SharedPreferences offline and in tests.
class ContestRepository {
  ContestRepository({this.useFirebase = true});

  final bool useFirebase;

  static const String _contestsKey = 'visualcheckup_contests_v1';
  static const String _participantsKey = 'visualcheckup_contest_participants_v1';

  /// Incremented on any local mutation so HomeScreen, AdminPanel, and
  /// ContestHistoryScreen refresh immediately.
  static final ValueNotifier<int> revisionNotifier = ValueNotifier<int>(0);

  static void _bumpRevision() {
    revisionNotifier.value = revisionNotifier.value + 1;
  }

  bool get _canUseFirestore {
    if (!useFirebase) return false;
    try {
      return Firebase.apps.isNotEmpty &&
          fb.FirebaseAuth.instance.currentUser != null;
    } catch (_) {
      return false;
    }
  }

  FirebaseFirestore get _db => FirebaseFirestore.instance;

  Future<List<ContestModel>> _loadLocalContests() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_contestsKey);
    if (raw == null || raw.isEmpty) return [];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list
          .whereType<Map<String, dynamic>>()
          .map((e) => ContestModel.fromMap(e))
          .where((c) => c.id.isNotEmpty)
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> _saveLocalContests(List<ContestModel> contests) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _contestsKey,
      jsonEncode(contests.map((c) => c.toJson()).toList()),
    );
  }

  Future<Map<String, List<ContestParticipant>>> _loadAllLocalParticipants() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_participantsKey);
    if (raw == null || raw.isEmpty) return {};
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      final map = <String, List<ContestParticipant>>{};
      for (final entry in decoded.entries) {
        if (entry.value is List<dynamic>) {
          map[entry.key] = (entry.value as List<dynamic>)
              .whereType<Map<String, dynamic>>()
              .map((m) => ContestParticipant.fromMap(m))
              .toList();
        }
      }
      return map;
    } catch (_) {
      return {};
    }
  }

  Future<void> _saveAllLocalParticipants(
    Map<String, List<ContestParticipant>> all,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = <String, dynamic>{};
    for (final entry in all.entries) {
      encoded[entry.key] = entry.value.map((p) => p.toJson()).toList();
    }
    await prefs.setString(_participantsKey, jsonEncode(encoded));
  }

  /// Loads all contests sorted newest `publishTime` first.
  Future<List<ContestModel>> loadContests() async {
    final byId = <String, ContestModel>{};
    for (final local in await _loadLocalContests()) {
      byId[local.id] = local;
    }

    if (_canUseFirestore) {
      try {
        final snap = await _db
            .collection('contests')
            .orderBy('publishTime', descending: true)
            .limit(50)
            .get();
        for (final doc in snap.docs) {
          final c = ContestModel.fromMap(doc.data(), fallbackId: doc.id);
          byId[c.id] = c;
        }
      } catch (_) {}
    }

    final list = byId.values.toList()
      ..sort((a, b) => b.publishTime.compareTo(a.publishTime));
    return list;
  }

  Future<ContestModel?> loadContestById(String contestId) async {
    if (_canUseFirestore) {
      try {
        final doc = await _db.collection('contests').doc(contestId).get();
        if (doc.exists && doc.data() != null) {
          return ContestModel.fromMap(doc.data()!, fallbackId: doc.id);
        }
      } catch (_) {}
    }
    final all = await _loadLocalContests();
    for (final c in all) {
      if (c.id == contestId) return c;
    }
    return null;
  }

  Future<List<ContestParticipant>> loadParticipants(String contestId) async {
    final byUid = <String, ContestParticipant>{};
    final localAll = await _loadAllLocalParticipants();
    for (final p in localAll[contestId] ?? const <ContestParticipant>[]) {
      byUid[p.userId] = p;
    }

    if (_canUseFirestore) {
      try {
        final snap = await _db
            .collection('contests')
            .doc(contestId)
            .collection('participants')
            .get();
        for (final doc in snap.docs) {
          final p = ContestParticipant.fromMap(doc.data(), fallbackId: doc.id);
          byUid[p.userId] = p;
        }
      } catch (_) {}
    }

    return ContestParticipant.sortLeaderboard(byUid.values);
  }

  Future<ContestParticipant?> findUserParticipation(
    String contestId,
    String userId,
  ) async {
    if (userId.isEmpty) return null;
    final authUid = _canUseFirestore
        ? fb.FirebaseAuth.instance.currentUser?.uid
        : null;
    final effectiveUid = (authUid != null && authUid.isNotEmpty)
        ? authUid
        : userId;
    if (_canUseFirestore) {
      try {
        final doc = await _db
            .collection('contests')
            .doc(contestId)
            .collection('participants')
            .doc(effectiveUid)
            .get();
        if (doc.exists && doc.data() != null) {
          return ContestParticipant.fromMap(doc.data()!, fallbackId: doc.id);
        }
      } catch (_) {}
    }
    final localAll = await _loadAllLocalParticipants();
    for (final p in localAll[contestId] ?? const <ContestParticipant>[]) {
      if (p.userId == userId || p.userId == effectiveUid) return p;
    }
    return null;
  }

  /// Finds the first currently active contest the given user hasn't joined yet.
  Future<ContestModel?> loadActiveContestForUser(
    String? userId, {
    DateTime? now,
  }) async {
    final clock = now ?? DateTime.now();
    final contests = await loadContests();
    for (final contest in contests) {
      if (!contest.isLiveAt(clock)) continue;
      if (userId != null && userId.isNotEmpty) {
        final existing = await findUserParticipation(contest.id, userId);
        if (existing != null) continue;
      }
      return contest;
    }
    return null;
  }

  Future<List<ContestModel>> loadHomeResultContests() async {
    final contests = await loadContests();
    return contests.where((c) => c.showResultsOnHome).toList();
  }

  /// Publishes a new contest and automatically disables any previously active
  /// contests (matching Social Formula Bank's single-active-contest guarantee).
  Future<ContestModel> publishContest(ContestModel contest) async {
    final id = contest.id.isNotEmpty
        ? contest.id
        : 'contest_${DateTime.now().microsecondsSinceEpoch}';
    final published = contest.copyWith(id: id, isEnabled: true);

    final locals = await _loadLocalContests();
    final updatedLocals = locals
        .map((c) => c.isEnabled ? c.copyWith(isEnabled: false) : c)
        .toList()
      ..removeWhere((c) => c.id == id)
      ..insert(0, published);
    await _saveLocalContests(updatedLocals);

    if (_canUseFirestore) {
      try {
        final oldActive = await _db
            .collection('contests')
            .where('isEnabled', isEqualTo: true)
            .get();
        for (final doc in oldActive.docs) {
          await doc.reference.update({'isEnabled': false});
        }
        await _db
            .collection('contests')
            .doc(id)
            .set(published.toFirestoreMap());
      } catch (e) {
        debugPrint('[Contests] publishContest Firestore error: $e');
      }
    }

    _bumpRevision();
    return published;
  }

  Future<void> toggleContestEnabled(String contestId, bool enabled) async {
    final locals = await _loadLocalContests();
    final updated = locals.map((c) {
      if (c.id == contestId) return c.copyWith(isEnabled: enabled);
      if (enabled && c.isEnabled) return c.copyWith(isEnabled: false);
      return c;
    }).toList();
    await _saveLocalContests(updated);

    if (_canUseFirestore) {
      try {
        if (enabled) {
          final oldActive = await _db
              .collection('contests')
              .where('isEnabled', isEqualTo: true)
              .get();
          for (final doc in oldActive.docs) {
            if (doc.id != contestId) {
              await doc.reference.update({'isEnabled': false});
            }
          }
        }
        await _db.collection('contests').doc(contestId).update({
          'isEnabled': enabled,
          'toggledAt': FieldValue.serverTimestamp(),
        });
      } catch (_) {}
    }

    _bumpRevision();
  }

  Future<void> toggleShowResultsOnHome(String contestId, bool show) async {
    final locals = await _loadLocalContests();
    final updated = locals
        .map((c) => c.id == contestId ? c.copyWith(showResultsOnHome: show) : c)
        .toList();
    await _saveLocalContests(updated);

    if (_canUseFirestore) {
      try {
        await _db.collection('contests').doc(contestId).update({
          'showResultsOnHome': show,
        });
      } catch (_) {}
    }

    _bumpRevision();
  }

  Future<void> deleteContest(String contestId) async {
    final locals = await _loadLocalContests();
    locals.removeWhere((c) => c.id == contestId);
    await _saveLocalContests(locals);

    final parts = await _loadAllLocalParticipants();
    parts.remove(contestId);
    await _saveAllLocalParticipants(parts);

    if (_canUseFirestore) {
      try {
        final ref = _db.collection('contests').doc(contestId);
        final pSnap = await ref.collection('participants').get();
        for (final doc in pSnap.docs) {
          await doc.reference.delete();
        }
        await ref.delete();
      } catch (_) {}
    }

    _bumpRevision();
  }

  Future<void> clearAllContests() async {
    final existing = await loadContests();
    await _saveLocalContests(const []);
    await _saveAllLocalParticipants(const {});

    if (_canUseFirestore) {
      for (final c in existing) {
        try {
          final ref = _db.collection('contests').doc(c.id);
          final pSnap = await ref.collection('participants').get();
          for (final doc in pSnap.docs) {
            await doc.reference.delete();
          }
          await ref.delete();
        } catch (_) {}
      }
    }

    _bumpRevision();
  }

  /// Atomically records a user's participation (and optional Dart score),
  /// incrementing `currentCount` and auto-closing the contest once
  /// `targetCount` is reached.
  Future<ContestJoinResult> joinContest({
    required String contestId,
    required String userId,
    required String userName,
    int? score,
  }) async {
    if (_canUseFirestore) {
      final authUid = fb.FirebaseAuth.instance.currentUser?.uid;
      final participantUid = (authUid != null && authUid.isNotEmpty)
          ? authUid
          : userId;
      var missingRemoteContest = false;
      try {
        final result = await _db.runTransaction<ContestJoinResult>((tx) async {
          final contestRef = _db.collection('contests').doc(contestId);
          final contestSnap = await tx.get(contestRef);
          if (!contestSnap.exists || contestSnap.data() == null) {
            missingRemoteContest = true;
            return const ContestJoinResult(
              outcome: ContestJoinOutcome.fullOrClosed,
            );
          }

          final data = contestSnap.data()!;
          final current = (data['currentCount'] as num?)?.toInt() ?? 0;
          final target = (data['targetCount'] as num?)?.toInt() ?? 0;
          final isEnabled = data['isEnabled'] == true;

          final partRef = contestRef
              .collection('participants')
              .doc(participantUid);
          final partSnap = await tx.get(partRef);
          if (partSnap.exists) {
            final savedScore = (partSnap.data()?['score'] as num?)?.toInt();
            return ContestJoinResult(
              outcome: ContestJoinOutcome.alreadyJoined,
              savedScore: savedScore,
            );
          }

          if (!isEnabled || (target > 0 && current >= target)) {
            return const ContestJoinResult(
              outcome: ContestJoinOutcome.fullOrClosed,
            );
          }

          final updateData = <String, dynamic>{'currentCount': current + 1};
          if (target > 0 && current + 1 >= target) {
            updateData['isEnabled'] = false;
          }
          tx.update(contestRef, updateData);
          tx.set(partRef, {
            'userId': participantUid,
            'userName': userName,
            'score': ?score,
            'timestamp': FieldValue.serverTimestamp(),
          });

          return ContestJoinResult(
            outcome: ContestJoinOutcome.joined,
            savedScore: score,
          );
        });

        if (missingRemoteContest) {
          final locals = await _loadLocalContests();
          if (locals.any((c) => c.id == contestId)) {
            missingRemoteContest = false;
            // Fall through to local transactional join path for locally-only contests.
          } else {
            return result;
          }
        } else {
          await _mirrorLocalJoin(
            contestId: contestId,
            userId: userId,
            alternateUserId: participantUid != userId ? participantUid : null,
            userName: userName,
            score: score,
            outcome: result.outcome,
          );
          _bumpRevision();
          return result;
        }
      } catch (e) {
        return ContestJoinResult(
          outcome: ContestJoinOutcome.error,
          errorMessage: e.toString(),
        );
      }
    }

    // Local / offline / widget-test transactional path
    final locals = await _loadLocalContests();
    final idx = locals.indexWhere((c) => c.id == contestId);
    if (idx == -1) {
      return const ContestJoinResult(outcome: ContestJoinOutcome.fullOrClosed);
    }

    final contest = locals[idx];
    final allParts = await _loadAllLocalParticipants();
    final list = List<ContestParticipant>.from(allParts[contestId] ?? const []);
    final existing = list.where((p) => p.userId == userId).firstOrNull;
    if (existing != null) {
      return ContestJoinResult(
        outcome: ContestJoinOutcome.alreadyJoined,
        savedScore: existing.score,
      );
    }

    if (!contest.isLiveAt(DateTime.now())) {
      return const ContestJoinResult(outcome: ContestJoinOutcome.fullOrClosed);
    }

    final nextCount = contest.currentCount + 1;
    final stillEnabled =
        !(contest.targetCount > 0 && nextCount >= contest.targetCount);
    locals[idx] = contest.copyWith(
      currentCount: nextCount,
      isEnabled: stillEnabled,
    );
    await _saveLocalContests(locals);

    list.add(
      ContestParticipant(
        userId: userId,
        userName: userName,
        score: score,
        timestamp: DateTime.now(),
      ),
    );
    allParts[contestId] = list;
    await _saveAllLocalParticipants(allParts);
    _bumpRevision();

    return ContestJoinResult(
      outcome: ContestJoinOutcome.joined,
      savedScore: score,
    );
  }

  Future<void> _mirrorLocalJoin({
    required String contestId,
    required String userId,
    String? alternateUserId,
    required String userName,
    required int? score,
    required ContestJoinOutcome outcome,
  }) async {
    if (outcome != ContestJoinOutcome.joined) return;
    final locals = await _loadLocalContests();
    final idx = locals.indexWhere((c) => c.id == contestId);
    if (idx != -1) {
      final c = locals[idx];
      final nextCount = c.currentCount + 1;
      locals[idx] = c.copyWith(
        currentCount: nextCount,
        isEnabled: !(c.targetCount > 0 && nextCount >= c.targetCount),
      );
      await _saveLocalContests(locals);
    }
    final allParts = await _loadAllLocalParticipants();
    final list = List<ContestParticipant>.from(allParts[contestId] ?? const []);
    final storedUid = alternateUserId ?? userId;
    list.removeWhere((p) => p.userId == userId || p.userId == storedUid);
    list.add(
      ContestParticipant(
        userId: storedUid,
        userName: userName,
        score: score,
        timestamp: DateTime.now(),
      ),
    );
    allParts[contestId] = list;
    await _saveAllLocalParticipants(allParts);
  }
}
