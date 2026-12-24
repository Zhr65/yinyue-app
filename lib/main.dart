/// 应用入口：4 个 tab + Coda 深色底 + 实验性视觉效果驱动。
library;

import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'core/api.dart';
import 'core/experimental_preferences.dart';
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

  final api = MusicApi();
  await api.restore();
  final library = await LibraryController.load();
  final skin = await SkinController.load();
  final experimental = await ExperimentalPreferences.load();
  final player = PlayerService(api, library: library);
  await player.init();

  runApp(YinyueApp(
    api: api,
    player: player,
    library: library,
    skin: skin,
    experimental: experimental,
  ));
}

class YinyueApp extends StatelessWidget {
  const YinyueApp({
    super.key,
    required this.api,
    required this.player,
    required this.library,
    required this.skin,
    required this.experimental,
  });

  final MusicApi api;
  final PlayerService player;
  final LibraryController library;
  final SkinController skin;
  final ExperimentalPreferences experimental;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<MusicApi>.value(value: api),
        ChangeNotifierProvider<PlayerService>.value(value: player),
        ChangeNotifierProvider<LibraryController>.value(value: library),
        ChangeNotifierProvider<SkinController>.value(value: skin),
        ChangeNotifierProvider<ExperimentalPreferences>.value(value: experimental),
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
              themeMode: ThemeMode.dark,
              home: const HomeShell(),
            ),
          );
        },
      ),
    );
  }
}

class HomeShell extends StatefulWidget {
  const HomeShell({super.key, this.initialIndex = 0});

  final int initialIndex;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  late int _index = widget.initialIndex;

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
          const Positioned.fill(child: _CodaBackground()),
          IndexedStack(index: _index, children: pages),
        ],
      ),
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedSize(
            duration: const Duration(milliseconds: 260),
            curve: Tok.easeOutSoft,
            child: hasTrack
                ? Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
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

/// Coda 默认纯黑底；仅当「动态流体背景」与「音乐节奏响应」开启时才有封面色流动。
class _CodaBackground extends StatelessWidget {
  const _CodaBackground();

  @override
  Widget build(BuildContext context) {
    final player = context.watch<PlayerService>();
    final exp = context.watch<ExperimentalPreferences>();
    final spec = SkinScope.of(context);
    final playing = player.playing && player.current != null;
    final showFluid = exp.fluidBackground && player.current != null;
    final base = showFluid
        ? Color.lerp(spec.bg, player.colors.secondary, 0.55) ?? spec.bg
        : spec.bg;

    return IgnorePointer(
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 700),
        color: base,
        child: Stack(
          children: [
            if (showFluid) ...[
              Positioned(
                left: -150,
                top: -180,
                child: AnimatedContainer(
                  duration: exp.rhythmReactive
                      ? const Duration(milliseconds: 420)
                      : const Duration(milliseconds: 900),
                  width: playing ? 480 : 420,
                  height: playing ? 480 : 420,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        player.colors.primary.withValues(
                            alpha: playing ? 0.34 : 0.24),
                        player.colors.primary.withValues(alpha: 0),
                      ],
                    ),
                  ),
                ),
              ),
              Positioned(
                right: -170,
                bottom: -150,
                child: AnimatedContainer(
                  duration: exp.rhythmReactive
                      ? const Duration(milliseconds: 520)
                      : const Duration(milliseconds: 900),
                  width: playing ? 440 : 390,
                  height: playing ? 440 : 390,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        player.colors.secondary.withValues(alpha: 0.28),
                        player.colors.secondary.withValues(alpha: 0),
                      ],
                    ),
                  ),
                ),
              ),
            ] else
              // Coda 的极淡冰蓝光斑
              Positioned(
                right: -120,
                top: -140,
                child: Container(
                  width: 380,
                  height: 380,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        const Color(0xFF3A6FD8).withValues(alpha: 0.10),
                        const Color(0xFF3A6FD8).withValues(alpha: 0),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Coda 玻璃胶囊迷你播放器，液态玻璃实验开启时提高模糊与反光。
class _MiniPlayer extends StatelessWidget {
  const _MiniPlayer({required this.player});
  final PlayerService player;

  @override
  Widget build(BuildContext context) {
    final track = player.current;
    if (track == null) return const SizedBox.shrink();
    final theme = Theme.of(context);
    final spec = SkinScope.of(context);
    final exp = context.watch<ExperimentalPreferences>();
    final tint = exp.fluidBackground ? player.colors.primary : null;

    Widget child = ClipRRect(
      borderRadius: BorderRadius.circular(Tok.rPill),
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(
          sigmaX: exp.liquidGlassChrome ? 34 : 24,
          sigmaY: exp.liquidGlassChrome ? 34 : 24,
        ),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: Colors.black.withValues(
                alpha: exp.liquidGlassChrome ? 0.52 : 0.42),
            gradient: tint != null
                ? LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      tint.withValues(alpha: 0.28),
                      Colors.black.withValues(alpha: 0.55),
                    ],
                  )
                : null,
            border: Border.all(
              color: exp.liquidGlassChrome
                  ? Colors.white.withValues(alpha: 0.22)
                  : Colors.white.withValues(alpha: 0.12),
              width: exp.liquidGlassChrome ? 0.9 : 0.6,
            ),
          ),
          child: Stack(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(6, 7, 8, 7),
                child: Row(
                  children: [
                    SizedBox(
                      width: Tok.miniCover,
                      height: Tok.miniCover,
                      child: TrackCover(
                        track: track,
                        radius: Tok.rPill,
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
                            style: theme.textTheme.titleSmall,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            track.artists.isEmpty ? '未知歌手' : track.artists,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.labelSmall,
                          ),
                        ],
                      ),
                    ),
                    _MiniBtn(
                      icon: player.loading
                          ? Icons.hourglass_top_rounded
                          : (player.playing
                              ? Icons.pause_rounded
                              : Icons.play_arrow_rounded),
                      onTap: player.togglePlay,
                    ),
                    _MiniBtn(
                      icon: Icons.skip_next_rounded,
                      onTap: player.next,
                    ),
                  ],
                ),
              ),
              Positioned(
                left: 52,
                right: 52,
                bottom: 4,
                child: StreamBuilder<Duration>(
                  stream: player.durationStream,
                  builder: (context, durSnap) {
                    final total = durSnap.data ?? Duration.zero;
                    return StreamBuilder<Duration>(
                      stream: player.positionStream,
                      builder: (context, posSnap) {
                        final pos = posSnap.data ?? Duration.zero;
                        final value = total.inMilliseconds > 0
                            ? (pos.inMilliseconds / total.inMilliseconds)
                                .clamp(0.0, 1.0)
                            : 0.0;
                        return ClipRRect(
                          borderRadius: BorderRadius.circular(2),
                          child: LinearProgressIndicator(
                            value: value,
                            minHeight: 2,
                            backgroundColor:
                                spec.text.withValues(alpha: 0.10),
                            valueColor:
                                AlwaysStoppedAnimation<Color>(spec.accent),
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute(
            fullscreenDialog: true,
            builder: (_) => const PlayerScreen(),
          ),
        );
      },
      child: SizedBox(height: 58, child: child),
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
        width: 38,
        height: 38,
        child: Icon(icon, size: 22, color: spec.text),
      ),
    );
  }
}
