import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter/services.dart';
import 'package:bili_tv_app/services/log_service.dart';
import 'package:bili_tv_app/services/settings_service.dart';

/// 閃退回報服務：透過 MethodChannel 取得上次崩潰紀錄並去識別化
class CrashReportService {
  CrashReportService._();

  static const MethodChannel _channel = MethodChannel('com.bili.tv/crash');

  /// 取得上次閃退資訊，若無閃退或已確認過則回傳 null。
  static Future<Map<String, dynamic>?> lastCrash() async {
    try {
      final res = await _channel.invokeMethod<Map<dynamic, dynamic>>(
        'getLastCrash',
      );
      if (res == null) return null;
      return Map<String, dynamic>.from(res);
    } catch (_) {
      return null;
    }
  }

  /// 上次是否在原生畫面模式播放中，因 Flutter 引擎（libflutter.so）原生崩潰而結束。
  ///
  /// 原生模式（platformView）在部分 32 位元電視上，引擎建立疊加圖層時會
  /// null pointer 崩潰（`AndroidExternalViewEmbedder::CreateSurfaceIfNeeded`，#82）。
  /// [nativeViewActiveAt] 是播放頁開啟時記下的時間，崩潰時間要在它之後。
  static bool isNativeViewCrash(
    Map<String, dynamic>? crash,
    int? nativeViewActiveAt,
  ) {
    if (crash == null || nativeViewActiveAt == null) return false;
    final reason = crash['reason']?.toString();
    if (reason != 'native' && reason != 'anr') return false;
    final ts = crash['timestamp'];
    if (ts is! num || ts.toInt() < nativeViewActiveAt) return false;
    final trace = crash['trace']?.toString() ?? '';
    if (reason == 'anr') return isNativeViewAnr(trace);
    // Android 12 以下沒有 tombstone 堆疊：只能依「原生模式播放中原生崩潰」判斷
    if (trace.trim().isEmpty) return true;
    final top = trace
        .split('\n')
        .map((l) => l.trim())
        .firstWhere((l) => l.startsWith('#00'), orElse: () => '');
    return top.contains('libflutter.so');
  }

  /// ANR 時主執行緒是否卡在原生畫面模式的疊加圖層取圖。
  ///
  /// 原生模式（platformView 的 hybrid composition）每幀結束時在主執行緒
  /// `FlutterImageView.acquireLatestImage` 等 GPU fence；部分裝置（Google TV
  /// Streamer）fence 不會完成，主執行緒永久卡住而 ANR（回報 Q6LYFL、6CL8QY）。
  /// 只看 `"main"` 執行緒的堆疊，避免其他執行緒的同名 frame 誤判。
  static bool isNativeViewAnr(String trace) {
    final lines = trace.split('\n');
    final start = lines.indexWhere((l) => l.startsWith('"main" '));
    if (start < 0) return false;
    for (var i = start + 1; i < lines.length; i++) {
      final line = lines[i];
      if (line.startsWith('"')) break; // 下一個執行緒
      if (line.contains('FlutterImageView.acquireLatestImage')) return true;
    }
    return false;
  }

  /// 上次執行留下的原生模式播放標記（[captureNativeViewMark] 取出）
  static int? _previousNativeViewMark;

  /// App 啟動、任何播放頁開啟前呼叫：取出並清除上次的播放中標記，
  /// 避免這次的播放頁覆寫或清掉它。
  static void captureNativeViewMark() {
    _previousNativeViewMark = SettingsService.nativeViewActiveAt;
    SettingsService.clearNativeViewActive();
  }

  /// 上次在原生模式播放中因引擎崩潰結束時，改用相容模式並回傳 true。
  static Future<bool> applyNativeViewFallback(
    Map<String, dynamic>? crash,
  ) async {
    final activeAt = _previousNativeViewMark;
    _previousNativeViewMark = null;
    if (SettingsService.playerTextureView) return false;
    if (!isNativeViewCrash(crash, activeAt)) return false;
    await SettingsService.setPlayerTextureView(true);
    debugPrint('🛡 [Crash] 原生模式播放中引擎崩潰，已改用相容畫面模式');
    return true;
  }

  /// 確認已處理此時間戳記的閃退。
  static Future<void> ack(int ts) async {
    try {
      await _channel.invokeMethod<void>('ackCrash', {'timestamp': ts});
    } catch (_) {}
  }

  /// 格式化閃退資訊為文字區塊，每行皆經由 sanitizeLogLine 去識別化。
  static String format(Map<dynamic, dynamic> crash) {
    final b = StringBuffer();
    b.writeln('== 上次閃退 ==');

    final rawReason = crash['reason']?.toString() ?? '未知';
    final String reasonText;
    switch (rawReason) {
      case 'crash':
        reasonText = 'Java/Kotlin 例外崩潰 (crash)';
        break;
      case 'native':
        reasonText = '原生崩潰 (native crash)';
        break;
      case 'anr':
        reasonText = '無回應 (ANR)';
        break;
      default:
        reasonText = rawReason;
    }
    b.writeln(sanitizeLogLine('原因: $reasonText'));

    final ts = crash['timestamp'];
    if (ts is num) {
      final dt = DateTime.fromMillisecondsSinceEpoch(ts.toInt()).toLocal();
      b.writeln(sanitizeLogLine('時間: $dt ($ts)'));
    }

    final desc = crash['description']?.toString();
    if (desc != null && desc.trim().isNotEmpty) {
      final lines = desc.split('\n');
      if (lines.length == 1) {
        b.writeln(sanitizeLogLine('描述: $desc'));
      } else {
        b.writeln(sanitizeLogLine('描述:'));
        for (final l in lines) {
          if (l.isNotEmpty) b.writeln(sanitizeLogLine(l));
        }
      }
    }

    final stack = crash['stack']?.toString();
    if (stack != null && stack.trim().isNotEmpty) {
      b.writeln(sanitizeLogLine('堆疊:'));
      for (final line in stack.split('\n')) {
        if (line.isNotEmpty) {
          b.writeln(sanitizeLogLine(line));
        }
      }
    }

    final trace = crash['trace']?.toString();
    if (trace != null && trace.trim().isNotEmpty) {
      b.writeln(sanitizeLogLine('系統 Trace:'));
      for (final line in trace.split('\n')) {
        if (line.isNotEmpty) {
          b.writeln(sanitizeLogLine(line));
        }
      }
    }

    return b.toString().trimRight();
  }
}
