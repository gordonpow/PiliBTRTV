Android TV 版第三方 B站用戶端，基於 BiliTV，加上「線程撕裂者」（BTR）多 CDN 播放加速。
An unofficial third-party Bilibili client for Android TV with BTR multi-CDN acceleration.

## 下載哪一個？ / Which APK?
- `PiliBTRTV-v1.2.2-btr.33-arm64-v8a.apk`：64 位元，大多數較新的電視盒和電視用這個。Most modern TVs and boxes.
- `PiliBTRTV-v1.2.2-btr.33-armeabi-v7a.apk`：32 位元，64 位元版裝不上時改用這個。Older 32-bit systems.
- 從 App 內更新或 F-Droid 套件庫更新時，會自動選擇符合裝置的版本。In-app update and the F-Droid repo pick the right one automatically.

## 新功能與改進
- 「播放畫面模式」為原生時若播放中閃退，下次開啟會自動改為「相容」並提示，可在 設定 → 播放設定 改回。
- 錯誤報告會記錄更多播放與連線資訊，方便找出無法播放、沒有聲音等問題的原因。

## 修正
- 換影片後快轉預覽變成全黑：預覽圖主機連不上時會改用備援主機，載入中會顯示載入圈圈。
- 暫停很久後開新影片會卡住黑畫面：連線沒有回應時會更快換線路重試。
- 離開播放頁後，背景仍在重試載入剛才的影片。

## New and improved
- If the app crashes during playback in Native playback display mode, the next launch switches to Compatible mode and tells you. You can change it back in Settings → Playback.
- Error reports include more playback and connection details to help find the cause of playback failures and missing sound.

## Fixes
- Seek preview turned black after switching videos: when the preview image server cannot be reached, a backup server is used, and a loading indicator is shown.
- Opening a video after a long pause could stay on a black screen: playback now switches to another route sooner when a connection does not respond.
- After leaving the player, the app kept retrying the previous video in the background.

## 注意
- APK 使用與之前相同的金鑰簽署，可以直接覆蓋安裝。
- 64 位元版的版本號比較大。電視裝過 64 位元版之後，若要改裝 32 位元版，要先解除安裝。
