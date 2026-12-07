import 'dart:async';
import 'dart:convert';
import 'dart:io' show HttpClient, HttpException;
import 'package:bili_tv_app/widgets/zh_material.dart';
import 'package:http/http.dart' as http;
import 'package:http/io_client.dart' show IOClient;
import 'package:flutter/foundation.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'base_api.dart';
import '../../models/videoshot.dart';

/// 影片快照 API
class VideoshotApi {
  /// 獲取影片快照(雪碧圖)資料
  ///
  /// [bvid] 影片 BV 號
  /// [cid] 影片分P的 cid (可選，不傳則獲取預設分P)
  static Future<VideoshotData?> getVideoshot({
    required String bvid,
    int? cid,
  }) async {
    try {
      final params = <String, String>{'bvid': bvid};
      if (cid != null) {
        params['cid'] = cid.toString();
      }

      final uri = Uri.parse(
        '${BaseApi.apiBase}/x/player/videoshot',
      ).replace(queryParameters: params);

      final response = await http.get(uri, headers: BaseApi.getHeaders());

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body);
        if (json['code'] == 0 && json['data'] != null) {
          final data = json['data'] as Map<String, dynamic>;
          final images = data['image'] as List<dynamic>?;

          // 檢查是否有有效的雪碧圖
          if (images != null && images.isNotEmpty) {
            final videoshotData = VideoshotData.fromJson(data);

            // 非同步載入 pvdata（精確時間戳）和圖片資源
            if (videoshotData.pvdataUrl != null) {
              _loadPvdata(videoshotData);
            }
            _preloadImages(videoshotData);

            return videoshotData;
          }
        }
      }
    } catch (e) {
      debugPrint('Failed to get videoshot: $e');
    }
    return null;
  }

  /// 非同步載入 pvdata.bin 並解析幀時間戳
  static Future<void> _loadPvdata(VideoshotData data) async {
    if (data.pvdataUrl == null) return;

    try {
      final response = await http.get(
        Uri.parse(data.pvdataUrl!),
        headers: BaseApi.getHeaders(),
      );

      if (response.statusCode == 200) {
        final bytes = response.bodyBytes;
        final timestamps = VideoshotData.parsePvdata(Uint8List.fromList(bytes));
        data.setTimestamps(timestamps);
        debugPrint('Loaded ${timestamps.length} frame timestamps from pvdata');
      }
    } catch (e) {
      debugPrint('Failed to load pvdata: $e');
      // 載入失敗時繼續使用均勻分佈估算
    }
  }

  /// 自定義快取管理器，用於管理雪碧圖
  /// 增加最大快取數量(1000)和保留時間(7天)，避免頻繁清理導致重新下載
  static final cacheManager = CacheManager(
    Config(
      'videoshot_cache',
      stalePeriod: const Duration(hours: 5),
      maxNrOfCacheObjects: 100,
      repo: JsonCacheInfoRepository(databaseName: 'videoshot_cache'),
      fileService: SpriteFileService(),
    ),
  );

  /// 預載入雪碧圖圖片到快取
  static Future<void> _preloadImages(VideoshotData data) async {
    try {
      for (final url in data.images) {
        // 使用自定義快取管理器預下載；失敗只記錄，不成為未攔截錯誤
        unawaited(
          cacheManager.downloadFile(url).then<void>(
            (_) {},
            onError: (Object e) => debugPrint(
              'Failed to preload sprite ${url.split('/').last}: $e',
            ),
          ),
        );
      }
      debugPrint('Started preloading ${data.images.length} videoshot images');
    } catch (e) {
      debugPrint('Failed to preload images: $e');
    }
  }

  /// 預載入單張雪碧圖到 Flutter 記憶體快取 (GPU)
  ///
  /// [context] Flutter BuildContext
  /// [url] 雪碧圖 URL
  static Future<void> precacheSprite(BuildContext context, String url) async {
    try {
      final provider = CachedNetworkImageProvider(
        url,
        cacheManager: cacheManager,
        headers: const {
          'Referer': 'https://www.bilibili.com/',
          'User-Agent':
              'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/143.0.0.0 Safari/537.36',
        },
      );
      var failed = false;
      await precacheImage(
        provider,
        context,
        onError: (e, _) {
          failed = true;
          debugPrint('Failed to precache sprite ${url.split('/').last}: $e');
        },
      );
      if (!failed) {
        debugPrint('Precached sprite to GPU: ${url.split('/').last}');
      }
    } catch (e) {
      debugPrint('Failed to precache sprite: $e');
    }
  }

  /// 從 Flutter 記憶體快取中移除雪碧圖
  ///
  /// [url] 雪碧圖 URL
  static void evictSprite(String url) {
    try {
      final provider = CachedNetworkImageProvider(
        url,
        cacheManager: cacheManager,
        headers: const {
          'Referer': 'https://www.bilibili.com/',
          'User-Agent':
              'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/143.0.0.0 Safari/537.36',
        },
      );
      provider.evict();
      debugPrint('Evicted sprite from GPU: ${url.split('/').last}');
    } catch (e) {
      debugPrint('Failed to evict sprite: $e');
    }
  }
}

