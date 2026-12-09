import 'package:wakelock_plus/wakelock_plus.dart';

/// 播放頁的螢幕常亮計數。
///
/// 自動播下一部影片用 pushReplacement：新頁 initState 先開啟，舊頁 dispose 後執行；
/// 直接呼叫 `WakelockPlus.disable()` 會把新頁的常亮關掉，播放中就進入螢幕保護程式。
/// 改成計數，最後一個播放頁離開才關閉。
class ScreenAwake {
  ScreenAwake._();

  static int _count = 0;

  /// 目前持有常亮的播放頁數量（測試用）
  static int get count => _count;

  static void acquire() {
    _count++;
    WakelockPlus.enable();
  }

  static void release() {
    if (_count > 0) _count--;
    if (_count == 0) WakelockPlus.disable();
  }

  /// 回到前景時重新套用（部分電視從螢幕保護或待機回來後會清掉視窗旗標）
  static void reapply() {
    if (_count > 0) WakelockPlus.enable();
  }
}
