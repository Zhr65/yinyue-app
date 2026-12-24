/// 「我的」页 —— 对齐 Coda 的 SettingsView / MusicAccountsSection。
///
/// 账号管理卡片 + 分组 Form 行 + 逆向还原的「实验性功能」Beta 区块。
library;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/api.dart';
import '../core/experimental_preferences.dart';
import '../core/library.dart';
import '../core/skin_scope.dart';
import '../core/sources/source.dart';
import '../core/theme.dart';
import '../shared/widgets.dart';
import 'login_sheet.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final spec = SkinScope.of(context);
    final theme = Theme.of(context);
    final library = context.watch<LibraryController>();
    final api = context.watch<MusicApi>();

    return ListView(
      padding: const EdgeInsets.only(bottom: 180),
      children: [
        PageTitle(
          '我的',
          subtitle: '账号管理、播放偏好与实验性功能',
          trailing: CircleIconButton(
            icon: Icons.settings_outlined,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(
                fullscreenDialog: true,
                builder: (_) => const SettingsSheet(),
              ),
            ),
          ),
        ),

        // 账号管理（Coda MusicAccountsSection）
        const _SectionHeader(title: '账号管理'),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: Tok.sPage),
          child: Column(
            children: [
              for (final source in api.sources)
                _MusicAccountCard(
                  source: source,
                  onTap: () => _onPlatformTap(context, source),
                ),
              const SizedBox(height: 6),
              _CodaActionRow(
                icon: Icons.person_add_alt_1_rounded,
                title: '登录账号',
                tint: spec.accent,
                onTap: () => _showPlatformLogin(context, api),
              ),
            ],
          ),
        ),

        const SizedBox(height: Tok.sSection),
        const _SectionHeader(title: '体验'),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: Tok.sPage),
          child: Column(
            children: [
              _CodaActionRow(
                icon: Icons.tune_rounded,
                title: '通用与外观',
                subtitle: '显示、网格与播放行为',
                tint: const Color(0xFF6B8CFF),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    fullscreenDialog: true,
                    builder: (_) => const SettingsSheet(),
                  ),
                ),
              ),
              _CodaStatRow(
                icon: Icons.favorite_rounded,
                title: '本地收藏',
                subtitle: '${library.liked.length} 首喜欢的音乐 · ${library.recent.length} 条最近播放',
                tint: const Color(0xFFE64A72),
              ),
            ],
          ),
        ),

        const SizedBox(height: Tok.sSection),
        const _SectionHeader(title: '内容与能力'),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: Tok.sPage),
          child: _CodaActionRow(
            icon: Icons.graphic_eq_rounded,
            title: '音源管理',
            subtitle: '网易云 / QQ / 酷我 · 客户端直连',
            tint: const Color(0xFF4EC98B),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(
                fullscreenDialog: true,
                builder: (_) => const SettingsSheet(),
              ),
            ),
          ),
        ),

        const SizedBox(height: Tok.sSection),
        const _SectionHeader(title: '实验性功能', badge: 'Beta'),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: Tok.sPage),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                decoration: BoxDecoration(
                  color: theme.cardColor,
                  borderRadius: BorderRadius.circular(Tok.rCard),
                  border: Border.all(color: spec.border, width: 0.6),
                ),
                child: const _ExperimentalList(),
              ),
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Text(
                  '实验性视觉效果可能会增加设备耗电与发热。',
                  style: theme.textTheme.labelSmall?.copyWith(fontSize: 11.5),
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: Tok.sSection),
        const _SectionHeader(title: '关于'),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: Tok.sPage),
          child: _CodaStatRow(
            icon: Icons.info_outline_rounded,
            title: '版本',
            subtitle: '0.1.0 · 客户端内置音源',
            tint: Color(0xFF6B8CFF),
          ),
        ),
      ],
    );
  }

  Future<void> _onPlatformTap(BuildContext context, MusicSource source) async {
    final api = context.read<MusicApi>();
    if (!source.supportsLogin) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('酷我音乐无需登录即可直接播放')));
      return;
    }
    if (!source.isLoggedIn) {
      await showLoginSheet(
        context,
        source,
        allSources: api.sources.where((s) => s.supportsLogin).toList(),
      );
      return;
    }
    final action = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _AccountActions(source: source),
    );
    if (!context.mounted) return;
    if (action == 'login') {
      await showLoginSheet(
        context,
        source,
        allSources: api.sources.where((s) => s.supportsLogin).toList(),
      );
    } else if (action == 'logout') {
      await source.logout();
      if (context.mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text('已退出${source.name}')));
      }
    }
  }

  Future<void> _showPlatformLogin(BuildContext context, MusicApi api) async {
    final signedIn = api.sources
        .where((s) => s.supportsLogin && !s.isLoggedIn)
        .toList();
    final target = signedIn.isNotEmpty
        ? signedIn.first
        : api.sources.firstWhere((s) => s.supportsLogin);
    if (context.mounted) {
      await showLoginSheet(
        context,
        target,
        allSources: api.sources.where((s) => s.supportsLogin).toList(),
      );
    }
  }
}

