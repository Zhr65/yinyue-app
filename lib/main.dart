/// 应用入口。
///
/// 启动流程：
///   1. 读 SharedPreferences 里的服务器地址、token、皮肤、本地音乐库
///   2. 建立 MusicApi / PlayerService / SkinController / LibraryController
///   3. 进入主界面（底部三 tab：推荐 / 探索 / 音乐库）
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
import 'features/home_screen.dart';
import 'features/library_screen.dart';
import 'features/player_screen.dart';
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

  /// 推荐 / 探索 / 音乐库，与 Coda 的 IOSTab.barItems 一致。
  static const _tabs = [
    GlassTabItem(
      icon: Icons.home_outlined,
      activeIcon: Icons.home_rounded,
      label: '推荐',
    ),
    GlassTabItem(
      icon: Icons.explore_outlined,
      activeIcon: Icons.explore_rounded,
      label: '探索',
    ),
    GlassTabItem(
      icon: Icons.library_music_outlined,
      activeIcon: Icons.library_music_rounded,
      label: '音乐库',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final player = context.watch<PlayerService>();
    final spec = SkinScope.of(context);
    final hasTrack = player.current != null;

    return Scaffold(
      extendBody: true,
      backgroundColor: spec.bg,
      body: Stack(
        children: [
          _page(0, const HomeScreen()),
          _page(1, SearchScreen(focusRequested: _index == 1)),
          _page(2, const LibraryScreen()),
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
                    padding: const EdgeInsets.only(bottom: Tok.barSpacing),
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

  /// 页面切换：左右推入，时长 0.38s、曲线 (0.32, 0.72, 0, 1)，与 Coda 一致。
  Widget _page(int index, Widget child) {
    final shown = _index == index;
    final side = index < _index ? -1.0 : 1.0;
    return AnimatedSlide(
      offset: shown ? Offset.zero : Offset(side, 0),
      duration: const Duration(milliseconds: 380),
      curve: Tok.pageSlide,
      child: IgnorePointer(
        ignoring: !shown,
        child: Opacity(
          opacity: shown ? 1 : 0,
          child: child,
        ),
      ),
    );
  }
}

/// 迷你播放条：对应 Coda 的 IOSMiniPlayerBar（legacyOverlay）。
/// 高 52（40 封面 + 2×6 内边距），玻璃胶囊，封面 40 圆角 6，
/// 歌名 subheadline semibold，歌手 caption secondary，前后切歌 36pt 热区 20pt 图标。
class _MiniPlayer extends StatelessWidget {
  const _MiniPlayer({required this.player});
  final PlayerService player;

  @override
  Widget build(BuildContext context) {
    final track = player.current;
    if (track == null) return const SizedBox.shrink();
    final spec = SkinScope.of(context);
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: Tok.tabBarMargin),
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
          borderRadius: 999,
          blur: 28,
          shadow: true,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: SizedBox(
            height: 40,
            child: Row(
              children: [
                SizedBox(
                  width: 40,
                  height: 40,
                  child: TrackCover(
                    track: track,
                    radius: Tok.rSmall,
                    iconSize: 18,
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
                        track.artists.isEmpty ? 'Coda' : track.artists,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(fontSize: 12),
                      ),
                    ],
                  ),
                ),
                _MiniButton(icon: Icons.skip_previous_rounded, onTap: player.previous),
                _MiniButton(
                  icon: Icons.pause_rounded,
                  altIcon: Icons.play_arrow_rounded,
                  stream: player.stateStream,
                  onTap: player.togglePlay,
                  color: spec.accent,
                ),
                _MiniButton(icon: Icons.skip_next_rounded, onTap: player.next),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MiniButton extends StatelessWidget {
  const _MiniButton({
    required this.icon,
    required this.onTap,
    this.altIcon,
    this.stream,
    this.color,
  });

  final IconData icon;
  final VoidCallback onTap;
  final IconData? altIcon;
  final Stream<dynamic>? stream;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final spec = SkinScope.of(context);
    Widget buildIcon(bool playing) => GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: SizedBox(
            width: 36,
            height: 36,
            child: Icon(
              altIcon != null ? (playing ? icon : altIcon) : icon,
              size: 20,
              color: color ?? spec.text,
            ),
          ),
        );

    if (stream == null) return buildIcon(false);
    return StreamBuilder<dynamic>(
      stream: stream,
      builder: (context, snap) => buildIcon(snap.data?.playing == true),
    );
  }
}
