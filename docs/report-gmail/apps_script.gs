// PiliBTRTV／PiliBTR 一鍵回報：接收 App 的 POST，寄信到開發者信箱。
// payload 的 app 欄位分辨來源（PiliBTR 會送 "PiliBTR"；沒有時視為 PiliBTRTV）。
// 部署：執行身分必須是「我」，存取權「所有人」。步驟見 README.md。
//
// PiliBTR v2.2.28 以上與 PiliBTRTV btr.32 以上會送 publicIssue: true
// （App 已告知使用者描述會公開），這時另外在該 App 的 GitHub repo 開一個 issue
// （需要指令碼屬性 GITHUB_TOKEN）。issue 只放回報編號、類型、版本、裝置與描述；
// 日誌與安裝 ID 只寄到信箱。PiliBTRTV 的「回覆 XXXXXX」改成在原回報的 issue 留言。

// 收件信箱；留空則寄給部署者自己（Session.getEffectiveUser）
const TO = '';
const MAX_RAW_CHARS = 1000000;
const PER_INSTALL_PER_HOUR = 5;
const GLOBAL_PER_HOUR = 30;
const GITHUB_REPOS = { PiliBTR: 'gordonpow/PiliBTR', PiliBTRTV: 'gordonpow/PiliBTRTV' };
const ISSUE_LABELS = {
  '錯誤回報': 'bug', '功能建議': 'enhancement',
  // PiliBTRTV 的類型
  '播放卡頓／畫面問題': 'bug', '無法登入': 'bug', '閃退／當機': 'bug',
  '無法播放': 'bug', '問題（手機輸入）': 'bug', '建議': 'enhancement'
};
const MAX_DESCRIPTION_CHARS = 2000;
// 每次修改腳本就加一，部署後用瀏覽器開網址確認 version 已更新
const SCRIPT_VERSION = 3;

function doPost(e) {
  const lock = LockService.getScriptLock();
  try {
    const raw = e && e.postData ? e.postData.contents : '';
    if (raw.length > MAX_RAW_CHARS) return out({ ok: false, error: 'size' });
    const d = JSON.parse(raw);

    const id = String(d.id || '');
    if (!/^[A-Z0-9]{6}$/.test(id)) return out({ ok: false, error: 'bad_id' });

    lock.waitLock(5000);
    const cache = CacheService.getScriptCache();

    // 去重：同一編號重送不再寄信
    if (cache.get('id_' + id)) return out({ ok: true, id: id, dup: true });

    const bucket = Math.floor(Date.now() / 3600000);
    const installKey = 'n_' + bucket + '_' +
      String(d.installId || 'unknown').replace(/[^A-Za-z0-9]/g, '').slice(0, 32);
    const globalKey = 'g_' + bucket;
    const n = Number(cache.get(installKey) || 0);
    const g = Number(cache.get(globalKey) || 0);
    if (n >= PER_INSTALL_PER_HOUR || g >= GLOBAL_PER_HOUR) {
      return out({ ok: false, error: 'rate' });
    }
    if (MailApp.getRemainingDailyQuota() < 1) {
      return out({ ok: false, error: 'quota' });
    }

    const to = TO || Session.getEffectiveUser().getEmail();
    const app = s(d.app) || 'PiliBTRTV';
    const issue = createIssue(d, id, app);
    const subject = '[' + app + ' 回報 ' + id + '] ' + s(d.category) + '｜' +
      s(d.version) + '｜' + s(d.device);
    const body = [
      'App：' + app,
      '回報編號：' + id,
      '類型：' + s(d.category),
      '版本：' + s(d.version),
      '裝置：' + s(d.device),
      'Android：' + s(d.android),
      '安裝 ID：' + s(d.installId),
      'GitHub issue：' + (issue.url || '（未建立：' + issue.reason + '）'),
      '',
      '完整報告見附件。'
    ].join('\n');
    MailApp.sendEmail({
      to: to,
      subject: subject,
      body: body,
      attachments: [
        Utilities.newBlob(String(d.report || ''), 'text/plain', 'report-' + id + '.txt')
      ]
    });

    cache.put(installKey, String(n + 1), 3600);
    cache.put(globalKey, String(g + 1), 3600);
    cache.put('id_' + id, '1', 21600);
    // issue 結果一併回傳，方便用 curl 或 App log 診斷（不含 token）
    return out({ ok: true, id: id, issue: issue.url || ('未建立：' + issue.reason) });
  } catch (err) {
    return out({ ok: false, error: 'server' });
  } finally {
    try { lock.releaseLock(); } catch (x) {}
  }
}

