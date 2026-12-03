Android TV 版第三方 B站用戶端，基於 BiliTV，加上「線程撕裂者」（BTR）多 CDN 播放加速。
An unofficial third-party Bilibili client for Android TV with BTR multi-CDN acceleration.

## 下載哪一個？ / Which APK?
- `PiliBTRTV-v1.2.2-btr.32-arm64-v8a.apk`：64 位元，大多數較新的電視盒和電視用這個。Most modern TVs and boxes.
- `PiliBTRTV-v1.2.2-btr.32-armeabi-v7a.apk`：32 位元，64 位元版裝不上時改用這個。Older 32-bit systems.
- 從 App 內更新或 F-Droid 套件庫更新時，會自動選擇符合裝置的版本。In-app update and the F-Droid repo pick the right one automatically.

## 新功能與改進
- **快轉預覽改為多張縮圖**（#78）：按左右鍵快轉時，畫面下方橫向顯示多張縮圖，選取的那張固定在中間並加框，縮圖隨進度往兩側捲動。
- **查看留言的回覆**（#80）：在留言分頁選到有回覆的留言，按確認鍵即可查看所有回覆；按返回鍵或左鍵回到留言列表。
- **回報會同步到 GitHub**（#81）：送出回報後，開發者會在 GitHub 上建立對應的問題追蹤。你在手機輸入的文字會公開，診斷報告不會公開，請勿填寫個人資料。
- 英文介面補上回報、閃退回報、投放、直播時移等新功能的翻譯。

## 修正
- 留言太長時看不到完整內容（#79）：現在按上下鍵會先在留言內捲動，看完才移到下一則。

## New and improved
- **Multi-thumbnail seek preview**: When seeking with left/right, a row of thumbnails appears. The selected one stays in the center with a frame, and the thumbnails scroll as you seek.
- **View comment replies**: In the Comments tab, select a comment that has replies and press OK to see them. Press Back or Left to return to the list.
- **Reports sync to GitHub**: Reports you send now create a tracking issue on GitHub. Text you type on your phone becomes public; diagnostic reports do not. Do not include personal information.
- Added English translations for reports, crash reports, casting and live time-shift.

## Fixes
- Long comments could not be read in full: Up/Down now scroll within the comment first, then move to the next one.

## 注意
- APK 使用與之前相同的金鑰簽署，可以直接覆蓋安裝。
- 64 位元版的版本號比較大。電視裝過 64 位元版之後，若要改裝 32 位元版，要先解除安裝。
