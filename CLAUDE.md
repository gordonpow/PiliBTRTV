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
