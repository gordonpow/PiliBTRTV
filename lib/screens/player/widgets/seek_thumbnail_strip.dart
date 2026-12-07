import 'dart:async';
import 'dart:collection';
import 'package:bili_tv_app/utils/anim.dart';
import 'package:bili_tv_app/widgets/zh_material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart';
import '../../../models/videoshot.dart';
import '../../../services/api/videoshot_api.dart';
import '../../../services/frame_service.dart';

/// 快退快進的進度條與 Netflix 式縮圖列 Overlay：
/// 選取的卡片固定在畫面中央並加框，左右各 3 張相鄰時間的縮圖跟著進度捲動。
class SeekThumbnailStrip extends StatefulWidget {
  final VideoshotData? videoshotData;
  final Duration previewPosition;
  final Duration duration;
  final String? previewFrameUrl;

  const SeekThumbnailStrip({
    super.key,
    required this.videoshotData,
    required this.previewPosition,
    required this.duration,
    this.previewFrameUrl,
  });

  @override
  State<SeekThumbnailStrip> createState() => _SeekThumbnailStripState();
}

class _SeekThumbnailStripState extends State<SeekThumbnailStrip> {
  /// 沒有雪碧圖時，抽幀以這個間隔為一格（同一格內不重抽）
  static const int _noSpriteStepMs = 2000;

  static const double _sidePad = 80;
  static const double _labelGap = 24;
  static const double _barBottom = 36;
  static const double _barRowHeight = 28;

  static const TextStyle _labelStyle = TextStyle(
    color: Colors.white,
    fontSize: 18,
    fontWeight: FontWeight.bold,
    fontFeatures: [FontFeature.tabularFigures()],
  );

  /// 中央卡片左右各顯示幾張
  static const int _sideCount = 3;

  /// 抽幀快取上限（格索引 → 圖片）
  static const int _cacheLimit = 40;

  Timer? _debounceTimer;
  int? _currentFrameIndex;

  /// 已抽到的真實畫面，依格索引快取；按住快轉經過的格與左右鄰格都會留著
  final LinkedHashMap<int, Uint8List> _frames = LinkedHashMap();

  /// 每次位置變動加 1，讓過期的抽幀工作停止
  int _fetchGen = 0;

  /// 沒有雪碧圖時，中央卡片在新格抽幀回來前沿用上一張，避免按住快轉時變空白
  Uint8List? _lastCenter;

  bool get _hasSprite =>
      widget.videoshotData != null && widget.videoshotData!.frameCount > 0;

  bool get _hasFrameUrl =>
      widget.previewFrameUrl != null && widget.previewFrameUrl!.isNotEmpty;

  @override
  void initState() {
    super.initState();
    _checkFrameUpdate(force: true);
  }

