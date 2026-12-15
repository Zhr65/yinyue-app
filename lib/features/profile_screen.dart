/// 我的页（TuneFree 4.3.9）：账号卡 + 设置分组（皮肤/服务器/数据）。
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

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final spec = SkinScope.of(context);
    final theme = Theme.of(context);
    final library = context.watch<LibraryController>();

    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: PageTitle(
            '我的',
            trailing: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    fullscreenDialog: true,
                    builder: (_) => const SettingsSheet(),
                  ),
                );
              },
              child: SizedBox(
                width: 44,
                height: 44,
                child: Icon(Icons.settings_outlined, size: 22, color: spec.text),
              ),
            ),
          ),
        ),

        // 账号卡
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: Tok.sPage),
            child: Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(Tok.rCard),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    spec.accent.withValues(alpha: 0.85),
                    spec.accent2.withValues(alpha: 0.45),
                  ],
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white24,
                    ),
                    child: const Icon(Icons.person_rounded,
                        color: Colors.white, size: 30),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          '音乐空间',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${library.liked.length} 首喜欢 · ${library.recent.length} 条最近播放',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.85),
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),

        // 本地数据快捷统计
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
                Tok.sPage, Tok.sSection, Tok.sPage, 0),
            child: Text('数据', style: theme.textTheme.titleLarge),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
                Tok.sPage, Tok.titleToContent, Tok.sPage, 0),
            child: Container(
              decoration: BoxDecoration(
                color: spec.surface,
                borderRadius: BorderRadius.circular(Tok.rCard),
                border: Border.all(color: spec.border, width: 0.5),
              ),
              child: Column(
                children: [
                  _row(theme, spec, Icons.favorite_border_rounded,
                      '我喜欢的音乐', '${library.liked.length} 首'),
                  _row(theme, spec, Icons.history_rounded,
                      '最近播放', '${library.recent.length} 首'),
                ],
              ),
            ),
          ),
        ),

        const SliverToBoxAdapter(child: SizedBox(height: 180)),
      ],
    );
  }

  Widget _row(
    ThemeData theme,
    SkinSpec spec,
    IconData icon,
    String label,
    String value,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: spec.accent.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(Tok.rIconTile),
            ),
            child: Icon(icon, size: 16, color: spec.accent),
          ),
          const SizedBox(width: 12),
          Expanded(child: Text(label, style: theme.textTheme.bodyMedium)),
          Text(value, style: theme.textTheme.bodySmall),
        ],
      ),
    );
  }
}

/// 设置页（全屏 sheet）：皮肤切换 + 服务器配置。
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
      body: const _SettingsBody(),
    );
  }
}

class _SettingsBody extends StatefulWidget {
  const _SettingsBody();

  @override
  State<_SettingsBody> createState() => _SettingsBodyState();
}

class _SettingsBodyState extends State<_SettingsBody> {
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

  Future<void> _test() async {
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
        _testResult = '连接成功 · ${sources.length} 个音源';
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
    if (server.isEmpty || token.isEmpty) return;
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

    return ListView(
      padding: const EdgeInsets.only(top: Tok.sSmall),
      children: [
        _group(spec, '界面风格'),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: Tok.sPage),
          child: Column(
            children: [
              for (final s in Skins.all)
                _SkinRow(
                  spec: s,
                  selected: skinCtrl.skin.id == s.id,
                  onTap: () => skinCtrl.setSkin(s.id),
                ),
            ],
          ),
        ),
        _group(spec, '服务器'),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: Tok.sPage),
          child: Column(
            children: [
              _field(theme, spec, '地址', _serverCtrl,
                  hint: 'http://1.2.3.4:8001', url: true),
              const SizedBox(height: Tok.sControl),
              _field(theme, spec, '令牌', _tokenCtrl,
                  hint: '你的 token', obscure: _obscure),
              const SizedBox(height: Tok.sComponent),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _testing ? null : _test,
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(44),
                        foregroundColor: spec.text,
                        side: BorderSide(color: spec.border),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(Tok.rCard),
                        ),
                      ),
                      child: const Text('测试连接'),
                    ),
                  ),
                  const SizedBox(width: Tok.sControl),
                  Expanded(
                    child: FilledButton(
                      onPressed: _save,
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(44),
                        backgroundColor: spec.accent,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(Tok.rCard),
                        ),
                      ),
                      child: const Text('保存'),
                    ),
                  ),
                ],
              ),
              if (_testResult != null) ...[
                const SizedBox(height: Tok.sControl),
                Text(
                  _testResult!,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: _testOk ? Colors.green : spec.accent,
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 40),
      ],
    );
  }

  Widget _group(SkinSpec spec, String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
          Tok.sPage, Tok.groupGap, Tok.sPage, Tok.sSmall),
      child: Text(
        title,
        style: TextStyle(fontSize: 13, color: spec.muted),
      ),
    );
  }

  Widget _field(
    ThemeData theme,
    SkinSpec spec,
    String label,
    TextEditingController ctrl, {
    required String hint,
    bool url = false,
    bool obscure = false,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      decoration: BoxDecoration(
        color: spec.surface,
        borderRadius: BorderRadius.circular(Tok.rCard),
        border: Border.all(color: spec.border, width: 0.5),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 52,
            child: Text(label, style: theme.textTheme.bodySmall),
          ),
          Expanded(
            child: TextField(
              controller: ctrl,
              obscureText: obscure,
              keyboardType: url ? TextInputType.url : null,
              style: TextStyle(fontSize: 15, color: spec.text),
              decoration: InputDecoration(
                hintText: hint,
                hintStyle: TextStyle(fontSize: 15, color: spec.muted),
                border: InputBorder.none,
                isDense: true,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SkinRow extends StatelessWidget {
  const _SkinRow({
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
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: current.surface,
          borderRadius: BorderRadius.circular(Tok.rCard),
          border: Border.all(
            color: selected ? current.accent : current.border,
            width: selected ? 1.4 : 0.5,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(Tok.rIconTile),
                color: spec.bg,
                gradient: spec.hasGradient
                    ? LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: spec.gradient!,
                      )
                    : null,
              ),
              child: Center(
                child: Container(
                  width: 18,
                  height: 18,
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
              Icon(Icons.check_circle_rounded,
                  color: current.accent, size: 22),
          ],
        ),
      ),
    );
  }
}
