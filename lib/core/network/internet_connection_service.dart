import 'dart:async';
import 'dart:io';

/// Synchronous cancellation token so callers (e.g. `State.dispose`) can cancel
/// any in-flight DNS probe timeout timer immediately on unmount.
class InternetCheckCancelToken {
  bool _cancelled = false;
  final List<void Function()> _onCancel = [];

  bool get isCancelled => _cancelled;

  void addListener(void Function() listener) {
    if (_cancelled) {
      listener();
    } else {
      _onCancel.add(listener);
    }
  }

  void cancel() {
    if (_cancelled) return;
    _cancelled = true;
    for (final listener in _onCancel) {
      listener();
    }
    _onCancel.clear();
  }
}

class InternetConnectionService {
  const InternetConnectionService._();

  static const List<String> _probeHosts = [
    'dns.google',
    'cloudflare.com',
    'google.com',
  ];

  /// Resolves multiple reliable hosts in parallel so a single-host DNS hiccup
  /// on mobile networks does not falsely report the device as offline.
  static Future<bool> hasInternet({
    Duration timeout = const Duration(milliseconds: 2500),
    InternetCheckCancelToken? cancelToken,
  }) async {
    if (cancelToken?.isCancelled ?? false) return false;

    final completer = Completer<bool>();
    var remaining = _probeHosts.length;

    final timer = Timer(timeout, () {
      if (!completer.isCompleted) {
        completer.complete(false);
      }
    });

    cancelToken?.addListener(() {
      timer.cancel();
      if (!completer.isCompleted) {
        completer.complete(false);
      }
    });

    for (final host in _probeHosts) {
      InternetAddress.lookup(host).then((addresses) {
        if (!completer.isCompleted && addresses.any((a) => !a.isLoopback)) {
          timer.cancel();
          completer.complete(true);
          return;
        }
        remaining--;
        if (remaining == 0 && !completer.isCompleted) {
          timer.cancel();
          completer.complete(false);
        }
      }).catchError((_) {
        remaining--;
        if (remaining == 0 && !completer.isCompleted) {
          timer.cancel();
          completer.complete(false);
        }
      });
    }

    return completer.future;
  }
}
