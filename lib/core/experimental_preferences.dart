/// 逆向自 TuneFreeNext 4.3.9 的「实验性功能」开关（Beta）。
///
/// 来源：`features/profile/presentation/appearance_settings_page.dart`
/// 与 `features/profile/application/app_preferences_controller.dart`
///   - 动态流体背景 (.experimental_fluid_background)
///   - 动态歌曲封面 (setDynamicArtwork)
///   - 音乐节奏响应 (setRhythmReactive)
///   - 液态玻璃导航 (.experimental_liquid_glass_chrome)
library;

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ExperimentalPreferences extends ChangeNotifier {
  static const _fluidKey = 'experimental_fluid_background';
  static const _dynamicArtworkKey = 'experimental_dynamic_artwork';
  static const _rhythmKey = 'experimental_rhythm_reactive';
  static const _liquidGlassKey = 'experimental_liquid_glass_chrome';

  bool _fluid = false;
  bool _dynamicArtwork = false;
  bool _rhythm = false;
  bool _liquidGlass = false;

  bool get fluidBackground => _fluid;
  bool get dynamicArtwork => _dynamicArtwork;
  bool get rhythmReactive => _rhythm;
  bool get liquidGlassChrome => _liquidGlass;

  static Future<ExperimentalPreferences> load() async {
    final prefs = await SharedPreferences.getInstance();
    return ExperimentalPreferences()
      .._fluid = prefs.getBool(_fluidKey) ?? false
      .._dynamicArtwork = prefs.getBool(_dynamicArtworkKey) ?? false
      .._rhythm = prefs.getBool(_rhythmKey) ?? false
      .._liquidGlass = prefs.getBool(_liquidGlassKey) ?? false;
  }

  Future<void> setFluid(bool v) async => _update(_fluidKey, v, (x) => _fluid = x);
  Future<void> setDynamicArtwork(bool v) async =>
      _update(_dynamicArtworkKey, v, (x) => _dynamicArtwork = x);
  Future<void> setRhythm(bool v) async =>
      _update(_rhythmKey, v, (x) => _rhythm = x);
  Future<void> setLiquidGlass(bool v) async =>
      _update(_liquidGlassKey, v, (x) => _liquidGlass = x);

  Future<void> _update(String key, bool v, void Function(bool) assign) async {
    assign(v);
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(key, v);
  }
}
