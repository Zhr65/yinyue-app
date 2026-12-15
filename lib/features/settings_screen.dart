/// 设置页：服务器地址、token、界面皮肤、本地数据。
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
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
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
    // 立即生效：更新内存中的同一个 MusicApi 实例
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

    return Container(
      decoration: BoxDecoration(
        color: spec.bg,
        gradient: spec.hasGradient
            ? LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: spec.gradient!,
              )
            : null,
      ),
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          const PageTitle('我的', subtitle: '外观、音源与本地数据'),

          // 用户卡
          Padding(
            padding: const EdgeInsets.fromLTRB(Tok.sPage, 12, Tok.sPage, 0),
            child: Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(Tok.rPanel),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    spec.accent.withValues(alpha: 0.85),
                    spec.accent2.withValues(alpha: 0.5),
                  ],
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 54,
                    height: 54,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white.withValues(alpha: 0.24),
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
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${library.liked.length} 首喜欢 · ${library.recent.length} 条最近播放',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.85),
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SectionHeader(title: '界面风格'),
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

          const SectionHeader(title: '服务器'),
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
                            borderRadius: BorderRadius.circular(Tok.rStandard),
                          ),
                        ),
                        child: _testing
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child:
                                    CircularProgressIndicator(strokeWidth: 2),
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
                            borderRadius: BorderRadius.circular(Tok.rStandard),
                          ),
                        ),
                        child: const Text('保存并生效'),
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
                      borderRadius: BorderRadius.circular(Tok.rStandard),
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

          const SectionHeader(title: '本地数据'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Tok.sPage),
            child: Row(
              children: [
                Expanded(
                  child: _StatCard(
                    label: '最近播放',
                    value: '${library.recent.length}',
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _StatCard(
                    label: '我喜欢的音乐',
                    value: '${library.liked.length}',
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(Tok.sPage, 10, Tok.sPage, 0),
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
                  borderRadius: BorderRadius.circular(Tok.rStandard),
                ),
              ),
              child: const Text('清空最近播放'),
            ),
          ),

          const SectionHeader(title: '关于'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Tok.sPage),
            child: Container(
              padding: const EdgeInsets.all(Tok.sComponent),
              decoration: BoxDecoration(
                color: spec.surface,
                borderRadius: BorderRadius.circular(Tok.rPanel),
                border: Border.all(color: spec.border, width: 0.5),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('音源说明', style: theme.textTheme.titleSmall),
                  const SizedBox(height: Tok.sSmall),
                  Text(
                    '音频由第三方 CDN 直接提供，不经过本机服务器中转。\n'
                    '播放地址有时效（约 1-6 小时），过期后重新点播放即可。',
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 150),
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
        borderRadius: BorderRadius.circular(12),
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
              style: TextStyle(fontSize: 14, color: spec.text),
              decoration: InputDecoration(
                hintText: hint,
                hintStyle: TextStyle(fontSize: 14, color: spec.muted),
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
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: spec.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? spec.accent : const Color(0x22FFFFFF),
            width: selected ? 1.4 : 0.5,
          ),
        ),
        child: Row(
          children: [
            // 小预览：背景 + 强调色圆点
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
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
                    gradient: LinearGradient(
                      colors: [spec.accent, spec.accent2],
                    ),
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
              Icon(Icons.check_circle_rounded, color: spec.accent, size: 22)
            else
              Icon(Icons.circle_outlined,
                  color: theme.textTheme.bodySmall?.color
                      ?.withValues(alpha: 0.4),
                  size: 22),
          ],
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final spec = SkinScope.of(context);
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 14),
      decoration: BoxDecoration(
        color: spec.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: spec.border, width: 0.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(value,
              style: theme.textTheme.titleLarge
                  ?.copyWith(color: spec.accent, fontSize: 22)),
          const SizedBox(height: 4),
          Text(label, style: theme.textTheme.bodySmall),
        ],
      ),
    );
  }
}
