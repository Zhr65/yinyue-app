/// 搜索页（TuneFree 4.3.9）：顶部返回 + 搜索框 + 热搜标签 + 结果列表。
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
  const SearchScreen({super.key, this.focusRequested = false});

  final bool focusRequested;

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
    '周杰伦', '林俊杰', '陈奕迅', '邓紫棋', '薛之谦',
    '晴天', '七里香', '稻香', '孤勇者', '后来',
  ];

  @override
  void initState() {
    super.initState();
    if (widget.focusRequested) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _focus.requestFocus();
      });
    }
  }

  @override
  void didUpdateWidget(covariant SearchScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.focusRequested && !oldWidget.focusRequested) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _focus.requestFocus();
      });
    }
  }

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
    final searching = _lastQuery.isNotEmpty || _loading || _error != null;

    return Column(
      children: [
        // 搜索框
        Padding(
          padding: EdgeInsets.fromLTRB(
              Tok.sPage, MediaQuery.of(context).padding.top + 8, Tok.sPage, 8),
          child: Container(
            height: 48,
            decoration: BoxDecoration(
              color: spec.text.withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(Tok.rCard),
            ),
            child: Row(
              children: [
                const SizedBox(width: 14),
                Icon(Icons.search, size: 20, color: spec.muted),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _controller,
                    focusNode: _focus,
                    textInputAction: TextInputAction.search,
                    onSubmitted: _search,
                    style: TextStyle(fontSize: 16, color: spec.text),
                    decoration: InputDecoration(
                      hintText: '搜索歌曲、歌手',
                      hintStyle: TextStyle(fontSize: 16, color: spec.muted),
                      border: InputBorder.none,
                      isDense: true,
                    ),
                    onChanged: (v) {
                      if (v.trim().isEmpty) {
                        setState(() {
                          _results = [];
                          _error = null;
                          _lastQuery = '';
                        });
                      }
                    },
                  ),
                ),
                if (_controller.text.isNotEmpty)
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      _controller.clear();
                      setState(() {
                        _results = [];
                        _error = null;
                        _lastQuery = '';
                      });
                    },
                    child: SizedBox(
                      width: 44,
                      height: 44,
                      child: Icon(Icons.cancel, size: 18, color: spec.muted),
                    ),
                  )
                else
                  const SizedBox(width: 12),
              ],
            ),
          ),
        ),

        // 热搜 / 结果
        Expanded(
          child: searching
              ? _buildResults(theme)
              : _buildHot(theme, spec),
        ),
      ],
    );
  }

  Widget _buildHot(ThemeData theme, SkinSpec spec) {
    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding:
                const EdgeInsets.fromLTRB(Tok.sPage, 12, Tok.sPage, 12),
            child: Text('热搜', style: theme.textTheme.titleLarge),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: Tok.sPage),
          sliver: SliverGrid(
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 4,
            ),
            delegate: SliverChildListDelegate([
              for (var i = 0; i < _hot.length; i++)
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {
                    _controller.text = _hot[i];
                    _search(_hot[i]);
                  },
                  child: Container(
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: spec.surface,
                      borderRadius: BorderRadius.circular(Tok.rCard),
                      border: Border.all(color: spec.border, width: 0.5),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '${i + 1}',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: i < 3 ? spec.accent : spec.muted,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          _hot[i],
                          style: theme.textTheme.bodyMedium,
                        ),
                      ],
                    ),
                  ),
                ),
            ]),
          ),
        ),
      ],
    );
  }

  Widget _buildResults(ThemeData theme) {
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

    if (_error != null) {
      return EmptyState(icon: Icons.wifi, title: _error!);
    }

    if (_results.isEmpty) {
      return const EmptyState(icon: Icons.music_note, title: '暂无内容');
    }

    return ListView.builder(
      padding: const EdgeInsets.only(bottom: 140),
      itemCount: _results.length,
      itemBuilder: (context, i) => SongRow(
        track: _results[i],
        onTap: () => _playFrom(i),
      ),
    );
  }
}