// 在 GitHub 開 issue（或在原回報的 issue 留言），回傳網址；
// 條件不符或失敗回空字串與原因（不影響寄信）。
function createIssue(d, id, app) {
  try {
    const repo = GITHUB_REPOS[app];
    if (!repo) return { url: '', reason: '未設定 ' + app + ' 的 repo' };
    if (d.publicIssue !== true) {
      return { url: '', reason: 'App 版本未送 publicIssue（PiliBTR 需 v2.2.28、PiliBTRTV 需 btr.32 以上）' };
    }
    const token = PropertiesService.getScriptProperties().getProperty('GITHUB_TOKEN');
    if (!token) return { url: '', reason: '指令碼屬性沒有 GITHUB_TOKEN' };

    const category = s(d.category);
    // PiliBTRTV「回覆 XXXXXX」：在原回報的 issue 留言；找不到才另開 issue
    const replyTo = /^回覆 ([A-Z0-9]{6})$/.exec(category);
    if (replyTo) {
      const num = findIssue(repo, replyTo[1], token);
      if (num) return commentIssue(repo, num, id, d, token);
    }
    const desc = String(d.description == null ? '' : d.description)
      .trim().slice(0, MAX_DESCRIPTION_CHARS);
    const oneLine = desc.replace(/\s+/g, ' ');
    const title = '[回報 ' + id + '] ' + category +
      (oneLine ? '：' + oneLine.slice(0, 50) + (oneLine.length > 50 ? '…' : '') : '');
    // 描述放在程式碼區塊內：不會被當成 Markdown，@ 也不會通知別人。
    const fenced = desc.replace(/~{4,}/g, '~~~');
    const body = [
      '回報 ' + id,
      '',
      '- 類型：' + category,
      '- 版本：' + s(d.version),
      '- 裝置：' + s(d.device),
      '- Android：' + s(d.android),
      '',
      '### 描述',
      '',
      desc ? '~~~~text\n' + fenced + '\n~~~~' : '（未填寫）',
      '',
      '---',
      '此 issue 由 App 內回報自動建立，完整日誌只寄給開發者。' +
        (app === 'PiliBTRTV'
          ? '開發者以 /reply 開頭的留言，回報者可以在 App 內看到。'
          : '開發者在這裡的留言，回報者可以在 App「回報紀錄」看到。')
    ].join('\n');
    const label = ISSUE_LABELS[category];

    const res = UrlFetchApp.fetch('https://api.github.com/repos/' + repo + '/issues', {
      method: 'post',
      contentType: 'application/json',
      headers: githubHeaders(token),
      payload: JSON.stringify({ title: title, body: body, labels: label ? [label] : [] }),
      muteHttpExceptions: true
    });
    const code = res.getResponseCode();
    if (code !== 201) {
      return { url: '', reason: 'GitHub HTTP ' + code + ' ' + res.getContentText().slice(0, 200) };
    }
    return { url: String(JSON.parse(res.getContentText()).html_url || ''), reason: '' };
  } catch (err) {
    return { url: '', reason: '例外 ' + String(err).slice(0, 200) };
  }
}

function githubHeaders(token) {
  return {
    Authorization: 'Bearer ' + token,
    Accept: 'application/vnd.github+json',
    'X-GitHub-Api-Version': '2022-11-28'
  };
}

