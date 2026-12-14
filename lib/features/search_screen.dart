/// 搜索页。搜索接口比较慢（8-20 秒），所以要有明确的加载反馈。
library;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/api.dart';
import '../core/models.dart';
import '../core/player.dart';
import '../core/theme.dart';
import 'player_screen.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _controller = TextEditingController();
  final _focus = FocusNode();

  List<Track> _results = [];
  bool _loading = false;
  String? _error;
  String _lastQuery = '';

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _search(String keyword) async {
    final kw = keyword.trim();
    if (kw.isEmpty || _loading) return;

    setState(() {
      _loading = true;
      _error = null;
      _lastQuery = kw;
    });

    try {
      final api = context.read<MusicApi>();
      final tracks = await api.search(kw);
      if (!mounted) return;
      setState(() {
        _results = tracks;
        _loading = false;
      });
      if (tracks.isEmpty) {
        setState(() => _error = '没找到「$kw」，换个关键词试试');
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e is ApiException ? e.message : '$e';
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final topInset = MediaQuery.of(context).padding.top;

    return SafeArea(
      bottom: false,
      child: Column(
        children: [
          // 标题
          Padding(
            padding: EdgeInsets.fromLTRB(
                Tok.sPage, topInset > 0 ? 8 : 20, Tok.sPage, 8),
            child: Row(
              children: [
                Text('搜索', style: theme.textTheme.displaySmall),
              ],
            ),
          ),

          // 搜索框
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Tok.sPage),
            child: Container(
              decoration: BoxDecoration(
                color: isDark
                    ? Colors.white.withValues(alpha: 0.07)
                    : Colors.black.withValues(alpha: 0.05),
                borderRadius: BorderRadius.circular(12),
              ),
              child: TextField(
                controller: _controller,
                focusNode: _focus,
                textInputAction: TextInputAction.search,
                onSubmitted: _search,
                style: const TextStyle(fontSize: 15),
                decoration: InputDecoration(
                  prefixIcon: Icon(Icons.search_rounded,
                      size: 20,
                      color: theme.textTheme.bodySmall?.color),
                  suffixIcon: _controller.text.isEmpty
                      ? null
                      : IconButton(
                          icon: const Icon(Icons.close_rounded, size: 18),
                          onPressed: () {
                            _controller.clear();
                            setState(() => _results = []);
                          },
                        ),
                  hintText: '歌曲、歌手、专辑',
                  hintStyle: TextStyle(
                    fontSize: 15,
                    color: theme.textTheme.bodySmall?.color
                        ?.withValues(alpha: 0.7),
                  ),
                  border: InputBorder.none,
                  contentPadding:
                      const EdgeInsets.symmetric(vertical: 14),
                ),
              ),
            ),
          ),

          const SizedBox(height: Tok.sComponent),

          // 结果区
          Expanded(child: _buildBody(theme)),
        ],
      ),
    );
  }

  Widget _buildBody(ThemeData theme) {
    if (_loading) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(
              width: 26,
              height: 26,
              child: CircularProgressIndicator(strokeWidth: 2.4),
            ),
            const SizedBox(height: 16),
            Text('正在搜索「$_lastQuery」…',
                style: theme.textTheme.bodySmall),
            const SizedBox(height: 6),
            Text('多源并行查询，通常需要 5-20 秒',
                style: theme.textTheme.labelSmall),
          ],
        ),
      );
    }

    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 40),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.error_outline_rounded,
                  size: 36,
                  color: theme.textTheme.bodySmall?.color
                      ?.withValues(alpha: 0.5)),
              const SizedBox(height: 12),
              Text(_error!,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall),
              const SizedBox(height: 16),
              TextButton(
                onPressed: () => _search(_lastQuery),
                child: const Text('重试'),
              ),
            ],
          ),
        ),
      );
    }

    if (_results.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.library_music_outlined,
                size: 42,
                color: theme.textTheme.bodySmall?.color
                    ?.withValues(alpha: 0.28)),
            const SizedBox(height: 12),
            Text('输入关键词开始搜索', style: theme.textTheme.bodySmall),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.only(bottom: 120),
      itemCount: _results.length,
      itemBuilder: (context, i) => _TrackRow(
        track: _results[i],
        onTap: () => _playFrom(i),
      ),
    );
  }

  void _playFrom(int index) {
    final player = context.read<PlayerService>();
    player.playTrack(_results[index], context: _results);
    Navigator.of(context).push(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => const PlayerScreen(lyrics: []),
      ),
    );
  }
}

// ============================================================ 行
class _TrackRow extends StatelessWidget {
  const _TrackRow({required this.track, required this.onTap});

  final Track track;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final api = context.read<MusicApi>();
    final cover = api.coverUrl(track.coverURL);

    return InkWell(
      onTap: onTap,
      child: SizedBox(
        height: Tok.trackRowHeight,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: Tok.sPage),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: SizedBox(
                  width: Tok.trackArtworkSize,
                  height: Tok.trackArtworkSize,
                  child: cover.isEmpty
                      ? _placeholder(theme)
                      : Image.network(
                          cover,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => _placeholder(theme),
                        ),
                ),
              ),
              const SizedBox(width: Tok.sControl),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      track.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyLarge,
                    ),
                    const SizedBox(height: 3),
                    Text(
                      track.subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: Tok.sSmall),
              Icon(Icons.play_arrow_rounded,
                  size: 22,
                  color: theme.textTheme.bodySmall?.color
                      ?.withValues(alpha: 0.45)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _placeholder(ThemeData theme) {
    return ColoredBox(
      color: theme.textTheme.bodySmall?.color?.withValues(alpha: 0.12) ??
          Colors.grey,
      child: Icon(Icons.music_note_rounded,
          size: 20,
          color: theme.textTheme.bodySmall?.color?.withValues(alpha: 0.5)),
    );
  }
}

