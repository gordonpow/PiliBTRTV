Android TV 版第三方 B站用戶端，基於 BiliTV，加上「線程撕裂者」（BTR）多 CDN 播放加速。
An unofficial third-party Bilibili client for Android TV with BTR multi-CDN acceleration.

## 下載哪一個？ / Which APK?
- `PiliBTRTV-v1.2.2-btr.36-arm64-v8a.apk`：64 位元，大多數較新的電視盒和電視用這個。Most modern TVs and boxes.
- `PiliBTRTV-v1.2.2-btr.36-armeabi-v7a.apk`：32 位元，64 位元版裝不上時改用這個。Older 32-bit systems.
- 從 App 內更新或 F-Droid 套件庫更新時，會自動選擇符合裝置的版本。In-app update and the F-Droid repo pick the right one automatically.

## 修正
- 部分裝置（例如 Google TV Streamer）在「播放畫面模式：原生」播放影片時，畫面會卡住、App 停止回應。發生後，下次開啟 App 會自動把播放畫面模式改為「相容」並提示，可在播放設定改回。

## Fixes
- On some devices (for example, Google TV Streamer), playback with Playback display mode set to Native could freeze the screen and make the app stop responding. After this happens, the app now switches Playback display mode to Compatible the next time it opens and shows a message. You can change it back in Playback settings.

## 注意
- APK 使用與之前相同的金鑰簽署，可以直接覆蓋安裝。
- 64 位元版的版本號比較大。電視裝過 64 位元版之後，若要改裝 32 位元版，要先解除安裝。