// 依標題「[回報 XXXXXX]」找原回報的 issue 編號；找不到回傳 0。
function findIssue(repo, reportId, token) {
  const q = 'repo:' + repo + ' is:issue in:title "[回報 ' + reportId + ']"';
  const res = UrlFetchApp.fetch(
    'https://api.github.com/search/issues?per_page=5&q=' + encodeURIComponent(q),
    { headers: githubHeaders(token), muteHttpExceptions: true });
  if (res.getResponseCode() !== 200) return 0;
  const items = JSON.parse(res.getContentText()).items || [];
  for (let i = 0; i < items.length; i++) {
    if (String(items[i].title).indexOf('[回報 ' + reportId + ']') === 0) return items[i].number;
  }
  return 0;
}

// 回報者的回覆貼到原 issue 留言（描述同樣放在程式碼區塊內）。
function commentIssue(repo, num, id, d, token) {
  const desc = String(d.description == null ? '' : d.description)
    .trim().slice(0, MAX_DESCRIPTION_CHARS).replace(/~{4,}/g, '~~~');
  const body = [
    '回報者回覆（回報 ' + id + '，版本 ' + s(d.version) + '）',
    '',
    desc ? '~~~~text\n' + desc + '\n~~~~' : '（未填寫）'
  ].join('\n');
  const res = UrlFetchApp.fetch(
    'https://api.github.com/repos/' + repo + '/issues/' + num + '/comments', {
      method: 'post',
      contentType: 'application/json',
      headers: githubHeaders(token),
      payload: JSON.stringify({ body: body }),
      muteHttpExceptions: true
    });
  const code = res.getResponseCode();
  if (code !== 201) {
    return { url: '', reason: 'GitHub 留言 HTTP ' + code + ' ' + res.getContentText().slice(0, 200) };
  }
  return { url: String(JSON.parse(res.getContentText()).html_url || ''), reason: '' };
}

// 瀏覽器直接開網址時的簡單回應（檢查部署是否公開）。
// version 用來確認「網頁應用程式」部署的是最新版程式碼。
function doGet() {
  return out({ ok: true, service: 'PiliBTR report', version: SCRIPT_VERSION });
}

// 在 Apps Script 編輯器選這個函式按「執行」：檢查 GITHUB_TOKEN 能否在兩個 repo 開 issue。
// 第一次執行會要求「連線至外部服務」授權（UrlFetchApp），授權後部署的網頁應用程式才能呼叫 GitHub。
// 結果看「執行記錄」。不會真的開 issue。
function testGithub() {
  const token = PropertiesService.getScriptProperties().getProperty('GITHUB_TOKEN');
  if (!token) {
    Logger.log('❌ 指令碼屬性沒有 GITHUB_TOKEN（專案設定 → 指令碼屬性）');
    return;
  }
  Object.keys(GITHUB_REPOS).forEach(function (app) {
    const repo = GITHUB_REPOS[app];
    const res = UrlFetchApp.fetch('https://api.github.com/repos/' + repo,
      { headers: githubHeaders(token), muteHttpExceptions: true });
    const code = res.getResponseCode();
    if (code !== 200) {
      Logger.log('❌ ' + repo + '：HTTP ' + code + '（token 沒有這個 repo 的權限，或 token 已過期）');
      return;
    }
    const perms = JSON.parse(res.getContentText()).permissions || {};
    // fine-grained token 不回 permissions 時，以 issues API 試讀確認
    const issues = UrlFetchApp.fetch('https://api.github.com/repos/' + repo + '/issues?per_page=1',
      { headers: githubHeaders(token), muteHttpExceptions: true });
    Logger.log((issues.getResponseCode() === 200 ? '✅ ' : '❌ ') + repo +
      '：repo 可讀，issues API HTTP ' + issues.getResponseCode() +
      (perms.push === undefined ? '' : '，push=' + perms.push) +
      '（開 issue 需要 Issues: Read and write）');
  });
}

function s(v) {
  return String(v == null ? '' : v).slice(0, 80).replace(/[\r\n]/g, ' ');
}

function out(o) {
  return ContentService.createTextOutput(JSON.stringify(o))
    .setMimeType(ContentService.MimeType.JSON);
}
