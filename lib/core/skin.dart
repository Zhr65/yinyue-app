/// 皮肤控制器：负责当前皮肤的读取、切换与持久化。
library;

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'theme.dart';

class SkinController extends ChangeNotifier {
  SkinController(this._skin);

  static const _prefsKey = 'skin';

  SkinSpec _skin;
  SkinSpec get skin => _skin;

  static Future<SkinController> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_prefsKey);
    final id = SkinId.values.firstWhere(
      (e) => e.name == raw,
      orElse: () => SkinId.tunefree,
    );
    return SkinController(Skins.of(id));
  }

  Future<void> setSkin(SkinId id) async {
    if (_skin.id == id) return;
    _skin = Skins.of(id);
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefsKey, id.name);
  }
}
