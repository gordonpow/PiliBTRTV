# 一鍵回報：Apps Script 部署步驟

使用者在 App 按下問題類型後，報告會 POST 到你部署的 Google Apps Script，由腳本寄信到你的 Gmail（報告以 `.txt` 附件附上）。不需要伺服器，也不需要寫程式。

## 一、建立專案並貼上程式碼

1. 用你要收信的 Google 帳號登入，開啟 <https://script.google.com>。
2. 左上角按「新專案」。
3. 把編輯器裡原本的內容全部刪掉，貼上 `docs/report-gmail/apps_script.gs` 的全部內容。
4. （選填）要寄到別的信箱，把 `const TO = '';` 改成 `const TO = 'you@example.com';`。留空就寄給部署的這個帳號。
5. 按「儲存」（磁碟片圖示），專案名稱可取 `PiliBTRTV Report`。

## 二、部署為網頁應用程式

1. 右上角「部署」>「新增部署作業」。
2. 左邊齒輪選「網頁應用程式」。
3. 設定：
   - 說明：隨意，例如 `v1`
   - **執行身分：我**（一定要選「我」，否則寄不出信）
   - **誰可以存取：所有人**（App 沒有登入 Google，選別的會回登入頁，導致送出失敗）
4. 按「部署」。

## 三、授權

第一次部署會要求授權：

1. 按「授權存取」，選你的帳號。
2. 出現「Google 尚未驗證這個應用程式」是正常的（這是你自己的腳本）。按左下「進階」，再按「前往 PiliBTRTV Report（不安全）」。
3. 權限是「以你的身分寄送電子郵件」與「連線至外部服務」，按「允許」。

## 四、取得網址並填入 App

1. 部署完成後複製「網頁應用程式網址」，結尾是 `/exec`。
2. 貼到 `lib/config/report_config.dart`：

   ```dart
   const String kReportScriptUrl = 'https://script.google.com/macros/s/xxxx/exec';
   ```

3. 重新建置 App。網址留空時，App 會退回手機 QR 流程。

## 五、測試（curl）

先確認網址是公開的（應回 `{"ok":true,"service":"PiliBTR report"}`）：

```
curl -L "https://script.google.com/macros/s/xxxx/exec"
```

送一封測試報告（編號必須是 6 碼大寫英數字；`-L` 會跟隨 Google 的 302 轉址）：

```
curl -L "https://script.google.com/macros/s/xxxx/exec" \
  -H "Content-Type: text/plain;charset=utf-8" \
  --data-binary '{"id":"TEST23","installId":"curltest0000001","category":"其他","version":"test","device":"curl","android":"-","report":"hello"}'
```

回 `{"ok":true,"id":"TEST23"}` 且 Gmail 收到信就成功。同一編號再送一次會回 `"dup":true`，不會重寄。

限制：單一裝置每小時 5 封、全部裝置每小時 30 封、單一報告約 1 MB 以內、Gmail 每日寄信額度用完會回 `quota`。

## 六、更新腳本（網址不變）

修改程式碼並儲存後，**還要發新版本才會生效**：

1. 「部署」>「管理部署作業」。
2. 按既有部署旁的鉛筆（編輯）。
3. 「版本」選「新版本」，按「部署」。

不要用「新增部署作業」，那會產生新的網址，App 內的網址就要跟著改。

## 常見問題

- App 顯示「送出失敗（腳本未公開）」：「誰可以存取」沒設成「所有人」，請依第二節重新部署。
- 收不到信：檢查垃圾郵件，或到 Apps Script 左側「執行作業」看錯誤。

## 更新腳本（網址不變）

PiliBTR（手機版）也用同一個腳本，送出時帶 `"app":"PiliBTR"`，信件標題會是 `[PiliBTR 回報 編號]`；PiliBTRTV 不帶 `app`，標題維持 `[PiliBTRTV 回報 編號]`。

更新腳本後要重新部署，網址才會套用新版：

1. 在 script.google.com 打開專案，把 `apps_script.gs` 的新內容貼上並儲存。
2. 「部署」>「管理部署作業」，選現有的部署作業，按鉛筆圖示編輯。
3. 「版本」選「新版本」，按「部署」。網址不會改變。
4. 用 `curl -L "<網址>"` 確認回應是 `{"ok":true,"service":"PiliBTR report"}`。

## 六、PiliBTR 回報自動開 GitHub issue（選用）

PiliBTR 新版送出回報時會帶 `publicIssue: true`，腳本會在 `gordonpow/PiliBTR` 開一個 issue。issue 只放回報編號、類型、版本、裝置型號、Android 版本與描述；日誌與安裝 ID 只寄到信箱。舊版 App 與 PiliBTRTV 的回報照舊只寄信。

