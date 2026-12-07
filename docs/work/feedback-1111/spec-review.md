### 規格審查報告

**1. 嚴重度：高**
* **位置**：`docs/work/feedback-1111/2-spec.md` T-1 與 `lib/services/playback_preparer.dart:108-129`
* **問題**：多分 P 影片續播會被本地快取綁架，違反 AC-12。在決定 `cid` 階段，本地快取會搶先賦值（`:116`），隨後啟動 playurl。若伺服器回傳的手機進度為另一分 P（`last_play_cid` 不同），規格卻因「cid 已決定」而直接拋棄伺服器進度，或造成 playurl 與 controller 集數錯亂。
* **建議**：未明確指定 cid 時，不應由本地快取提前鎖定；應先 await 或並行取得 `last_play_cid` 作為首選 cid 後，再請求對應分 P 的 playurl。

**2. 嚴重度：高**
* **位置**：`lib/screens/player/mixins/player_event_mixin.dart:184-198` 與 `player_focus_handler.dart:180`
* **問題**：快轉放開事件被阻擋，長按狀態無法結束。預覽快轉時 `KeyUpEvent` 在全域檢查（`:192, 196`）及 FocusHandler（`:180`）直接被 ignored，無法送達處理函式，導致 `seekHoldStart` 無法重設，違反 AC-8。
* **建議**：放寬全域與 FocusHandler 對 `isSeekPreviewMode` 下 `KeyUpEvent` 的攔截；並在確認或返回取消時一併清理按住狀態。

**3. 嚴重度：中**
* **位置**：規格 T-2 套用項目與 `card_preview_service.dart`、`prefetch_service.dart:240`
* **問題**：物件權責與方法名稱不符。規格指稱 `CardPreviewService._preResolveNeighbors`，但實際上該邏輯與 `_bgMax` 皆位於 `PrefetchService.preResolve`，CardPreviewService 無此成員。
* **建議**：規格更正為 `PrefetchService`，在 critical 時停止並略過 `preResolve`。

**4. 嚴重度：中**
* **位置**：規格 T-2「startMonitor」與 `lib/main.dart:68`
* **問題**：App 生命週期監聽遺漏。規格稱使用「既有 lifecycle observer」暫停計時器，但既有的 `_MemoryPressureObserver` 僅實作記憶體壓力，未實作生命週期。
* **建議**：補上 `didChangeAppLifecycleState` 實作以啟停輪詢計時器。

**5. 嚴重度：低**
* **位置**：`controls_overlay.dart:295-321`
* **問題**：若三個按鈕僅部分隱藏，硬編碼的 `SizedBox(width: 12)` 會殘留多餘間距。
* **建議**：按鈕改由動態 List 過濾後組合間距。
