/// 搜索页 —— 命令台式搜索：方形强调按钮 + 双列榜单 + 编辑式结果列表。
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
    '周杰伦',
    '林俊杰',
    '陈奕迅',
    '邓紫棋',
    '薛之谦',
    '晴天',
    '七里香',
    '稻香',
    '孤勇者',
    '后来',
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
      final tracks = await api.search(kw, limit: 40);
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

  void _playAll() {
    if (_results.isEmpty) return;
    context.read<PlayerService>().playAll(_results);
    Navigator.of(context).push(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => const PlayerScreen(),
      ),
    );
  }

  void _reset() {
    _controller.clear();
    setState(() {
      _results = [];
      _error = null;
      _lastQuery = '';
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final spec = SkinScope.of(context);
    final searching = _lastQuery.isNotEmpty || _loading || _error != null;

    return Column(
      children: [
        PageTitle(
          '搜索',
          overline: 'SEARCH / 04',
          subtitle: '网易云 · QQ 音乐 · 酷我 · 本机直连',
          trailing: searching
              ? GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: _reset,
                  child: Text(
                    '取消',
                    style: TextStyle(
                      color: spec.accent,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                )
              : null,
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(Tok.sPage, 0, Tok.sPage, 8),
          child: _SearchField(
            controller: _controller,
            focus: _focus,
            onSubmitted: _search,
            onChanged: (_) => setState(() {}),
            onClear: _reset,
          ),
        ),
        Expanded(
          child: searching ? _buildResults() : _buildHot(),
        ),
      ],
    );
  }

  Widget _buildHot() {
    final spec = SkinScope.of(context);
    return ListView(
      padding: const EdgeInsets.fromLTRB(Tok.sPage, 20, Tok.sPage, 160),
      children: [
        Row(
          children: [
            MonoLabel('TRENDING', color: spec.accent, size: 10),
            const SizedBox(width: 8),
            Expanded(child: Container(height: 1, color: spec.border)),
          ],
        ),
        const SizedBox(height: 14),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: _hot.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            childAspectRatio: 3.4,
            crossAxisSpacing: 18,
            mainAxisSpacing: 0,
          ),
          itemBuilder: (context, i) => _HotRank(
            index: i,
            label: _hot[i],
            onTap: () {
              _controller.text = _hot[i];
              _controller.selection =
                  TextSelection.collapsed(offset: _hot[i].length);
              _search(_hot[i]);
            },
          ),
        ),
        const SizedBox(height: 24),
        Row(
          children: [
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                color: spec.accent,
                borderRadius: BorderRadius.circular(1),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                '三平台并行搜索，结果按轮询合并；登录后解锁高音质与会员曲库',
                style: Theme.of(context).textTheme.labelSmall,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildResults() {
    final theme = Theme.of(context);
    final spec = SkinScope.of(context);
    if (_loading) {
      return ListView(
        padding: const EdgeInsets.fromLTRB(Tok.sPage, 14, Tok.sPage, 160),
        children: [
          Row(
            children: [
              MonoLabel('SEARCHING', color: spec.accent, size: 10),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  '「$_lastQuery」',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          for (var i = 0; i < 6; i++)
            const Padding(
              padding: EdgeInsets.only(bottom: 14),
              child: Row(
                children: [
                  Skeleton(width: 46, height: 46, radius: Tok.rSmall),
                  SizedBox(width: 12),
                  Expanded(child: Skeleton(height: 30, radius: 6)),
                ],
              ),
            ),
        ],
      );
    }

    if (_error != null) {
      return EmptyState(
        icon: Icons.wifi_off_rounded,
        title: '搜索失败',
        subtitle: _error,
        actionLabel: '重试',
        onAction: () => _search(_lastQuery),
      );
    }

    if (_results.isEmpty) {
      return EmptyState(
        icon: Icons.search_off_rounded,
        title: '没有找到「$_lastQuery」',
        subtitle: '换个歌手、歌名或关键词试试',
        actionLabel: '重新搜索',
        onAction: _reset,
      );
    }

    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(Tok.sPage, 14, Tok.sPage, 8),
            child: Row(
              children: [
                MonoLabel('RESULTS', color: spec.accent, size: 10),
                const SizedBox(width: 8),
                Text(
                  '${_results.length} TRACKS',
                  style: AppTheme.mono(spec, size: 10, letterSpacing: 0.8),
                ),
                const Spacer(),
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: _playAll,
                  child: Row(
                    children: [
                      Icon(Icons.play_arrow_rounded,
                          size: 18, color: spec.accent),
                      const SizedBox(width: 2),
                      Text(
                        '播放全部',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: spec.accent,
                          fontWeight: FontWeight.w700,
                          fontSize: 12.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        SliverList.builder(
          itemCount: _results.length,
          itemBuilder: (context, i) => SongRow(
            track: _results[i],
            index: i,
            showSource: true,
            onTap: () => _playFrom(i),
          ),
        ),
        const SliverToBoxAdapter(child: SizedBox(height: 160)),
      ],
    );
  }
}

class _SearchField extends StatelessWidget {
  const _SearchField({
    required this.controller,
    required this.focus,
    required this.onSubmitted,
    required this.onChanged,
    required this.onClear,
  });

  final TextEditingController controller;
  final FocusNode focus;
  final ValueChanged<String> onSubmitted;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final spec = SkinScope.of(context);
    return AnimatedBuilder(
      animation: focus,
      builder: (context, _) {
        final focused = focus.hasFocus;
        return Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: spec.accent,
                borderRadius: BorderRadius.circular(Tok.rSmall),
              ),
              child: Icon(Icons.search_rounded, size: 23, color: spec.onAccent),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Container(
                height: 48,
                padding: const EdgeInsets.only(left: 12, right: 4),
                decoration: BoxDecoration(
                  color: spec.surface,
                  borderRadius: BorderRadius.circular(Tok.rSmall),
                  border: Border.all(
                    color: focused ? spec.accent : spec.border,
                    width: focused ? 1.2 : 0.7,
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: controller,
                        focusNode: focus,
                        textInputAction: TextInputAction.search,
                        onSubmitted: onSubmitted,
                        onChanged: onChanged,
                        style: TextStyle(fontSize: 14.5, color: spec.text),
                        decoration: InputDecoration(
                          hintText: '搜索歌曲、歌手',
                          hintStyle:
                              TextStyle(fontSize: 14.5, color: spec.muted),
                          border: InputBorder.none,
                          isDense: true,
                          contentPadding:
                              const EdgeInsets.symmetric(vertical: 13),
                        ),
                      ),
                    ),
                    if (controller.text.isNotEmpty)
                      GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: onClear,
                        child: SizedBox(
                          width: 36,
                          height: 36,
                          child: Icon(Icons.close_rounded,
                              size: 18, color: spec.muted),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _HotRank extends StatelessWidget {
  const _HotRank({
    required this.index,
    required this.label,
    required this.onTap,
  });
  final int index;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final spec = SkinScope.of(context);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: spec.border.withValues(alpha: 0.55),
              width: 0.6,
            ),
          ),
        ),
        child: Row(
          children: [
            SizedBox(
              width: 26,
              child: Text(
                '${index + 1}'.padLeft(2, '0'),
                style: AppTheme.mono(
                  spec,
                  size: index < 3 ? 12 : 10.5,
                  color: index < 3 ? spec.accent : spec.muted,
                  weight: FontWeight.w700,
                  letterSpacing: 0.4,
                ),
              ),
            ),
            const SizedBox(width: 4),
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
