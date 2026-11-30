import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'report_send_service.dart' show ReportHistory, ReportRecord;

/// 回報處理狀態。
enum ReportStatusKind {
  resolved('resolved', '已解決'),
  inProgress('in_progress', '處理中'),
  cannotReproduce('cannot_reproduce', '無法重現'),

  /// 開發者需要使用者補充資訊或測試；App 會引導使用者回覆。
  needInfo('need_info', '需要你的回覆');

  final String json;
  final String label;
  const ReportStatusKind(this.json, this.label);

  static ReportStatusKind? fromJson(Object? v) {
    if (v is! String) return null;
    for (final k in values) {
      if (k.json == v) return k;
    }
    return null;
  }
}

class ReportStatus {
  final ReportStatusKind kind;

  /// 簡短說明（回報紀錄列表顯示，最多 80 字）。
  final String? note;

  /// 開發者給這份回報的完整回覆（可多行，含操作步驟）；App 會主動顯示。
  final String? message;

  /// 狀態檔中的更新日期；與 [message] 一起判斷回覆是否已讀。
  final String? updated;

  const ReportStatus(this.kind, [this.note, this.message, this.updated]);

  /// 已讀判斷用的簽章：回覆內容或日期改變時視為新回覆。
  String get replyKey => '${kind.json}|${updated ?? ''}|${message ?? ''}';
}

/// 狀態檔網址，測試或驗證時可用 --dart-define=REPORT_STATUS_URL=... 覆寫。
const String reportStatusUrl = String.fromEnvironment(
  'REPORT_STATUS_URL',
  defaultValue:
      'https://raw.githubusercontent.com/gordonpow/PiliBTRTV/main/report_status.json',
);

const String _cacheKey = 'report_status_cache';
const int _noteMaxRunes = 80;
const int _messageMaxRunes = 1500;

String? _trimRunes(Object? v, int max) {
  if (v is! String) return null;
  final runes = v.trim().runes;
  if (runes.isEmpty) return null;
  return String.fromCharCodes(runes.take(max));
}

/// 解析狀態檔；頂層格式不合法回 null，單筆不合法只跳過該筆。
Map<String, ReportStatus>? tryDecodeReportStatus(String raw) {
  try {
    final root = jsonDecode(raw);
    if (root is! Map) return null;
    final reports = root['reports'];
    if (reports is! Map) return null;
    final result = <String, ReportStatus>{};
    reports.forEach((key, value) {
      if (key is! String || value is! Map) return;
      final kind = ReportStatusKind.fromJson(value['status']);
      if (kind == null) return;
      final id = key.trim().toUpperCase();
      if (id.isEmpty) return;
      result[id] = ReportStatus(
        kind,
        _trimRunes(value['note'], _noteMaxRunes),
        _trimRunes(value['message'], _messageMaxRunes),
        _trimRunes(value['updated'], 32),
      );
    });
    return result;
  } catch (_) {
    return null;
  }
}

/// 同 [tryDecodeReportStatus]，格式不合法時回空 Map。
Map<String, ReportStatus> decodeReportStatus(String raw) =>
    tryDecodeReportStatus(raw) ?? const {};

/// 下載結果（狀態碼與內文）。
class ReportFetchResult {
  final int statusCode;
  final String body;
  const ReportFetchResult(this.statusCode, this.body);
}

class ReportStatusService {
  static Future<ReportFetchResult> _defaultFetch(Uri url) async {
    final res = await http.get(url).timeout(const Duration(seconds: 8));
    return ReportFetchResult(res.statusCode, utf8.decode(res.bodyBytes));
  }

  static Future<String?> _defaultReadCache() async {
    final sp = await SharedPreferences.getInstance();
    return sp.getString(_cacheKey);
  }

  static Future<void> _defaultWriteCache(String raw) async {
    final sp = await SharedPreferences.getInstance();
    await sp.setString(_cacheKey, raw);
  }

  static Future<void> _defaultClearCache() async {
    final sp = await SharedPreferences.getInstance();
    await sp.remove(_cacheKey);
  }