Color _platformColor(String code) {
  switch (code) {
    case 'wy':
      return const Color(0xFFE60026);
    case 'qq':
      return const Color(0xFF2DBE60);
    case 'kw':
      return const Color(0xFFFFA800);
    default:
      return const Color(0xFF7B61FF);
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, this.badge});
  final String title;
  final String? badge;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final spec = SkinScope.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(Tok.sPage, 8, Tok.sPage, 10),
      child: Row(
        children: [
          Text(title, style: theme.textTheme.bodySmall),
          if (badge != null) ...[
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(
                color: spec.accent.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(5),
              ),
              child: Text(
                badge!,
                style: TextStyle(
                  color: spec.accent,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Coda 平台渐变账号卡 + 圆形勾选 / 减号开关标记。
class _MusicAccountCard extends StatelessWidget {
  const _MusicAccountCard({required this.source, required this.onTap});
  final MusicSource source;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = _platformColor(source.code);
    final active = source.isLoggedIn;
    final grad = [
      Color.lerp(color, Colors.black, 0.05) ?? color,
      Color.lerp(color, Colors.black, 0.42) ?? color,
      Color.lerp(color, Colors.black, 0.72) ?? color,
    ];

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Container(
            height: 62,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: grad,
              ),
              boxShadow: [
                BoxShadow(
                  color: color.withValues(alpha: active ? 0.22 : 0.10),
                  blurRadius: 14,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        source.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        !source.supportsLogin
                            ? '无需登录 · 直接可用'
                            : (active
                                ? (source.nickname ?? '已登录')
                                : '点击扫码登录'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.82),
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  width: 26,
                  height: 26,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: active
                        ? Colors.white
                        : Colors.black.withValues(alpha: 0.28),
                  ),
                  child: Icon(
                    active ? Icons.check_rounded : Icons.remove_rounded,
                    size: 15,
                    color: active ? const Color(0xFFEC4949) : Colors.white,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CodaActionRow extends StatelessWidget {
  const _CodaActionRow({
    required this.icon,
    required this.title,
    this.subtitle,
    required this.tint,
    this.onTap,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final Color tint;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final spec = SkinScope.of(context);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: theme.cardColor,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: spec.border, width: 0.6),
          ),
          child: Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: tint.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Icon(icon, size: 18, color: tint),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: theme.textTheme.bodyLarge),
                    if (subtitle != null) ...[
                      const SizedBox(height: 2),
                      Text(subtitle!, style: theme.textTheme.labelSmall),
                    ],
                  ],
                ),
              ),
              if (onTap != null)
                Icon(Icons.chevron_right_rounded, size: 20, color: spec.muted),
            ],
          ),
        ),
      ),
    );
  }
}

class _CodaStatRow extends StatelessWidget {
  const _CodaStatRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.tint,
  });
  final IconData icon;
  final String title;
  final String subtitle;
  final Color tint;

  @override
  Widget build(BuildContext context) => _CodaActionRow(
        icon: icon,
        title: title,
        subtitle: subtitle,
        tint: tint,
      );
}

