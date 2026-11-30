# PiliBTRTV 專案規則

## 發布說明（GitHub Release 內文）

App 內更新對話框只顯示發布說明中的特定段落（`UpdateService.releaseChanges()`，`lib/services/update_service.dart`）。撰寫發布說明時必須遵守：

- 新增與修改的功能放在以下四個段落，標題文字必須**完全相同**（用 `##` 標題）：
  - `## 新功能與改進`
  - `## 修正`
  - `## New and improved`
  - `## Fixes`
- 中文介面只顯示前兩段，英文介面只顯示後兩段。
- 下載說明、注意事項、專案介紹等發布頁專用文字放在其他段落，App 內不會顯示。
- 段落內用 `- ` 清單；`**粗體**` 與反引號會在 App 內被去掉，不要依賴其他 Markdown 格式（連結、表格、圖片）傳達內容。
- 四個段落都找不到時，App 會顯示整份內文。
- 要改段落標題時，同時修改 `update_service.dart` 的 `_zhSections`／`_enSections` 與 `test/release_changes_test.dart`。

## 回覆使用者的回報（App 內顯示）

使用者在 App 內送出的回報有 6 碼編號（例如 `ATQT3C`，Gmail 主旨與附檔名都有）。開發者對某份回報的回覆寫在 repo 根目錄的 `report_status.json`，push 到 `main` 後，送出該回報的裝置在啟動或回到前景時（至少間隔 1 小時）會跳出「開發者回覆了你的回報」對話框。

```json
"ATQT3C": {
  "status": "need_info",
  "note": "需要你協助確認閃退情況",
  "message": "感謝回報！請協助：\n1. 設定 → 播放設定 → 繪圖引擎，看目前是哪一個。\n2. ……\n3. 完成後按「用手機回覆」告訴我結果。",
  "updated": "2026-11-30"
}
```

- `status`：`need_info`（需要你的回覆，對話框預設焦點在「用手機回覆」）、`in_progress`、`resolved`、`cannot_reproduce`。
- `note`：80 字內的短說明，顯示在回報紀錄列表。
- `message`：給使用者的完整回覆（最多 1500 字，`\n` 換行）。**有 `message` 才會主動跳出**。需要使用者操作時，寫出逐步的選單路徑（用 App 內實際的選項名稱，先對照程式碼確認）、要觀察什麼、要回覆什麼。
- `updated`：日期。改了 `message` 或 `updated`，使用者會再看到一次。
- 使用者按「用手機回覆」後，回覆會連同診斷報告寄到 Gmail，主旨類別為 `回覆 <編號>`；新回覆本身也有新的編號。
- 只有含此功能的版本（btr.30 之後）才會顯示 `message`；舊版不認得 `need_info`，該筆會被略過。
- 同一個問題有 GitHub issue 時，issue 留言與 `message` 內容保持一致。

### 從 GitHub issue 留言同步回覆（`.github/workflows/report-reply-sync.yml`）

repo 擁有者在任何 issue 留言，第一行寫 `/reply <回報編號> [狀態]`，GitHub Action 會把其餘內容寫進 `report_status.json` 並 push 到 `main`，再於該 issue 留言回報結果（✅ 已同步／⚠️ 錯誤原因）。

```
/reply ATQT3C need_info
note: 需要你協助確認閃退情況
感謝回報！請協助：
1. 設定 → 播放設定 → 繪圖引擎，看目前是哪一個。
2. 完成後按「用手機回覆」告訴我結果。
```

- 編號可用逗號分隔多個（`/reply ATQT3C,ABC234`）；狀態省略時為 `need_info`。
- `note:` 行可省略，省略時取回覆第一行（截到 80 字）。
- Markdown 標題符號、粗體與反引號會被去掉（App 以純文字顯示）；超過 1500 字會截斷並在留言提醒。
- 編輯該則留言會重新同步（內容改變，使用者會再看到一次）。
- 只接受 `author_association == OWNER` 的留言，其他人的 `/reply` 會被忽略。
- 腳本：`.github/scripts/report_reply_sync.py`；workflow 要在 `main` 上才會生效。