issue 內文含「回報 XXXXXX」，PiliBTR repo 的 `report_status_sync` workflow 會把 issue 編號寫進 `report_status.json`，回報者就能在 App「回報紀錄」看到開發者在 issue 的留言。

1. 建立 GitHub token：GitHub → Settings → Developer settings → Personal access tokens → **Fine-grained tokens** → Generate new token。
   - Repository access：Only select repositories → `gordonpow/PiliBTR`
   - Permissions → Repository permissions → **Issues：Read and write**（其他都不用）
   - 設定到期日，到期前要重新產生並更新步驟 2 的值。
2. Apps Script 編輯器左側「專案設定」（齒輪）→「指令碼屬性」→「新增指令碼屬性」：屬性 `GITHUB_TOKEN`，值貼上 token。**不要把 token 寫進程式碼。**
3. 貼上新版 `apps_script.gs`、儲存。
4. 「部署」→「管理部署作業」→ 編輯（鉛筆）→ 版本選「新版本」→ 部署。網址不變，App 不用改。
5. 測試（`publicIssue` 必須是 true）：

   ```
   curl -L "https://script.google.com/macros/s/xxxx/exec" \
     -H "Content-Type: text/plain;charset=utf-8" \
     --data-binary '{"app":"PiliBTR","id":"TEST45","installId":"curltest0000001","category":"其他","version":"test","device":"curl","android":"-","report":"hello","publicIssue":true,"description":"測試自動開 issue"}'
   ```

   Gmail 信件會多一行「GitHub issue：<網址>」，repo 會出現 `[回報 TEST45] 其他：測試自動開 issue`。測完刪除該 issue（編號以 TEST 開頭的回報不會寫入狀態檔）。沒有設定 `GITHUB_TOKEN`、token 失效或 GitHub 出錯時，信件顯示「（未建立）」，寄信不受影響。

## 七、PiliBTRTV 回報自動開 GitHub issue

PiliBTRTV btr.32 以上送出回報時也會帶 `publicIssue: true` 與 `description`（手機輸入的文字；電視上一鍵送出的錯誤回報沒有描述），腳本在 `gordonpow/PiliBTRTV` 開 issue，標題為 `[回報 XXXXXX] 類型：描述`。回報者用「用手機回覆」送出的 `回覆 XXXXXX`，會改成在原回報的 issue 留言（用標題搜尋；找不到才另開 issue）。

1. 第六節的 fine-grained token 編輯 Repository access，加入 `gordonpow/PiliBTRTV`（Issues：Read and write）。沒有加入時信件會顯示「（未建立：GitHub HTTP 403…）」或 404。
2. 貼上新版 `apps_script.gs`、儲存，「管理部署作業」→ 編輯 → 新版本 → 部署。
3. 開發者在這類 issue 留言時，第一行可直接寫 `/reply` 或 `/reply resolved`，編號從標題取得（`.github/workflows/report-reply-sync.yml`）。
4. btr.31 以前的 PiliBTRTV 不會送 `publicIssue`，回報照舊只寄信。

## 八、issue 沒有自動建立時

1. 用瀏覽器開腳本網址。回應有 `"version":3` 才是最新版；沒有 `version` 代表部署的還是舊程式碼，請依第六節「管理部署作業 → 編輯 → 版本選新版本 → 部署」（只按儲存不會更新網址上的版本）。
2. 在 Apps Script 編輯器上方的函式選單選 `testGithub`，按「執行」。
   - 第一次會要求授權「連線至外部服務」，請允許。舊部署只授權過寄信時，`UrlFetchApp` 會失敗，所以 issue 一直開不起來。授權後要再部署一次新版本。
   - 「執行記錄」每個 repo 都要是 ✅。❌ HTTP 404／403：token 的 Repository access 沒有該 repo，或沒有 Issues：Read and write。❌ 沒有 GITHUB_TOKEN：補上指令碼屬性。
3. 用 curl 測試（不要加 `-X POST`，否則 Google 轉址後會回 411）：

   ```
   curl -L "https://script.google.com/macros/s/xxxx/exec" \
     -H "Content-Type: text/plain;charset=utf-8" \
     --data-binary '{"id":"TEST46","installId":"curltest0000001","category":"其他","version":"test","device":"curl","android":"-","report":"hello","publicIssue":true,"description":"測試自動開 issue"}'
   ```

   回應的 `issue` 欄位是 issue 網址就成功；否則是未建立的原因。測完刪除該 issue。
