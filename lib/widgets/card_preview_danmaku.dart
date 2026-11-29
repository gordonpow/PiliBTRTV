import 'dart:async';

import 'package:bili_tv_app/widgets/zh_material.dart';
import 'package:canvas_danmaku/canvas_danmaku.dart';
import 'package:video_player/video_player.dart';

import '../services/bilibili_api.dart';
import '../services/settings_service.dart';
import '../utils/zh_convert.dart';

/// 卡片預覽上的彈幕層：依預覽播放器的進度送出彈幕。
///
/// 由設定「預覽顯示彈幕」控制（與播放頁的彈幕開關分開）。字級依卡片高度縮小，其他設定沿用播放頁。
class CardPreviewDanmaku extends StatefulWidget {
  final VideoPlayerController controller;
  final int cid;
  final String bvid;

  const CardPreviewDanmaku({
    super.key,
    required this.controller,
    required this.cid,
    required this.bvid,
  });

  /// 最近載入的彈幕（只留一部，換卡片時同一部不重抓）
  static int? _cacheCid;
  static List<Map<String, dynamic>>? _cacheList;

  @override
  State<CardPreviewDanmaku> createState() => _CardPreviewDanmakuState();
}

class _CardPreviewDanmakuState extends State<CardPreviewDanmaku> {
  static const Duration _tick = Duration(milliseconds: 250);

  DanmakuController? _danmaku;
  List<Map<String, dynamic>> _list = const [];
  int _index = 0;
  Timer? _timer;
  int _gen = 0;
  bool _danmakuPaused = false;

  bool get _enabled => SettingsService.cardPreviewDanmaku;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant CardPreviewDanmaku oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.cid != widget.cid ||
        oldWidget.bvid != widget.bvid ||
        !identical(oldWidget.controller, widget.controller)) {
      _timer?.cancel();
      _danmaku?.clear();
      _list = const [];
      _index = 0;
      _load();
    }
  }

  @override
  void dispose() {
    _gen++;
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    if (!_enabled) return;
    final gen = ++_gen;
    List<Map<String, dynamic>> list;
    try {
      var cid = widget.cid;
      if (cid <= 0 && widget.bvid.isNotEmpty) {
        cid = await BilibiliApi.getVideoCid(widget.bvid) ?? 0;
      }
      if (!mounted || gen != _gen || cid <= 0) return;

      if (CardPreviewDanmaku._cacheCid == cid &&
          CardPreviewDanmaku._cacheList != null) {
        list = CardPreviewDanmaku._cacheList!;
      } else {
        list = List.of(
          await BilibiliApi.getDanmaku(cid),
        )..sort((a, b) => (a['time'] as double).compareTo(b['time'] as double));
        // 失敗時 getDanmaku 回傳空清單：不快取，下次聚焦再重抓
        if (list.isNotEmpty) {
          CardPreviewDanmaku._cacheCid = cid;
          CardPreviewDanmaku._cacheList = list;
        }
      }
    } catch (_) {
      return; // 預覽失敗一律靜默
    }
    if (!mounted || gen != _gen || list.isEmpty) return;

    _list = list;
    _index = _indexAt(_positionSeconds());
    _timer?.cancel();
    _timer = Timer.periodic(_tick, (_) => _sync());
  }

  double _positionSeconds() =>
      widget.controller.value.position.inMilliseconds / 1000.0;

  /// 第一則時間 >= [t] 的彈幕索引
  int _indexAt(double t) {
    var lo = 0;
    var hi = _list.length;
    while (lo < hi) {
      final mid = (lo + hi) >> 1;
      if ((_list[mid]['time'] as double) < t) {
        lo = mid + 1;
      } else {
        hi = mid;
      }
    }
    return lo;
  }

  void _sync() {
    final dc = _danmaku;
    if (!mounted || dc == null) return;
    final v = widget.controller.value;
    // 暫停或緩衝中：彈幕一起停住，避免與畫面不同步
    final stalled = !v.isInitialized || !v.isPlaying || v.isBuffering;
    if (stalled != _danmakuPaused) {
      _danmakuPaused = stalled;
      stalled ? dc.pause() : dc.resume();
    }
    if (stalled) return;

    final now = _positionSeconds();
    // 進度往回或跳太遠（續播 seek）：重新定位
    if (_index > 0 && (_list[_index - 1]['time'] as double) > now + 1.0 ||
        _index < _list.length &&
            now - (_list[_index]['time'] as double) > 5.0) {
      _index = _indexAt(now);
      return;
    }

    while (_index < _list.length) {
      final dm = _list[_index];
      final time = dm['time'] as double;
      if (time > now) break;
      if (now - time < 1.0) {
        dc.addDanmaku(
          DanmakuContentItem(
            ZhConvert.convert(dm['content'] as String),
            color: Color(dm['color'] as int).withValues(alpha: 255),
          ),
        );
      }
      _index++;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_enabled) return const SizedBox.shrink();
    final prefs = SettingsService.prefs;
    return LayoutBuilder(
      builder: (context, box) {
        // 卡片高度約 120～200：字級取高度的 9%，限制在 10～16
        final fontSize = (box.maxHeight * 0.09).clamp(10.0, 16.0);
        return IgnorePointer(
          child: DanmakuScreen(
            createdController: (c) => _danmaku = c,
            option: DanmakuOption(
              opacity: prefs.getDouble('danmaku_opacity') ?? 0.6,
              fontSize: fontSize,
              duration: prefs.getDouble('danmaku_speed') ?? 10.0,
              // 卡片小，用上半部即可，避免蓋住整個畫面
              area: 0.5,
              hideTop: prefs.getBool('hide_top_danmaku') ?? false,
              hideBottom: prefs.getBool('hide_bottom_danmaku') ?? false,
            ),
          ),
        );
      },
    );
  }
}
