Android TV 版第三方 B站用戶端，基於 BiliTV，加上「線程撕裂者」（BTR）多 CDN 播放加速。
An unofficial third-party Bilibili client for Android TV with BTR multi-CDN acceleration.

## 下載哪一個？ / Which APK?
- `PiliBTRTV-v1.2.2-btr.29-arm64-v8a.apk`：64 位元，大多數較新的電視盒和電視用這個。Most modern TVs and boxes.
- `PiliBTRTV-v1.2.2-btr.29-armeabi-v7a.apk`：32 位元，64 位元版裝不上時改用這個。Older 32-bit systems.
- 從 App 內更新或 F-Droid 套件庫更新時，會自動選擇符合裝置的版本。In-app update and the F-Droid repo pick the right one automatically.

## 新功能與改進
- **影片卡片預覽持續播放並顯示彈幕**（#70）：游標停在影片卡片上時，預覽會一直播到移開或播完，不再 10 秒就停；預覽畫面上會顯示彈幕。可在「介面設定 → 預覽顯示彈幕」關閉，與播放頁的彈幕開關分開。
- **快轉預覽跟著進度條**（#69）：快退快進時，預覽圖會跟著進度條位置左右移動，並顯示該位置的畫面。影片沒有預覽縮圖時，改為直接擷取影片畫面。
- **新增「繪圖引擎」設定**（#67）：「播放設定 → 繪圖引擎」可改用「相容（Skia）」，重新啟動後生效。少數電視盒離開播放器後畫面會水平錯位，可以試試這個設定。

## 修正
- **長按彈幕／字幕鍵開啟的設定按返回直接關閉**（#68）：之前會跳到設定主選單。用長按開啟的字幕選單，選完字幕也會直接關閉。

## New and improved
- **Card previews keep playing, with danmaku**: The muted preview on a video card now plays until you move away or it ends, instead of stopping after 10 seconds. Danmaku is shown on the preview. Turn it off in Interface settings → Show danmaku in preview.
- **Seek preview follows the progress bar**: When seeking, the preview thumbnail moves along the progress bar and shows the frame at that position. Videos without preview thumbnails now use frames taken from the video.
- **New "Rendering engine" setting**: Playback settings → Rendering engine → Compatible (Skia). Takes effect after restart. Try it if the screen shifts sideways after leaving the player on some TV boxes.

## Fixes
- **Back closes settings opened by a long press**: Settings opened by long-pressing the danmaku or subtitle button now close on Back instead of going to the main settings menu.

## 注意
- APK 使用與之前相同的金鑰簽署，可以直接覆蓋安裝。
- 64 位元版的版本號比較大。電視裝過 64 位元版之後，若要改裝 32 位元版，要先解除安裝。
