# PiliBTRTV 專案紀錄

最後更新：2026-11-08

本檔記錄專案介紹、新增功能與開發對話紀錄。每次對話結束或功能完成時更新。

## 1. 專案介紹

- **名稱**：PiliBTRTV
- **性質**：Android TV 版第三方 Bilibili 用戶端，基於 [BiliTV](https://github.com/Hyper-Beast/BiliTV)（Flutter）修改。
- **目標**：加上「線程撕裂者」（BTR）多 CDN 並行播放加速，邏輯與手機版 PiliBTR（`C:\presonal_project\bilibili_bata\PiliPlus`）相同。
- **Repo**：https://github.com/gordonpow/PiliBTRTV（`origin`），上游 BiliTV 為 `upstream`
- **技術**：Flutter 3.47.9、Dart、video_player（ExoPlayer）、shared_preferences、dio
- **applicationId**：`com.gordonpow.pilibtrtv`（可與原版 BiliTV 同時安裝）
- **本機路徑**：`C:\presonal_project\PiliBTRTV`

### 架構重點

| 模組 | 檔案 | 說明 |
|---|---|---|
| MPD 產生 | `lib/services/mpd_generator.dart` | BTR 開時把每個 Representation 的 `BaseURL` 換成本機代理 URL；代理失敗時寫回原始 URL 與 backupUrl |
| 播放代理 | `lib/services/btr/btr_proxy.dart` | `127.0.0.1` 隨機埠 HTTP 代理，把 ExoPlayer 的 Range 請求切塊，多節點並行下載後依序交回；來源快取 LRU（64） |
| 節點池 | `lib/services/btr/btr_cdn.dart` | 原始 URL + backupUrl + CDN 模式 host 替換；連續兩次 0 bytes 停用；依速度 ÷ 進行中請求數選節點 |
| 設定 | `lib/services/btr/btr_config.dart` | 播放加速、CDN 模式、自訂節點、執行緒數（存在 SharedPreferences，鍵前綴 `btr_`） |
| 設定頁 | `lib/screens/home/settings/tabs/btr_settings.dart` | 設定 → 線程撕裂者 |
| CDN 狀態 | `lib/screens/player/widgets/cdn_status_view.dart` | 播放器設定選單 → CDN 狀態，每秒更新 |

## 2. 新增功能

### 已發布（已 commit 並推送）

| Commit | 功能 |
|---|---|
| `f1afe82` | BTR 多 CDN 播放加速、設定分頁「線程撕裂者」、播放器 CDN 狀態、改名 PiliBTRTV 與新 applicationId、Gradle 9.1.0（規格：`docs/work/btr-playback/`） |

發布：v1.2.2-btr.1（2026-11-07）。尚未實機測試。

| `9c96830` | 所有 B站請求帶 buvid3（修正點影片「獲取影片資訊失敗」，HTTP 412）；圖示改為 PiliBTR、TV banner |
| `f9beb34` | 繁簡切換：介面改台灣繁體用語（s2twp），顯示時 ZhConvert（繁 s2tw／簡 tw2sp），語言設定與重新啟動 |
| `d176bb8` | GitHub 自動檢查更新與 App 內安裝（紅點、間隔、ABI 選檔） |
| `5d2c4e8`、`7acf7dd`、`c917280` | Cookie 加 b_nut、Referer 結尾斜線、未登入取 WBI 金鑰（修正搜尋 412／無結果）；轉換表 CRLF 造成字間空白；CDN 狀態暫停時仍顯示 |
| `16c63e2` | 未登入也能進入設定頁（登入按鈕開 QR 登入頁，返回鍵回設定） |
| `3e1c437` | 動態空白（mid／pub_ts 改為字串）、歷史紀錄一直轉圈（失敗時缺欄位）、登入後分頁重新載入 |
| `107303c` | 修正分區影片 API，新增番劇 (PGC) 播放支援與選集連播（規格：`docs/work/bangumi-region/`） |
| `adf063b` | 解碼器失敗自動改用 H.264（AVC）並寫入設定；錯誤報告預設焦點改為取消（規格：`docs/work/player-fixes/spec.md` A & C） |
| `b364a91` | Netflix 式左右鍵快退快進進度條與預覽卡片，連按加速與自動確認（規格：`docs/work/player-fixes/spec.md` B） |
| `5f21da3` | 番劇大會員集改播試看片段（durl）並顯示「此集為大會員專屬，目前僅提供試看」，試看結束不自動連播 |
| `e9ac2cd` | 模擬器測試報告與截圖（`docs/work/player-fixes/test-report.md`、`fix-report.md`） |
| （本次） | 開機動畫改為 PiliBTR 風格：粉紫光線匯聚後浮現圖示，無文字，2.4 秒（`tool/gen_splash.py` 產生） |
| `3a9ec8d` | 修正播放 -351：改用 `x/player/wbi/playurl` 並帶防風控參數，-351／-352 時重試一次 |
| `aa0a0a5` | 搜尋後關閉系統鍵盤，避免進影片時鍵盤殘留而當機（規格：`docs/work/search-crash-seek/`） |
| `baf859a` | 快退快進改為 Netflix 式縮圖列，停 400ms 後中間改為串流抽出的清晰畫面 |
| `2de58b7` | 閃退後詢問回報；錯誤報告改為手機網頁查看（複製、下載、預填 GitHub issue），移除上傳（規格：`docs/work/error-report-lan/`） |
| `82adf29` | 手機輔助登入（密碼、簡訊、Cookie，需同一個 Wi-Fi）；修正登入頁焦點（規格：`docs/work/phone-login/`） |
| `085029f` | 官方授權番劇（銀魂等）從歷史紀錄或一般入口開啟時改以番劇模式播放，修正「獲取影片資訊失敗」（規格：`docs/work/pgc-redirect-4k/`） |
| `88f6412` | 4K 低 FPS：MPD 只放選定串流；依硬體解碼器的解析度／幀率能力選編碼與畫質上限；手動選畫質無法硬解時改用可硬解畫質並提示 |
| `d71e072` | BTR 自動執行緒在碼率 ≥ 8 Mbps 時使用 16 個 |
| `7d9aca0` | UP主頁改為全螢幕頁面，新增主頁／動態／投稿分頁（規格：`docs/work/up-space-page/`） |
| `99a1742` | 修正 TV 掃碼登入 48007（改用 android_hd appkey），登入流程加 log |
| `edefb36` | 修正直播間載入失敗時閃退（null controller） |
| `4597637` | 點影片秒開（原生模式也接手暖機）與減少播放掉幀（#58、#59，btr.25） |
| `5f85055` | 登入在伺服器端失效時自動刷新或登出（#43，btr.24） |
| `c7f7090` | 設定頁左右切換選項改用次級選單彈窗（#44，btr.24） |
| `04091d2` | 直播改版：時移預覽、彈出式留言、自動重連、多線路（#45～#57，btr.24） |
| `2f0d008` | 一鍵回報問題，經 Google Apps Script 寄到開發者 Gmail（規格：`docs/work/report-to-gmail/`，部署：`docs/report-gmail/`） |

版本號：`lib/btr_version.dart` 為 `v1.2.2-btr.6`（pubspec `1.2.2+6`）。發布：v1.2.2-btr.2（2026-11-07，附 release APK 57.6MB）；v1.2.2-btr.3（2026-11-08，分 64 位元 arm64-v8a 21.3MB 與 32 位元 armeabi-v7a 19.2MB 兩個 APK）；v1.2.2-btr.4（2026-11-08，arm64-v8a 21.6MB、armeabi-v7a 19.5MB）；v1.2.2-btr.5（2026-11-08）；v1.2.2-btr.6（2026-11-09）。

### 已實作、尚未 commit

- 回報編號紀錄：送出成功後在 App 內保存最近 20 筆（編號、時間、類型），「設定 → 關於 → 回報紀錄」可查看。
- 播放器：控制欄隱藏時按 OK 顯示控制欄，新增播放／暫停按鈕（index 0）；自動升級畫質不再升到 HDR／杜比／8K；新增「播放畫面模式」（原生／相容）。
- 設定畫面焦點：移除分頁第一列 autofocus（避免搶走上方分類列焦點）、上鍵改為找正上方最近項目（找不到才回分類列）、退出登入按下鍵回到目前分類、Switch 不再單獨取得焦點、側邊欄向右回到目前分類。
- 觀看歷史：側邊欄焦點移到歷史、從歷史頁播放器返回時背景靜默重抓第一頁。
- 影片卡片焦點預覽：焦點停 1 秒後在卡片內靜音播放 480P AVC 預覽 10 秒（`CardPreviewService`），介面設定可關閉（預設開）；規格見 `docs/work/card-preview/`。
- 焦點暖機秒開：UGC 卡片預覽改用正式畫質播放器（`PlaybackPreparer`、`CardPreviewService` 暖機），按 OK 由播放頁接手；規格見 `docs/work/instant-play/`。
- 卡片預覽即時啟動：單次移動 0.15 秒後開始預覽與預載，長按或快速連按時等停住才只預覽最後一張（`NavSettle`）。
- 播放頁：控制列顯示時按下鍵開相關影片；新增「播放完畢後」（播完暫停／順序播放／單個循環／列表循環／自動連播）與「連播倒數」（預設 5 秒），倒數時右下角顯示待播卡片，OK 立即播、返回取消、下鍵看相關影片；規格見 `docs/work/preview-upnext/`。
- 觀看歷史頁分頁列右側新增「重新整理」按鈕（重新整理目前分頁）。
- 開播加速：`packages/video_player_android`（覆寫套件，起播緩衝 2.5 秒改 0.5 秒）；焦點停住時背景預先解析鄰近 4 張卡片（同排優先）；`BtrHostRanker` 啟動時測 CDN 主機延遲，開播單一連線與 prefetchHead 改用最快主機（失敗退回原網址）；`btrDio` 連線保留 90 秒。規格見 `docs/work/fast-start/`。
- 播放器導覽與手機回報（2026-11-10 實作中，規格見 `docs/work/player-nav-feedback/`）：
  - 播放完畢後的 5 種模式，並支援合集。
  - 控制列新增上一部、下一部按鈕。
  - 彈幕按鈕：短按開關，長按打開設定。
  - 相關影片改成底部橫排。
  - 用手機輸入回報問題／建議。

- 使用者回饋 2026-11-12（規格見 `docs/work/feedback-1112/`；以下 #43～#57 已在 btr.24 commit 並發布）：
  - #43 登入失效：啟動時檢查 nav，-101 時用 TV refresh_token 刷新，失敗則登出並提示「登入已失效，請重新登入」；`logout()` 清除大會員狀態。
  - #44 設定頁 7 個左右切換選項改用次級選單彈窗，左鍵一律跳側欄；刪除 `SettingDropdownRow`。
  - #45 彈幕設定面板（直播與一般影片）：左鍵退出，數值項目用次級選單選值。
  - #50 直播進度條：控制列上方顯示「● LIVE」、滿格進度條、「已開播 H:MM:SS」（get_info 的 live_time，北京時間），暫停時顯示「已暫停 · 按播放回到最新畫面」。
  - #49 直播改用 v2 `getRoomPlayInfo`（失敗退回 v1），線路為 v2 的多個 CDN host，畫質來自 `accept_qn`／`g_qn_desc`。BTR 評估：遠端片段只有 1 秒，暫不接。
  - #51 直播時移（規格見 `docs/work/live-timeshift/`）：設定 → 播放設定「直播時移」關閉／5／10／30 分鐘（低記憶體最多 5、critical 停用）。`LiveTimeshiftSession` 每 0.5 秒抓遠端 fmp4 m3u8，片段存到暫存目錄（每 4 個 1 秒片段合併），本機 loopback server 提供 live 清單；可倒退／快轉 10 秒、OK 回 LIVE、暫停後從原位置繼續。seek 走 `VideoPlayerPlatform.seekTo`（`controller.seekTo` 會被初始 duration 夾住）。
  - #46～#48 直播：控制列改為 播放/暫停、彈幕（長按開設定）、留言、畫質、線路、關注；自動重連（看門狗、退避、彈幕 socket 重連），移除重新整理；新增可開關的聊天列表。
  - #52 直播控制列按上鍵隱藏（時移開啟時先到進度條，再按上鍵隱藏）。
  - #53 直播留言新增彈出式樣式（預設，小氣泡從下方浮現、最多 6 則、8 秒淡出）；長按「留言」鈕開留言設定（顯示／樣式 彈出式・列表／位置 左側・右側），預設彈出式、左側。規格見 `docs/work/live-chat-popup/`。
  - #54 直播時移進度條不再是焦點選項；控制列隱藏時左右鍵進入預覽（同一般影片：暫停、10 秒一步、按住加速、1.5 秒或 OK 跳轉、返回／上下取消），縮圖由本機暫存片段串 init 後用 MediaMetadataRetriever 擷取（`LiveTimeshiftSession.previewFile`）。移除時移的「OK 回 LIVE」，改由預覽拉到最新位置。規格見 `docs/work/live-seek-preview/`。
  - #55 長按判定容忍模擬器鍵盤的按下／放開連發：放開後 150ms 才判短按，長按觸發後吞確認鍵直到安靜 200ms（直播與一般影片）。
  - #56 時移模式畫面卡住：停住偵測（8 秒未前進先跳最新、30 秒內再停重建播放器）；背景縮圖在穩定播放 10 秒後才開始、緩衝／停住／預覽時暫停。
  - #57 彈幕每 20 秒斷線：移除 `socket.pingInterval`（B 站不回 pong，dart:io 20 秒後以 1001 自行關閉）；認證後立即心跳、每 30 秒心跳、70 秒無封包才重連。

- #58 點影片秒開：原生模式也接手暖機播放器（4K／HDR／杜比／直式例外，`CardPreviewService.warmRejectReason`）；沒接手時沿用暖機與預載的 videoInfo／playurl（`takePlayUrl(consume: false)`、`prepare(seed:)`），續播進度與 playurl 並行；`PlayerRoute` 淡入 120ms。計時 log：`⏱ [E2E] open`、`PiliStartup firstFrame`。規格見 `docs/work/fast-open/`。
- #59 播放掉幀：位置更新改遞增 `positionTick`（ValueNotifier），只有狀態旗標改變才整頁 setState；彈幕改毫秒同步；RelatedStrip callback 穩定化；DanmakuOption 快取；新增 `FrameMonitor`（`⏱ [Jank]`）。

- #60 切換卡片瞬間掉幀（`a60a807`，btr.26）：`exoPlayer.release()` 在 Android 主執行緒同步等待解碼器釋放（模擬器實測 107–286ms，卡住 vsync）。`VideoPlayer.dispose()` 改為移除 listener、`stop()`，1 秒後再 `release()`（實測 1–12ms），`TextureVideoPlayer` 改在 `onPlayerReleased()` 釋放 surface。彈幕 XML 解壓與解析改用 `Isolate.run`。

### 待辦

- 執行中途的 -101（登入在使用中失效）尚未處理，只在啟動時檢查。

- 4K60 卡頓（Sony BRAVIA VH22，報告 2K4EBR、GCBB9P、BVESCZ、HXUSJ7）：
  - 換成 HEVC 4K60（`OMX.MTK.VIDEO.DECODER.HEVC`）後，掉幀一樣是 86–91%，「原生」和「相容」兩種模式都一樣；1080p60 是 0%。所以「AV1 解碼器太弱」的判斷不成立。
  - 目前最可能的原因：MTK 電視晶片在非隧道（non-tunneled）路徑上，4K60 的解碼輸出跟不上；官方 App 可能用了 tunneled playback。
  - 待確認：官方 App 播同一部影片時，是不是真的是 4K 60 幀。
  - 下一步：
    1. 效能紀錄加入解碼器的 `FEATURE_TunneledPlayback`、`getAchievableFrameRatesFor(3840x2160)`、`PerformancePoint`。
    2. 「原生」模式加入實驗性的 ExoPlayer tunneling 選項。

## 3. 對話紀錄

時間為台灣時間（UTC+8）。

### 2026-11-07：建立專案與 BTR 播放加速

| 請求 | 結果 |
|---|---|
| 以 BiliTV 為基底做 BTR 版本，介面邏輯同 PiliBTR，repo 為 gordonpow/PiliBTRTV | clone BiliTV、設定 remote；確認範圍：播放加速 + 設定 + CDN 狀態面板、改名與新 applicationId、commit 並 push |
| 寫需求與規格 | `docs/work/btr-playback/1-requirements.md`、`2-spec.md`；agy 審查逾時，改由 Haiku 審查，採用 5 項修正 |
| 實作 | T-1 BTR 核心、T-2 設定分頁、T-3 CDN 狀態，各檔 analyze 無問題 |
| 建置與發布 | 全專案 `flutter analyze` 無問題；JDK 25 與 Gradle 8.14 不相容，wrapper 升到 9.1.0 後 `flutter build apk --release` 成功（63.2MB）；commit `f1afe82` 推送到 origin/main |
| 推到 GitHub、發 Release | 已推送；發布 Release `v1.2.2-btr.1`（附 APK，debug 金鑰簽署） |
| 怎麼看 agy 進度 | agy 用 `--print`，跑完才輸出；可用 `/tasks` 看背景工作 |

### 2026-11-07：繁簡切換（T-3）

| 請求 | 結果 |
|---|---|
| 實作 T-3 繁簡切換 | 80 個檔案以 OpenCC s2twp 轉為繁體，伺服器比對點保留簡體；新增 ZhConvert、zh_text、語言設定與重啟；`flutter analyze` 無問題 |

### 2026-11-07：修正無法播放、繁簡切換、自動更新、圖示、模擬器

| 請求 | 結果 |
|---|---|
| 點影片顯示獲取影片資訊失敗；加繁簡切換（規則同 PiliBTR，繁體用台灣用語）；加自動更新（邏輯同 PiliBTR）；圖示改與 PiliBTR 相似；能否用模擬器測試 | 根因為缺 buvid3（412）；另找到搜尋需 b_nut、Referer 結尾斜線、未登入 nav 回 -101 仍有 WBI 金鑰。完成繁簡切換、GitHub 自動更新、圖示與 banner。建立 Android TV API 36 模擬器並實測（截圖：`docs/work/zh-update-icon/screens/`） |
| 未登入也能進設定 | 設定頁一律顯示，未登入時顯示「登入」按鈕開 QR 頁 |

### 2026-11-07：登入後問題與開機動畫

| 請求 | 結果 |
|---|---|
| 模擬器點擊沒反應 | TV App 只回應遙控器按鍵；AVD 設 `hw.keyboard=yes` 後可用方向鍵、Enter、Esc 操作 |
| 動態顯示暫無動態、歷史紀錄一直轉圈、直播關注一開始空白 | 分別修正（見 `3e1c437`），模擬器確認動態與歷史正常 |
| 開機動畫換成自己風格、不要有字 | 重新製作 `assets/icons/startup.mp4`（1920x1080、30fps、246 KB），模擬器確認播放 |

### 2026-11-07：搜尋支援系統鍵盤

| 請求 | 結果 |
|---|---|
| 搜尋同時支援內建鍵盤與電視系統鍵盤（IME）以輸入中文；修正鍵盤區底部溢位 | 搜尋框可用 D-pad 聚焦，按確認鍵開啟系統鍵盤（隱藏 TextField 與 `_searchText` 雙向同步，組字中不回寫）；返回鍵先關鍵盤並以 `SearchImeBackGuard` 避免 HomeScreen 同時處理；按鍵格改為依高度自適應；`flutter analyze` 無問題 |
| 發布 | GitHub Release `v1.2.2-btr.2`（含搜尋系統鍵盤 `29591a3`、卡片溢出與標題實體 `a535085`） |

### 2026-11-08：去識別化錯誤報告上傳

| 請求 | 結果 |
|---|---|
| 登入失敗時可一鍵上傳去除個人資訊的錯誤報告 | 新增 `LogService`（覆寫 `debugPrint`、捕捉未處理例外、寫入 `logs/app.log` 並輪替）、`sanitizeLogLine` 去識別化、`ErrorReportService`（dpaste.com → paste.rs）、確認／預覽／結果對話框；入口在登入頁與「設定 → 關於軟體」；規格見 `docs/work/error-report/spec.md`；單元測試 `test/log_sanitize_test.dart` |

### 2026-11-08：分區修正、番劇播放、解碼回退與 Netflix 式快退快進

| 請求 | 結果 |
|---|---|
| 修正分區影片、支援番劇播放 | 分區改用新 API（`region/feed/rcmd`）並修正 ID；新增 PGC 番劇索引與季資訊，播放器支援番劇集數解析、連播、進度上報與試看/地區限制處理；commit `107303c` |
| 解碼失敗自動改用 H.264、錯誤報告預設取消 | 偵測 MediaCodec/Decoder 錯誤自動降級 AVC 並寫入設定記錄；AVC 也失敗才顯示錯誤；錯誤報告對話框預設焦點改至「取消」；commit `adf063b` |
| Netflix 式快退快進與預覽卡片 | 控制列隱藏時左右鍵喚出底部進度條與上方預覽卡片（雪碧圖縮圖/時間）；連按加速（10s/30s/60s）；1.5 秒無操作或按確認鍵跳轉，返回鍵取消；commit `b364a91` |
| 建置與安裝驗證 | `flutter build apk --debug` 成功，以 adb 安裝至 `emulator-5554` 成功 |
| 番劇大會員集無法切換 | 改播試看片段並顯示提示；commit `5f21da3`，模擬器驗證 PASS（`e9ac2cd`） |
| 確認進度並發布 64／32 位元版本 | 確認工作皆已 commit；`flutter analyze` 無問題、`flutter test` 8 項通過；版本升至 `v1.2.2-btr.3`，以 `--split-per-abi` 建置 arm64-v8a 與 armeabi-v7a release APK，發布 GitHub Release `v1.2.2-btr.3`（App 內更新會依裝置 ABI 選檔） |
| 搜尋後點影片容易當機（鍵盤殘留）、閃退時詢問上傳錯誤報告、快退快進改成 Netflix 式縮圖列 | agy 調查：B 站雪碧圖最大 160x90；使用者選混合式（停 400ms 後換成從 480P AVC 串流抽出的畫面）。agy 規格審查 5 條、diff 審查 5 條皆採用；`flutter analyze` 無問題、15 項測試通過、debug APK 建置成功；功能待實機測試 |
| 內建 VPN 是否更好 | 說明 VPN 不會加速，只能解地區限制；使用者決定先不做 |
| 看影片出現 -351、錯誤報告上傳 HTTP 400、增加登入方式（同 PiliBTR） | -351 改用 wbi/playurl 與防風控參數；上傳加 bytebin 備援與詳細錯誤；使用者選手機輔助登入、同意新增 `encrypt` 與區網 HTTP 風險；Explore 整理 PiliPlus 登入流程、Sonnet 審查規格 13 條全採用、Sonnet 實作；畫面註明需同一個 Wi-Fi。`flutter analyze` 無問題、22 項測試通過、debug APK 建置成功；未實機測試 |
| 模擬器上錯誤報告仍上傳失敗 | 三個貼文服務都擋 App；使用者選「手機開網頁複製」，Sonnet 實作，26 項測試通過，已裝到模擬器 |
| 關閉上傳或改推 GitHub issue | 不在 App 內放 GitHub token（可被拆出濫用）；移除上傳，手機報告網頁加「在 GitHub 回報」開啟預填的 issue（先複製完整報告，log 過長時截斷）；已裝到模擬器 |
| 請自己在模擬器驗證報告網頁 | 用 adb 操作驗證：發現並修正兩個 bug——登入頁按右鍵焦點進不去（`LoginTab.focusFirstCategory` 未處理登入頁，新增 `LoginViewState.focusDefault`）、報告網頁 JS 字串含實際換行導致整個 script 語法錯誤（改用 `NL`）。驗證：`/report` 200、錯誤代碼 403、`no-store`／`no-referrer`、實際網頁 JS 通過 `node --check`、報告 318 行不含 Cookie／token、GitHub issue 網址 6942 字元並正確截斷；手機登入頁 JS 語法也通過 |
| 按「在 GitHub 回報」出現 GitHub「Whoops, something went wrong!」 | 網址太長：curl 實測 GitHub issues/new 約 7000 字元以上回 500、更長回 414，登入後 Cookie 也占請求標頭；上限從 7000 降為 3500，實際報告產生 3434 字元網址，GitHub 回 302 正常 |
| commit 並發布 64／32 位元版本 | 分 5 個功能 commit、版本升至 `v1.2.2-btr.4`；`flutter analyze` 無問題、26 項測試通過；`--split-per-abi` 建置並發布 GitHub Release `v1.2.2-btr.4` |
| 官方授權影片（銀魂）「獲取影片資訊失敗」、4K 很卡 | curl 確認銀魂 view API 回 `redirect_url` 指向番劇、`season?ep_id=` 可查季；原因為歷史紀錄未處理 `business=='pgc'`、UGC 路徑未轉向。使用者選兩種卡頓原因都修、大會員升級上限為裝置可硬解畫質。Sonnet 審查規格 8 條（採用 6 條半），兩個 Sonnet 平行實作；`flutter analyze` 無問題、10 項新測試通過、release APK 建置成功 |
| 4K 卡頓是 FPS 很低，官方 App 很順（Sony BRAVIA 4K VH22、Android TV 12）；先補手動選 4K 的處理再發布 | 找到根因：MPD 把所有畫質與編碼的串流交給 ExoPlayer 自行選軌，可能選到無法硬解的 4K 而改用軟體解碼；改為只放選定串流（T-6），手動選畫質無法硬解時改用可硬解畫質並提示（T-7，Sonnet）。先前被使用者拒絕的 `git stash` 其實已執行，從 stash 還原並重新套用 T-6／T-7，無資料遺失。`flutter analyze` 無問題、36 項測試通過；分 5 個 commit，發布 `v1.2.2-btr.5`；未實機測試 |
| UP主主頁改成首頁那種格狀卡片（2026-11-09） | 使用者選全螢幕新頁面、加上粉絲數與投稿數；curl 確認 `x/web-interface/card` 不需登入。Sonnet 審查規格 10 條（9 條半採用），Sonnet 實作；`flutter analyze` 無問題、36 項測試通過；debug APK 已裝到 Android TV API 36 模擬器，待使用者驗證、未 commit |
| 第一次進入 UP主頁載入失敗、UP主要有主頁／動態／投稿（同 PiliBTR） | 失敗原因為 `arc/search` 缺少防風控參數（-352），補上 PiliPlus 的參數並在 -351／-352 時重試一次。Explore 整理 PiliPlus 會員頁：以 App API `x/v2/space` 驅動，curl 確認未登入可用；使用者選動態只顯示影片、投稿含影片與合集／系列、主頁顯示影片類區塊。Sonnet 審查規格 10 條（採用 9 條半），Sonnet 實作；`flutter analyze` 無問題、43 項測試通過；已裝到 TV 模擬器 `emulator-5556`，待驗證、未 commit |
| 使用者無法登入（附 TV 掃碼與手機登入截圖） | TV 掃碼顯示 48007；原因為 TV appkey（雲視聽小電視）拒絕部分帳號，PiliBTR 用 android_hd appkey，curl 實測可產生 QR 與輪詢。Sonnet 修正並為登入流程加上 log；手機登入失敗原因無紀錄，待使用者用新版重試後回報。`flutter analyze` 無問題、43 項測試通過；未 commit |
| 4K 卡頓使用者的 log（Sony BRAVIA VH22，btr.5）、改用 Gmail 回報 | log 顯示已依解碼能力升到 120／125，低 FPS 應非編碼選擇問題，待使用者做「關閉播放加速」「關閉彈幕」對照測試；log 另有直播閃退（`live_player_screen.dart:814` null），已修正。使用者選 Google Apps Script 寄 Gmail；Sonnet 審查規格 8 條全採用、Sonnet 實作；使用者部署腳本，curl 測試回 `ok`。`flutter analyze` 無問題、52 項測試通過 |
| 先發布 | 分 6 個 commit（排除 6 個只有格式變動的檔案與 `log/` 使用者截圖），發布 `v1.2.2-btr.6`；一鍵回報、UP主頁面未經完整實機驗證 |
| 改收件信箱方式、確認網址相同、增加回報編號紀錄、32 位元能否跑 4K | 說明改 Apps Script 的 `TO` 並以「管理部署作業→新版本」更新（網址不變）；確認網址與 App 內相同。使用者選 App 內紀錄，Sonnet 實作；`flutter analyze` 無問題、54 項測試通過，已裝到模擬器，未 commit。說明 32 位元本身不限制 4K，Sony 使用者的低 FPS 待對照測試 |
| 使用者回報：OK 鍵叫不出選項、介面不直觀、設定選不到上方 BAR、4K FPS 低且色彩偏淡 | Explore 找出 OK 只切換播放、設定分頁 autofocus 搶焦點；使用者選不自動升 HDR＋新增播放畫面模式，介面直觀待使用者說明。兩個 Sonnet 平行實作；發現控制欄沒有播放鍵，退回加上播放／暫停按鈕。`flutter analyze` 無問題、54 項測試通過，已裝到模擬器；另提出手機補充說明（Apps Script 表單）待使用者確認 |
| 開模擬器；OK 鍵仍直接暫停 | 開啟 `Android_TV_API36`；模擬器上是舊版，裝最新 debug APK（已含 OK 叫出控制列） |
| 觀看歷史不顯示最新 | 側邊欄焦點切換只換分頁不重抓；加 `refreshSilently()`，焦點到歷史與從播放器返回時背景更新。`flutter analyze` 無問題，已裝到模擬器 |
| 設定頁上鍵跳到分類列、退出登入下鍵跳到介面設定 | 上鍵改為自己找正上方最近項目；退出登入下鍵回到目前分類。`flutter analyze` 無問題，已裝到模擬器 |
| 影片卡片焦點預覽 | 使用者選全部卡片、停 1 秒播 10 秒、靜音、介面設定開關預設開。Explore 探索、Sonnet 審查規格 12 條全採用、Sonnet 實作；`flutter analyze` 無問題、54 項測試通過。模擬器確認預覽播放、預覽中按 OK 進播放頁正常（1080P H.265）；有一支影片預覽遇 CDN 回 567，靜默保持封面。未 commit |
| 焦點 0.3 秒預載、首頁分區往下只有兩列、歷史頁加我的收藏與稍後再看 | 使用者選預載 API＋開頭 2MB、收藏先選收藏夾、三個分頁。首頁根因為 grid builder 中呼叫會 setState 的 `_loadMore`（build 期間 setState），改為卡片 onFocus 觸發並修正失敗還原。Sonnet 審查規格 10 條全採用，三個 Sonnet 平行實作（`PrefetchService`、`PlayParams`、`BtrProxy.prefetchHead`；`TvTabBar`、`fav_view`、`watch_later_view`、`fav_api`）。`flutter analyze` 無問題、57 項測試通過；模擬器 log 確認 playurl、彈幕、預覽命中預載並正常播放 1080P。待使用者測試、未 commit |
| 直播的我的關注與推薦混在一起、個人與設定混在一起、個人資料太少、側邊欄加設定且設定可搜尋 | 使用者選關注獨立成側邊欄、個人頁含基本資料／關注粉絲／我的投稿／登入登出、設定頁搜尋設定項目、設定放最下。側邊欄改為搜尋、首頁、動態、歷史、直播、關注、個人、設定；新增 `FollowLiveTab`、`LiveRoomGrid`、`ProfileTab`、`FollowingsScreen`、`UserApi`、設定索引與搜尋（繁簡共用 `ZhConvert` 正規化）；刪除 `login_tab.dart`。Sonnet 審查規格 12 條全採用，三個 Sonnet 平行實作。`flutter analyze` 無問題、66 項測試通過，已裝到模擬器；待使用者測試、未 commit |
| 關注放回直播頁、齒輪像太陽、直播與歷史互換；沒有預覽；往下一排就補新影片；預載後仍轉圈 | 側邊欄改為搜尋、首頁、動態、直播、歷史、個人、設定，關注為直播頁第一個分類並以分隔線隔開，齒輪重畫（Sonnet）。預覽失敗根因為直連 CDN 回 HTTP 567，改走 BtrProxy；首頁剩不到 3 列就載入；開頭 2MB 改為先直接向原始網址抓（多節點遇連不上的節點要 10 秒以上）；開播前改顯示封面＋角落小轉圈；加 `⏱ [Startup]` 計時 log；側邊欄背景撐滿高度。模擬器自測：預覽出現、往下 8 列持續載入、直播頁分類正確、預載命中後開播 3.3 秒（原 5.4 秒，模擬器網路慢）。`flutter analyze` 無問題、66 項測試通過；未 commit |
| 繼續未完成工作；卡片預覽 1 秒太久要馬上預覽但長按不能每張都預覽；播放中再按下鍵看相關影片；播完倒數 5 秒連播（秒數與模式可調，同 PiliBTR），顯示待播卡片，往下看相關影片停止倒數 | 未完成的是焦點暖機秒開（已實作、analyze 無問題）。新需求寫入 `docs/work/preview-upnext/`；模式沿用 PiliBTR 的 PlayRepeat 五種，倒數秒數 0/3/5/10/15。Sonnet 審查規格 11 條全採用，兩個 Sonnet 平行實作（`NavSettle`＋卡片計時；播放頁倒數、`UpNextCard`、設定）。`flutter analyze` 無問題、66 項測試通過、debug APK 建置成功；模擬器未開啟未安裝，待使用者測試、未 commit |
| 新增觀看紀錄刷新按鈕 | 歷史頁分頁列右側加「重新整理」按鈕，OK 重新整理目前分頁（歷史／收藏／稍後再看）；`flutter analyze` 無問題 |
| 從點選影片到開始播放要約 0.5 秒；預覽要等很久才開始 | 模擬器實測：暖機就緒後按 OK 0.135 秒；移過去馬上按 OK 2.8～3.6 秒（videoInfo＋playurl 約 0.65 秒、播放器 initialize 1.5～2.6 秒）。使用者選兩項都做：覆寫 `video_player_android` 起播緩衝 0.5 秒、鄰近卡片預先解析（Sonnet）。之後發現主因為 B 站給的 `mirrorcosov` 主機 TLS 0.6～2 秒（`mirroraliov` 0.13 秒），新增 `BtrHostRanker` 選最快主機並保留連線（Sonnet）。改善後馬上按 OK 約 2.1 秒（initialize 約 1.1 秒）；同排鄰居優先預先解析後，模擬器網路斷線未能再量。`flutter analyze` 無問題、66 項測試通過；未 commit |
| 推新版並打包專案 ZIP 到另一台電腦修改 | 排除 4 個只有格式變動的檔案與 `log/`、`img/` 截圖，分 6 個功能 commit（`87620f2` 側邊欄／個人頁／設定搜尋、`67cbdca` 歷史頁收藏與重新整理、`290e721` 卡片預覽與暖機秒開、`f3fc6d5` 播完倒數連播、`a466c21` 開播加速、`98c838b` 回報紀錄），版本升至 `v1.2.2-btr.7` 並發布；搬移包見 `C:\presonal_project\PiliBTRTV_transfer_20261109.zip` |

### 2026-11-09：新電腦還原專案

| 請求 | 結果 |
|---|---|
| 配置專案並開啟模擬器 | 專案從搬移包複製到 `C:\presonal_project\PiliBTRTV`（原路徑，對話紀錄可 `/resume`）；`C:\flutter` 由 3.32.0 切到 3.47.9；`flutter config --android-sdk` 後 `flutter pub get` 成功並產生 `android/local.properties`；開啟模擬器 `Pixel_9_Pro_XL`（Android 16） |
| 模擬器上沒看到 App | 前次只開模擬器未安裝；`flutter build apk --debug` 成功（約 6 分鐘），裝到 `Pixel_9_Pro_XL` 並啟動，開機動畫正常。這台沒有 TV 模擬器 `Android_TV_API36` |
| 建一台 Android TV 模擬器，方向鍵要能控制 | 下載 `system-images;android-36;android-tv;x86_64`，建立 `Android_TV_API36`（`tv_1080p`、`hw.dPad=yes`、`hw.keyboard=yes`、4GB RAM）。sdkmanager 需 JDK 17 以上：系統 `JAVA_HOME` 無效、Android Studio `jbr` 損壞，改用 `C:\Program Files\Java\jdk-23`。裝入 debug APK，adb 送兩次 DPAD_DOWN，側邊欄由首頁移到直播，方向鍵可用 |
| 手機登入的手機端網頁打不開 | 模擬器 IP 為 NAT 內的 `10.0.2.15`，手機連不到，實機電視不受影響，不改程式。`adb forward tcp:3321 tcp:3322` 後本機 `/login` 回 403（缺 token，表示服務正常）；區網中繼（電腦 `10.16.32.67:3322`）被權限擋下，交由使用者自行執行 |
| 手機用 USB 網路共用給電腦；手機開網址出現 ERR_TOO_MANY_RETRIES | 區網中繼（只綁 `10.16.32.67`）電腦端測試 200，但手機連線沒到電腦：手機 App 流量走行動網路 `rmnet_data7`，不經 USB 共用介面。改開手機 USB 偵錯，`adb -s R5CY136L62J reverse tcp:3322 tcp:3321`，手機開 `http://127.0.0.1:3322/login?t=...`，手機端 curl 回 403（缺 token，連線正常）；已停止區網中繼 |
| 分析無法登入的使用者 log（report-EKAKJQ，btr.6，SPPL Google TV） | TV 掃碼與簡訊登入都回 48007；btr.6 已改用 android_hd appkey 仍被擋，判斷為 B 站依帳號限制 App 登入。說明 Cookie 登入作法 |
| Cookie 頁加入只用手機的逐步圖文教學；iPhone 改用網頁版掃碼 | iPhone Safari 擴充功能讀不到 HttpOnly 的 SESSDATA。需求與規格見 `docs/work/cookie-guide-webqr/`（Sonnet 規格審查 11 條，採用 9 條）。已實作：網頁版掃碼 API 與 Cookie 解析（T-1）、電視登入頁 TV／網頁版切換與 48007 提示（T-2，第一次子代理回報完成但未寫入檔案，重做後確認）、手機登入代碼首次開啟後延長到 45 分鐘與教學圖片路由（T-4a）。使用者決定先暫停 Cookie 圖文教學，先讓 48007 使用者測試網頁版掃碼。`flutter analyze` 無問題、77 項測試通過；未 commit |
| 使用者回報當機（report-8S73RW，btr.6，自稱 Pixel 3、Android 12、32 位元） | `PlatformViewExoPlayerEventListener.sendInitialized` 對 `getVideoFormat()` 做 `requireNonNull`，裝置解不了影片軌只播聲音時為 null 而閃退。精簡流程修正：null 時改用 VideoSize 回報、旋轉角度異常不修正。「無畫面時改用 H.264 重播」未做 |
| 登入頁按鈕列：回報問題按左鍵跳過重新整理；最左按鈕按左鍵跳到設定而非個人 | 原因為 `focusInDirection` 幾何搜尋選錯目標（含高度相近的側邊欄設定圖示）。每顆按鈕獨立 FocusNode，左右鍵依順序移動，最左按左鍵回 `sidebarFocusNode`（個人），上下鍵與最右按右鍵停留（Sonnet）。`flutter analyze` 無問題、77 項測試通過，已裝到 TV 模擬器，待使用者測試 |
| 網頁版掃碼確認後顯示「Cookie 解析失敗：缺少 SESSDATA、bili_jct、DedeUserID（0）」 | poll 回 `data.code 0` 但 `data.url` 不含 Cookie，推測只由 `Set-Cookie` 下發。輪詢改用 `dart:io` HttpClient，先取 `response.cookies`、缺的再從 url 補；失敗 log 只記欄位名稱與 Set-Cookie 名稱（Sonnet）。`flutter analyze` 無問題、81 項測試通過，已裝到 TV 模擬器，待使用者重測 |
| 開播前載入圈圈放在畫面正中間 | `video_layer.dart` 封面上的轉圈由右下角改為置中，加半透明黑色圓底。`flutter analyze` 無問題，已裝到 TV 模擬器 |
| 推送、建 issue、commit 並發布 | 使用者選合併發布 btr.8（btr.7 未曾推送與發布）；winget 安裝 GitHub CLI 2.103.3、使用者授權登入。建 issue #1（48007 無法登入）、#2（播放閃退）、#3（登入頁焦點）；第一次誤建在上游 Hyper-Beast/BiliTV（#45～#47，因 `upstream` 遠端），已改為「誤建，請忽略」並關閉，`gh repo set-default gordonpow/PiliBTRTV`。分 5 個 commit（排除 4 個只有格式變動的檔案、`img/`、`docs/work/search-crash-seek/` 未追蹤檔），版本升至 `v1.2.2-btr.8`，`--split-per-abi` 建置並發布 GitHub Release；`flutter analyze` 無問題、81 項測試通過 |
| 在使用者的回報紀錄標註已解決 | 使用者選三種狀態（已解決／處理中／無法重現）、只在回報紀錄顯示。repo 根目錄 `report_status.json` 記錄編號、狀態、說明，App 開回報紀錄時下載（URL 加時間戳、404 清快取、壞內容不覆蓋快取、可用 `REPORT_STATUS_URL` 覆寫）。Haiku 規格審查 8 條全採用，Sonnet 實作；`flutter analyze` 無問題、95 項測試通過。TV 模擬器以本機狀態檔與注入的測試紀錄確認：8S73RW、EKAKJQ 顯示綠色「已解決」與說明，未列入的編號無標籤；測試資料已清除。未 commit |
| 從側邊欄個人按右鍵應落在「改用網頁版掃碼」而非「回報問題」 | `login_view.dart` 一般狀態的預設焦點改為按鈕列最左邊的切換按鈕（QR 失敗時仍為「重新產生 QR Code」）。第一次 Edit 因檔案已變動未寫入，發現後重改並重新建置；`flutter analyze` 無問題，已裝到 TV 模擬器 |
| commit 並發布 btr.9 | 建 issue #4（側邊欄進登入頁焦點），分 4 個 commit（回報狀態、焦點修正、文件、版本號），推送 `report_status.json`（8S73RW、EKAKJQ 標為已解決），版本升至 `v1.2.2-btr.9`，`--split-per-abi` 建置並發布 GitHub Release |
| 使用者更新顯示「未安裝應用程式」 | apksigner 比對：btr.6 簽章 SHA-256 `17fcf8ed…`、btr.8／btr.9 為 `1e2d03e1…`（新電腦的 debug.keystore，搬移包未包含）。使用者從舊電腦取回金鑰，指紋相符；複製到 `C:\Users\abcz0\.android\pilibtrtv_release.keystore`，`android/key.properties`（gitignore）指定，`build.gradle.kts` 有此檔時 debug／release 都用它簽署。重新建置 btr.9 並以 `--clobber` 取代 Release 附檔，下載回驗證簽章為 `17fcf8ed…`；btr.8、btr.9 說明加註；issue #5 |
| 2026-11-10 還是無法登入，寫 Cookie 詳細教學；報告 D2MQH4；32 位元 4K 低 FPS | D2MQH4：TV 掃碼、簡訊、網頁版掃碼全部 48007。Cookie 分頁加 16 步圖文教學（Firefox＋Cookie-Editor，複製後切回原瀏覽器貼上），模擬器實拍、遮蔽、轉 WebP（`assets/login_guide/01～16.webp`）；使用者在模擬器登入後實測 Header String 貼上登入成功；圖片路由 200／錯誤代碼 403／不存在 404 已驗證。測試資料已清除。4K 低 FPS 待使用者回報測試結果（未 commit） |
| 2026-11-10 加播放診斷記錄；用借來的帳號測 4K 掉幀並修復 | 新增 `[Stream]`（選定串流）、`[Stats]`（每 10 秒解碼器與掉幀，`PlayerStats.java` AnalyticsListener 經 codec channel 讀取）、報告加畫面模式。模擬器 4K60 每 10 秒掉 140～180 幀：`canHwDecode` 的 `areSizeAndRateSupported` 高估，解碼器 performance point 只到 4K30；改用 performance point／實測幀率判斷，同影片改選 1080p 後不再掉幀。詳見 `docs/work/playback-diag/spec.md`（未 commit） |
| 2026-11-10 3322 埠被佔用時影片全部無法播放 | 手機測試時 3322 被 adb reverse 佔用，LocalServer 啟動失敗，播放器連不到本機 MPD（`Source error`）。`LocalServer.start` 改為 3322～3331 依序嘗試、都失敗由系統分配，`port` 改為實際埠。手機實測：3322 被佔用時改用 3323，4K AV1 正常播放 0 掉幀（未 commit）。另：借用帳號轉移到手機測試（S25 系列 4K60 AV1 硬解 0 掉幀）；Sony 使用者改 HEVC 仍卡，待 btr.10 診斷報告 |
| 2026-11-10 優化效能：先做卡頓自動降畫質、32 位元略過 BTR，並把效能 log 記到最詳細 | 規格見 `docs/work/playback-diag/spec-2.md`。每 10 秒算掉幀率，連續 20 秒超過 15% 自動降一級畫質（每部影片最多 2 次，手動選過畫質後不再降），播放設定新增「卡頓時自動降畫質」（預設開）；32 位元裝置播 4K 不走 BTR 多執行緒；錯誤報告新增「播放效能」一節（`perf_log.dart`、`playback_perf.dart`，最多 200 行，含裝置、螢幕、串流、每 10 秒統計與事件）。TV 模擬器實測：4K60 掉幀 48%／43% 降到 1080p60，再降到 1080p30（16.7%，已達上限）。獨立審查 8 項中低問題已修，113 項測試通過。32 位元略過 BTR 無法在模擬器觸發，待 Sony 使用者報告。觀察：「原生」模式下 1080p60 也只顯示約每秒 9 格，瓶頸可能在影片疊進 Flutter 畫面，「相容」模式畫面停住的問題值得接著查（未 commit） |
| 2026-11-10 影片選項加入收藏、觀看紀錄多選 | 卡片長按選單可選收藏夾、播放器設定面板加「收藏」；觀看紀錄多選可刪除、加入收藏、加入稍後再看（`fav_utils.dart`、`video_action_dialogs.dart`，規格見 `docs/work/fav-multiselect/`）。TV 模擬器以借用帳號驗證 AC-1～7、9 通過（AC-8 未登入情境為免登出而跳過）；遙控器長按以 `input keyevent --duration 900 23` 補驗可跳出選單（`--longpress` 會被判成短按）。測試產生的收藏、觀看紀錄已還原；稍後再看多出「來東京，拍到了些怪東西」一筆，App 無移除功能，需在 B 站手動移除 |
| 2026-11-10 做完驗證完直接推上去（btr.10） | 驗證途中電腦換了網路，TV 模擬器斷網；凌晨約 03:30 冷開機重啟 `Android_TV_API36`（未清資料，借用帳號仍登入）。04:28 對話因 context 滿自動壓縮後停住，之後關機，收藏／多選驗證、commit、推送、發布 btr.10 都**未完成**。對話紀錄當時也未寫入本檔，10:44 補記 |
| 2026-11-10 昨晚做到哪裡、為何沒有對話紀錄；接著做並驗證 | 從對話檔補記上列紀錄。重開 TV 模擬器（冷開機，借用帳號仍登入，網路正常）；`flutter analyze` 無問題、113 項測試通過；Sonnet 子代理完成收藏／多選驗證。遙控器長按以 `--duration` 補驗通過。分 6 個 commit（57c1ada～1fb743f，排除 5 個只有格式變動的檔案）並推送；`--split-per-abi` 建置，簽章 `17fcf8ed…`、versionCode 1014／2014，x86_64 版裝到 TV 模擬器開啟正常；發布 GitHub Release v1.2.2-btr.10 |
| 2026-11-10 稍後再看與收藏加上移除功能 | 規格見 `docs/work/remove-saved/2-spec.md`（精簡版）。「稍後再看」分頁長按出現「從稍後再看移除」（`/x/v2/history/toview/del`），「我的收藏」分頁長按出現「從此收藏夾移除」（`dealFavorite` delIds），移除後焦點落在下一張、清單空時回到分頁列／收藏夾列，收藏夾數量同步減 1（Sonnet 實作）。`flutter analyze` 無問題、113 項測試通過。TV 模擬器以遙控器長按驗證：移除借用帳號中先前測試加入的稍後再看影片，重新整理後清單為空；「設計」收藏夾加入一部後移除，數量 2→1、焦點移到下一張 |
| 2026-11-10 推上去並發布 btr.11 | 版本升至 `v1.2.2-btr.11`（`1.2.2+15`），`--split-per-abi` 建置，簽章 `17fcf8ed…`、versionCode 1015／2015，推送並發布 GitHub Release v1.2.2-btr.11（移除稍後再看、從收藏夾移除） |

### 2026-11-10（下午）：播放器導覽、手機回報、4K60 診斷

- 請求：
  - 播完行為 5 種模式（含合集）。
  - 上一部／下一部按鈕。
  - 彈幕按鈕：短按開關、長按設定。
  - 底部相關影片可以展開。
  - 用手機打字回報問題／建議，「回報問題」改名為「回報問題/建議」。
- 4K 報告分析：
  - 2K4EBR、GCBB9P：AV1 4K60 掉幀約 90%。
  - BVESCZ、HXUSJ7：改成 HEVC 後一樣，「原生」和「相容」兩種模式都一樣；1080p60 是 0%。
  - 判斷是非隧道路徑撐不住 4K60。使用者確認官方 App 播同一部影片很順。
- 4K 處理：做了「記住此裝置 4K60 不順」、「隧道播放（實驗）」開關、解碼器能力診斷（`docs/work/4k-av1/`）。
- 驗證：
  - 播放器功能已在模擬器驗證，結果見 `docs/work/player-nav-feedback/3-verification.md`。
  - analyze、test（152 項）、三個 ABI 建置都通過。
- 控制列重排（使用者附截圖）：
  - 點讚、投幣、收藏直接放在右下角，收藏一鍵切換（不用再進一層選單）。
  - 在看人數與畫質移到右上角，刪除彈幕數。
  - 收藏實際按壓沒有在借用帳號上測試（權限系統阻擋），待使用者確認。
- 發布 v1.2.2-btr.12：
  - commit：36f8ba0（手機回報）、89cb8d2（播放器與 4K60）、d4feaa8（版本），加上 docs commit。
  - APK 簽章 17fcf8ed…，versionCode 2016／1016。
  - 發布說明在 `docs/work/player-nav-feedback/release-notes-btr.12.md`。
- 備註：agy CLI 在這台電腦上沒有安裝，所以沒有詢問 agy。

### 2026-11-10（晚上）：4K 卡頓 log 與直式影片綠塊
- 分析 Sony BRAVIA VH22 的 4K 卡頓報告（report-FHEQR9、report-VYVM2X）：
  - 隧道模式播 HEVC 4K60 約 60fps 不掉幀；一般模式（textureView／隧道關）掉幀 42–86%。
  - 卡的那幾次都是按 OK 接手卡片預覽的暖機播放器；暖機強制 textureView，所以隧道不會生效。
  - qn=125 HDR 的長時間緩衝是網路瓶頸（32 位元裝置跳過 BTR，海外 CDN 約 16–20Mbps）。
- 使用者回報 Google TV Streamer 直式影片右側有綠塊（report-WC3UPC 的 log 沒涵蓋那次播放）。畫面上影像寬度剛好是框的 9/16，推測是 textureView 尺寸錯位，同樣來自暖機接手。
- 修正（尚未 commit、尚未實機驗證）：畫面模式為「原生」時不接手 textureView 暖機播放器，改用 platformView 重新準備；「相容」模式維持暖機秒開。改動在 `lib/screens/player/player_screen.dart`、`lib/screens/player/mixins/player_action_mixin.dart`。
- 模擬器測試前一律先靜音（使用者要求）。
- 修正 commit `6825538`（原生畫面模式不接手 textureView 暖機播放器）並推送。
- 發布 v1.2.2-btr.13：版本 commit `cf4ee75`（`1.2.2+17`），`--split-per-abi` 建置，簽章 `17fcf8ed…`、versionCode 2017／1017；GitHub Release 附 arm64-v8a（23.9MB）、armeabi-v7a（21.7MB）。發布說明在 `docs/work/player-nav-feedback/release-notes-btr.13.md`。未實機驗證，待 BRAVIA 使用者回報。
- 使用者要求移除「記住此裝置 4K 60 幀不順、之後從 1080P60 開始」與設定頁「重設 4K 60 幀偵測」：Sonnet 刪除 8 個檔案中的相關程式（保留播放中依掉幀自動降畫質）；`flutter analyze` 無問題、148 項測試通過。尚未 commit。
- 發布 v1.2.2-btr.14：commit `2992ca3`（移除 4K60 不順記錄）、`4196abb`（版本 `1.2.2+18`），簽章 `17fcf8ed…`、versionCode 2018／1018；GitHub Release 附 arm64-v8a、armeabi-v7a。發布說明在 `docs/work/player-nav-feedback/release-notes-btr.14.md`。未實機驗證。
- 分析 report-Y6WQM3（btr.14，BRAVIA）：全部進入隧道模式，HEVC 4K60 約 60fps；AV1 4K60 在隧道模式三次卡在緩衝（23–46 秒）。
- 修正 AV1 卡住（`docs/work/av1-tunnel-stall/`）：A＝隧道＋原生＋auto 編碼播 4K 高幀率時優先 HEVC；B＝原生 playWhenReady＋BUFFERING 持續 8 秒且已緩衝 ≥ 10 秒判定解碼卡住，依 AV1→HEVC→AVC 換編碼重載（不寫永久設定）。Sonnet 規格審查 8 條採用 7 條，Sonnet 實作；`flutter analyze` 無問題、164 項測試通過、原生 Java 編譯成功。尚未 commit、未實機驗證。
- 模擬器 App 內更新失敗：x86_64 版 versionCode 4015，Release 只有 ARM（2018），被判降版（INSTALL_FAILED_VERSION_DOWNGRADE）；改用 adb 裝 btr.14 x86_64（4018）。
- 模擬器手動選真彩 HDR 黑畫面：HEVC Main10 超出解碼能力 → 永久改用 AVC 且標籤錯誤。修正（`docs/work/hdr-fallback-direct-speed/`）：HDR／10-bit 失敗只降到較低非 HDR 畫質、不寫永久設定；畫質標籤用實際串流；非 HDR 螢幕隱藏 125／126；CDN 狀態直連時顯示直連速度與估計頻寬。
- 兩項（AV1 卡住、HDR）合併 diff 審查（Sonnet）5 條：#1～#4 與 #5 的彈幕索引、降畫質計數採用並修正；`isPreview` toast 未採用（影響小）。`flutter analyze` 無問題、171 項測試通過。尚未 commit、未實機驗證。
- 補修重載剛結束時新播放器出錯被略過的時序問題（finally 後再檢查一次 hasError）。
- 發布 v1.2.2-btr.15：commit `f7c55d8`（AV1 卡住、HDR 回退、畫質標籤）、`1b7126b`（直連網速）、`581469e`（規格）、`3dc53ba`（版本 `1.2.2+19`）；簽章 `17fcf8ed…`、versionCode 2019／1019；GitHub Release 附 arm64-v8a、armeabi-v7a。發布說明在 `docs/work/av1-tunnel-stall/release-notes-btr.15.md`。未實機驗證，待 BRAVIA 使用者回報。
- 使用者回報：側邊欄「觀看歷史」按右鍵焦點落在中間卡片。修正：比照直播／個人頁，按右鍵呼叫 `HistoryTabState.focusFirstItem()`，落在目前分頁第一個項目。
- 使用者回報：搜尋一次後無法直接再搜尋，要按返回。修正：結果頁上方關鍵字改為可聚焦搜尋框（排序列按上、按確定回鍵盤），側邊欄搜尋在結果頁再按確定也回鍵盤；回鍵盤時帶入上次關鍵字並聚焦搜尋框。`flutter analyze` 無問題；尚未 commit、未在模擬器測試。
- 使用者回報：側邊欄設定按右鍵跳到上次停留的「關於軟體」。修正：`focusFirstCategory()` 一律聚焦第一個分類「播放設定」（聚焦即切換內容）。尚未 commit。
- 使用者提醒每個問題都要開 issue：補開 #6～#15（#6～#11 已發布並關閉，#12～#15 待發布／實作中）。
- 英文介面（`docs/work/english-ui/`）：比照 PiliBTR 執行時字典翻譯，語言改選單一次選定，README 英文＋繁中。Sonnet 規格審查 11 條採用 10 條；Sonnet／Haiku diff 審查兩份，採用並修正（下載互斥、60 秒時限、損毀重下、tv_live_card 型別、字典清理、抽字串閘門）。另把「天／個／秒」單位改為可翻譯寫法。`flutter analyze` 無問題、188 項測試通過、語言包 558 條未翻譯 0。
- 發布 v1.2.2-btr.16：commit `bed06ba`（#12）、`a7aab1c`（#13）、`0b4c235`（#14）、`45b4c15`（#15 英文介面）、`5db7eaf`（README）、`691b24d`（規格）、`31dc437`（版本 `1.2.2+20`）；簽章 `17fcf8ed…`、versionCode 2020／1020；`i18n/en.json` 已推到 main 並確認可下載。關閉 #12～#15。發布說明 `docs/work/english-ui/release-notes-btr.16.md`。未實機／模擬器驗證英文畫面排版。

### 2026-11-11：播放完畢後改用次級選單
- 使用者要求播放器設定「播放完畢後」改用次級選單（#16）：比照播放速度，確定／右鍵進入，列出所有模式並標示目前模式，確定套用後回主選單，左鍵／返回回主選單；移除循環切換 `cyclePlayEndMode`。Sonnet 實作，`flutter analyze` 無問題、188 項測試通過。尚未 commit。
- 使用者反映英文模式下彈幕、字幕、影片名稱不會翻譯（依設計 B 站內容不翻譯）。討論後決定以 Google ML Kit 裝置端翻譯分兩階段做：#17 第一階段（標題、簡介、UP 主名稱、留言、字幕）、#18 第二階段（彈幕，需低階電視效能驗證）。調查中。
- 使用者測試 #16 次級選單 OK；btr.17 已建置（簽章 `17fcf8ed…`、versionCode 2021／1021）但 push／Release 被自動權限擋下，未發布。
- 使用者要求收藏按鈕顯示收藏到哪個資料夾（#19）：☆改開收藏夾選單，套用後 toast 列出資料夾名稱並同步星星；已裝到模擬器待測，未 commit。
- #17 範圍確認：CC 字幕（新功能，所有語言）＋英文模式 ML Kit 翻譯標題／UP 主名稱／直播標題／簽名／字幕；APK 增大已接受。需求 `docs/work/content-translate/1-requirements.md` 使用者已確認，撰寫規格中。
- #17 實作完成（T-1／T-2／T-3），APK 各增加約 16～17MB；diff 審查兩份（字幕 8 項、翻譯 8 項）皆採用。字幕修正進行到一半時 Sonnet 達 5 小時用量上限（02:00 重置）中斷；待修清單記在 `docs/work/content-translate/2-spec.md` 末尾。尚未 commit。
- 使用者測試 #19 收藏 OK，commit `b80ee6a`（只含 #19 的 hunk）。新增需求 #20 本機收藏：多個本機收藏夾、顯示於觀看歷史「收藏」分頁、登入後詢問是否匯入帳號預設收藏夾。需求文件 `docs/work/local-favorites/1-requirements.md`。
- #17 模擬器測試回饋：未登入無法收藏（屬 #20）、英文模式標題沒翻譯（翻譯開關預設關閉、模型從未下載）、未登入沒有字幕選項。使用者決定：英文模式預設開啟翻譯並背景下載模型；控制列彈幕旁加字幕按鈕（無字幕變暗並提示原因）；未登入比照 PiliPlus 用 gRPC DmView 取得字幕。兩個 Sonnet 平行實作中。另修 btr.16 的 i18n_pack_test 偶發失敗（Windows 刪暫存資料夾重試）。
- 第二輪模擬器回饋：英文標題要先開字幕再退出才變英文（背景下載後未刷新）、控制列設定與按讚圖示太近、未登入收藏仍要求登入（#20 尚未實作）。兩個 Sonnet 平行：修 #17 刷新與排版；#20 寫規格並實作（規格審查併入 diff 審查）。
- #20 本機收藏實作完成，diff 審查 8 項全部採用並修正（匯入焦點與再詢問、bvid 判斷星星、存 cid／epId／seasonId、只有 JSON 損毀才改名備份等）。子代理誤跑 `dart format lib test`，6 個無關檔案只有排版差異，已確認後 `git restore`。#17 第二輪：翻譯模型輪詢就緒後刷新、控制列間距、字幕依控制列實際高度上移、標題資訊分段翻譯；先前誤判的簡體字為影片內嵌硬字幕。`flutter analyze` 無問題、246 項測試通過。均未 commit。
- 使用者測試 OK，要求推送並發布。commit `ab2ce84`（測試修正）、`7bef312`（#17＋#20 合併：兩者共用播放器檔案與語言包）、`abff112`（規格）。發布 v1.2.2-btr.17（含 #16 `e9fbe23`、#19 `b80ee6a`、#17、#20；版本 commit `224768d`，`1.2.2+21`）：簽章 `17fcf8ed…`、versionCode 2021／1021，arm64-v8a 39.2MB、armeabi-v7a 32.6MB。#18（彈幕翻譯）保留。發布說明 `docs/work/player-nav-feedback/release-notes-btr.17.md`。

### 2026-11-11（下午）：Chromecast ANR 與模擬器巡檢
- 使用者提供回報 ED3GSM（btr.15，Google Chromecast，ANR），要求找出錯誤並修正、驗證，再操作 App 找問題並自行修復。
- 分析：主執行緒在 Dart 程式碼中等待分頁換入（RSS 616MB、Swap 69MB），事件迴圈停約 10.6 秒；停頓前連續移動焦點，預載、暖機播放器、鄰近預先解析同時進行，已取消的暖機仍會跑完 `initialize`。發布版沒有符號檔，重建 btr.15 的位址對不上，無法還原 Dart 函式名稱。開 #21。
- #21 修正（已實作未 commit）：預覽／暖機播放器序列化（`PlayerSlot`）、連續移動時延長等待、低記憶體裝置降低圖片快取與預先解析數量、記憶體不足時停止預覽並清快取。需求與規格在 `docs/work/focus-anr/`。
- 使用者指定新分工：實作先用 agy 的 Sonnet、用完換 Claude 的 Sonnet；驗證先用 agy 的 Gemini Flash、用完換 Claude 的 Fable；遇到用量限制等解除後自動重做。
- 驗證：Claude Fable 達用量上限，改用 agy Gemini 3.8 Flash 審查，#21 四項發現查證後都不採用。agy 的 Sonnet（`claude-sonnet-4-6`）在非互動模式兩次都只讀檔就結束、沒有改檔，實作改由 Claude Sonnet 進行。
- 模擬器巡檢（英文介面）：#21 的五項測試通過（快速移動焦點無 ANR、按 OK 接手正常、記憶體不足時播放不中斷）。另找到五個問題並開 issue：#22 分頁列被時鐘蓋住、#23 App 更新後語言包沒有跟著更新、#24 搜尋結果第一排卡片被裁切、#25 觀看歷史卡片名稱與時間沒有間隔、#26「抽幀逾時」log 洗版。
- #22–#26 修正（已實作未 commit）：Gemini Flash 審查兩項低嚴重度，採用一項（分頁卸載時的 `context.mounted` 保護）。模擬器複測 #22、#24 通過；#23、#25、#26 只有程式碼審查與單元測試。`flutter analyze` 無問題，測試 258 個通過。

### 2026-11-11（傍晚）：記憶體分級、長按快進、隱藏互動按鈕、續播進度
- 使用者提出四項：依記憶體動態調整快取與預載（#27）、播放時短按微調長按快進（#28）、設定個別隱藏投幣／按讚／收藏（#29）、手機調整進度後電視按播放從頭開始（#30）。需求與規格在 `docs/work/feedback-1111/`。
- #30 根因（模擬器確認）：`x/web-interface/view` 不回傳 `history`，續播一律用電視本地快取（無時間戳），舊值接近片尾就被當成看完從頭播。改為已登入時先查 `x/player/wbi/v2` 的 `last_play_time`／`last_play_cid`，失敗才比較本地快取（新增儲存時間）與列表 `view_at` 取較新者。
- #27：總記憶體分 low／mid／high，每 15 秒查可用記憶體，不足或收到記憶體壓力時進入 critical（停止預覽／暖機與鄰近預解析、縮小快取），連續兩次恢復才離開。
- #28：短按固定 10 秒；按住依時間加速（30→90→max(180, 片長/20) 秒/秒）。#29：播放設定新增三個顯示開關。
- 實作：T-2 由 agy Sonnet（`--mode accept-edits`，原本的 runner 是唯讀 plan 模式）完成；T-1、T-3 的 agy Sonnet 讀檔後結束，重試時 agy 用量用完（429），改由 Claude Sonnet 完成。審查用 agy Gemini 3.8 Flash：規格 5 條全採用；實作審查 3 條採用 2 條。
- 驗證：`flutter analyze` 無問題、292 項測試通過。模擬器：啟動 tier=mid、trim-memory 進入 critical、約 25 秒後恢復 mid；觀看歷史卡片 02:30 開啟後 log `source=server progress=150`。#28、#29 未在模擬器操作。均未 commit。
- 使用者回報 #31：設定頁捲到底後切到其他頁再回來，焦點重置到頂端但捲動位置停在底部。Claude Sonnet 全域檢查並修正：焦點重置到第一項時同步把捲動位置歸零（設定、我的、直播、觀看歷史、收藏夾、稍後再看）；返回原位置的流程不動。模擬器驗證設定頁情境通過。未 commit。
- 使用者回報 #32 字幕跑到畫面中間（`Align` 內多包 `Center` 撐滿區域，已移除）與 #33 大會員杜比音效沒有選項。#33 新增播放器「音質」子選單（標準／杜比全景聲／Hi-Res 無損，裝置不支援變暗，選擇會記住，杜比播放失敗自動退回標準），MPD 只放選定的一條音軌。規格 `docs/work/dolby-audio/2-spec.md`。Claude Sonnet 實作；使用者指定驗證改用 agy Opus，但 agy 用量用完，改由 Claude Sonnet 審查（7 條採用 5 條）與模擬器驗證（#32 通過、音質選單通過，杜比變暗未能驗證）。`flutter analyze` 無問題、296 項測試通過。未 commit。
- 使用者回報 #34：請別人在電視上掃碼登入，常卡在「已掃描，請在手機上確認」。可能原因：登入流程的請求沒有逾時，成功後抓使用者資訊卡住或丟例外時輪詢已停，畫面停在已掃描；輪詢每 2 秒觸發會重疊。只改 `login_view.dart`（`auth_api.dart` 為使用者修改中的檔案，不動）：輪詢不重疊且晚到的結果照常處理（20 秒 watchdog）、抓使用者資訊 8 秒逾時且不擋登入、存憑證失敗顯示錯誤可重新掃描、已掃描超過 60 秒顯示提示、TV 模式也記狀態轉換 log。agy 審查 3 條全採用。`flutter analyze` 無問題、296 項測試通過。未實際登入驗證，未 commit。
- 使用者要求發布。commit `e776ea6`（#22–#26、#31、#32 介面修正）、`2cea491`（#34 掃碼登入）、`1436e65`（#21、#27、#28、#29、#30、#33 合併：共用播放器與預載檔案）、`44a09c4`（需求與規格）、`8321aad`（版本 `1.2.2+22`）。語言包補齊 3 條並把 log 字串加入 exclude，未翻譯 0。發布 v1.2.2-btr.18：簽章 `17fcf8ed…`、versionCode 2022／1022，arm64-v8a 41.1MB、armeabi-v7a 34.3MB。使用者修改中的 4 個檔案只有排版差異，未 commit。發布說明 `docs/work/feedback-1111/release-notes-btr.18.md`。
- 使用者問音質有沒有詳細 log（只有 AudioSupport 一行），要求補上並發布（#35）。agy Sonnet 實作又讀檔後結束沒改檔，改由 Claude Sonnet 實作；agy Sonnet 審查 3 條低嚴重度採用 1 條（切換 log 移到守衛後）；另加同一影片同一選擇只記一次。模擬器 log：`dolby=false (decoder eac3=false joc=false, passthrough eac3=false joc=false) hires=true`、`standard=[id=30280 codecs=mp4a.40.2] dolby=[id=30250 codecs=ec-3] ... reason=preferred`。發布 v1.2.2-btr.19（`1.2.2+23`，versionCode 2023／1023，簽章 `17fcf8ed…`）。發布說明 `docs/work/audio-log/release-notes-btr.19.md`。
- 使用者問能否上架 Google Play（不建議：未授權使用 B 站 API、App 內自動更新、授權來源不明）與 F-Droid 官方（BiliTV 沒有授權、ML Kit 非自由）。決定自架 F-Droid 套件庫：新建公開 repo `gordonpow/fdroid`，GitHub Actions 每 6 小時（或手動）下載 PiliBTRTV 最新 3 個 Release 的 APK、`fdroid update` 後發布到 GitHub Pages。網址 `https://gordonpow.github.io/fdroid/repo`，指紋 `C721B842CCD732752B83521BCA679B59E8320645F3E39224A8A59BEB9511B9F4`。簽章金鑰在 `C:\Users\abcz0\.fdroid-keys\`（不入庫，workflow 從 secrets 還原）。首次執行成功，索引含 btr.17～btr.19 兩種 ABI。
- F-Droid 套件庫補上圖示；README 加入 F-Droid 安裝說明；pubspec 版本改為 `1.2.2-btr.19+23`（versionName 帶 btr 編號，下一版起 F-Droid 會顯示 `1.2.2-btr.N`）。
- 上架 F-Droid 官方需要開源授權，但 BiliTV 沒有授權。使用者在 BiliTV 發 issue 請作者加入 MIT／GPL-3.0 或同意 PiliBTRTV 以 GPL-3.0 散布：https://github.com/Hyper-Beast/BiliTV/issues/48 （等待回覆）。
- 使用者回報 6UMU2Z（#36）：從關注列表進 UP 主頁選影片會跳回上一頁。原因：UpSpaceScreen 以 pop 回傳影片，只有播放器路徑處理。新增 `returnSelection`，從首頁類頁面開啟時在 UP 主頁上方開播放器。模擬器驗證通過。
- 使用者回報 G9PQ6L（#37）：32 位元 Sony 4K＋杜比一直緩衝。原因：32 位元 4K 自動略過 BTR 直連海外 CDN（1～16Mbps，4K 需 8.7Mbps），網路不足不會降畫質。依使用者要求：取消 32 位元 4K 略過 BTR（BTR 只依使用者開關）；網路不足時（連續緩衝 ≥8 秒或 60 秒內 3 次，開播／換畫質 10 秒內與跳轉 5 秒內不計，暫停不判斷）若 BTR 使用中、自動執行緒且 CPU < 60% 先提升 BTR 執行緒（8→16→32，32 位元上限 16，每部影片重新計算），否則降一級畫質（不低於 1080P，手動選畫質只提示）。agy 審查（Sonnet 讀檔後結束，改 Gemini Flash）4 條採用 2 條。未 commit。
- 發布 v1.2.2-btr.20：commit `f06b5d3`（#36）、`1862b76`（#37）、`2a65960`（版本 `1.2.2-btr.20+24`，versionName 首次帶 btr 編號）。versionCode 2024／1024，簽章 `17fcf8ed…`。已觸發 F-Droid 套件庫更新。發布說明 `docs/work/up-space-netstarve/release-notes-btr.20.md`。

### 2026-11-12：原文語言選項、播放時查看簡介與留言
- #38 原文語言選項（commit `a29b2ce`）：設定 → 介面 → 語言新增「原文（不轉換）」（值 4）。介面維持繁體，B 站內容（標題、留言、彈幕、字幕）不載入繁簡表、照原文顯示。
- #39 播放時查看簡介與留言（commit `6ece022`）：控制列「設定」右邊新增「簡介」按鈕（`CtrlBtn.info=8`，讚／幣／藏改 9／10／11），開啟右側面板，左右鍵切換「簡介」「留言」分頁。留言用 `x/v2/reply/wbi/main`（熱門、置頂在前、捲到底自動載入下一頁）。不含樓中樓與發表留言。需求與規格在 `docs/work/player-info-panel/`。
- 實作：agy 不在 Git Bash PATH，改用完整路徑 `C:\Users\abcz0\AppData\Local\agy\bin\agy.exe`；agy Sonnet 只完成 API 部分就結束，其餘由 Claude Sonnet 完成。`flutter analyze` 無問題，測試 311 個通過，i18n 未翻譯 0。尚未做 diff 審查與實機驗證。
- 模擬器測試：#38 通過（原文模式介面繁體、標題顯示簡體原文）。#39 第一次失敗：面板開啟後收不到按鍵（`autofocus` 在 playerFocusNode 已有焦點時不生效），改為 initState 後主動 `requestFocus` 後通過（切分頁、載入更多、確認鍵不切換播放、返回鍵關閉）。置頂標籤與簡介捲動因測試影片條件無法驗證。模擬器途中自行關閉，快照載入失敗，以 `-no-snapshot-load` 冷開機。
- 發布 v1.2.2-btr.21：commit `a29b2ce`（#38）、`6ece022`（#39）、`d737cd6`（版本 `1.2.2-btr.21+25`）。versionCode 2025／1025，簽章 `17fcf8ed…`。已觸發 F-Droid 套件庫更新。發布說明 `docs/work/player-info-panel/release-notes-btr.21.md`。

### 2026-11-12（凌晨）：遙控器操作與過場動畫整理
- 使用者回報（#40）：簡介面板在簡介分頁按左鍵應關閉；登出確認沒有預設焦點；要求全域檢查反直覺操作。另要求補漸變動畫（#41）。Explore 稽核找到 18 個操作問題與約 20 處缺動畫，規格在 `docs/work/ux-polish/2-spec.md`。
- 新增 `lib/utils/anim.dart`（`Anim` 時長常數，低記憶體回傳 0；`EnterTransition` 進場淡入＋滑入，不做離場動畫）。
- 實作（已實作未 commit）：agy Sonnet 只完成 T-C（直播），T-A、T-B 兩次只讀檔，改由 Claude Sonnet 平行完成。撤回影片畫面淡入。`flutter analyze` 無問題，測試 311 個通過，i18n 未翻譯 0。agy Sonnet diff 審查 6 項，查證後都不採用。尚未在模擬器驗證。
- 發布 v1.2.2-btr.22：commit `22a9028`（#40、#41）、`4a40701`（規格）、`caca0b7`（版本 `1.2.2-btr.22+26`）。`flutter analyze` 無問題、311 項測試通過。versionCode 2026／1026，簽章 `17fcf8ed…`，arm64-v8a 39.4MB、armeabi-v7a 32.8MB。已觸發 F-Droid 套件庫更新，#40、#41 已關閉。發布說明 `docs/work/ux-polish/release-notes-btr.22.md`。使用者修改中的 4 個檔案（`auth_api.dart`、`live_api.dart`、`btr_config.dart`、`app_restart.dart`）只有排版差異，未 commit。
- 安裝到 TV 模擬器：有視窗模式三次卡在 GPU 初始化（log 停在 `Storing crashdata`，adb 看不到裝置），結束殘留的 `crashpad_handler` 後改用 `-no-window -gpu swiftshader_indirect` 冷開機成功；之後以 `QT_OPENGL=angle` 加 `-gpu swiftshader_indirect` 開啟有視窗的模擬器成功。x86_64 版（versionCode 4026）安裝並開啟首頁正常；#40、#41 尚未在模擬器操作驗證。
- 模擬器驗證 #40、#41（Claude Sonnet 子代理，btr.22）：通過 6 項：簡介面板左鍵關閉／留言左鍵回簡介、面板不透明、清除快取預設焦點在取消、設定下拉左右／確認鍵、首頁內容區返回鍵先回側欄、畫質選單上下到底不跑出、直播彈幕設定 2～6 項。動畫：首頁分頁、設定子分頁、播放器設定子選單淡入有拍到中間畫面；面板滑入、暫停指示、焦點框動畫沒拍到中間畫面，無法判定。未測：登出對話框、動態最後一列（模擬器未登入）、SponsorBlock、直播設定面板開著時按返回。子代理留下直播彈幕「占屏比」半屏、「速度」11 未還原。
- 使用者發現模擬器顯示 btr.20（#42）：btr.21、btr.22 發布時只改 `pubspec.yaml`，`lib/btr_version.dart` 預設值仍是 `v1.2.2-btr.20`，導致關於頁面版本錯誤、更新提示一直出現、回報版本錯誤。修正常數並新增 `test/btr_version_test.dart` 比對 pubspec 版本（不一致時測試失敗）。commit `e6c4891`（修正）、`830707f`（版本 `1.2.2-btr.23+27`）。`flutter analyze` 無問題、312 項測試通過；versionCode 2027／1027，簽章 `17fcf8ed…`，`libapp.so` 內含 `v1.2.2-btr.23`。模擬器安裝 x86_64 版後設定紅點消失。發布 v1.2.2-btr.23，已觸發 F-Droid 更新，#42 已關閉。發布說明 `docs/work/version-const/release-notes-btr.23.md`。

### 2026-11-12（晚上）：登入失效、設定選單、直播控制
- 使用者回報 B6V5DQ（btr.23，Pixel 3）：19:46 起所有 API 回 `-101 账号未登录`，但 App 仍顯示已登入、畫質只到 480P。原因：App 只看本地 SESSDATA，不偵測伺服器端失效；`logout()` 沒清 isVip。（#43）
- 同時提出：設定選項改用次級選單（#44）、彈幕設定左鍵退出（#45）、直播控制列對齊一般影片並加暫停（#46）、直播自動重新整理（#47）、直播留言（#48，彈幕就是留言；使用者選擇做成可開關的聊天列表）、直播 BTR（#49，目前沒有，本次不做）。
- 流程：Explore 探索 → 需求與規格 → Sonnet 規格審查（意見全部採用）→ 4 個 Sonnet 子代理平行實作。`flutter analyze` 無問題。未 commit，尚未實機驗證。
- 使用者問能否加 YouTube 式直播進度條。B 站直播不能回看（FLV 不能跳轉，HLS 只保留最近幾十秒）。使用者決定：先做只顯示的進度條（#50，Opus 直接實作，analyze 無問題）；本機時移做成使用者可選的設定（#51，待 #49）。已安裝 x86_64 release 到模擬器，尚未操作驗證。

### 2026-11-13：直播 v2 取流（#49）與本機時移（#51）
- 使用者要求做 #51（使用者可選），先做 #49。實測 v2：有 flv／ts／fmp4 × avc／hevc，各 2 個 host；fmp4 HLS 每片段 1 秒、清單只保留 8 個、相對路徑、不需 Referer。
- Explore 探索、Haiku 查資料（多半查不到，以實測為準）→ 規格 → Sonnet 規格審查（全部採用：seek 夾限問題、片段合併、延遲刪檔、暫停記絕對位置、dispose 取消等）→ 2 個 Sonnet 平行實作（T-1 錄製服務＋14 個測試、T-2 API／畫面／設定）。
- Opus 修正：時移進度條的落後時間改以「暫存尾端 − liveEdgeOffset」為基準，否則在最新位置也顯示落後 12 秒。
- `flutter analyze` 無問題、326 項測試通過、x86_64 release 已安裝到模擬器。未 commit，尚未在模擬器操作驗證。

### 2026-11-13（凌晨）：直播上鍵隱藏控制列、彈出式留言（#52、#53）
- 使用者要求：影片／直播選項出現時按上鍵隱藏；直播留言改成彈出式小氣泡，長按留言開關可選左右與樣式，預設彈出式。
- 查程式碼：一般影片控制列按上鍵本來就會隱藏，使用者確認只改直播。彈出式細節使用者選 8 秒淡出、最多 6 則。
- 需求與規格 `docs/work/live-chat-popup/` → Sonnet 子代理實作（settings_service、live_chat_panel、live_settings_panel、live_player_screen）。`flutter analyze` 無問題，x86_64 release 已安裝到模擬器並開啟。未 commit，尚未操作驗證。Issue #52、#53。
- 使用者回報：時移進度條不要是選項，要跟一般影片一樣有預覽（#54，使用者選含畫面縮圖）；模擬器用鍵盤 Enter 長按留言無法開設定（#55）。Opus 用 adb 0.5 秒以上長按確認面板正常，判斷為模擬器把按住拆成多次短按。
- Sonnet 子代理實作 #54、#55，`flutter analyze` 無問題、327 項測試通過，x86_64 release 已安裝到模擬器。未 commit，尚未操作驗證。
- 使用者回饋第二輪（#54）：進度條全長改為設定的時移長度（按比例前進、滿了 100%）；綠色縮圖過濾（本機檔用 `OPTION_NEXT_SYNC`、抽樣判斷全綠回 null）、最新位置不預覽；預覽改為中央大卡＋左右各 2 張（間隔 10 秒）；暫停／預覽中每秒重算位置並夾到 droppedDuration。Sonnet 子代理實作，analyze 無問題、327 項測試通過，x86_64 release（含 Kotlin）已建置並安裝到模擬器。未 commit，尚未操作驗證。
- 使用者回饋第三輪（#54）：預覽卡頓、縮圖慢、版面太中間。改為：版面數值比照 seek_thumbnail_strip；Kotlin `getLocalFrame` 用 MediaDataSource 虛擬串接 init＋片段、以 generation 丟棄過時請求；按住期間不擷取、放開 200ms 後依序擷取；片段 LRU 30 張、寬 320。analyze 無問題、327 項測試通過，已安裝到模擬器。未 commit，尚未操作驗證。
- 使用者回饋第四輪（#54）：縮圖仍慢、中央卡空白。logcat 顯示每次擷取 150～400ms、無錯誤，5 張依序擷取約等於 1.5 秒自動確認。改為錄製時背景預先擷取每個片段縮圖（`thumbnailFor(n)`，gen 0 不參與丟棄），失敗時串前一片段重試或沿用前一張；預覽優先讀快取。analyze 無問題、328 項測試通過，已安裝到模擬器。未 commit，尚未操作驗證。
- 使用者回報：進直播偶爾畫面卡住、留言仍動（#56）。logcat：開播約 4 秒後解碼器重設 surface 後不再出畫格、無錯誤，同時背景縮圖在解碼；時移看門狗只看 hasError。Sonnet 子代理實作停住偵測與縮圖節流。
- 同時發現彈幕每 20 秒以 1001 斷線（#57）。Opus 用獨立 Dart 腳本驗證：設 pingInterval 10 秒時 20 秒被關閉，不設可連 50 秒以上。Opus 直接修正 `live_socket_service.dart`。
- analyze 無問題、328 項測試通過，x86_64 release 已安裝到模擬器。未 commit，尚未操作驗證。

### 2026-11-13（上午）：發布 v1.2.2-btr.24

| 請求 | 結果 |
|---|---|
| 推送並發布 | 分 5 個 commit：`5f85055`（#43）、`c7f7090`（#44）、`04091d2`（#45～#57）、`1040a7d`（規格與紀錄）、版本 `1.2.2-btr.24+28`；另加發布說明 `8aea82f`（`docs/work/live-seek-preview/release-notes-btr.24.md`）。排除只有排版差異的 `btr_config.dart`、`app_restart.dart` 與 `img/`、`log/`、`docs/work` 中間檔。`flutter analyze` 無問題、328 項測試通過；versionCode 2028／1028，簽章 `17fcf8ed…`，`libapp.so` 內含 `v1.2.2-btr.24`，arm64-v8a 39.4MB、armeabi-v7a 32.9MB。推送並發布 GitHub Release v1.2.2-btr.24；F-Droid 套件庫已更新到 btr.24；#43～#57 已關閉。功能面除長按與留言設定外未經實機驗證 |

### 2026-11-14：點影片秒開（#58）與播放掉幀（#59）

| 請求 | 結果 |
|---|---|
| 驗證載入速度，盡量做到 100～300ms | 使用者選量「點影片到開始播放」。TV 模擬器基準：馬上按 OK 2.7～3.9 秒；暖機 ready 後按 OK 6.6 秒（原生模式不接手暖機，且暖機吃掉預載 playurl）。使用者選「原生也接手暖機」（4K／HDR／杜比／直式例外）。Sonnet 實作 T-1。改後：暖機 ready 後按 OK，`open`→`shown` 1～2ms（另加 120ms 淡入）；馬上按 OK 約 2.3 秒到 play（playInfo 0.74 秒、initialize 1.16 秒，網路與解碼器初始化為下限）；按 OK 時暖機尚在準備則等它完成（一次 3.1 秒，模擬器網路慢） |
| 播放彈幕、選相關影片時掉幀 | Explore 找出每 100ms 整頁 setState、彈幕整秒集中加入等；Sonnet 實作 T-2。模擬器為軟體 GPU，每幀 raster 都超過 16ms，無法判定掉幀改善，待使用者在電視上確認。`flutter analyze` 無問題、328 項測試通過；未 commit |
| 發布 | commit `4597637`（#58、#59）、`28543b5`（規格）、`83e7138`（版本 `1.2.2-btr.25+29`）、發布說明 `docs/work/fast-open/release-notes-btr.25.md`。`flutter analyze` 無問題、328 項測試通過；versionCode 2029／1029，簽章 `17fcf8ed…`，`libapp.so` 內含 `v1.2.2-btr.25`。推送並發布 GitHub Release v1.2.2-btr.25，F-Droid 套件庫已更新到 btr.25，#58、#59 已關閉。掉幀改善未經實機確認 |

### 2026-11-14：切換卡片掉幀（#60）

| 項目 | 內容 |
|---|---|
| 請求 | 電視游標切換影片卡片時有時瞬間掉幀；之後要求推送並發布 |
| 結果 | 實測找到預覽播放器 release 卡主執行緒 107–286ms，改為 stop 後延遲 release（1–12ms）；彈幕解析移到背景 isolate。`flutter analyze` 無問題、328 項測試通過，x64 已裝到 TV 模擬器。另一個工作階段的投放功能（#61，`7cc8a54`）已在本地 main，使用者選擇合併成一版：commit `a60a807`，發布說明 `docs/work/cast/release-notes-btr.26.md`（`4b1952a`），versionCode 2030／1030，簽章 `17fcf8ed…`。推送並發布 GitHub Release v1.2.2-btr.26，F-Droid 已更新到 btr.26，#60、#61 已關閉。掉幀改善待實機確認 |

### 2026-11-14：B 站介紹影片素材

| 項目 | 內容 |
|---|---|
| 請求 | 做一支介紹 App 的影片發在 B 站（選擇：腳本＋錄製素材、1–2 分鐘、繁體中文字幕） |
| 結果 | 腳本、分鏡與投稿資訊草稿在 `docs/work/promo-video/script.md`；TV 模擬器錄了 8 段素材（`docs/work/promo-video/clips/`，啟動、卡片預覽、秒開、CDN 狀態、彈幕與畫質、快轉縮圖與相關影片、直播留言與時移、分頁）。未 commit。模擬器的彈幕設定因錄影改為開。之後用 ffmpeg 合成 `docs/work/promo-video/PiliBTRTV-promo.mp4`（110 秒、1080p、繁中字幕帶、標題／投放／片尾文字卡、無聲音軌；腳本 `build.sh`） |

### 2026-11-15：錯誤報告分析、App 未開啟時接收投放（#62）

| 項目 | 內容 |
|---|---|
| 請求 | 分析使用者送來的錯誤報告 `report-76KVUB.txt` |
| 結果 | log 中沒有錯誤或當機紀錄，只有兩次約 30 秒的正常播放。裝置為 Android 7.0、32 位元，版本仍是 btr.6、未登入（最高 480P）。建議升級到 btr.26 的 armeabi-v7a 版，並請回報者描述症狀；症狀不明，未開 issue |
| 請求 | 電視不開 App 也能接收投放；有 Google 服務就用 Cast Connect，沒有就用背景服務 |
| 結果 | 說明 Cast Connect 需要非開源套件、拆兩個版本、付費註冊與手機端重寫，使用者決定只做方案 A（原生前景服務）。開 issue #62，走完整流程：需求 `docs/work/cast-background/1-requirements.md`、規格 `2-spec.md`。規格審查（Claude Sonnet）10 點採用 9 點（R-1～R-9）。實作改用 Claude Sonnet：依 gemini-flash-oversight，生命週期／併發不交給 Flash。新增 `CastWakeService.kt`、`CastBootReceiver.kt`，修改 `MainActivity.kt`、`AndroidManifest.xml`，以及 Dart 的 `cast_service.dart`、`cast_playback.dart`、`home_screen.dart`、`settings_service.dart`、`main.dart`、`cast_settings_page.dart`。`flutter analyze` 無問題、328 項測試通過。x64（split-per-abi）已裝到 TV 模擬器，App 開著時 `/api/cast/info` 由 Dart 回應、port 3322。功能面待使用者以手機實測 |
| 請求 | 「好 幫我發布」 |
| 結果 | commit `5835c4e`（功能）、`7b22944`（版本號 btr.27+31）、發布說明 `docs/work/cast-background/release-notes-btr.27.md`。versionCode 2031／1031，簽章 `17fcf8ed…`。GitHub Release v1.2.2-btr.27 已發布，F-Droid 索引已列出 btr.27，#62 已關閉 |

### 2026-11-16：留言表情與附圖（#63）

| 項目 | 內容 |
|---|---|
| 請求 | 使用者回饋：TV 版留言看不到網友貼的圖片，表情被文字代替（例如 `[笑哭]`） |
| 結果 | 開 issue #63（已實作未 commit）。`reply_item.dart` 解析 `content.emote`（網址、大小）與 `content.pictures`；`ContentText` 新增 `emotes` 參數，把 `[代碼]` 換成表情圖片（繁簡轉換後的代碼也對應）；`info_panel.dart` 在留言文字下方顯示附圖縮圖（高 140，用 B 站 `@280h.webp` 縮圖）。新增 2 項單元測試。`flutter analyze` 無問題，`reply_api_test.dart` 7 項通過。x64 已裝到 TV 模擬器；未做獨立審查（低風險），功能面待使用者測試 |

### 2026-11-17：首頁常駐搜尋列、搜尋焦點（#64、#65、#66）

| 項目 | 內容 |
|---|---|
| 請求 | 1. 首頁最上方加常駐搜尋，左側欄不要搜尋圖示 2. 進入搜尋時焦點預設在搜尋框 3. 焦點在搜尋框時按右鍵要能移到搜尋結果（建議／歷史） |
| 結果 | 開 issue #64、#65、#66（已實作未 commit）。`home_tab.dart` 頂部新增 `_HomeSearchBar`（確認鍵進入搜尋，上鍵從分類列到達，下鍵回分類列），頂部高度 80→130、影片清單位移同步調整；`home_screen.dart` 側欄不再顯示搜尋（index 0 保留給搜尋分頁），新增 `_openSearch`／`_backToHomeFromSearch`（返回時焦點回到首頁搜尋列）；`search_tab.dart` 新增 `enterSearch()`；`search_keyboard_view.dart` 新增 `focusBox()`，搜尋框（含隱藏 TextField）按右鍵移到右側清單第一項。`flutter analyze` 無問題。x64 已裝到 TV 模擬器並以按鍵實測：首頁搜尋列顯示正常、進入搜尋焦點在搜尋框、右鍵到第一筆歷史、返回後焦點回到首頁搜尋列。未做獨立審查（低風險） |
| 請求 | 焦點在搜尋歷史／建議上按左鍵會跳到「後退」按鈕，應回到搜尋框 |
| 結果 | `_SuggestionItem` 新增 `onMoveLeft`，建議、歷史、清除搜尋記錄按左鍵都回到搜尋框（併入 #66）。`flutter analyze` 無問題；模擬器按鍵實測：右鍵到歷史第二筆後按左鍵，焦點回到搜尋框 |
| 請求 | 「我發布」（發布 btr.28） |
| 結果 | commit `e66935b`（#63）、`0c08f89`（#64–#66）、`eb39a71`（版本 `1.2.2-btr.28+32`）、發布說明 `docs/work/search-home-bar/release-notes-btr.28.md`。排除只有排版差異的 `btr_config.dart`、`app_restart.dart` 與 `img/`。`flutter analyze` 無問題、330 項測試通過；versionCode 2032／1032，簽章 `17fcf8ed…`，`libapp.so` 內含 `v1.2.2-btr.28`，arm64-v8a 39.6MB、armeabi-v7a 33.1MB。GitHub Release v1.2.2-btr.28 已發布，F-Droid 已觸發更新 |

### 2026-11-25：顯示器畫面水平錯位（#67）使用者回覆

| 項目 | 內容 |
|---|---|
| 請求 | 使用者回覆 #67：Google TV Streamer、Android TV 14、1080p@60Hz；從播放畫面返回首頁後錯位；影片 AV1、非 HDR；YouTube、動畫瘋不會；系統 UI 有改過；錯位會自行恢復 |
| 結果 | 判斷：預設「原生」模式用 `SurfaceView` 平台視圖（`initSurfaceAndroidView`），離開播放器時 Flutter 切換合成方式並重建畫面層，時間點與回報一致；錯位在 framebuffer 之後且會自行恢復，推測為 MTK HWC 圖層重組時的暫時錯誤。已在 #67 留言，請使用者改用「相容」模式（TextureView）測試，仍出現再確認隧道播放關閉。未改程式 |

### 2026-11-29：快轉預覽跟著進度條（#69）、長按開啟的設定選單返回（#68）

| 項目 | 內容 |
|---|---|
| 請求 | 1. 影片快轉預覽只有開始快轉那一刻的固定畫面、預覽圖固定在畫面中間，要顯示進度位置的畫面並跟著進度條平移（建 #69）。2. 解決 GitHub 上的 issue（#68 長按彈幕／字幕鍵開的設定，按返回會跳到設定主選單） |
| 結果 | #69：`SeekThumbnailStrip` 改為單張預覽卡，中心對齊進度位置並隨進度平移（碰到邊緣停在邊緣內），進度條加白色標記點，時間標籤以總長字串量測固定寬度讓卡片精確對齊；取不到雪碧圖（videoshot）時改用原生抽幀（每 2 秒一格、等待 150ms），保留上一張避免空白。#68：新增 `closeSettingsPanel()`／`settingsBack()`，長按直接開啟的彈幕／字幕子選單按返回（含 Esc）直接關閉面板；字幕直接開啟時選完軌道也直接關閉；關閉面板時選單重設為主選單，修正下次按設定鍵停在子選單。`flutter analyze` 無問題；模擬器確認預覽卡跟著標記點平移、畫面隨位置更新。#68 未做模擬器測試；未做獨立審查（低風險，UI 版面與選單狀態） |

### 2026-11-29：卡片預覽持續播放並顯示彈幕（#70）、CleanYourTV 測試（#67）

| 項目 | 內容 |
|---|---|
| 請求 | 1. 模擬器裝 CleanYourTV 測 #67。2. 卡片預覽不再只播 10 秒，要一直顯示，並在預覽中顯示彈幕（建 #70） |
| 結果 | #67：從 F-Droid 裝 `tv.cleanyour.app` 0.4.8，模擬器 `adb tcpip 5555` 後由 App 連自己；清理前的設定快照存在 scratchpad。模擬器沒有 MTK HWC，結果不能代表實機。#70：`CardPreviewService` 拿掉 10 秒計時，播完才停（暖機暫停並回到起點，480P 直接停）；App 進背景時 `stopAll()`；`CardPreviewState` 加 `bvid`／`cid`；新增 `CardPreviewDanmaku`（依預覽進度送彈幕、緩衝或暫停時彈幕停住、只快取一部且不快取空清單）；新增設定「預覽顯示彈幕」（預設開啟，與播放頁彈幕開關分開），`en.json` 版本 `202611291200`。獨立審查（Sonnet）採用：播完後接手會從片尾開始（改為 seek 回續播點）、`_pauseWarm` 重複觸發（改用世代旗標）、無時間上限時進背景不停（加 lifecycle）、空清單快取、`_load` 加 try/catch、卡頓時暫停彈幕。`flutter analyze` 無問題、330 項測試通過；模擬器確認 15 秒後仍在預覽且有彈幕 |

### 2026-11-29：#67 只有本 App 畫面錯位，新增「繪圖引擎」設定

| 項目 | 內容 |
|---|---|
| 請求 | 使用者說其他 App 都不會切割，只有本 App 會（附照片：整個畫面往右偏、右側繞回左邊） |
| 結果 | 判斷差異在 Flutter Impeller 繪圖（Flutter 3.47.9；release 時 `ImpellerBackend` 會被忽略，只能用 `EnableImpeller` 關閉 Impeller 改用 Skia GLES）。新增設定「繪圖引擎」（播放設定，`render_skia`），`MainActivity.getFlutterShellArgs()` 讀 `FlutterSharedPreferences` 的 `flutter.render_skia`，開啟時加 `--enable-impeller=false`，切換後詢問重新啟動。模擬器確認：預設 log 為 `Using the Impeller rendering backend (OpenGLES)`，切換重啟後出現 Impeller opt-out 警告且畫面正常。commit `709f760`，已在 #67 留言請使用者測試。模擬器目前停在 Skia |

### 2026-11-29：發布 v1.2.2-btr.29

| 項目 | 內容 |
|---|---|
| 請求 | 「幫我發布」 |
| 結果 | commit `e592a54`（#68）、`48146ef`（#69）、`50476bb`（#70）、`709f760`（#67 繪圖引擎設定）、`c5ca186`（版本 `1.2.2-btr.29+33`）、`207074f`（發布說明 `docs/work/release-btr.29/release-notes-btr.29.md`）。排除只有排版差異的 `btr_config.dart`、`app_restart.dart` 與 `img/`。`flutter analyze` 無問題、330 項測試通過；versionCode 2033／1033，簽章 `17fcf8ed…`，`libapp.so` 內含 `v1.2.2-btr.29`，arm64-v8a 39.6MB、armeabi-v7a 33.1MB。已 push，GitHub Release v1.2.2-btr.29 已發布，F-Droid workflow 成功且 `index-v1.json` 已含 btr.29。#68–#70 已關閉並留版本；#67 留言請使用者更新後測 Skia |

### 2026-11-30：彈幕開關關閉後又自己打開（#71）

| 項目 | 內容 |
|---|---|
| 請求 | 使用者反映彈幕開關按了還會自己打開 |
| 結果 | 原因：播放器 `PlayerActionMixin.toggleDanmaku()`（控制列彈幕按鈕、短按）只改狀態沒存檔，下一部影片 `loadSettings()` 讀回 `danmaku_enabled`（預設 true）；設定選單與直播的開關本來就有存檔。修正：切換後呼叫 `saveSettings()`。`flutter analyze` 無問題，x64 release 已建置；模擬器未啟動，未安裝、未實測。已開 #71，於 btr.30 發布（`17dff2e`） |

### 2026-11-30：App 內更新只顯示新增與修正（#72）

| 項目 | 內容 |
|---|---|
| 請求 | App 內更新時只顯示新增、修改了什麼功能，不要把整份發布頁文字丟上去 |
| 結果 | 新增 `UpdateService.releaseChanges()`：只擷取「新功能與改進」「修正」段落（英文介面取 `New and improved`、`Fixes`），去掉 `**`、反引號，清單改為 `•`；找不到段落時顯示整份內文。`about_settings.dart` 的更新對話框改用它。新增 `test/release_changes_test.dart`（3 項通過），`flutter analyze` 無問題。發布說明段落標題的限制寫入專案 `CLAUDE.md`。於 btr.30 發布（`4b36e21`） |

### 2026-11-30：發布 v1.2.2-btr.30

| 項目 | 內容 |
|---|---|
| 請求 | 「commit 一下並發布」 |
| 結果 | commit `17dff2e`（#71 彈幕開關存檔）、`4b36e21`（#72 App 內更新只顯示新增與修正）、`16705f8`（專案 `CLAUDE.md`）、`1585521`（版本 `1.2.2-btr.30+34`）、`4bf62d0`（發布說明 `docs/work/release-btr.30/release-notes-btr.30.md`，依新段落標題規則撰寫）。排除只有排版差異的 `btr_config.dart`、`app_restart.dart` 與 `img/`、`log/`。`flutter analyze` 無問題、333 項測試通過；versionCode 2034／1034，簽章 `17fcf8ed…`，arm64-v8a 39.6MB、armeabi-v7a 33.1MB。已 push，GitHub Release v1.2.2-btr.30 已發布，F-Droid workflow 成功且 `index-v1.json` 已含 btr.30。#71、#72 已關閉並留版本 |

### 2026-11-30：錯誤報告 ATQT3C 原生崩潰（#73）

| 項目 | 內容 |
|---|---|
| 請求 | 分析 `report-ATQT3C.txt` |
| 結果 | btr.29、Google TV Streamer（32 位元行程）。返回首頁後焦點卡片預覽約 50 秒、期間幾乎每幀都慢，15:15:41 原生崩潰。推測與 #70 卡片預覽持續播放有關，未確認：`CrashChannel.kt` 不讀原生 tombstone，報告沒有堆疊；設定摘要也沒有繪圖引擎與卡片預覽設定。已開 #73 |
| 後續 | 使用者選「補收原生崩潰資訊」與「請使用者補充」。#73 已留言詢問（是否停在首頁卡片預覽、繪圖引擎、頻率）。新增 `TombstoneParser.kt`：Android 12 以上原生崩潰時讀 `ApplicationExitInfo.traceInputStream` 的 protobuf tombstone（最多 8MB），擷取訊號、abort 訊息、cause 與崩潰執行緒前 40 個 frame（路徑只留檔名），寫入報告「系統 Trace」；設定摘要加上繪圖引擎、卡片預覽與預覽彈幕。模擬器（API 36 x86_64 debug 版）以 `run-as kill -ABRT` 觸發原生崩潰，經本機伺服器 `/api/report` 確認報告含 `signal 6 (SIGABRT)` 與 backtrace，新欄位正常。`flutter analyze` 無問題，x86_64 release 已裝回模擬器。尚未 commit |

### 2026-11-30：閃退報告自動寄出選項（#74）

| 項目 | 內容 |
|---|---|
| 請求 | 閃退報告詢問使用者：取消、只寄一次、之後都自動寄；設定可隨時改；游標預設「只寄一次」 |
| 結果 | 閃退對話框改為「只寄這次」（預設焦點）／「以後都自動寄」／「取消」，類別固定為閃退；新增設定「閃退自動回報」（`crash_auto_report`，預設關，關於軟體分頁，含搜尋索引）；開啟時 `home_screen.dart` 偵測到閃退直接呼叫 `sendErrorReport()` 寄出並 toast 編號，失敗改顯示對話框。寄送邏輯抽成 `sendErrorReport()` 與手動回報共用。`flutter analyze` 無問題、333 項測試通過；模擬器確認對話框畫面與預設焦點，未實際寄出（避免測試信），自動寄出路徑未實測。尚未 commit |

### 2026-11-30：App 內顯示開發者回覆並引導使用者回覆（#75）

| 項目 | 內容 |
|---|---|
| 請求 | 依 PiliBTR 方式（`report_status.json`），讓使用者在 App 裡看到開發者的回覆，並引導他回應 |
| 結果 | `report_status.json` 每筆可加 `message`（最多 1500 字）與新狀態 `need_info`（需要你的回覆）；`ReportReplyService` 在啟動（閃退對話框之後）與回到前景（間隔 1 小時）比對自己的回報紀錄，有未讀回覆時在首頁跳出 `report_reply_dialog.dart`，開啟即記為已讀（`report_reply_seen`，內容或日期改變會再顯示）。「用手機回覆」沿用手機回報頁的回覆模式（`FeedbackType.reply`，類別 `回覆 <編號>`，附診斷報告）。回報紀錄有回覆的項目按確定可再開。規則寫入 `CLAUDE.md`。新增 `test/report_reply_test.dart`，343 項測試通過、`flutter analyze` 無問題。模擬器以本機狀態檔（debug、`REPORT_STATUS_URL`）＋注入回報紀錄驗證：啟動跳出回覆、OK 開 QR、手機頁為回覆模式、重開不再跳出；未實際送出回覆信、回報紀錄點開未實測。尚未 commit |
| 審查 | Sonnet 審查 diff（中 6、低 8）。採用：首頁不在最上層時不下載也不佔檢查間隔；啟動的閃退＋回覆檢查完成前略過回到前景的檢查；`_handleCrash` 例外不影響回覆檢查；按「返回」後不再產生手機代碼；`markSeen` 改在 mounted 檢查後且不等待（避免連按疊兩個對話框）；文件註解位置與排序說明。不採用：單例 token 衝突（現行路徑兩個對話框不會同時存在）、`markSeen` 序列化與離線時的檢查間隔（影響小）、不合法編號的錯誤訊息（編號由 App 產生，格式固定）。修正後 343 項測試通過、`flutter analyze` 無問題，x86_64 release 已裝到模擬器 |

### 2026-11-30：issue 留言 /reply 同步到 App（#76）

| 項目 | 內容 |
|---|---|
| 請求 | 做 GitHub Action，在 issue 回覆就同步到 App |
| 結果 | 新增 `.github/workflows/report-reply-sync.yml` 與 `.github/scripts/report_reply_sync.py`：OWNER 留言第一行 `/reply <編號>[,<編號>] [狀態]`（預設 `need_info`），可選 `note:` 行，其餘為 `message`；寫入 `report_status.json`、以 github-actions[bot] push 到 main，並在 issue 留言 ✅／⚠️ 結果。留言內容只經環境變數傳入；concurrency 序列化。本機測試：多編號、note、Markdown 清理、CRLF、錯誤編號／狀態／空內容、非指令留言皆符合預期。workflow 尚未推上 main，未在 GitHub 上實跑。用法寫入 `CLAUDE.md`。尚未 commit |

### 2026-11-30：回報腳本為 PiliBTR 自動開 GitHub issue（PiliBTR 對話中修改）

| 項目 | 內容 |
|---|---|
| 請求 | PiliBTR 的 App 內回報自動在 GitHub 開 issue，開發者在 issue 回覆後回報者能在 App 看到 |
| 結果 | `docs/report-gmail/apps_script.gs` 新增 `createIssue`：只對 `app == PiliBTR` 且 `publicIssue == true` 的回報在 `gordonpow/PiliBTR` 開 issue，只放編號、類型、版本、裝置、Android 與描述，日誌與安裝 ID 只寄信；token 放指令碼屬性 `GITHUB_TOKEN`，失敗不影響寄信，信件加 issue 網址；README 新增第六節部署步驟。PiliBTRTV 的回報照舊只寄信。node 模擬測試通過；未 commit，需重新部署 Apps Script |

### 2026-11-30：發布 v1.2.2-btr.31

| 項目 | 內容 |
|---|---|
| 請求 | commit 並發布 btr.31 |
| 結果 | commit `28f5dbd`（#73 原生崩潰堆疊與設定摘要）、`d3b744e`（#74 閃退自動回報、#75 App 內開發者回覆）、`f3531b6`（#76 `/reply` 同步 Action）、`079d7ff`（`CLAUDE.md`）、`4d2c0ef`（版本 `1.2.2-btr.31+35`）、發布說明 `docs/work/release-btr.31/release-notes-btr.31.md`。排除另一工作階段修改的 `docs/report-gmail/`（PiliBTR 自動開 issue），以及只有排版差異的 `btr_config.dart`、`app_restart.dart` 與 `img/`、`log/`。`flutter analyze` 無問題、343 項測試通過；versionCode 2035／1035，簽章 `17fcf8ed…`。已 push，GitHub Release v1.2.2-btr.31 已發布，F-Droid workflow 成功且 `index-v1.json` 含 btr.31。#74–#76 已關閉並留版本；#73 保持開啟。於 #73 以 `/reply ATQT3C need_info` 留言，Action 成功（bot commit `8380819`，raw 檔已含 ATQT3C）並回覆 ✅ |

### 2026-12-03：快轉縮圖列、長留言捲動、留言回覆、電視回報同步 GitHub（#78–#81）

| 項目 | 內容 |
|---|---|
| 請求 | 1. 快轉預覽改成 Netflix TV 式多張縮圖，選取固定在中間。2. 長留言看不完，下鍵直接跳下一則。3. 留言按確認鍵看回覆。4. 使用者回報還是無法與 GitHub 同步 |
| 結果 | #78 `seek_thumbnail_strip.dart`：中央大卡固定在畫面中間、左右各 3 張鄰格（越遠越淡），保留 #69 的位置畫面與抽幀（無雪碧圖時中央先抽、再抽鄰格，LRU 快取 40 格）。#79 `info_panel.dart`：留言超出畫面時上下鍵先在留言內捲動。#80 新增 `ReplyApi.getSubReplies`（`x/v2/reply/reply`）與 `parseSubReplyPage`，確認鍵開回覆頁，返回／左鍵回列表（播放器返回鍵先呼叫 `InfoPanelState.handleBack`）。#81 原因：`apps_script.gs` 只對 PiliBTR 開 issue、TV 未送 `publicIssue`；App 改送 `publicIssue`、`description`，手機頁註明文字會公開；腳本對 PiliBTRTV 在本 repo 開 issue、`回覆 XXXXXX` 改在原 issue 留言；`/reply` 在 `[回報 XXXXXX]` issue 可省略編號。需要使用者把 token 加入 PiliBTRTV repo 並重新部署 Apps Script。`flutter analyze` 無問題、345 項測試通過。未做獨立審查（UI 與腳本，主對話自我檢查）。另：誤用 `dart format lib test` 讓 17 個無關檔案只有排版變更，commit 時需排除 |

### 2026-12-04：發布 v1.2.2-btr.32

| 項目 | 內容 |
|---|---|
| 請求 | 使用者已重新部署 Apps Script（token 加入 PiliBTRTV），要求 commit 並發布新版 |
| 結果 | commit `88e7413`（#78）、`41381b2`（#79、#80）、`d882300`（#81，含先前 PiliBTR 自動開 issue 的 `docs/report-gmail/`）、`b979a42`（英文語言包補齊 73 條、`update_service` 段落標題加入排除清單，未翻譯 0）、`56e38bf`（版本 `1.2.2-btr.32+36`）、發布說明 `docs/work/release-btr.32/release-notes-btr.32.md`。排除只有排版差異的 `btr_config.dart`、`app_restart.dart`、`img/` 與 17 個被 `dart format` 改到的檔案。`flutter analyze` 無問題、345 項測試通過；versionCode 2036／1036，`libapp.so` 內含 `v1.2.2-btr.32`，arm64-v8a 39.6MB、armeabi-v7a 33.1MB。簽章 `17fcf8ed…`。已 push（`cf3762f`），GitHub Release v1.2.2-btr.32 已發布，F-Droid workflow 成功；#78–#81 已關閉並留版本。功能面未經實機驗證 |

### 2026-12-07：分析 btr.32 的 5 份使用者回報（#82–#86）

| 項目 | 內容 |
|---|---|
| 請求 | 提供 5 份回報檔（36TDJ3、36RGS7、VNXHWK、GMJZJ8、A84SBH） |
| 結果 | 逐份分析 log 並開 issue：#82 36RGS7 MOKA 4KTV 開播 4 秒後 `libflutter.so` SIGSEGV（第一份有原生堆疊，主執行緒 Looper 回呼，platformView＋AV1＋Realtek；已在 #73 留言連結）；#83 36TDJ3 BV1Rek6z8EGs 所有畫質／編碼都 `Source error`；#84 VNXHWK 換 P 後快轉預覽全黑，原因是雪碧圖主機 `bimp.hdslb.com` 連線逾時約 130 秒、無備援主機、錯誤未攔截；#85 GMJZJ8 沒有聲音，log 無音訊錯誤，需使用者補充；#86 A84SBH 暫停約 23 分鐘後開新影片初始化卡 35 秒才 `Source error`、畫面全黑無載入圈圈，離開後舊頁面重試仍在背景進行。發現：這 5 份 btr.32 回報都沒有自動開 issue（#81 的 Apps Script 同步可能仍未生效）。尚未修改程式碼 |

### 2026-12-07：修正 btr.32 回報的問題（#82–#86，未 commit）

| 項目 | 內容 |
|---|---|
| 請求 | 全部都修改 |
| 結果 | #84 `videoshot_api.dart` 新增 `SpriteFileService`：連線 5 秒、回應標頭 8 秒、資料間隔 10 秒上限，`bimp.hdslb.com` 失敗改用 `boss.hdslb.com`（實測同路徑同尺寸，0.8 秒 vs 15 秒），連不上的主機 10 分鐘內排後面；預載與 precache 錯誤改為 log；`seek_thumbnail_strip.dart` 載入中在該格顯示圈圈、失敗顯示圖示（原本佔位因負位移畫在卡片外）。#86 `playback_preparer.dart` 與 PGC 路徑在每次重試前後檢查取消，離開後不再重試、不覆寫 MPD；`btr_proxy.dart` 開播請求等回應標頭 8 秒逾時就換網址，`http11Dio` 加 6 秒連線逾時，失敗回乾淨的 502；載入超過 10 秒記錄狀態 log。#83 上游非 2xx／連線失敗寫入 log（`🎬 [BTR]`，同訊息 10 秒一次）。#85 「播放中」log 加音量，接手暖機播放器 2 秒後音量仍 < 1 就記錄並重設；於 #85 `/reply GMJZJ8 need_info` 請使用者補充（Action ✅）。#82 用 engine `89c39edf` symbols 解析：崩在 `AndroidExternalViewEmbedder::CreateSurfaceIfNeeded`（platformView overlay surface 為 null）；原生模式播放頁開啟時記標記，下次啟動（`main()` 先取出標記）若上次是原生崩潰且頂層在 `libflutter.so`（或 Android 12 以下沒有堆疊），自動改相容模式並 toast。新增 `test/report_fixes_1207_test.dart`。Sonnet 審查 12 條：採用 6 條（舊 Android 無 trace、標記提早取出、逾時後排掉晚到回應、只對連線失敗降級主機、乾淨 502、unawaited），第 9 條不成立（`disposePlayer` 會清 `videoController`）。`flutter analyze` 無問題、354 項測試通過、語言包未翻譯 0。x64 release 已裝到 TV 模擬器，功能尚未驗證 |

### 2026-12-07：回報仍未自動開 GitHub issue

| 項目 | 內容 |
|---|---|
| 請求 | 回報還是不會同步到 GitHub issue |
| 結果 | 查證：App btr.32 一律送 `publicIssue: true`；用 curl 送測試回報 ZTEST7，腳本有處理（重送回 `dup`）但沒有開 issue；PiliBTR、PiliBTRTV 兩個 repo 都從未自動開過 issue，問題在 Apps Script 端（部署未更新、缺 `UrlFetchApp` 授權或 token 權限），確切原因在回報信的「GitHub issue：（未建立：…）」。修改：`apps_script.gs` 加 `SCRIPT_VERSION = 3`（`doGet` 回傳 version）、`doPost` 回應帶 `issue`（網址或原因）、新增 `testGithub()` 在編輯器檢查 token 與授權；App `parseScriptResponse` 記錄 `issue`；README 加第八節排查步驟，curl 範例移除 `-X POST`（轉址後回 411）。需要使用者重新部署腳本 |

### 2026-12-07：回報自動開 issue 驗證成功

| 項目 | 內容 |
|---|---|
| 請求 | 使用者部署腳本 v3 並設定 `GITHUB_TOKEN` 後，要求測試電視版與手機版是否同步到 GitHub |
| 結果 | 原因確認為指令碼屬性缺 `GITHUB_TOKEN`。設定後測試：PiliBTRTV 開 issue 成功、PiliBTR（`app: PiliBTR`）開 issue 成功、「回覆 XXXXXX」在原 issue 留言成功、中文標題正常。限制：原 issue 剛建立約 1 分鐘內就回覆時，GitHub 搜尋索引尚未更新，會另開 issue。測試 issue（PiliBTRTV #87–#89、PiliBTR #137）已刪除 |

### 2026-12-07：發布 v1.2.2-btr.33

| 項目 | 內容 |
|---|---|
| 請求 | 幫我發布 |
| 結果 | commit `60508a5`（#84）、`2cdff3a`（#86、#83／#85 診斷）、`8f060fd`（#82）、`5eeed43`（回報腳本 v3）、版本 `1.2.2-btr.33+37`、發布說明 `docs/work/release-btr.33/release-notes-btr.33.md`。排除只有排版差異的 `btr_config.dart`、`app_restart.dart` 與 `img/`。`flutter analyze` 無問題、354 項測試通過；versionCode 2037／1037，`libapp.so` 內含 `v1.2.2-btr.33`，arm64-v8a 39.6MB、armeabi-v7a 33.1MB，簽章 `17fcf8ed…`。已 push，GitHub Release v1.2.2-btr.33 已發布，F-Droid workflow 成功且 `index-v1.json` 含 btr.33。#84、#86 由 commit 關閉；以 `/reply` 回覆 VNXHWK、A84SBH（resolved）、36RGS7（in_progress），均同步成功；#82、#83、#85 保持開啟並留版本。功能面未經實機驗證 |

### 2026-12-07：清理工作目錄

| 項目 | 內容 |
|---|---|
| 請求 | 全部處理（未 commit 的排版差異、img/ 與其他未追蹤檔案） |
| 結果 | `0d086c0` 移除誤 commit 的 `img/沒反應.jpg`，`.gitignore` 排除 `/img/`、`/log/`；`e492e72` `btr_config.dart`、`app_restart.dart` 排版；`d8f72d1` `.gitignore` 排除 `docs/work` 的 diff.patch、子代理提示與輸出、agy log、宣傳影片素材，補上 `feedback-1111/spec-review.md`。工作目錄已乾淨，皆已 push |

### 2026-12-10：修正 #92（播放中進螢幕保護、1080P 開頭畫面停住，未 commit）

| 項目 | 內容 |
|---|---|
| 請求 | 幫我解決 issue 問題 |
| 結果 | 開啟中的 issue：#85、#83、#82、#73、#67 都在等使用者回覆；#90、#91 沒有描述，日誌只寄到 Gmail；只處理 #92（Sony BRAVIA，btr.33）。(1) 螢幕保護：自動播下一部影片時用 pushReplacement，舊頁 dispose 時呼叫 `WakelockPlus.disable()` 會關掉新頁的常亮。新增 `lib/services/screen_awake.dart` 計算持有常亮的頁數，最後一頁離開才關閉，回到前景時重新開啟；`player_screen.dart`、`live_player_screen.dart` 改用它。(2) 畫面停住：`_stallTick` 加 `_checkFrozenVideo`。`FrozenVideoDetector`（`playback_perf.dart`）連續 3 次取樣（每 2 秒）已繪影格沒有增加、位置卻前進時，用同畫質、同編碼、目前位置重新載入，每個 cid 最多 2 次；tunneling、App 不在前景、取不到即時計數時不判斷。`PlayerStats.java` 新增 `renderedLive`。Sonnet 審查採用 3 項：只用即時影格計數、排除背景、`ScreenAwake.release()` 移到 dispose 最前面。`flutter analyze` 無問題，359 項測試通過；x86_64 release 已安裝到 TV 模擬器。未實機驗證 |

### 2026-12-10：把回報日誌同步到 issue

| 項目 | 內容 |
|---|---|
| 請求 | 把 report-8L4ZXN、report-4S3G4Y、report-3HCMHT 的日誌同步到 issue |
| 結果 | repo 是公開的，日誌裡的影片 BV 號、cid 與縮圖檔名先遮蔽，全文放在留言的折疊區塊。#92 留言附 3HCMHT 日誌與分析：AV1 1080P（`c2.mtk.av1.decoder`）開播後只繪出 4 個影格就停住，切換畫質後由既有偵測改用 AVC 才正常。#91 附 4S3G4Y 日誌，內容與 #92 幾乎相同，視為同一個問題。`report-8L4ZXN.txt` 不在 Downloads，#90 未同步 |

### 2026-12-10：同步 8L4ZXN 日誌到 #90、停住第 2 次改用其他編碼

| 項目 | 內容 |
|---|---|
| 請求 | report-8L4ZXN 下載完成，同步到 issue |
| 結果 | #90 留言附遮蔽後的日誌與分析：AV1 1080P 畫面停住重複 4 次（`rendered=4`／`5`，最長 30 秒），相容畫面模式也會發生；另有 `ERROR_CODE_IO_BAD_HTTP_STATUS` 與上游 HTTP 403／567。依此調整 `_checkFrozenVideo`：第 1 次同編碼重載，第 2 次用 `nextStallCodec` 改用下一個編碼。analyze 無問題、測試通過，x86_64 release 已重新安裝到 TV 模擬器。未 commit、未實機驗證 |

### 2026-12-10：之後的回報自動把日誌同步到 GitHub issue（未 commit、腳本未部署）

| 項目 | 內容 |
|---|---|
| 請求 | 之後使用者回報問題時，GitHub issue 要同步 log |
| 決定 | App 原本告知「診斷報告不會公開」，repo 是公開的；使用者選「遮蔽後公開＋改 App 說明」，只對新版送出的回報生效 |
| 結果 | App：`ReportSendService.send` 送 `publicLog`（預設 true）；閃退自動回報送 false（開關說明只提寄信）。`error_report_dialog.dart` 加「報告會公開在 GitHub issue：只保留診斷用的紀錄，並遮蔽影片編號、UID 與安裝 ID」，「不包含」移除「觀看紀錄」（log 本來就有影片編號）；`phone_feedback_page.dart` 兩處告知同步修改。Apps Script v4：`publicLogBlock` 在 issue 內文或回覆留言附折疊日誌；段落白名單（上次閃退、App、設定摘要、播放效能、最近 log），「最近 log」只留行首白名單標籤的行，App 截斷標記之後的行也當 log 過濾；遮蔽 BV、av／ep／ss、cid 類欄位（含 startCid 等前綴）、MID、網址參數、7 位數以上整數、安裝 ID；各段保留最新行（約 3.2 萬字）。Sonnet 隱私審查採用 6 項（ep= 未遮、駝峰欄位、長數字邊界、段落白名單、截斷、標籤錨定行首、自動回報不公開），不採用 CDN 節點 host 與垃圾填充（低風險）。node 測試 3 份真實日誌無 BV／cid 外洩；analyze 無問題、359 項測試通過。需要使用者把 `apps_script.gs` 貼到 Apps Script 並部署新版本 |

### 2026-12-10：發布 v1.2.2-btr.34

| 項目 | 內容 |
|---|---|
| 請求 | 幫我發布 |
| 結果 | 開 issue #93（回報日誌同步）。commit `70964eb`（#92 螢幕保護）、`e88fff3`（#92 畫面停住重新載入）、`66caa89`（#93 回報日誌遮蔽後公開、腳本 v4）、版本 `1.2.2-btr.34+38`、發布說明 `docs/work/release-btr.34/release-notes-btr.34.md`。`flutter analyze` 無問題、359 項測試通過；versionCode 2038／1038，`libapp.so` 內含 `v1.2.2-btr.34`，arm64-v8a 39.6MB、armeabi-v7a 33.1MB，簽章 `17fcf8ed…`；x86_64 已裝到 TV 模擬器。已 push，GitHub Release v1.2.2-btr.34 已發布，F-Droid workflow 成功（build、deploy）。以 `/reply 3HCMHT resolved` 回覆 #92，同步成功；#92、#93 已關閉。Apps Script v4 待使用者部署；功能面未經實機驗證 |

### 2026-12-13：分析回報 Q6LYFL、RXSCAY（螢幕保護、自動降到最低畫質，未 commit）

| 項目 | 內容 |
|---|---|
| 請求 | 使用者轉述：1. 自動播放下一部影片時電視進入螢幕保護；2. 有些影片會自己調到最低畫質 |
| 結果 | 開 issue #97。畫質：Q6LYFL 日誌中最高只有 720P 的影片開播選到 `qn=16`，原因是 `playback_api.dart` 找最接近畫質時排序方向寫反（上游原有）。新增 `closestQn()`（`playback_perf.dart`）選不超過目標的最高畫質，附單元測試。`flutter analyze` 無問題，`playback_perf_test.dart` 47 項通過；x64 已裝到 TV 模擬器，功能面待使用者測試；未做獨立審查（低風險）。螢幕保護：btr.34 已修（`70964eb`，常亮計數），程式碼中沒有其他關閉常亮的路徑，需確認使用者是否已更新到 btr.34。Q6LYFL 另有一次 ANR（GPU hang，stuck fence，Google TV Streamer），未處理 |

### 2026-12-13：發布 v1.2.2-btr.35

| 項目 | 內容 |
|---|---|
| 請求 | commit 並發布新版 |
| 結果 | commit `08ac5c8`（#97 最低畫質）、`3989632`（版本 `1.2.2-btr.35+39`）、`c2c3f6f`（發布說明 `docs/work/release-btr.35/release-notes-btr.35.md`）。`flutter analyze` 無問題、360 項測試通過；versionCode 2039／1039，`libapp.so` 內含 `v1.2.2-btr.35`，arm64-v8a 39.6MB、armeabi-v7a 33.1MB，簽章 `17fcf8ed…`。已 push，GitHub Release v1.2.2-btr.35 已發布，F-Droid workflow 成功且 index 已有 btr.35。#97 已關閉；尚未用 `/reply` 回覆 Q6LYFL。功能面未經實機驗證 |

### 2026-12-15：回報 6CL8QY（ANR）修正與安裝 CodeGraph

| 項目 | 內容 |
|---|---|
| 請求 | 1. 建置 colbymchenry/codegraph；2. 修復 report-6CL8QY |
| 結果 | CodeGraph：`npm i -g @colbymchenry/codegraph`（1.6.7），`codegraph install --target=claude --location=global --no-permissions` 註冊 MCP（安裝程式也在全域 CLAUDE.md 加了 CodeGraph 段落），`codegraph init` 索引 288 個檔案；`.gitignore` 加入 `.codegraph/`。6CL8QY（btr.35，Google TV Streamer，原生畫面模式＋Impeller）：開播 4K AV1 約 30 秒後 ANR，主執行緒卡在 `FlutterImageView.acquireLatestImage` 的 `Fence::waitForever`，與 #95（Q6LYFL）相同。修正：`CrashReportService.isNativeViewCrash` 也接受 ANR（`"main"` 執行緒堆疊含 `FlutterImageView.acquireLatestImage`），下次啟動自動改相容模式並提示，新增 3 項測試。`flutter analyze` 無問題、`report_fixes_1207_test.dart` 12 項通過；未做獨立審查（低風險）。#98 留言分析與 `/reply 6CL8QY in_progress`（手動改相容的步驟）。未 commit、未實機驗證 |

### 2026-12-15：發布 v1.2.2-btr.36

| 項目 | 內容 |
|---|---|
| 請求 | commit 並發布新版 |
| 結果 | commit `25ff74f`（#98 原生模式 ANR 自動改相容）、`70350bf`（忽略 `.codegraph/`）、`6084eaf`（版本 `1.2.2-btr.36+40`）、`9f36dcb`（發布說明 `docs/work/release-btr.36/release-notes-btr.36.md`）。363 項測試通過；versionCode 2040／1040，`libapp.so` 內含 `v1.2.2-btr.36`，arm64-v8a 39.6MB、armeabi-v7a 33.1MB，簽章 `17fcf8ed…`。第一次 push 因遠端有 `/reply` Action 的 commit 被拒，release 的 tag 先建在遠端舊 main，rebase 後 push 並把 tag 移到新 HEAD。GitHub Release v1.2.2-btr.36 已發布，已觸發 F-Droid workflow。功能面未經實機驗證 |
