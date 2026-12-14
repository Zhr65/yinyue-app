/// 设置页：服务器地址、token、连接测试。
library;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/api.dart';
import '../core/theme.dart';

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
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('server', _serverCtrl.text.trim());
    await prefs.setString('token', _tokenCtrl.text.trim());
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('已保存，重启 App 后生效')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final topInset = MediaQuery.of(context).padding.top;

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: EdgeInsets.fromLTRB(
            Tok.sPage, topInset > 0 ? 8 : 20, Tok.sPage, 120),
        children: [
          Text('设置', style: theme.textTheme.displaySmall),
          const SizedBox(height: Tok.sLargeSection),

          _section(theme, '服务器'),
          const SizedBox(height: Tok.sSmall),
          _field(
            theme,
            label: '地址',
            controller: _serverCtrl,
            hint: 'http://1.2.3.4:8001',
            keyboardType: TextInputType.url,
          ),
          const SizedBox(height: Tok.sControl),
          _field(
            theme,
            label: '访问令牌',
            controller: _tokenCtrl,
            hint: '你的 token',
            obscure: true,
          ),

          const SizedBox(height: Tok.sComponent),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: _testing ? null : _testConnection,
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(44),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(Tok.rStandard),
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
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(Tok.rStandard),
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
                color: (_testOk ? Colors.green : Tok.accent)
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
                    color: _testOk ? Colors.green : Tok.accent,
                  ),
                  const SizedBox(width: Tok.sSmall),
                  Expanded(
                    child: Text(
                      _testResult!,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: _testOk ? Colors.green : Tok.accent,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: Tok.sLargeSection),
          _section(theme, '关于'),
          const SizedBox(height: Tok.sSmall),
          Container(
            padding: const EdgeInsets.all(Tok.sComponent),
            decoration: BoxDecoration(
              color: theme.textTheme.bodySmall?.color
                  ?.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(Tok.rLarge),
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
        ],
      ),
    );
  }

  Widget _section(ThemeData theme, String title) {
    return Text(
      title.toUpperCase(),
      style: theme.textTheme.labelMedium?.copyWith(
        letterSpacing: 1.2,
        color: theme.textTheme.bodySmall?.color?.withValues(alpha: 0.65),
      ),
    );
  }

  Widget _field(
    ThemeData theme, {
    required String label,
    required TextEditingController controller,
    required String hint,
    TextInputType? keyboardType,
    bool obscure = false,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(
          horizontal: Tok.sControl, vertical: 4),
      decoration: BoxDecoration(
        color: theme.textTheme.bodySmall?.color?.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(Tok.rStandard),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 72,
            child: Text(label, style: theme.textTheme.bodySmall),
          ),
          Expanded(
            child: TextField(
              controller: controller,
              keyboardType: keyboardType,
              obscureText: obscure,
              style: const TextStyle(fontSize: 14),
              decoration: InputDecoration(
                hintText: hint,
                hintStyle: TextStyle(
                  fontSize: 14,
                  color: theme.textTheme.bodySmall?.color
                      ?.withValues(alpha: 0.5),
                ),
                border: InputBorder.none,
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(vertical: 12),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
