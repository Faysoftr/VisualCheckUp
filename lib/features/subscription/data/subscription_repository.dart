import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' as fb;
import 'package:firebase_core/firebase_core.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:visualcheckup/features/admin/domain/admin_models.dart';
import 'package:visualcheckup/features/diet/domain/diet_models.dart';
import 'package:visualcheckup/features/labs_vitals/domain/lab_models.dart';
import 'package:visualcheckup/features/subscription/domain/subscription_models.dart';

/// Persists and evaluates VisualCheckUp Pro subscriptions and free monthly
/// lab report limits (3 free lab reports / month; unlimited for Pro).
class SubscriptionRepository {
  SubscriptionRepository({
    this.useFirebase = true,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final bool useFirebase;
  final DateTime Function() _clock;

  static const String _subKeyPrefix = 'visualcheckup_subscription_v1_';
  static const Duration _remoteCacheTtl = Duration(seconds: 20);
  static final Map<String, ({UserSubscriptionState state, DateTime at})>
      _remoteCache = {};
  static final Map<String, Future<UserSubscriptionState>> _inFlightLoads = {};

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

  String _resolveKey(String? uid) {
    if (uid != null && uid.trim().isNotEmpty) return '$_subKeyPrefix$uid';
    try {
      final fbUid = Firebase.apps.isNotEmpty
          ? fb.FirebaseAuth.instance.currentUser?.uid
          : null;
      if (fbUid != null && fbUid.isNotEmpty) return '$_subKeyPrefix$fbUid';
    } catch (_) {}
    return '${_subKeyPrefix}local_default';
  }

  UserSubscriptionState _adminProState() {
    return UserSubscriptionState(
      tier: SubscriptionTier.proYearly,
      activatedAt: _clock(),
      storeSource: 'admin',
    );
  }

  Future<bool> _isAdminAccount({String? uid, String? email}) async {
    if (AdminUtils.isAdmin(email: email, uid: uid)) {
      return true;
    }
    if (!useFirebase) return false;
    try {
      if (Firebase.apps.isEmpty) return false;
      final currentUser = fb.FirebaseAuth.instance.currentUser;
      if (currentUser == null) return false;
      final isSameUser =
          uid == null || uid.trim().isEmpty || uid == currentUser.uid;
      if (!isSameUser) return false;
      if (AdminUtils.isAdmin(email: currentUser.email, uid: currentUser.uid)) {
        return true;
      }
      final tokenResult = await currentUser.getIdTokenResult();
      if (tokenResult.claims?['admin'] == true) {
        return true;
      }
    } catch (_) {}
    return false;
  }

  Future<UserSubscriptionState> loadSubscription({
    String? uid,
    String? email,
  }) async {
    if (AdminUtils.isAdmin(email: email, uid: uid)) {
      return _adminProState();
    }

    if (!_canUseFirestore) {
      return _loadSubscriptionUncached(uid: uid, email: email);
    }

    final current = fb.FirebaseAuth.instance.currentUser;
    final cacheKey =
        '${uid ?? current?.uid ?? "local"}|${email ?? current?.email ?? ""}';
    final cached = _remoteCache[cacheKey];
    if (cached != null &&
        DateTime.now().difference(cached.at) < _remoteCacheTtl) {
      return cached.state;
    }
    final inFlight = _inFlightLoads[cacheKey];
    if (inFlight != null) {
      return inFlight;
    }

    final future = () async {
      try {
        final result = await _loadSubscriptionUncached(uid: uid, email: email);
        _remoteCache[cacheKey] = (state: result, at: DateTime.now());
        return result;
      } finally {
        _inFlightLoads.remove(cacheKey);
      }
    }();
    _inFlightLoads[cacheKey] = future;
    return future;
  }

  Future<UserSubscriptionState> _loadSubscriptionUncached({
    String? uid,
    String? email,
  }) async {
    if (await _isAdminAccount(uid: uid, email: email)) {
      return _adminProState();
    }

    final prefs = await SharedPreferences.getInstance();
    final key = _resolveKey(uid);
    UserSubscriptionState state = const UserSubscriptionState();

    final raw = prefs.getString(key);
    if (raw != null && raw.isNotEmpty) {
      try {
        state = UserSubscriptionState.fromJson(
          jsonDecode(raw) as Map<String, dynamic>,
        );
      } catch (_) {}
    }

    if (_canUseFirestore) {
      final docUid = uid ?? fb.FirebaseAuth.instance.currentUser?.uid;
      if (docUid != null && docUid.isNotEmpty) {
        try {
          final snap = await _db
              .collection('subscriptions')
              .doc(docUid)
              .get()
              .timeout(const Duration(seconds: 5));
          if (snap.exists && snap.data() != null) {
            state = UserSubscriptionState.fromJson(snap.data()!);
            await prefs.setString(key, jsonEncode(state.toJson()));
          }
        } catch (_) {}
      }
    }

    return state;
  }

  Future<UserSubscriptionState> activatePlan({
    String? uid,
    required SubscriptionTier tier,
    String storeSource = 'app_store',
  }) async {
    final now = _clock();
    final expiresAt = tier == SubscriptionTier.proYearly
        ? now.add(const Duration(days: 365))
        : tier == SubscriptionTier.proMonthly
            ? now.add(const Duration(days: 30))
            : null;

    final state = UserSubscriptionState(
      tier: tier,
      activatedAt: tier.isPro ? now : null,
      expiresAt: expiresAt,
      storeSource: storeSource,
    );

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_resolveKey(uid), jsonEncode(state.toJson()));
    _remoteCache.clear();
    _inFlightLoads.clear();

    if (_canUseFirestore) {
      final docUid = uid ?? fb.FirebaseAuth.instance.currentUser?.uid;
      if (docUid != null && docUid.isNotEmpty) {
        try {
          await _db
              .collection('subscriptions')
              .doc(docUid)
              .set(state.toJson(), SetOptions(merge: true));
        } catch (_) {}
      }
    }
    return state;
  }

  /// Caches a server-verified Pro subscription locally after Cloud Function
  /// receipt validation (`verifyStorePurchase`). Client code never writes
  /// `subscriptions/{uid}` directly to Firestore (enforced by security rules).
  Future<UserSubscriptionState> cacheVerifiedSubscription({
    String? uid,
    required SubscriptionTier tier,
    DateTime? expiresAt,
    required String storeSource,
  }) async {
    final now = _clock();
    final state = UserSubscriptionState(
      tier: tier,
      activatedAt: tier.isPro ? now : null,
      expiresAt: expiresAt,
      storeSource: storeSource,
    );
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_resolveKey(uid), jsonEncode(state.toJson()));
    _remoteCache.clear();
    _inFlightLoads.clear();
    return state;
  }

