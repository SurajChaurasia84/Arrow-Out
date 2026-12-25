import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ProgressStore extends ChangeNotifier {
  static const String _keyCurrentLevel = 'arrowout_current_level';
  static const String _keyStarsPrefix = 'arrowout_stars_';

  SharedPreferences? _prefs;
  bool _loaded = false;
  int _currentLevel = 1;
  final Map<int, int> _stars = {};

  bool get isLoaded => _loaded;
  int get currentLevel => _currentLevel;

  int get totalStars => _stars.values.fold(0, (sum, s) => sum + s);

  int starsFor(int level) => _stars[level] ?? 0;

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    _prefs = prefs;
    _currentLevel = prefs.getInt(_keyCurrentLevel) ?? 1;
    if (_currentLevel < 1) _currentLevel = 1;

    for (final key in prefs.getKeys()) {
      if (key.startsWith(_keyStarsPrefix)) {
        final lvl = int.tryParse(key.substring(_keyStarsPrefix.length));
        if (lvl != null) {
          _stars[lvl] = (prefs.getInt(key) ?? 0).clamp(0, 3);
        }
      }
    }
    _loaded = true;
    notifyListeners();
  }

  Future<void> recordWin(int level, int starsEarned) async {
    final clamped = starsEarned.clamp(1, 3);
    final prev = _stars[level] ?? 0;
    if (clamped > prev) {
      _stars[level] = clamped;
      await _prefs?.setInt('$_keyStarsPrefix$level', clamped);
    }

    if (level >= _currentLevel) {
      _currentLevel = level + 1;
      await _prefs?.setInt(_keyCurrentLevel, _currentLevel);
    }
    _loaded = true;
    notifyListeners();
  }
}
