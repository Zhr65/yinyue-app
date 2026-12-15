/// 应用入口。
///
/// 底部 4 tab（TuneFree 4.3.9）：探索 / 资料库 / 我的 / 搜索。
/// 背景为封面驱动的流体色，迷你播放条为玻璃胶囊。
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/api.dart';
import 'core/config.dart';
import 'core/library.dart';
import 'core/player.dart';
import 'core/skin.dart';
import 'core/skin_scope.dart';
import 'core/theme.dart';
import 'features/explore_screen.dart';
import 'features/library_screen.dart';
import 'features/player_screen.dart';
import 'features/profile_screen.dart';
import 'features/search_screen.dart';
import 'shared/glass.dart';
import 'shared/widgets.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarBrightness: Brightness.dark,
      statusBarIconBrightness: Brightness.light,
    ),
  );

  final prefs = await SharedPreferences.getInstance();
  final server = prefs.getString('server') ?? AppConfig.defaultServer;
  final token = prefs.getString('token') ?? AppConfig.defaultToken;

  final library = await LibraryController.load();
  final skin = await SkinController.load();
  final api = MusicApi(baseUrl: server, token: token);
  final player = PlayerService(api, library: library);
  await player.init();

  runApp(YinyueApp(
    api: api,
    player: player,
    library: library,
    skin: skin,
  ));
}

class YinyueApp extends StatelessWidget {
  const YinyueApp({
    super.key,
    required this.api,
    required this.player,
    required this.library,
    required this.skin,
  });

  final MusicApi api;
  final PlayerService player;
  final LibraryController library;
  final SkinController skin;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<MusicApi>.value(value: api),
        ChangeNotifierProvider<PlayerService>.value(value: player),
        ChangeNotifierProvider<LibraryController>.value(value: library),
        ChangeNotifierProvider<SkinController>.value(value: skin),
      ],
      child: Consumer<SkinController>(
        builder: (context, skinCtrl, _) {
          final spec = skinCtrl.skin;
          return SkinScope(
            spec: spec,
            child: MaterialApp(
              title: '音乐',
              debugShowCheckedModeBanner: false,
              theme: AppTheme.of(spec),
              themeMode: spec.dark ? ThemeMode.dark : ThemeMode.light,
              home: const HomeShell(),
            ),
          );
        },
      ),
    );
  }
}

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  /// 探索 / 资料库 / 我的 / 搜索，与 TuneFree 4.3.9 一致。
  static const _tabs = [
    GlassTabItem(
      icon: Icons.explore_outlined,
      activeIcon: Icons.explore_rounded,
      label: '探索',
    ),
    GlassTabItem(
      icon: Icons.library_music_outlined,
      activeIcon: Icons.library_music_rounded,
      label: '资料库',
    ),
    GlassTabItem(
      icon: Icons.person_outline_rounded,
      activeIcon: Icons.person_rounded,
      label: '我的',
    ),
    GlassTabItem(
      icon: Icons.search_rounded,
      activeIcon: Icons.search_rounded,
      label: '搜索',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final player = context.watch<PlayerService>();
    final spec = SkinScope.of(context);
    final hasTrack = player.current != null;

    final pages = [
      ExploreScreen(onOpenSearch: () => setState(() => _index = 3)),
      const LibraryScreen(),
      const ProfileScreen(),
      SearchScreen(focusRequested: _index == 3),
    ];

    return Scaffold(
      extendBody: true,
      backgroundColor: spec.bg,
      body: Stack(
        children: [
          // 全局流体背景
          const Positioned.fill(child: _FluidBackground()),
          IndexedStack(index: _index, children: pages),
        ],
      ),
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedSize(
            duration: const Duration(milliseconds: 300),
            curve: Tok.easeOutExpo,
            child: hasTrack
                ? Padding(
                    padding: const EdgeInsets.only(bottom: Tok.sSmall),
                    child: _MiniPlayer(player: player),
                  )
                : const SizedBox.shrink(),
          ),
          GlassTabBar(
            index: _index,
            onChanged: (i) => setState(() => _index = i),
            items: _tabs,
          ),
        ],
      ),
    );
  }
}

/// 全局流体背景：封面主色的大色块 + 暗角，暂停时偏灰。
class _FluidBackground extends StatelessWidget {
  const _FluidBackground();

  @override
  Widget build(BuildContext context) {
    final player = context.watch<PlayerService>();
    final spec = SkinScope.of(context);
    final primary = player.colors.primary;
    final secondary = player.colors.secondary;

    // 暂停时降饱和，接近中性灰（TuneFree 暂停态实测）
    final base = spec.dark ? const Color(0xFF141214) : spec.bg;

    return IgnorePointer(
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 800),
        decoration: BoxDecoration(
          color: base,
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              base,
              Color.lerp(base, secondary, 0.22) ?? base,
              Color.lerp(base, primary, 0.14) ?? base,
            ],
            stops: const [0.0, 0.6, 1.0],
          ),
        ),
        child: Stack(
          children: [
            Positioned(
              left: -80,
              top: -120,
              child: _blob(primary, 300),
            ),
            Positioned(
              right: -100,
              bottom: -80,
              child: _blob(secondary, 340),
            ),
          ],
        ),
      ),
    );
  }

  Widget _blob(Color color, double size) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [
            color.withValues(alpha: 0.16),
            color.withValues(alpha: 0),
          ],
        ),
      ),
    );
  }
}

/// 迷你播放条：玻璃胶囊，封面 28dp，播放/下一首按钮。
class _MiniPlayer extends StatelessWidget {
  const _MiniPlayer({required this.player});
  final PlayerService player;

  @override
  Widget build(BuildContext context) {
    final track = player.current;
    if (track == null) return const SizedBox.shrink();
    final theme = Theme.of(context);
    final tint = player.colors.primary;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: Tok.sPage),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute(
              fullscreenDialog: true,
              builder: (_) => const PlayerScreen(),
            ),
          );
        },
        child: GlassSurface(
          borderRadius: Tok.rPill,
          blur: 28,
          shadow: true,
          tintColor: tint,
          faceOpacity: 0.16,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: SizedBox(
            height: 38,
            child: Row(
              children: [
                SizedBox(
                  width: Tok.miniCover,
                  height: Tok.miniCover,
                  child: TrackCover(
                    track: track,
                    radius: Tok.rSmall,
                    iconSize: 16,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        track.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyLarge
                            ?.copyWith(fontSize: 15, fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 1),
                      Text(
                        track.artists.isEmpty ? 'TuneFree' : track.artists,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(fontSize: 12),
                      ),
                    ],
                  ),
                ),
                _MiniBtn(icon: Icons.play_arrow_rounded, onTap: player.togglePlay),
                _MiniBtn(icon: Icons.skip_next_rounded, onTap: player.next),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MiniBtn extends StatelessWidget {
  const _MiniBtn({required this.icon, required this.onTap});
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final spec = SkinScope.of(context);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: SizedBox(
        width: 40,
        height: 40,
        child: Icon(icon, size: 22, color: spec.text),
      ),
    );
  }
}
