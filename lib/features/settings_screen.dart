/// 设置页：服务器、界面风格、本地数据。对应 Coda SettingsView。
library;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/api.dart';
import '../core/library.dart';
import '../core/skin.dart';
import '../core/skin_scope.dart';
import '../core/theme.dart';
import '../shared/widgets.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key, this.embedded = false});

  /// true 时不画自己的 AppBar/标题，用于 SettingsSheet。
  final bool embedded;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

/// 作为全屏页（从音乐库右上角齿轮进入）。
class SettingsSheet extends StatelessWidget {
  const SettingsSheet({super.key});

  @override
  Widget build(BuildContext context) {
    final spec = SkinScope.of(context);
    return Scaffold(
      backgroundColor: spec.bg,
      appBar: AppBar(
        title: const Text('设置'),
        leading: IconButton(
          icon: const Icon(Icons.chevron_left_rounded, size: 28),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: const SettingsScreen(embedded: true),
    );
  }
}

class _SettingsScreenState extends State<SettingsScreen> {
  late final TextEditingController _serverCtrl;
  late final TextEditingController _tokenCtrl;

  bool _testing = false;
  String? _testResult;
  bool _testOk = false;
  bool _obscure = true;

  @override
  void initState() {
    super.initState();
    final api = context.read<MusicApi>();
    _serverCtrl = TextEditingController(text: api.baseUrl);
    _tokenCtrl = TextEditingController(text: api.token);
  }

  @override
  void dispose() {
    _serverCtrl.dispose();
    _tokenCtrl.dispose();
    super.dispose();
  }

  Future<void> _testConnection() async {
    FocusScope.of(context).unfocus();
    setState(() {
      _testing = true;
      _testResult = null;
    });

    final api = MusicApi(
      baseUrl: _serverCtrl.text.trim(),
      token: _tokenCtrl.text.trim(),
    );
    try {
      final sources = await api.health();
      if (!mounted) return;
      setState(() {
        _testOk = true;
        _testResult = '连接成功 · ${sources.length} 个音源可用';
        _testing = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _testOk = false;
        _testResult = e is ApiException ? e.message : '$e';
        _testing = false;
      });
    } finally {
      api.dispose();
    }
  }

  Future<void> _save() async {
    final server = _serverCtrl.text.trim();
    final token = _tokenCtrl.text.trim();
    if (server.isEmpty || token.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('服务器地址和访问令牌都要填写')),
      );
      return;
    }
    FocusScope.of(context).unfocus();

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('server', server);
    await prefs.setString('token', token);

    if (!mounted) return;
    context.read<MusicApi>().update(baseUrl: server, token: token);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('已保存并立即生效')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final spec = SkinScope.of(context);
    final skinCtrl = context.watch<SkinController>();
    final library = context.watch<LibraryController>();

    return ListView(
      padding: EdgeInsets.only(top: widget.embedded ? 8 : 0),
      children: [
        if (!widget.embedded) const PageTitle('设置'),

        _group(theme, spec, '界面风格'),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: Tok.sPage),
          child: Column(
            children: [
              for (final s in Skins.all)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _SkinTile(
                    spec: s,
                    selected: skinCtrl.skin.id == s.id,
                    onTap: () => skinCtrl.setSkin(s.id),
                  ),
                ),
            ],
          ),
        ),