  /// Counts lab reports created in the current calendar month.
  int countReportsInCurrentMonth(List<LabReportRecord> reports) {
    final now = _clock();
    return reports.where((r) {
      return r.reportDate.year == now.year && r.reportDate.month == now.month;
    }).length;
  }

  /// Remaining free lab report analyses for the current month (`-1` means
  /// unlimited for VisualCheckUp Pro subscribers).
  int remainingFreeLabReports({
    required List<LabReportRecord> existingReports,
    required UserSubscriptionState subscription,
    bool isAdmin = false,
  }) {
    if (isAdmin || subscription.isProAt(_clock())) return -1;
    final used = countReportsInCurrentMonth(existingReports);
    final rem = UserSubscriptionState.freeMonthlyLabReportLimit - used;
    return rem < 0 ? 0 : rem;
  }

  bool canAddLabReport({
    required List<LabReportRecord> existingReports,
    required UserSubscriptionState subscription,
    bool isAdmin = false,
  }) {
    if (isAdmin || subscription.isProAt(_clock())) return true;
    return countReportsInCurrentMonth(existingReports) <
        UserSubscriptionState.freeMonthlyLabReportLimit;
  }

  /// Daily limit for plate calorie scans based on subscription and admin status.
  int dailyPlateCalorieLimit({
    required UserSubscriptionState subscription,
    bool isAdmin = false,
  }) {
    if (isAdmin) return 999999;
    return subscription.isProAt(_clock())
        ? UserSubscriptionState.proDailyPlateCalorieLimit
        : UserSubscriptionState.freeDailyPlateCalorieLimit;
  }

  /// Counts plate calorie scans performed today.
  int countPlateCalorieScansToday(List<CalorieScanEntry> scans) {
    final now = _clock();
    return scans.where((s) {
      return s.createdAt.year == now.year &&
          s.createdAt.month == now.month &&
          s.createdAt.day == now.day;
    }).length;
  }

  /// Remaining plate calorie scans today (`-1` means unlimited for admin).
  int remainingPlateCalorieScansToday({
    required List<CalorieScanEntry> scans,
    required UserSubscriptionState subscription,
    bool isAdmin = false,
  }) {
    if (isAdmin) return -1;
    final max = dailyPlateCalorieLimit(
      subscription: subscription,
      isAdmin: false,
    );
    final used = countPlateCalorieScansToday(scans);
    final rem = max - used;
    return rem < 0 ? 0 : rem;
  }

  /// Whether user can perform a plate calorie scan right now.
  bool canScanPlateCalorie({
    required List<CalorieScanEntry> scans,
    required UserSubscriptionState subscription,
    bool isAdmin = false,
  }) {
    if (isAdmin) return true;
    final max = dailyPlateCalorieLimit(
      subscription: subscription,
      isAdmin: false,
    );
    return countPlateCalorieScansToday(scans) < max;
  }

  /// Daily message limit based on subscription and admin status (Social Formul Bank style).
  int dailyDirectMessageLimit({
    required UserSubscriptionState subscription,
    bool isAdmin = false,
  }) {
    if (isAdmin) return 999999;
    return subscription.isProAt(_clock())
        ? UserSubscriptionState.proDailyMessageLimit
        : UserSubscriptionState.freeDailyMessageLimit;
  }
}

