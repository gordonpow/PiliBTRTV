Android TV 版第三方 B站用戶端，基於 BiliTV，加上「線程撕裂者」（BTR）多 CDN 播放加速。
An unofficial third-party Bilibili client for Android TV with BTR multi-CDN acceleration.

## 下載哪一個？ / Which APK?
- `PiliBTRTV-v1.2.2-btr.30-arm64-v8a.apk`：64 位元，大多數較新的電視盒和電視用這個。Most modern TVs and boxes.
- `PiliBTRTV-v1.2.2-btr.30-armeabi-v7a.apk`：32 位元，64 位元版裝不上時改用這個。Older 32-bit systems.
- 從 App 內更新或 F-Droid 套件庫更新時，會自動選擇符合裝置的版本。In-app update and the F-Droid repo pick the right one automatically.

## 新功能與改進
- **App 內更新只顯示更新內容**（#72）：更新對話框只列出新功能與修正，不再顯示整份發布頁文字。

## 修正
- **彈幕關閉後又自動開啟**（#71）：在播放器用控制列按鈕關閉彈幕後，下一部影片會再打開。現在會記住關閉狀態。

## New and improved
- **In-app update shows only what changed**: The update dialog now lists only new features and fixes, not the whole release page.

## Fixes
- **Danmaku turned itself back on**: Turning danmaku off with the player control bar button did not persist, so the next video turned it back on. The setting is now saved.

## 注意
- APK 使用與之前相同的金鑰簽署，可以直接覆蓋安裝。
- 64 位元版的版本號比較大。電視裝過 64 位元版之後，若要改裝 32 位元版，要先解除安裝。