        _group(theme, spec, '服务器'),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: Tok.sPage),
          child: Column(
            children: [
              _field(
                theme,
                spec,
                label: '地址',
                controller: _serverCtrl,
                hint: 'http://1.2.3.4:8001',
                keyboardType: TextInputType.url,
              ),
              const SizedBox(height: Tok.sControl),
              _field(
                theme,
                spec,
                label: '访问令牌',
                controller: _tokenCtrl,
                hint: '你的 token',
                obscure: _obscure,
                suffix: IconButton(
                  icon: Icon(
                    _obscure
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                    size: 18,
                    color: spec.muted,
                  ),
                  onPressed: () => setState(() => _obscure = !_obscure),
                ),
              ),
              const SizedBox(height: Tok.sComponent),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _testing ? null : _testConnection,
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(44),
                        side: BorderSide(color: spec.border),
                        foregroundColor: spec.text,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(Tok.rLarge),
                        ),
                      ),
                      child: _testing
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Text('测试连接'),
                    ),
                  ),
                  const SizedBox(width: Tok.sControl),
                  Expanded(
                    child: FilledButton(
                      onPressed: _save,
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(44),
                        backgroundColor: spec.accent,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(Tok.rLarge),
                        ),
                      ),
                      child: const Text('保存'),
                    ),
                  ),
                ],
              ),
              if (_testResult != null) ...[
                const SizedBox(height: Tok.sControl),
                Container(
                  padding: const EdgeInsets.all(Tok.sControl),
                  decoration: BoxDecoration(
                    color: (_testOk ? Colors.green : spec.accent)
                        .withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(Tok.rLarge),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        _testOk
                            ? Icons.check_circle_outline_rounded
                            : Icons.error_outline_rounded,
                        size: 18,
                        color: _testOk ? Colors.green : spec.accent,
                      ),
                      const SizedBox(width: Tok.sSmall),
                      Expanded(
                        child: Text(
                          _testResult!,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: _testOk ? Colors.green : spec.accent,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),

        _group(theme, spec, '本地数据'),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: Tok.sPage),
          child: Column(
            children: [
              _statRow(theme, spec, '最近播放', '${library.recent.length}'),
              _statRow(theme, spec, '我喜欢的音乐', '${library.liked.length}'),
              const SizedBox(height: Tok.sControl),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: library.recent.isEmpty
                      ? null
                      : () async {
                          await library.clearRecent();
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('已清空最近播放')),
                          );
                        },
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(44),
                    side: BorderSide(color: spec.border),
                    foregroundColor: spec.text,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(Tok.rLarge),
                    ),
                  ),
                  child: const Text('清空最近播放'),
                ),
              ),
            ],
          ),
        ),

        _group(theme, spec, '关于'),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: Tok.sPage),
          child: Text(
            '音频由第三方 CDN 直接提供，不经过本机服务器中转。\n'
            '播放地址有时效（约 1-6 小时），过期后重新点播放即可。',
            style: theme.textTheme.bodySmall,
          ),
        ),
        const SizedBox(height: 60),
      ],
    );
  }

  Widget _group(ThemeData theme, SkinSpec spec, String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
          Tok.sPage, Tok.sLargeSection, Tok.sPage, Tok.sSmall),
      child: Text(
        title,
        style: theme.textTheme.titleSmall?.copyWith(
          fontSize: 13,
          color: spec.muted,
        ),
      ),
    );
  }

  Widget _statRow(ThemeData theme, SkinSpec spec, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Expanded(child: Text(label, style: theme.textTheme.bodyMedium)),
          Text(value, style: theme.textTheme.bodyMedium?.copyWith(color: spec.muted)),
        ],
      ),
    );
  }

  Widget _field(
    ThemeData theme,
    SkinSpec spec, {
    required String label,
    required TextEditingController controller,
    required String hint,
    TextInputType? keyboardType,
    bool obscure = false,
    Widget? suffix,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: Tok.sControl, vertical: 4),
      decoration: BoxDecoration(
        color: spec.surface,
        borderRadius: BorderRadius.circular(Tok.rLarge),
        border: Border.all(color: spec.border, width: 0.5),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 68,
            child: Text(label, style: theme.textTheme.bodySmall),
          ),
          Expanded(
            child: TextField(
              controller: controller,
              keyboardType: keyboardType,
              obscureText: obscure,
              style: TextStyle(fontSize: 15, color: spec.text),
              decoration: InputDecoration(
                hintText: hint,
                hintStyle: TextStyle(fontSize: 15, color: spec.muted),
                border: InputBorder.none,
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(vertical: 12),
              ),
            ),
          ),
          if (suffix != null) suffix,
        ],
      ),
    );
  }
}

class _SkinTile extends StatelessWidget {
  const _SkinTile({
    required this.spec,
    required this.selected,
    required this.onTap,
  });

  final SkinSpec spec;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final current = SkinScope.of(context);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: current.surface,
          borderRadius: BorderRadius.circular(Tok.rLarge),
          border: Border.all(
            color: selected ? current.accent : current.border,
            width: selected ? 1.4 : 0.5,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(Tok.rLarge),
                color: spec.bg,
                gradient: spec.hasGradient
                    ? LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: spec.gradient!,
                      )
                    : null,
                border: Border.all(color: spec.border, width: 0.5),
              ),
              child: Center(
                child: Container(
                  width: 20,
                  height: 20,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(colors: [spec.accent, spec.accent2]),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(spec.name, style: theme.textTheme.titleSmall),
                  const SizedBox(height: 2),
                  Text(spec.desc, style: theme.textTheme.bodySmall),
                ],
              ),
            ),
            if (selected)
              Icon(Icons.check_circle_rounded, color: current.accent, size: 22)
            else
              Icon(Icons.circle_outlined,
                  color: current.muted.withValues(alpha: 0.4), size: 22),
          ],
        ),
      ),
    );
  }
}
