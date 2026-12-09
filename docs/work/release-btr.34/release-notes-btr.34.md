Android TV 版第三方 B站用戶端，基於 BiliTV，加上「線程撕裂者」（BTR）多 CDN 播放加速。
An unofficial third-party Bilibili client for Android TV with BTR multi-CDN acceleration.

## 下載哪一個？ / Which APK?
- `PiliBTRTV-v1.2.2-btr.34-arm64-v8a.apk`：64 位元，大多數較新的電視盒和電視用這個。Most modern TVs and boxes.
- `PiliBTRTV-v1.2.2-btr.34-armeabi-v7a.apk`：32 位元，64 位元版裝不上時改用這個。Older 32-bit systems.
- 從 App 內更新或 F-Droid 套件庫更新時，會自動選擇符合裝置的版本。In-app update and the F-Droid repo pick the right one automatically.

## 新功能與改進
- 送出錯誤報告時，診斷紀錄會遮蔽影片編號、UID 與安裝 ID 後附在 GitHub issue，方便其他人一起查看問題。自動閃退回報不會公開。

## 修正
- 自動播放下一部影片後，電視會進入螢幕保護。
- 影片開頭畫面停住、聲音繼續播放：偵測到畫面停住時會自動重新載入，必要時改用其他影片編碼。

## New and improved
- When you send an error report, its diagnostic log is attached to the GitHub issue after video IDs, UID and install ID are masked. Automatic crash reports are not made public.

## Fixes
- The TV entered its screensaver after the next video started automatically.
- At the start of a video, the picture froze while the sound kept playing: the player now reloads automatically when this happens, and switches to another video codec if needed.

## 注意
- APK 使用與之前相同的金鑰簽署，可以直接覆蓋安裝。
- 64 位元版的版本號比較大。電視裝過 64 位元版之後，若要改裝 32 位元版，要先解除安裝。