/// 逆向还原的 4 个实验性功能开关。
class _ExperimentalList extends StatelessWidget {
  const _ExperimentalList();

  @override
  Widget build(BuildContext context) {
    final exp = context.watch<ExperimentalPreferences>();
    return Column(
      children: [
        _ExpSwitch(
          title: '动态流体背景',
          subtitle: '背景随歌曲封面色彩流动',
          value: exp.fluidBackground,
          onChanged: exp.setFluid,
        ),
        _divider(context),
        _ExpSwitch(
          title: '动态歌曲封面',
          subtitle: '为支持的歌曲播放动态封面',
          value: exp.dynamicArtwork,
          onChanged: exp.setDynamicArtwork,
        ),
        _divider(context),
        _ExpSwitch(
          title: '音乐节奏响应',
          subtitle: '流体随低频节奏改变速度',
          value: exp.rhythmReactive,
          onChanged: exp.setRhythm,
        ),
        _divider(context),
        _ExpSwitch(
          title: '液态玻璃导航',
          subtitle: '导航与播放条呈现玻璃质感',
          value: exp.liquidGlassChrome,
          onChanged: exp.setLiquidGlass,
        ),
      ],
    );
  }

  Widget _divider(BuildContext context) => Divider(
        height: 1,
        indent: 56,
        color: SkinScope.of(context).border.withValues(alpha: 0.7),
      );
}

class _ExpSwitch extends StatelessWidget {
  const _ExpSwitch({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final spec = SkinScope.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Row(
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: spec.accent.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(Icons.auto_awesome_rounded,
                size: 16, color: spec.accent),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: theme.textTheme.bodyLarge),
                const SizedBox(height: 2),
                Text(subtitle, style: theme.textTheme.labelSmall),
              ],
            ),
          ),
          Switch(
            value: value,
            onChanged: onChanged,
            activeColor: spec.accent,
            activeTrackColor: spec.accent.withValues(alpha: 0.45),
            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
        ],
      ),
    );
  }
}

class _AccountActions extends StatelessWidget {
  const _AccountActions({required this.source});
  final MusicSource source;

  @override
  Widget build(BuildContext context) {
    final spec = SkinScope.of(context);
    final theme = Theme.of(context);
    final color = _platformColor(source.code);
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF101014),
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(Tok.rPanel),
        ),
        border: Border.all(color: spec.border, width: 0.7),
      ),
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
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
          const SizedBox(height: 18),
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(Icons.music_note_rounded, color: color, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(source.name, style: theme.textTheme.titleMedium),
                    const SizedBox(height: 2),
                    Text(
                      source.nickname ?? '已登录',
                      style: theme.textTheme.labelSmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          _ActionButton(
            icon: Icons.qr_code_scanner_rounded,
            label: '重新扫码登录',
            onTap: () => Navigator.of(context).pop('login'),
          ),
          const SizedBox(height: 10),
          _ActionButton(
            icon: Icons.logout_rounded,
            label: '退出登录',
            danger: true,
            onTap: () => Navigator.of(context).pop('logout'),
          ),
        ],
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.icon,
    required this.label,
    required this.onTap,
    this.danger = false,
  });
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final spec = SkinScope.of(context);
    final color = danger ? const Color(0xFFFF5A5F) : spec.text;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        height: 48,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: spec.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: spec.border, width: 0.6),
        ),
        child: Row(
          children: [
            Icon(icon, size: 19, color: color),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                    color: color, fontSize: 14, fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 设置页（与「我的」共用实验性功能区块）。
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
          icon: const Icon(Icons.arrow_back_rounded, size: 22),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 40),
        children: const [
          _SectionHeader(title: '实验性功能', badge: 'Beta'),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: Tok.sPage),
            child: _ExperimentalList(),
          ),
          SizedBox(height: 10),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: Tok.sPage + 4),
            child: Text('实验性视觉效果可能会增加设备耗电与发热。'),
          ),
        ],
      ),
    );
  }
}