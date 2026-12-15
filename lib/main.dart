/// 应用入口。
///
/// 启动流程：
///   1. 读 SharedPreferences 里的服务器地址、token、皮肤、本地音乐库
///   2. 建立 MusicApi / PlayerService / SkinController / LibraryController
///   3. 进入主界面（底部三 tab：推荐 / 探索 / 我的）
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
import 'features/player_screen.dart';
import 'features/search_screen.dart';
import 'features/settings_screen.dart';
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
              themeMode: spec.brightness == Brightness.dark
                  ? ThemeMode.dark
                  : ThemeMode.light,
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

  static const _tabs = [
    GlassTabItem(
      icon: Icons.auto_awesome_outlined,
      activeIcon: Icons.auto_awesome_rounded,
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
      label: '我的',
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
      body: IndexedStack(
        index: _index,
        children: [
          HomeScreen(onOpenSearch: () => setState(() => _index = 1)),
          const SearchScreen(),
          const SettingsScreen(),
        ],
      ),
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedSize(
            duration: const Duration(milliseconds: 320),
            curve: Tok.easeOutExpo,
            child: hasTrack ? _MiniPlayer(player: player) : const SizedBox.shrink(),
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

/// 迷你播放条：封面 + 歌名 + 播放/暂停，点击进入播放页。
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
      padding: const EdgeInsets.fromLTRB(Tok.tabBarMargin, 0, Tok.tabBarMargin, 8),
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
          borderRadius: 16,
          blur: 24,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          child: Row(
            children: [
              CoverImage(track: track, size: 40, radius: 8),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      track.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyLarge
                          ?.copyWith(fontSize: 13, fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      track.artists,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall
                          ?.copyWith(fontSize: 11),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: player.togglePlay,
                child: StreamBuilder(
                  stream: player.stateStream,
                  builder: (context, snap) {
                    final playing = snap.data?.playing ?? false;
                    return Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: spec.text.withValues(alpha: 0.92),
                      ),
                      child: Icon(
                        playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                        size: 20,
                        color: spec.bg,
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
