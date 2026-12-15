/// 探索页：搜索 + 热门标签 + 结果列表。
library;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/api.dart';
import '../core/models.dart';
import '../core/player.dart';
import '../core/skin_scope.dart';
import '../core/theme.dart';
import '../shared/widgets.dart';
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

  static const _hot = [
    '周杰伦',
    '晴天',
    '林俊杰',
    '陈奕迅',
    '稻香',
    '七里香',
    '邓紫棋',
    '薛之谦',
    '孤勇者',
    '后来',
  ];

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _search(String keyword) async {
    final kw = keyword.trim();
    if (kw.isEmpty || _loading) return;
    _focus.unfocus();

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
        if (tracks.isEmpty) _error = '没找到「$kw」，换个关键词试试';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e is ApiException ? e.message : '$e';
        _loading = false;
      });
    }
  }

  void _playFrom(int index) {
    final player = context.read<PlayerService>();
    player.playTrack(_results[index], context: _results);
    Navigator.of(context).push(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => const PlayerScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final spec = SkinScope.of(context);
    final topInset = MediaQuery.of(context).padding.top;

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
      child: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(
                  Tok.sPage, topInset > 0 ? 8 : 20, Tok.sPage, 12),
              child: Row(
                children: [
                  Expanded(
                    child: Text('探索', style: theme.textTheme.displaySmall),
                  ),
                ],
              ),
            ),

            // 搜索框
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: Tok.sPage),
              child: Container(
                decoration: BoxDecoration(
                  color: spec.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: spec.border, width: 0.5),
                ),
                child: TextField(
                  controller: _controller,
                  focusNode: _focus,
                  textInputAction: TextInputAction.search,
                  onSubmitted: _search,
                  style: TextStyle(fontSize: 15, color: spec.text),
                  decoration: InputDecoration(
                    prefixIcon: Icon(Icons.search_rounded,
                        size: 20, color: spec.muted),
                    suffixIcon: _controller.text.isEmpty
                        ? null
                        : IconButton(
                            icon: Icon(Icons.close_rounded,
                                size: 18, color: spec.muted),
                            onPressed: () {
                              _controller.clear();
                              setState(() {
                                _results = [];
                                _error = null;
                              });
                            },
                          ),
                    hintText: '歌曲、歌手、专辑',
                    hintStyle: TextStyle(fontSize: 15, color: spec.muted),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  onChanged: (_) => setState(() {}),
                ),
              ),
            ),

            const SizedBox(height: Tok.sComponent),

            if (_loading || _error != null || _results.isNotEmpty)
              Expanded(child: _buildBody(theme))
            else
              Expanded(child: _buildHot(theme, spec)),
          ],
        ),
      ),
    );
  }

  Widget _buildHot(ThemeData theme, SkinSpec spec) {
    return ListView(
      padding: const EdgeInsets.only(bottom: 140),
      children: [
        const SectionHeader(title: '热门搜索'),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: Tok.sPage),
          child: Wrap(
            spacing: 8,
            runSpacing: 10,
            children: [
              for (var i = 0; i < _hot.length; i++)
                GestureDetector(
                  onTap: () {
                    _controller.text = _hot[i];
                    _search(_hot[i]);
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: spec.surface,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: spec.border, width: 0.5),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '${i + 1}',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: i < 3 ? spec.accent : spec.muted,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(_hot[i],
                            style: theme.textTheme.bodyMedium
                                ?.copyWith(fontSize: 13)),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 28),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: Tok.sPage),
          child: Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(Tok.rPanel),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  spec.accent.withValues(alpha: 0.85),
                  spec.accent2.withValues(alpha: 0.55),
                ],
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.auto_awesome_rounded,
                    color: Colors.white, size: 22),
                const SizedBox(height: 12),
                const Text(
                  '内置音源 · 原版曲库',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '搜索周杰伦、林俊杰等原版歌曲，直接在线播放。',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.85),
                    fontSize: 12,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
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
            Text('正在搜索「$_lastQuery」…', style: theme.textTheme.bodySmall),
            const SizedBox(height: 6),
            Text('多源并行查询，通常需要 5-20 秒',
                style: theme.textTheme.labelSmall),
          ],
        ),
      );
    }

    if (_error != null && _results.isEmpty) {
      return EmptyState(
        icon: Icons.error_outline_rounded,
        title: _error!,
        action: '重试',
        onAction: () => _search(_lastQuery),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.only(bottom: 140),
      itemCount: _results.length,
      itemBuilder: (context, i) => TrackRow(
        track: _results[i],
        onTap: () => _playFrom(i),
      ),
    );
  }
}
