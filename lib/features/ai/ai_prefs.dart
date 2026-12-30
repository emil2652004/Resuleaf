import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// What the app remembers about one user's AI use, on this device only.
class AiPrefs extends ChangeNotifier {
  AiPrefs(String userId)
    : _noticeKey = 'ai_notice_$userId',
      _atsKey = 'ats_count_$userId' {
    _ready = _load();
  }

  final String _noticeKey, _atsKey;
  late final Future<void> _ready;
  final _store = _tryStore();

  bool _noticeAccepted = false;
  int _atsCount = 0;
  bool _disposed = false;

  int get atsCount => _atsCount;

  static SharedPreferencesAsync? _tryStore() {
    try {
      return SharedPreferencesAsync();
    } catch (_) {
      return null; // No storage: everything lasts until the app closes.
    }
  }

  Future<void> _load() async {
    try {
      _noticeAccepted = await _store?.getBool(_noticeKey) ?? false;
      _atsCount = await _store?.getInt(_atsKey) ?? 0;
    } catch (_) {
      // At worst the notice is shown once more.
    }
    if (!_disposed) notifyListeners();
  }

  Future<bool> noticeAccepted() async {
    await _ready;
    return _noticeAccepted;
  }

  Future<void> acceptNotice() async {
    await _ready; // Or loading would overwrite it.
    _noticeAccepted = true;
    await _write((store) => store.setBool(_noticeKey, true));
  }

  Future<void> countAtsAnalysis() async {
    await _ready;
    _atsCount++;
    if (!_disposed) notifyListeners();
    await _write((store) => store.setInt(_atsKey, _atsCount));
  }

  Future<void> _write(Future<void> Function(SharedPreferencesAsync) go) async {
    final store = _store;
    if (store == null) return;
    try {
      await go(store);
    } catch (_) {
      // Not worth interrupting the user for.
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