  /// 取得處理狀態；任何失敗都不拋例外，最差回空 Map。
  static Future<Map<String, ReportStatus>> load({
    Future<ReportFetchResult> Function(Uri url)? fetch,
    Future<String?> Function()? readCache,
    Future<void> Function(String raw)? writeCache,
    Future<void> Function()? clearCache,
  }) async {
    final doFetch = fetch ?? _defaultFetch;
    final doRead = readCache ?? _defaultReadCache;
    final doWrite = writeCache ?? _defaultWriteCache;
    final doClear = clearCache ?? _defaultClearCache;

    try {
      // 加時間戳避開 raw CDN 快取
      final url = Uri.parse(
        '$reportStatusUrl?t=${DateTime.now().millisecondsSinceEpoch}',
      );
      final res = await doFetch(url);
      if (res.statusCode == 200) {
        final decoded = tryDecodeReportStatus(res.body);
        if (decoded != null) {
          try {
            await doWrite(res.body);
          } catch (e) {
            debugPrint('ReportStatus: 寫入快取失敗 ${e.runtimeType}');
          }
          return decoded;
        }
        debugPrint('ReportStatus: 狀態檔格式不合法，改用快取');
      } else if (res.statusCode == 404) {
        // 狀態檔已刪除，視為空狀態並清除快取
        try {
          await doClear();
        } catch (e) {
          debugPrint('ReportStatus: 清除快取失敗 ${e.runtimeType}');
        }
        return const {};
      } else {
        debugPrint('ReportStatus: HTTP ${res.statusCode}，改用快取');
      }
    } catch (e) {
      debugPrint('ReportStatus: 下載失敗 ${e.runtimeType}，改用快取');
    }

    try {
      final cached = await doRead();
      if (cached != null) return decodeReportStatus(cached);
    } catch (e) {
      debugPrint('ReportStatus: 讀取快取失敗 ${e.runtimeType}');
    }
    return const {};
  }
}

/// 已讀過的開發者回覆（[ReportStatus.replyKey]，依回報編號存）。
const String _replySeenKey = 'report_reply_seen';

/// 一則尚未讀過的開發者回覆。
class ReportReply {
  final ReportRecord record;
  final ReportStatus status;
  const ReportReply(this.record, this.status);
}

/// 從回報紀錄與狀態中找出尚未讀過的回覆（有 message 的才算），順序同回報紀錄（新的在前）。
List<ReportReply> findUnreadReplies(
  List<ReportRecord> records,
  Map<String, ReportStatus> statuses,
  Map<String, String> seen,
) {
  final out = <ReportReply>[];
  for (final r in records) {
    final id = r.id.trim().toUpperCase();
    final st = statuses[id];
    if (st == null || st.message == null) continue;
    if (seen[id] == st.replyKey) continue;
    out.add(ReportReply(r, st));
  }
  return out;
}

/// 開發者回覆的檢查與已讀紀錄。
abstract final class ReportReplyService {
  static DateTime? _lastCheck;

  /// 兩次自動檢查的最短間隔（回到前景時不會每次都下載）。
  static const Duration minInterval = Duration(hours: 1);

  /// 下載狀態檔並回傳未讀回覆。[force] 為 false 時距上次檢查未滿
  /// [minInterval] 直接回空清單。沒有回報紀錄時不下載。
  static Future<List<ReportReply>> checkUnread({bool force = false}) async {
    final now = DateTime.now();
    final last = _lastCheck;
    if (!force && last != null && now.difference(last) < minInterval) {
      return const [];
    }
    _lastCheck = now;
    final records = await ReportHistory.load();
    if (records.isEmpty) return const [];
    final statuses = await ReportStatusService.load();
    return findUnreadReplies(records, statuses, await _loadSeen());
  }

  static Future<Map<String, String>> _loadSeen() async {
    try {
      final sp = await SharedPreferences.getInstance();
      final raw = sp.getString(_replySeenKey);
      if (raw == null) return {};
      final m = jsonDecode(raw);
      if (m is! Map) return {};
      return {
        for (final e in m.entries)
          if (e.key is String && e.value is String)
            e.key as String: e.value as String,
      };
    } catch (_) {
      return {};
    }
  }

  /// 標記為已讀：之後同一則回覆不再主動跳出。
  static Future<void> markSeen(String id, ReportStatus status) async {
    try {
      final seen = await _loadSeen();
      seen[id.trim().toUpperCase()] = status.replyKey;
      final sp = await SharedPreferences.getInstance();
      await sp.setString(_replySeenKey, jsonEncode(seen));
    } catch (e) {
      debugPrint('ReportReply: 寫入已讀失敗 ${e.runtimeType}');
    }
  }
}
