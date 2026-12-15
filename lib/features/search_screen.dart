/// 探索页，对齐 Coda SearchView + ExploreShelves：
///   大标题「探索」（搜索时变为「搜索：关键词」）
///   搜索框（滚动内容内，高 48，圆角 12，背景 primary 0.06）
///   热搜胶囊
///   空关键词：探索货架（排行榜 / 推荐歌单）；输入关键词：结果列表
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

  /// 从推荐页跳过来时自动聚焦搜索框。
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

    return Container(
      color: spec.bg,
      child: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: PageTitle(
              searching && _lastQuery.isNotEmpty ? '搜索：$_lastQuery' : '探索',
            ),
          ),
          // 搜索框：随页面滚动，位于内容中
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(Tok.sPage, 4, Tok.sPage, 12),
              child: Container(
                height: 48,
                decoration: BoxDecoration(
                  color: spec.text.withValues(alpha: 0.06),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    const SizedBox(width: Tok.sComponent),
                    Icon(Icons.search, size: 18, color: spec.muted),
                    const SizedBox(width: Tok.sSmall),
                    Expanded(
                      child: TextField(
                        controller: _controller,
                        focusNode: _focus,
                        textInputAction: TextInputAction.search,
                        onSubmitted: _search,
                        style: TextStyle(fontSize: 17, color: spec.text),
                        decoration: InputDecoration(
                          hintText: '搜索歌曲、歌手、专辑、歌单',
                          hintStyle: TextStyle(fontSize: 17, color: spec.muted),
                          border: InputBorder.none,
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(vertical: 10),
                        ),
                        onChanged: (v) {
                          if (v.trim().isEmpty) {
                            setState(() {
                              _results = [];
                              _error = null;
                              _lastQuery = '';
                            });
                          } else {
                            setState(() {});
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
                          child: Icon(Icons.cancel,
                              size: 18, color: spec.muted),
                        ),
                      )
                    else
                      const SizedBox(width: 16),
                  ],
                ),
              ),
            ),
          ),

          // 热搜胶囊
          SliverToBoxAdapter(
            child: SizedBox(
              height: 34,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: Tok.sPage),
                itemCount: _hot.length,
                separatorBuilder: (_, __) => const SizedBox(width: Tok.sControl),
                itemBuilder: (context, i) {
                  final label = _hot[i];
                  return GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      _controller.text = label;
                      _search(label);
                    },
                    child: Container(
                      alignment: Alignment.center,
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: spec.border, width: 0.8),
                      ),
                      child: Text(
                        label,
                        style: theme.textTheme.bodySmall
                            ?.copyWith(fontSize: 15, color: spec.text),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),

          const SliverToBoxAdapter(child: SizedBox(height: Tok.sSection)),

          // 结果或探索内容
          if (searching)
            _buildResults(theme)
          else
            ..._buildExploreShelves(theme, spec),
        ],
      ),
    );
  }

  List<Widget> _buildExploreShelves(ThemeData theme, SkinSpec spec) {
    return [
      SliverToBoxAdapter(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: Tok.sPage),
              child: Row(
                children: [
                  const ProviderMark(size: 24),
                  const SizedBox(width: 8),
                  Expanded(
                    child: SectionHeader(
                      title: '排行榜',
                      horizontalInset: 0,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: Tok.sComponent),
            SizedBox(
              height: Tok.cardSize + 84,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: Tok.sPage),
                itemCount: _hot.length,
                separatorBuilder: (_, __) => const SizedBox(width: Tok.sComponent),
                itemBuilder: (context, i) {
                  final label = _hot[i];
                  return CoverCardBody(
                    title: '$label 热门',
                    subtitle: '每日更新',
                    artworkHeadline: label,
                    seed: i,
                    onTap: () {
                      _controller.text = label;
                      _search(label);
                    },
                  );
                },
              ),
            ),
            const SizedBox(height: Tok.sDiscovery),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: Tok.sPage),
              child: Row(
                children: [
                  const ProviderMark(size: 24, color: Color(0xFF22C55E)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: SectionHeader(
                      title: '推荐歌单',
                      horizontalInset: 0,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: Tok.sComponent),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: Tok.sPage),
              child: GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                padding: EdgeInsets.zero,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: Tok.sComponent,
                  mainAxisSpacing: Tok.sGroup,
                  childAspectRatio: 0.66,
                ),
                itemCount: _hot.length,
                itemBuilder: (context, i) {
                  final label = _hot[i];
                  return CoverCardBody(
                    size: null,
                    title: label,
                    subtitle: '为你推荐',
                    artworkHeadline: label,
                    seed: i + 3,
                    onTap: () {
                      _controller.text = label;
                      _search(label);
                    },
                  );
                },
              ),
            ),
            const SizedBox(height: 160),
          ],
        ),
      ),
    ];
  }

  Widget _buildResults(ThemeData theme) {
    if (_loading) {
      return const SliverFillRemaining(
        hasScrollBody: false,
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 26,
                height: 26,
                child: CircularProgressIndicator(strokeWidth: 2.4),
              ),
              SizedBox(height: 16),
              Text('多源并行查询，通常需要 5-20 秒'),
            ],
          ),
        ),
      );
    }

    if (_error != null) {
      return SliverToBoxAdapter(
        child: SizedBox(
          height: 240,
          child: EmptyState(icon: Icons.wifi, title: _error!),
        ),
      );
    }

    if (_results.isEmpty) {
      return const SliverToBoxAdapter(
        child: SizedBox(
          height: 240,
          child: EmptyState(icon: Icons.music_note, title: '暂无内容'),
        ),
      );
    }

    return SliverList.builder(
      itemCount: _results.length + 1,
      itemBuilder: (context, i) {
        if (i == _results.length) return const SizedBox(height: 160);
        return SongRow(
          track: _results[i],
          onTap: () => _playFrom(i),
        );
      },
    );
  }
}
