/// 全局皮肤扩展：任何页面都能通过 context 取到当前 SkinSpec。
library;

import 'package:flutter/material.dart';

import 'theme.dart';

class SkinScope extends InheritedWidget {
  const SkinScope({super.key, required this.spec, required super.child});

  final SkinSpec spec;

  static SkinSpec of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<SkinScope>();
    return scope?.spec ?? Skins.coda;
  }

  @override
  bool updateShouldNotify(SkinScope oldWidget) => oldWidget.spec.id != spec.id;
}