  @override
  void didUpdateWidget(covariant SeekThumbnailStrip oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.previewPosition != oldWidget.previewPosition ||
        widget.videoshotData != oldWidget.videoshotData ||
        widget.previewFrameUrl != oldWidget.previewFrameUrl) {
      _checkFrameUpdate(
        force:
            widget.videoshotData != oldWidget.videoshotData ||
            widget.previewFrameUrl != oldWidget.previewFrameUrl,
      );
    }
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _fetchGen++;
    super.dispose();
  }

  /// 預覽位置對應的格索引：有雪碧圖用雪碧圖幀，沒有就每 2 秒一格
  int _indexAt(Duration pos) {
    if (_hasSprite) return widget.videoshotData!.indexAt(pos, widget.duration);
    return pos.inMilliseconds ~/ _noSpriteStepMs;
  }

  Duration _timeOfIndex(int k) {
    if (_hasSprite) {
      return widget.videoshotData!.timeOfIndex(k, widget.duration);
    }
    return Duration(milliseconds: k * _noSpriteStepMs);
  }

  /// 格索引是否在影片範圍內
  bool _validIndex(int k) {
    if (k < 0) return false;
    if (_hasSprite) return k < widget.videoshotData!.frameCount;
    final total = widget.duration.inMilliseconds;
    return total <= 0 || k * _noSpriteStepMs <= total;
  }

  void _putFrame(int k, Uint8List bytes) {
    _frames.remove(k);
    _frames[k] = bytes;
    while (_frames.length > _cacheLimit) {
      _frames.remove(_frames.keys.first);
    }
  }

  void _checkFrameUpdate({bool force = false}) {
    final k = _indexAt(widget.previewPosition);
    if (!force && k == _currentFrameIndex) return;

    _debounceTimer?.cancel();
    final gen = ++_fetchGen;
    _currentFrameIndex = k;
    // 來源（雪碧圖或抽幀網址）變了，舊的抽幀不再適用
    if (force) {
      _frames.clear();
      _lastCenter = null;
    }

    final url = widget.previewFrameUrl;
    if (url == null || url.isEmpty) return;

    // 停止變動後擷取真實畫面：先中央，再左右鄰格（沒有雪碧圖時鄰格才需要抽幀）。
    // 只在 initState／didUpdateWidget 呼叫，之後必定重建。
    final delay = _hasSprite
        ? const Duration(milliseconds: 400)
        : const Duration(milliseconds: 150);
    _debounceTimer = Timer(delay, () async {
      final order = <int>[k];
      if (!_hasSprite) {
        for (var d = 1; d <= _sideCount; d++) {
          order
            ..add(k + d)
            ..add(k - d);
        }
      }
      for (final i in order) {
        if (!mounted || gen != _fetchGen) return;
        if (!_validIndex(i) || _frames.containsKey(i)) continue;
        final bytes = await FrameService.getFrame(url, _timeOfIndex(i));
        if (!mounted || gen != _fetchGen) return;
        if (bytes != null) setState(() => _putFrame(i, bytes));
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final screenW = size.width;
    final screenH = size.height;

    // 畫面下方約 45% 高度起，覆蓋預覽卡片與進度條區域
    final overlayH = screenH * 0.55;

    final totalMs = widget.duration.inMilliseconds;
    final posMs = widget.previewPosition.inMilliseconds;
    final progress = totalMs > 0 ? (posMs / totalMs).clamp(0.0, 1.0) : 0.0;

    // 進度條的水平範圍：左右留白 80，兩側時間標籤固定寬度（以總長的字串量測），
    // 讓預覽卡片與標記點能精確對齊進度位置
    final labelW = _labelWidth(context);
    final barLeft = _sidePad + labelW + _labelGap;
    final barWidth = (screenW - 2 * barLeft).clamp(0.0, screenW);
    final markerX = barLeft + barWidth * progress;

    return Positioned(
      left: 0,
      right: 0,
      bottom: 0,
      height: overlayH,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: Anim.of(const Duration(milliseconds: 120)),
        builder: (context, t, child) => Opacity(opacity: t, child: child),
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.bottomCenter,
              end: Alignment.topCenter,
              colors: [
                Colors.black.withValues(alpha: 0.95),
                Colors.black.withValues(alpha: 0.65),
                Colors.transparent,
              ],
              stops: const [0.0, 0.7, 1.0],
            ),
          ),
          child: ClipRect(
            child: Stack(
              children: [
                // 縮圖列：選取的卡片固定在中央
                if (_hasSprite || _hasFrameUrl)
                  _buildThumbnailRow(screenW, overlayH),

                // 下方進度條 (留白 80，左邊預覽時間，右邊總長)
                Positioned(
                  left: _sidePad,
                  right: _sidePad,
                  bottom: _barBottom,
                  height: _barRowHeight,
                  child: Row(
                    children: [
                      SizedBox(
                        width: labelW,
                        child: Text(
                          _formatDuration(widget.previewPosition),
                          style: _labelStyle,
                          maxLines: 1,
                          softWrap: false,
                        ),
                      ),
                      const SizedBox(width: _labelGap),
                      Expanded(
                        child: Container(
                          height: 4,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.3),
                            borderRadius: BorderRadius.circular(2),
                          ),
                          child: FractionallySizedBox(
                            alignment: Alignment.centerLeft,
                            widthFactor: progress,
                            child: Container(
                              decoration: BoxDecoration(
                                color: const Color(0xFFFB7299),
                                borderRadius: BorderRadius.circular(2),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: _labelGap),
                      SizedBox(
                        width: labelW,
                        child: Text(
                          _formatDuration(widget.duration),
                          style: _labelStyle,
                          textAlign: TextAlign.right,
                          maxLines: 1,
                          softWrap: false,
                        ),
                      ),
                    ],
                  ),
                ),

                // 進度位置標記點
                Positioned(
                  left: markerX - 7,
                  bottom: _barBottom + _barRowHeight / 2 - 7,
                  width: 14,
                  height: 14,
                  child: const DecoratedBox(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// 時間標籤寬度：以總長的字串量測（預覽時間的位數不會比總長多）
  double _labelWidth(BuildContext context) {
    final tp = TextPainter(
      text: TextSpan(
        text: _formatDuration(widget.duration),
        style: _labelStyle,
      ),
      textDirection: TextDirection.ltr,
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    )..layout();
    final w = tp.width.ceilToDouble() + 2;
    tp.dispose();
    return w;
  }

  /// 縮圖列：中央卡片（較大、白框）固定在畫面中間，左右各 [_sideCount] 張相鄰格。
  /// 進度移動時是縮圖往兩側捲動，選取框不動。
  Widget _buildThumbnailRow(double screenW, double overlayH) {
    final k = _indexAt(widget.previewPosition);
    final centerFrame = _frames[k];
    if (centerFrame != null) _lastCenter = centerFrame;
    final centerW = screenW * 0.24;
    final centerH = centerW * 9 / 16;
    final sideW = screenW * 0.17;
    final sideH = sideW * 9 / 16;
    const spacing = 16.0;
    // 卡片列的垂直中心：進度條上方，留空間給中央卡片
    final rowBottom = _barBottom + _barRowHeight + 28;
    final centerLeft = (screenW - centerW) / 2;

    final cards = <Widget>[];
    for (var d = -_sideCount; d <= _sideCount; d++) {
      if (d == 0) continue;
      final i = k + d;
      if (!_validIndex(i)) continue;
      final left = d < 0
          ? centerLeft - d.abs() * (sideW + spacing)
          : centerLeft + centerW + spacing + (d - 1) * (sideW + spacing);
      if (left + sideW < 0 || left > screenW) continue;
      cards.add(
        Positioned(
          left: left,
          bottom: rowBottom + (centerH - sideH) / 2,
          width: sideW,
          height: sideH,
          child: Opacity(
            // 越遠越淡
            opacity: d.abs() == 1 ? 0.85 : (d.abs() == 2 ? 0.6 : 0.4),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: _buildFrame(i, sideW, sideH, showSpinner: false),
            ),
          ),
        ),
      );
    }

    cards.add(
      Positioned(
        left: centerLeft,
        bottom: rowBottom,
        width: centerW,
        height: centerH,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.white, width: 3),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.7),
                blurRadius: 16,
                spreadRadius: 2,
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(5),
            child: _buildFrame(
              k,
              centerW - 6,
              centerH - 6,
              showSpinner: true,
              fallback: _hasSprite ? null : _lastCenter,
            ),
          ),
        ),
      ),
    );

    return Positioned.fill(child: Stack(children: cards));
  }

  /// 一格的畫面：雪碧圖為底，有抽到的真實畫面時覆蓋上去
  Widget _buildFrame(
    int index,
    double w,
    double h, {
    required bool showSpinner,
    Uint8List? fallback,
  }) {
    final vs = widget.videoshotData;
    final frameInfo = _hasSprite ? vs!.frameAtIndex(index) : null;
    final real = _frames[index] ?? fallback;
    return Stack(
      fit: StackFit.expand,
      children: [
        const ColoredBox(color: Color(0xFF1E1E1E)),
        if (frameInfo != null)
          _buildSpriteCard(
            frameInfo: frameInfo,
            cardWidth: w,
            cardHeight: h,
            data: vs!,
          ),
        if (real != null)
          Image.memory(
            real,
            fit: BoxFit.cover,
            gaplessPlayback: true,
            filterQuality: FilterQuality.medium,
          ),
        if (showSpinner && frameInfo == null && real == null)
          const Center(
            child: SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: Colors.white54,
              ),
            ),
          ),
      ],
    );
  }

  /// 雪碧圖尚未載入時的佔位：大小同整張雪碧圖，[child] 置中於目前這一格
  static Widget _spriteOverlay({
    required double spriteWidth,
    required double spriteHeight,
    required double offsetX,
    required double offsetY,
    required double cardWidth,
    required double cardHeight,
    required Widget child,
  }) {
    return SizedBox(
      width: spriteWidth,
      height: spriteHeight,
      child: Stack(
        children: [
          Positioned(
            left: offsetX,
            top: offsetY,
            width: cardWidth,
            height: cardHeight,
            child: Center(child: child),
          ),
        ],
      ),
    );
  }

  Widget _buildSpriteCard({
    required FrameInfo frameInfo,
    required double cardWidth,
    required double cardHeight,
    required VideoshotData data,
  }) {
    final scaleX = cardWidth / frameInfo.width;
    final scaleY = cardHeight / frameInfo.height;
    final spriteWidth = (data.imgXLen * data.imgXSize) * scaleX;
    final spriteHeight = (data.imgYLen * data.imgYSize) * scaleY;
    final offsetX = frameInfo.x * scaleX;
    final offsetY = frameInfo.y * scaleY;

    return ClipRect(
      child: SizedBox(
        width: cardWidth,
        height: cardHeight,
        child: Stack(
          clipBehavior: Clip.hardEdge,
          children: [
            Positioned(
              left: -offsetX,
              top: -offsetY,
              child: CachedNetworkImage(
                imageUrl: frameInfo.imageUrl,
                cacheManager: VideoshotApi.cacheManager,
                width: spriteWidth,
                height: spriteHeight,
                fit: BoxFit.fill,
                filterQuality: FilterQuality.medium,
                httpHeaders: const {
                  'Referer': 'https://www.bilibili.com/',
                  'User-Agent':
                      'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36',
                },
                // 雪碧圖下載中／失敗：圖示要畫在這一格的位置（外層有負位移），
                // 避免看起來像黑畫面（#84）
                placeholder: (context, url) => _spriteOverlay(
                  spriteWidth: spriteWidth,
                  spriteHeight: spriteHeight,
                  offsetX: offsetX,
                  offsetY: offsetY,
                  cardWidth: cardWidth,
                  cardHeight: cardHeight,
                  child: const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white38,
                    ),
                  ),
                ),
                errorWidget: (context, url, error) => _spriteOverlay(
                  spriteWidth: spriteWidth,
                  spriteHeight: spriteHeight,
                  offsetX: offsetX,
                  offsetY: offsetY,
                  cardWidth: cardWidth,
                  cardHeight: cardHeight,
                  child: const Icon(
                    Icons.image_not_supported,
                    color: Colors.white38,
                    size: 24,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatDuration(Duration d) {
    final h = d.inHours;
    final m = d.inMinutes % 60;
    final s = d.inSeconds % 60;
    if (h > 0) {
      return '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
    }
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }
}
