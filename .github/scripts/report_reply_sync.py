"""把 GitHub issue 留言中的 /reply 指令同步到 report_status.json。

留言格式（第一行是指令，其餘是給使用者的回覆）：

    /reply ATQT3C need_info
    note: 需要你協助確認閃退情況        ← 可省略；省略時取回覆第一行
    感謝回報！請協助：
    1. ……

- 編號可用逗號分隔多個：/reply ATQT3C,ABC234
- 在 App 自動建立的 issue（標題含「[回報 XXXXXX]」）留言時可省略編號：
  /reply 或 /reply resolved
- 狀態可省略，預設 need_info；可用 need_info、in_progress、resolved、cannot_reproduce
- 回覆內容會去掉 Markdown 標題符號、粗體與反引號（App 以純文字顯示）

輸入：環境變數 COMMENT_BODY、ISSUE_TITLE；輸出：更新 report_status.json，並把結果摘要寫到
環境變數 SUMMARY_FILE 指定的檔案（給 workflow 回覆留言用）。不是 /reply 留言時不做事。
"""

import datetime
import json
import os
import re
import sys

STATUS_FILE = os.environ.get("STATUS_FILE", "report_status.json")
STATUSES = ("need_info", "in_progress", "resolved", "cannot_reproduce")
NOTE_MAX = 80
MESSAGE_MAX = 1500
ID_RE = re.compile(r"^[A-Z0-9]{6}$")
TITLE_ID_RE = re.compile(r"\[回報 ([A-Z0-9]{6})\]")


def clean(line: str) -> str:
    line = re.sub(r"^\s{0,3}#{1,6}\s+", "", line)  # Markdown 標題
    return line.replace("**", "").replace("`", "")


def parse(body: str, title: str = ""):
    lines = body.replace("\r\n", "\n").split("\n")
    head = lines[0].strip()
    m = re.match(r"^/reply(?:\s+(\S+))?(?:\s+(\S+))?\s*$", head)
    if not m:
        return None
    first, second = m.group(1), m.group(2)
    title_id = TITLE_ID_RE.search(title or "")
    # 省略編號：第一個參數是狀態（或沒有參數），編號取自 issue 標題
    if title_id and second is None and (first is None or first.lower() in STATUSES):
        ids = [title_id.group(1)]
        status = (first or "need_info").lower()
    else:
        if first is None:
            raise ValueError("缺少回報編號：/reply <編號> [狀態]（issue 標題沒有「[回報 XXXXXX]」）")
        ids = [x.strip().upper() for x in first.split(",") if x.strip()]
        status = (second or "need_info").lower()
    bad = [x for x in ids if not ID_RE.match(x)]
    if not ids or bad:
        raise ValueError(f"回報編號不正確：{', '.join(bad) or '（空白）'}（應為 6 碼英數）")
    if status not in STATUSES:
        raise ValueError(f"狀態不正確：{status}（可用 {', '.join(STATUSES)}）")

    rest = lines[1:]
    note = None
    if rest and re.match(r"^\s*note\s*[:：]", rest[0], re.I):
        note = re.sub(r"^\s*note\s*[:：]\s*", "", rest[0], flags=re.I).strip()
        rest = rest[1:]
    message = "\n".join(clean(l).rstrip() for l in rest).strip()
    message = re.sub(r"\n{3,}", "\n\n", message)
    if not message:
        raise ValueError("回覆內容是空的：指令下一行開始寫給使用者的內容")
    if not note:
        note = message.split("\n", 1)[0].strip()
    return ids, status, note[:NOTE_MAX], message


def main() -> int:
    body = os.environ.get("COMMENT_BODY", "")
    summary_path = os.environ.get("SUMMARY_FILE")

    def summary(text: str):
        if summary_path:
            with open(summary_path, "w", encoding="utf-8") as f:
                f.write(text)

    try:
        parsed = parse(body, os.environ.get("ISSUE_TITLE", ""))
    except ValueError as e:
        summary(f"⚠️ 沒有同步到 App：{e}")
        return 1
    if parsed is None:
        return 0
    ids, status, note, message = parsed

    truncated = len(message) > MESSAGE_MAX
    message = message[:MESSAGE_MAX]
    taipei = datetime.timezone(datetime.timedelta(hours=8))
    today = datetime.datetime.now(taipei).strftime("%Y-%m-%d")

    try:
        with open(STATUS_FILE, encoding="utf-8") as f:
            data = json.load(f)
    except FileNotFoundError:
        data = {"version": 1, "reports": {}}
    reports = data.setdefault("reports", {})
    for rid in ids:
        reports[rid] = {"status": status, "note": note, "message": message, "updated": today}
    with open(STATUS_FILE, "w", encoding="utf-8") as f:
        json.dump(data, f, ensure_ascii=False, indent=2)
        f.write("\n")

    text = f"✅ 已同步到 App（{', '.join(ids)}，狀態 `{status}`，{today}）。使用者更新到 btr.31 以上版本後，會在 App 內看到這則回覆。"
    if truncated:
        text += f"\n⚠️ 回覆超過 {MESSAGE_MAX} 字，App 內只顯示前 {MESSAGE_MAX} 字。"
    summary(text)
    return 0


if __name__ == "__main__":
    sys.exit(main())
