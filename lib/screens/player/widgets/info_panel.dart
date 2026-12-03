import 'package:bili_tv_app/models/reply_item.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:bili_tv_app/services/bilibili_api.dart';
import 'package:bili_tv_app/utils/anim.dart';
import 'package:bili_tv_app/utils/format_count.dart';
import 'package:bili_tv_app/widgets/content_text.dart';
import 'package:bili_tv_app/widgets/zh_material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import '../focus/player_focus_handler.dart';

/// 播放器右側的資訊面板：簡介與留言兩個分頁。
///
/// 自管焦點。左右鍵切換分頁，上下鍵捲動簡介或逐則移動留言
/// （留言比畫面長時先在留言內捲動，看到底才移到下一則），
/// 確認鍵開啟該則留言的回覆，載入失敗時重試。
/// 返回鍵在回覆頁時回到留言列表（[InfoPanelState.handleBack]），
/// 其他情況交給播放器的全域按鍵處理（關閉面板並把焦點還給控制列的「簡介」按鈕）。
class InfoPanel extends StatefulWidget {
  /// 完整影片資訊（fullVideoInfo）
  final Map? videoInfo;
  final int aid;

  /// 番劇沒有簡介欄位，固定顯示「沒有簡介」
  final bool isPgc;
  final VoidCallback onClose;

  const InfoPanel({
    super.key,
    required this.videoInfo,
    required this.aid,
    required this.onClose,
    this.isPgc = false,
  });

  @override
  State<InfoPanel> createState() => InfoPanelState();
}

class InfoPanelState extends State<InfoPanel> {
  static const double _descScrollStep = 120;

  final FocusNode _focusNode = FocusNode(debugLabel: 'infoPanel');
  final ScrollController _descScroll = ScrollController();
  final ScrollController _replyScroll = ScrollController();

  int _tab = 0; // 0 簡介、1 留言

  // 留言狀態（第一次切到留言才載入）
  final List<ReplyItem> _replies = [];
  final Set<int> _seen = {};
  final Map<int, GlobalKey> _itemKeys = {};
  String _offset = '';
  bool _isEnd = false;
  bool _loading = false;
  bool _error = false;
  bool _started = false;
  int _selected = 0;

  // 回覆頁（樓中樓）：_thread 不為 null 時顯示該則留言與其回覆
  final ScrollController _threadScroll = ScrollController();
  final Map<int, GlobalKey> _threadKeys = {};
  ReplyItem? _thread;
  final List<ReplyItem> _sub = [];
  final Set<int> _subSeen = {};
  int _subPage = 1;
  bool _subEnd = false;
  bool _subLoading = false;
  bool _subError = false;
  int _subSelected = 0; // 0 是根留言，之後是回覆

  bool get _inThread => _thread != null;

  /// 目前列表的項目：回覆頁為根留言加回覆
  List<ReplyItem> get _items => _inThread ? [_thread!, ..._sub] : _replies;
  int get _sel => _inThread ? _subSelected : _selected;
  Map<int, GlobalKey> get _keys => _inThread ? _threadKeys : _itemKeys;
  ScrollController get _listScroll => _inThread ? _threadScroll : _replyScroll;
  bool get _listEnd => _inThread ? _subEnd : _isEnd;
  bool get _listLoading => _inThread ? _subLoading : _loading;
  bool get _listError => _inThread ? _subError : _error;

