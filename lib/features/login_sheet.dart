/// Coda 风格扫码登录 Sheet：平台切换 + 白色 208×208 二维码框。
///
/// 视觉对齐 `LoginSheet.swift` / `PlatformLoginSheet.swift` / `LoginQRCodeFrame.swift`。
library;

import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../core/skin_scope.dart';
import '../core/sources/source.dart';
import '../core/theme.dart';

Future<bool?> showLoginSheet(BuildContext context, MusicSource source,
    {List<MusicSource>? allSources}) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black.withValues(alpha: 0.58),
    builder: (_) => _LoginSheet(source: source, sources: allSources ?? [source]),
  );
}

class _LoginSheet extends StatefulWidget {
  const _LoginSheet({required this.source, required this.sources});
  final MusicSource source;
  final List<MusicSource> sources;

  @override
  State<_LoginSheet> createState() => _LoginSheetState();
}

class _LoginSheetState extends State<_LoginSheet> {
  late MusicSource _source = widget.source;
  QrLogin? _qr;
  QrState _state = QrState.waiting;
  String _status = '正在获取二维码…';
  bool _polling = false;
  bool _success = false;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _start();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _switchTo(MusicSource s) async {
    if (s.code == _source.code) return;
    setState(() => _source = s);
    await _start();
  }

  Future<void> _start() async {
    _timer?.cancel();
    setState(() {
      _qr = null;
      _state = QrState.waiting;
      _status = '正在获取二维码…';
      _success = false;
    });
    try {
      final qr = await _source.createQr();
      if (!mounted) return;
      if (qr == null) {
        setState(() {
          _state = QrState.error;
          _status = '该平台无需扫码登录';
        });
        return;
      }
      setState(() {
        _qr = qr;
        _status = _source.code == 'wy'
            ? '打开网易云音乐 App，扫一扫登录'
            : '打开 QQ 音乐 App，扫一扫登录';
      });
      _timer = Timer.periodic(const Duration(milliseconds: 1800), (_) {
        _poll(qr);
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _state = QrState.error;
        _status = '$e';
      });
    }
  }

  Future<void> _poll(QrLogin qr) async {
    if (_polling || !mounted) return;
    _polling = true;
    try {
      final result = await _source.pollQr(qr);
      if (!mounted) return;
      if (result.state == QrState.confirmed) {
        _timer?.cancel();
        setState(() {
          _state = QrState.confirmed;
          _status = result.nickname == null
              ? '登录成功！'
              : '登录成功 · ${result.nickname}';
          _success = true;
        });
        await Future<void>.delayed(const Duration(milliseconds: 900));
        if (mounted) Navigator.of(context).pop(true);
        return;
      }
      if (result.state == QrState.expired || result.state == QrState.error) {
        _timer?.cancel();
      }
      setState(() {
        _state = result.state;
        _status = result.message;
      });
    } catch (_) {
      // 网络抖动继续轮询
    } finally {
      _polling = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final spec = SkinScope.of(context);
    final theme = Theme.of(context);
    final bottom = MediaQuery.of(context).padding.bottom;

    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF101014),
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(Tok.rPanel),
        ),
        border: Border.all(color: spec.border, width: 0.7),
      ),
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(Tok.rPanel),
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(20, 10, 20, 18 + bottom),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: spec.text.withValues(alpha: 0.22),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: 16),
                if (widget.sources.length > 1) ...[
                  SizedBox(
                    height: 34,
                    child: Row(
                      children: [
                        for (final s in widget.sources)
                          Expanded(
                            child: GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: () => _switchTo(s),
                              child: Container(
                                margin: const EdgeInsets.symmetric(horizontal: 3),
                                decoration: BoxDecoration(
                                  color: s.code == _source.code
                                      ? spec.accent
                                      : spec.surface,
                                  borderRadius: BorderRadius.circular(9),
                                ),
                                child: Center(
                                  child: Text(
                                    s.name,
                                    style: TextStyle(
                                      color: s.code == _source.code
                                          ? Colors.white
                                          : spec.muted,
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                ],
                Text(
                  '使用${_source.name} App 扫码登录',
                  style: theme.textTheme.titleSmall,
                ),
                const SizedBox(height: 18),
                _QrFrame(
                  qr: _qr,
                  state: _state,
                  status: _status,
                  accent: spec.accent,
                  onRefresh: _start,
                ),
                const SizedBox(height: 14),
                Text(
                  _status,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: _success
                        ? spec.success
                        : _state == QrState.error
                            ? const Color(0xFFFF5A5F)
                            : spec.muted,
                  ),
                ),
                const SizedBox(height: 14),
                TextButton(
                  onPressed: _start,
                  style: TextButton.styleFrom(
                    foregroundColor: spec.accent,
                    textStyle: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  child: const Text('刷新二维码'),
                ),
                TextButton(
                  onPressed: () => Navigator.of(context).pop(false),
                  style: TextButton.styleFrom(
                    foregroundColor: spec.muted,
                    textStyle: const TextStyle(fontSize: 12.5),
                  ),
                  child: const Text('稍后再登录'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Coda LoginQRCodeFrame：白色 208×208 圆角 14 框，二维码 180×180。
class _QrFrame extends StatelessWidget {
  const _QrFrame({
    required this.qr,
    required this.state,
    required this.status,
    required this.accent,
    required this.onRefresh,
  });

  final QrLogin? qr;
  final QrState state;
  final String status;
  final Color accent;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    final expired = state == QrState.expired;
    final scanned = state == QrState.scanned;

    Widget inner;
    if (qr == null) {
      inner = state == QrState.error
          ? Padding(
              padding: const EdgeInsets.all(18),
              child: Text(
                status,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: const Color(0xFF333333),
                ),
              ),
            )
          : const SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(
                strokeWidth: 2.2,
                color: Color(0xFF888888),
              ),
            );
    } else {
      inner = Stack(
        alignment: Alignment.center,
        children: [
          if (qr!.imageBytes != null)
            Image.memory(
              Uint8List.fromList(qr!.imageBytes!),
              width: 180,
              height: 180,
              fit: BoxFit.contain,
              filterQuality: FilterQuality.none,
              gaplessPlayback: true,
            )
          else
            QrImageView(
              data: qr!.data ?? '',
              version: QrVersions.auto,
              size: 180,
              padding: EdgeInsets.zero,
              backgroundColor: Colors.white,
              eyeStyle: const QrEyeStyle(
                eyeShape: QrEyeShape.square,
                color: Color(0xFF111111),
              ),
              dataModuleStyle: const QrDataModuleStyle(
                dataModuleShape: QrDataModuleShape.square,
                color: Color(0xFF111111),
              ),
            ),
          if (expired || scanned)
            Container(
              width: 180,
              height: 180,
              color: Colors.black.withValues(alpha: 0.68),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    expired ? Icons.refresh_rounded : Icons.check_circle_rounded,
                    color: Colors.white,
                    size: 32,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    expired ? '二维码已失效' : '已扫码',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (expired) ...[
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: onRefresh,
                      style: TextButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: accent,
                      ),
                      child: const Text('刷新'),
                    ),
                  ],
                ],
              ),
            ),
        ],
      );
    }

    return Container(
      width: 208,
      height: 208,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.14),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Center(child: inner),
    );
  }
}
