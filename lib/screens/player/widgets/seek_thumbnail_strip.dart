import 'dart:async';
import 'package:bili_tv_app/utils/anim.dart';
import 'package:bili_tv_app/widgets/zh_material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart';
import '../../../models/videoshot.dart';
import '../../../services/api/videoshot_api.dart';
import '../../../services/frame_service.dart';

/// 快退快進的進度條與預覽卡片 Overlay（卡片跟著進度位置平移）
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

  Timer? _debounceTimer;
  Uint8List? _realFrameBytes;
  int? _currentFrameIndex;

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

  void _checkFrameUpdate({bool force = false}) {
    final k = _indexAt(widget.previewPosition);
    if (!force && k == _currentFrameIndex) return;

    _debounceTimer?.cancel();
    _currentFrameIndex = k;
    // 有雪碧圖時位置一變就回到雪碧圖；沒有雪碧圖時保留上一張抽幀，
    // 避免按住快轉時卡片一直變空白（只在 initState／didUpdateWidget 呼叫，之後必定重建）
    if (_hasSprite) _realFrameBytes = null;

    final url = widget.previewFrameUrl;
    if (url == null || url.isEmpty) return;

    // 停止變動後擷取真實畫面幀；沒有雪碧圖時等待較短，讓預覽跟得上
    final delay = _hasSprite
        ? const Duration(milliseconds: 400)
        : const Duration(milliseconds: 150);
    _debounceTimer = Timer(delay, () async {
      if (!mounted) return;
      final targetK = k;
      final bytes = await FrameService.getFrame(url, _timeOfIndex(targetK));
      if (mounted && bytes != null && _currentFrameIndex == targetK) {
        setState(() => _realFrameBytes = bytes);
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
                // 預覽卡片：跟著進度位置水平平移
                if (_hasSprite || _hasFrameUrl)
                  _buildPreviewCard(screenW, markerX),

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

  /// 預覽卡片：中心對齊進度位置，碰到畫面邊緣時停在邊緣內
  Widget _buildPreviewCard(double screenW, double markerX) {
    final cardW = screenW * 0.24;
    final cardH = cardW * 9 / 16;
    const edge = 24.0;
    final maxLeft = screenW - cardW - edge;
    final left = maxLeft <= edge
        ? (screenW - cardW) / 2
        : (markerX - cardW / 2).clamp(edge, maxLeft);
    // 卡片底部在進度條上方 24
    const bottom = _barBottom + _barRowHeight + 24;

    final vs = widget.videoshotData;
    final frameInfo = _hasSprite
        ? vs!.frameAtIndex(_indexAt(widget.previewPosition))
        : null;

    return Positioned(
      left: left,
      bottom: bottom,
      width: cardW,
      height: cardH,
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
          child: Stack(
            fit: StackFit.expand,
            children: [
              const ColoredBox(color: Color(0xFF1E1E1E)),
              // 雪碧圖底層
              if (frameInfo != null)
                _buildSpriteCard(
                  frameInfo: frameInfo,
                  cardWidth: cardW - 6,
                  cardHeight: cardH - 6,
                  data: vs!,
                ),
              // 真實抽幀畫面層 (取得後覆蓋)
              if (_realFrameBytes != null)
                Image.memory(
                  _realFrameBytes!,
                  fit: BoxFit.cover,
                  gaplessPlayback: true,
                  filterQuality: FilterQuality.medium,
                ),
              // 沒有雪碧圖、抽幀還沒回來
              if (frameInfo == null && _realFrameBytes == null)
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
          ),
        ),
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
                placeholder: (context, url) => Container(
                  width: cardWidth,
                  height: cardHeight,
                  color: const Color(0xFF1E1E1E),
                ),
                errorWidget: (context, url, error) => Container(
                  width: cardWidth,
                  height: cardHeight,
                  color: const Color(0xFF1E1E1E),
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