  @override
  void initState() {
    super.initState();
    // autofocus 只在範圍內沒有焦點時生效；播放器的 playerFocusNode 已有焦點，
    // 所以開啟後要主動搶焦點，否則方向鍵仍送到控制列。
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focusNode.requestFocus();
    });
  }

  @override
  void dispose() {
    _focusNode.dispose();
    _descScroll.dispose();
    _replyScroll.dispose();
    _threadScroll.dispose();
    super.dispose();
  }

  Future<void> _loadMore() async {
    if (_loading || _isEnd) return;
    final aid = widget.aid;
    setState(() {
      _loading = true;
      _error = false;
    });
    final page = await BilibiliApi.getReplies(aid: aid, offset: _offset);
    if (!mounted || aid != widget.aid) return;
    setState(() {
      _loading = false;
      if (page == null) {
        _error = true;
        return;
      }
      for (final r in page.items) {
        if (_seen.add(r.rpid)) _replies.add(r);
      }
      _offset = page.nextOffset;
      _isEnd = page.isEnd;
    });
  }

  void _switchTab(int tab) {
    if (tab == _tab) return;
    setState(() => _tab = tab);
    if (tab == 1 && !_started) {
      _started = true;
      _loadMore();
    }
  }

  Future<void> _loadSub() async {
    final root = _thread;
    if (root == null || _subLoading || _subEnd) return;
    final aid = widget.aid;
    setState(() {
      _subLoading = true;
      _subError = false;
    });
    final page = await BilibiliApi.getSubReplies(
      aid: aid,
      root: root.rpid,
      pn: _subPage,
    );
    // 等待期間離開回覆頁或換了別則留言：丟棄結果
    if (!mounted || aid != widget.aid || _thread?.rpid != root.rpid) return;
    setState(() {
      _subLoading = false;
      if (page == null) {
        _subError = true;
        return;
      }
      for (final r in page.items) {
        if (_subSeen.add(r.rpid)) _sub.add(r);
      }
      _subPage++;
      _subEnd = page.isEnd;
    });
  }

  void _openThread(ReplyItem r) {
    setState(() {
      _thread = r;
      _sub.clear();
      _subSeen.clear();
      _threadKeys.clear();
      _subPage = 1;
      _subEnd = false;
      _subLoading = false;
      _subError = false;
      _subSelected = 0;
    });
    _loadSub();
  }

  void _closeThread() {
    setState(() => _thread = null);
    // 回到列表後把原本選取的留言捲回畫面內
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _selected >= _replies.length) return;
      final ctx = _itemKeys[_replies[_selected].rpid]?.currentContext;
      if (ctx != null) Scrollable.ensureVisible(ctx, alignment: 0.3);
    });
  }

  /// 返回鍵：在回覆頁時回到留言列表並回傳 true；否則回傳 false（由播放器關閉面板）。
  bool handleBack() {
    if (!_inThread) return false;
    _closeThread();
    return true;
  }

  /// 目前選取的留言超出畫面時，先在留言內捲動一段；有捲動回傳 true。
  bool _scrollWithinItem(int delta) {
    final scroll = _listScroll;
    if (!scroll.hasClients) return false;
    final items = _items;
    if (_sel >= items.length) return false;
    final ro = _keys[items[_sel].rpid]?.currentContext?.findRenderObject();
    if (ro == null || !ro.attached) return false;
    final viewport = RenderAbstractViewport.maybeOf(ro);
    if (viewport == null) return false;
    final pos = scroll.position;
    final step = pos.viewportDimension * 0.6;
    double? target;
    if (delta > 0) {
      // 留言底部對齊畫面底部所需的捲動位置
      final bottom = viewport.getOffsetToReveal(ro, 1.0).offset;
      if (bottom > pos.pixels + 4) {
        target = (pos.pixels + step).clamp(pos.pixels, bottom);
      }
    } else {
      // 留言頂部對齊畫面頂部所需的捲動位置
      final top = viewport.getOffsetToReveal(ro, 0.0).offset;
      if (top < pos.pixels - 4) {
        target = (pos.pixels - step).clamp(top, pos.pixels);
      }
    }
    if (target == null) return false;
    scroll.animateTo(
      target.clamp(0.0, pos.maxScrollExtent),
      duration: const Duration(milliseconds: 120),
      curve: Curves.easeOut,
    );
    return true;
  }

  /// 比可視高度的 70% 還高的留言
  bool _isTall(BuildContext? ctx, ScrollController scroll) {
    final box = ctx?.findRenderObject();
    return box is RenderBox &&
        box.hasSize &&
        scroll.hasClients &&
        box.size.height > scroll.position.viewportDimension * 0.7;
  }

  void _moveSelection(int delta) {
    final items = _items;
    if (items.isEmpty) return;
    if (_scrollWithinItem(delta)) return;
    final next = (_sel + delta).clamp(0, items.length - 1);
    if (next != _sel) {
      setState(() {
        if (_inThread) {
          _subSelected = next;
        } else {
          _selected = next;
        }
      });
    }
    if (next >= items.length - 3 && !_listEnd && !_listLoading && !_listError) {
      _inThread ? _loadSub() : _loadMore();
    }
    final keys = _keys;
    final scroll = _listScroll;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || next >= items.length) return;
      final ctx = keys[items[next].rpid]?.currentContext;
      final tall = _isTall(ctx, scroll);
      if (ctx != null) {
        // 長留言：往下移到時對齊頂部、往上移到時對齊底部，之後在留言內捲動
        Scrollable.ensureVisible(
          ctx,
          alignment: tall ? (delta < 0 ? 1.0 : 0.0) : 0.3,
          duration: const Duration(milliseconds: 120),
        );
      }
      // 選到最後一則（且不是長留言）時，一併捲到底，露出「沒有更多」
      if (next == items.length - 1 && !tall && scroll.hasClients) {
        scroll.animateTo(
          scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 120),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _scrollDesc(double delta) {
    if (!_descScroll.hasClients) return;
    final target = (_descScroll.offset + delta).clamp(
      0.0,
      _descScroll.position.maxScrollExtent,
    );
    _descScroll.animateTo(
      target,
      duration: const Duration(milliseconds: 100),
      curve: Curves.easeOut,
    );
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    // 返回鍵交給播放器全域處理
    if (PlayerFocusHandler.isBackKey(event)) return KeyEventResult.ignored;
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.arrowLeft) {
      if (event is KeyDownEvent) {
        // 簡介分頁按左鍵關閉面板；回覆頁回到留言列表；留言分頁回到簡介
        if (_inThread) {
          _closeThread();
        } else if (_tab == 0) {
          widget.onClose();
        } else {
          _switchTab(0);
        }
      }
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowRight) {
      if (event is KeyDownEvent && !_inThread) _switchTab(1);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowUp ||
        key == LogicalKeyboardKey.arrowDown) {
      final dir = key == LogicalKeyboardKey.arrowDown ? 1 : -1;
      if (_tab == 0) {
        _scrollDesc(dir * _descScrollStep);
      } else {
        _moveSelection(dir);
      }
      return KeyEventResult.handled;
    }
    if (event is KeyDownEvent &&
        PlayerFocusHandler.isSelectKey(event) &&
        _tab == 1) {
      if (_listError && !_listLoading) {
        _inThread ? _loadSub() : _loadMore();
      } else if (!_inThread &&
          _selected < _replies.length &&
          _replies[_selected].replyCount > 0) {
        _openThread(_replies[_selected]);
      }
    }
    // 面板開啟時吞掉其他按鍵，避免誤操作播放器
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: 0,
      right: 0,
      bottom: 0,
      width: 520,
      child: EnterTransition(
        child: Focus(
          focusNode: _focusNode,
          autofocus: true,
          onKeyEvent: _onKey,
          child: Container(
            color: const Color(0xFF1F1F1F),
            child: Column(
              children: [
                _buildTabs(),
                Expanded(
                  // 只淡入、不保留舊分頁：留言與簡介共用 GlobalKey／捲動控制器
                  child: TweenAnimationBuilder<double>(
                    key: ValueKey('$_tab-${_thread?.rpid}'),
                    tween: Tween(begin: 0, end: 1),
                    duration: Anim.of(Anim.fast),
                    builder: (_, t, child) => Opacity(opacity: t, child: child),
                    child: _tab == 0 ? _buildDesc() : _buildReplies(),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTabs() {
    Widget tab(String label, int index) {
      final active = _tab == index;
      return Expanded(
        child: AnimatedContainer(
          duration: Anim.of(Anim.fast),
          curve: Anim.curve,
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(vertical: 16),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: active ? const Color(0xFFfb7299) : Colors.transparent,
                width: 3,
              ),
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: active ? Colors.white : Colors.white54,
              fontSize: 20,
              fontWeight: active ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: Colors.white.withValues(alpha: 0.1)),
        ),
      ),
      child: Row(children: [tab('簡介', 0), tab('留言', 1)]),
    );
  }

  // ───────────── 簡介 ─────────────

  String _formatDate(int seconds) {
    if (seconds <= 0) return '';
    final d = DateTime.fromMillisecondsSinceEpoch(seconds * 1000);
    String p(int n) => n.toString().padLeft(2, '0');
    return '${d.year}-${p(d.month)}-${p(d.day)} ${p(d.hour)}:${p(d.minute)}';
  }

  int _int(Object? v) => v is int ? v : 0;

  Widget _stat(String label, int value) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: const TextStyle(color: Colors.white54, fontSize: 16),
        ),
        const SizedBox(width: 6),
        Text(
          formatCount(value),
          style: const TextStyle(color: Colors.white, fontSize: 16),
        ),
      ],
    );
  }

  Widget _buildDesc() {
    final info = widget.videoInfo;
    final title = info?['title']?.toString() ?? '';
    final owner = info?['owner'];
    final ownerName = owner is Map ? (owner['name']?.toString() ?? '') : '';
    final pubdate = _int(info?['pubdate']);
    final statRaw = info?['stat'];
    final stat = statRaw is Map ? statRaw : const {};
    final desc = widget.isPgc ? '' : (info?['desc']?.toString().trim() ?? '');

    return SingleChildScrollView(
      controller: _descScroll,
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (title.isNotEmpty)
            ContentText(
              title,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
          const SizedBox(height: 12),
          if (ownerName.isNotEmpty)
            ContentText(
              ownerName,
              style: const TextStyle(color: Color(0xFFfb7299), fontSize: 18),
            ),
          if (pubdate > 0) ...[
            const SizedBox(height: 6),
            Text(
              _formatDate(pubdate),
              style: const TextStyle(color: Colors.white54, fontSize: 16),
            ),
          ],
          const SizedBox(height: 14),
          Wrap(
            spacing: 20,
            runSpacing: 8,
            children: [
              _stat('播放', _int(stat['view'])),
              _stat('彈幕', _int(stat['danmaku'])),
              _stat('讚', _int(stat['like'])),
              _stat('幣', _int(stat['coin'])),
              _stat('收藏', _int(stat['favorite'])),
              _stat('留言', _int(stat['reply'])),
            ],
          ),
          const SizedBox(height: 20),
          if (desc.isEmpty)
            const Text(
              '沒有簡介',
              style: TextStyle(color: Colors.white54, fontSize: 18),
            )
          else
            ContentText(
              desc,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 18,
                height: 1.5,
              ),
            ),
        ],
      ),
    );
  }

  // ───────────── 留言 ─────────────

  Widget _hint(String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 20),
      child: Center(
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: const TextStyle(color: Colors.white54, fontSize: 18),
        ),
      ),
    );
  }

  Widget _buildReplies() {
    if (_inThread) return _buildThread();
    if (_replies.isEmpty) {
      if (_error) return _hint('留言載入失敗，按確認鍵重試');
      if (_loading || !_started) return _hint('載入中…');
      return _hint('目前沒有留言');
    }
    return SingleChildScrollView(
      controller: _replyScroll,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < _replies.length; i++)
            _buildReply(_replies[i], i == _selected, _itemKeys),
          if (_error)
            _hint('留言載入失敗，按確認鍵重試')
          else if (_loading)
            _hint('載入中…')
          else if (_isEnd)
            _hint('沒有更多留言'),
        ],
      ),
    );
  }

  /// 回覆頁：根留言在最上方，下面是回覆（縮排）
  Widget _buildThread() {
    final root = _thread!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
          child: Row(
            children: [
              const Icon(Icons.arrow_back, color: Colors.white54, size: 18),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '返回留言 · 共 ${root.replyCount} 則回覆',
                  style: const TextStyle(color: Colors.white54, fontSize: 15),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: SingleChildScrollView(
            controller: _threadScroll,
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildReply(
                  root,
                  _subSelected == 0,
                  _threadKeys,
                  showCount: false,
                ),
                for (var i = 0; i < _sub.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(left: 24),
                    child: _buildReply(
                      _sub[i],
                      _subSelected == i + 1,
                      _threadKeys,
                      showCount: false,
                    ),
                  ),
                if (_subError)
                  _hint('回覆載入失敗，按確認鍵重試')
                else if (_subLoading)
                  _hint('載入中…')
                else if (_subEnd)
                  _hint(_sub.isEmpty ? '沒有回覆' : '沒有更多回覆'),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // 留言附圖縮圖：限制高度，寬度依原圖比例（上限避免過寬的長圖）。
  Widget _buildPicture(String src) {
    const h = 140.0;
    return ClipRRect(
      borderRadius: BorderRadius.circular(6),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxHeight: h, maxWidth: 280),
        child: CachedNetworkImage(
          // B 站圖床支援 @<高>h 參數取縮圖，省流量與解碼記憶體。
          imageUrl: '$src@${(h * 2).round()}h.webp',
          height: h,
          fit: BoxFit.contain,
          placeholder: (_, _) => const SizedBox(
            width: h,
            height: h,
            child: ColoredBox(color: Colors.white12),
          ),
          errorWidget: (_, _, _) => const SizedBox(
            width: h,
            height: h,
            child: ColoredBox(
              color: Colors.white12,
              child: Icon(Icons.broken_image_outlined, color: Colors.white38),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildReply(
    ReplyItem r,
    bool selected,
    Map<int, GlobalKey> keys, {
    bool showCount = true,
  }) {
    return Container(
      key: keys.putIfAbsent(r.rpid, () => GlobalKey()),
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: selected ? 0.12 : 0.04),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: selected ? const Color(0xFFfb7299) : Colors.transparent,
          width: 2,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (r.isTop) ...[
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFfb7299),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: const Text(
                    '置頂',
                    style: TextStyle(color: Colors.white, fontSize: 13),
                  ),
                ),
                const SizedBox(width: 8),
              ],
              Flexible(
                child: ContentText(
                  r.uname,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFFfb7299),
                    fontSize: 16,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Text(
                _formatDate(r.ctime),
                style: const TextStyle(color: Colors.white54, fontSize: 14),
              ),
              const Spacer(),
              const Icon(
                Icons.thumb_up_outlined,
                color: Colors.white54,
                size: 16,
              ),
              const SizedBox(width: 4),
              Text(
                formatCount(r.like),
                style: const TextStyle(color: Colors.white54, fontSize: 14),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ContentText(
            r.message,
            emotes: r.emotes,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 17,
              height: 1.4,
            ),
          ),
          if (r.pictures.isNotEmpty) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [for (final src in r.pictures) _buildPicture(src)],
            ),
          ],
          if (showCount && r.replyCount > 0) ...[
            const SizedBox(height: 6),
            Text(
              selected
                  ? '共 ${r.replyCount} 則回覆 · 按確認鍵查看'
                  : '共 ${r.replyCount} 則回覆',
              style: const TextStyle(color: Colors.white54, fontSize: 14),
            ),
          ],
        ],
      ),
    );
  }
}