/// 雪碧圖下載：連線與等待回應都有上限，主機連不上時改用備援主機。
///
/// B 站給的雪碧圖主機 `bimp.hdslb.com` 在部分地區會連線逾時（約 2 分鐘才失敗），
/// 這段期間快轉預覽一直是黑的（#84）。同一路徑在 `boss.hdslb.com` 也能取得
/// 相同尺寸的圖。某主機失敗後，本次執行期間改先用備援主機。
class SpriteFileService extends FileService {
  SpriteFileService()
    : _client = IOClient(
        HttpClient()..connectionTimeout = const Duration(seconds: 5),
      );

  final http.Client _client;

  /// 等待回應標頭的上限
  static const _headerTimeout = Duration(seconds: 8);

  /// 下載中兩段資料之間的上限
  static const _stallTimeout = Duration(seconds: 10);

  /// 雪碧圖主機與備援主機
  static const Map<String, String> fallbackHosts = {
    'bimp.hdslb.com': 'boss.hdslb.com',
  };

  /// 連不上的主機與失敗時間；[_failedTtl] 內備援主機排前面
  static final Map<String, DateTime> _failedHosts = {};
  static const _failedTtl = Duration(minutes: 10);

  static bool _recentlyFailed(String host) {
    final at = _failedHosts[host];
    return at != null && DateTime.now().difference(at) < _failedTtl;
  }

  /// 依序嘗試的網址：原主機最近連不上時，備援主機排前面
  static List<String> candidates(String url) {
    final uri = Uri.tryParse(url);
    final alt = uri == null ? null : fallbackHosts[uri.host];
    if (uri == null || alt == null) return [url];
    final altUrl = uri.replace(host: alt).toString();
    return _recentlyFailed(uri.host) ? [altUrl, url] : [url, altUrl];
  }

  @override
  Future<FileServiceResponse> get(
    String url, {
    Map<String, String>? headers,
  }) async {
    Object? lastError;
    for (final target in candidates(url)) {
      final host = Uri.parse(target).host;
      try {
        final req = http.Request('GET', Uri.parse(target));
        if (headers != null) req.headers.addAll(headers);
        final pending = _client.send(req);
        final http.StreamedResponse res;
        try {
          res = await pending.timeout(_headerTimeout);
        } on TimeoutException {
          // 晚到的回應要排掉，否則連線一直被占住
          unawaited(
            pending.then<void>(
              (r) => r.stream.drain<void>().catchError((_) {}),
              onError: (_) {},
            ),
          );
          rethrow;
        }
        if (res.statusCode == 200) {
          if (target != url) {
            debugPrint('🖼 [Sprite] 改用備援主機 $host');
          }
          return HttpGetResponse(
            http.StreamedResponse(
              res.stream.timeout(_stallTimeout),
              res.statusCode,
              contentLength: res.contentLength,
              request: res.request,
              headers: res.headers,
              isRedirect: res.isRedirect,
              persistentConnection: res.persistentConnection,
              reasonPhrase: res.reasonPhrase,
            ),
          );
        }
        unawaited(res.stream.drain<void>().catchError((_) {}));
        lastError = HttpException('HTTP ${res.statusCode}', uri: req.url);
      } catch (e) {
        lastError = e;
        // 只有連線層的失敗（逾時、連不上）才算主機有問題，HTTP 錯誤不算
        _failedHosts[host] = DateTime.now();
      }
      debugPrint('🖼 [Sprite] $host 失敗: $lastError');
    }
    throw lastError ?? HttpException('sprite download failed', uri: Uri.parse(url));
  }
}
