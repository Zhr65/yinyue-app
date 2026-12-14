/// 应用入口。
///
/// 启动流程：
///   1. 读 SharedPreferences 里的服务器地址和 token（没有就用 AppConfig 默认值）
///   2. 建立 MusicApi 和 PlayerService
///   3. 进入主界面（底部三个 tab：搜索 / 正在播放 / 设置）
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/api.dart';
import 'core/config.dart';
import 'core/player.dart';
import 'core/theme.dart';
import 'features/player_screen.dart';
import 'features/search_screen.dart';
import 'features/settings_screen.dart';
import 'shared/glass.dart';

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

  final api = MusicApi(baseUrl: server, token: token);
  final player = PlayerService(api);
  await player.init();

  runApp(YinyueApp(api: api, player: player));
}

class YinyueApp extends StatelessWidget {
  const YinyueApp({super.key, required this.api, required this.player});

  final MusicApi api;
  final PlayerService player;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<MusicApi>.value(value: api),
        ChangeNotifierProvider<PlayerService>.value(value: player),
      ],
      child: MaterialApp(
        title: '音乐',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        darkTheme: AppTheme.dark(),
        themeMode: ThemeMode.dark,
        home: const HomeShell(),
      ),
    );
  }
}

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell>
    with SingleTickerProviderStateMixin {
  int _index = 0;
  late final AnimationController _miniCtrl;

  static const _tabs = [
    GlassTabItem(
      icon: Icons.search_rounded,
      activeIcon: Icons.search_rounded,
      label: '搜索',
    ),
    GlassTabItem(
      icon: Icons.play_circle_outline_rounded,
      activeIcon: Icons.play_circle_rounded,
      label: '播放',
    ),
    GlassTabItem(
      icon: Icons.settings_outlined,
      activeIcon: Icons.settings_rounded,
      label: '设置',
    ),
  ];

  @override
  void initState() {
    super.initState();
    _miniCtrl =
        AnimationController(vsync: this, duration: const Duration(milliseconds: 320))
          ..forward();
  }

  @override
  void dispose() {
    _miniCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final player = context.watch<PlayerService>();
    final hasTrack = player.current != null;

    return Scaffold(
      extendBody: true,
      body: IndexedStack(
        index: _index,
        children: const [
          SearchScreen(),
          PlayerScreen(lyrics: []),
          SettingsScreen(),
        ],
      ),
      // GlassTabBar 内部已处理底部安全区，这里不再重复加
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedSize(
            duration: const Duration(milliseconds: 320),
            curve: Tok.easeOutExpo,
            child: hasTrack && _index != 1
                ? _MiniPlayer(player: player)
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

/// 迷你播放条：显示当前歌曲 + 播放/暂停
class _MiniPlayer extends StatelessWidget {
  const _MiniPlayer({required this.player});
  final PlayerService player;

  @override
  Widget build(BuildContext context) {
    final track = player.current;
    if (track == null) return const SizedBox.shrink();
    final api = context.read<MusicApi>();
    final cover = api.coverUrl(track.coverURL);

    return Padding(
      padding: const EdgeInsets.fromLTRB(
          Tok.tabBarMargin, 0, Tok.tabBarMargin, 8),
      child: GlassSurface(
        borderRadius: 16,
        blur: 20,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: SizedBox(
                width: 40,
                height: 40,
                child: cover.isEmpty
                    ? ColoredBox(
                        color: Tok.accent.withValues(alpha: 0.4),
                        child: const Icon(Icons.music_note_rounded,
                            size: 18, color: Colors.white70),
                      )
                    : Image.network(cover,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => ColoredBox(
                              color: Tok.accent.withValues(alpha: 0.4),
                              child: const Icon(Icons.music_note_rounded,
                                  size: 18, color: Colors.white70),
                            )),
              ),
            ),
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
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    track.artists,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
                      color: Colors.white.withValues(alpha: 0.5),
                    ),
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
                      color: Colors.white.withValues(alpha: 0.92),
                    ),
                    child: Icon(
                      playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                      size: 20,
                      color: const Color(0xFF0B0B0D),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
