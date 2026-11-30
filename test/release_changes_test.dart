import 'package:bili_tv_app/services/update_service.dart';
import 'package:flutter_test/flutter_test.dart';

const _body = '''
Android TV 版第三方 B站用戶端。

## 下載哪一個？ / Which APK?
- `a.apk`：64 位元。

## 新功能與改進
- **功能 A**（#70）：說明 A。

## 修正
- **修正 B**（#68）：說明 B。

## New and improved
- **Feature A**: Text A.

## Fixes
- **Fix B**: Text B.

## 注意
- APK 使用相同的金鑰簽署。
''';

void main() {
  test('只取中文新功能與修正段落', () {
    expect(
      UpdateService.releaseChanges(_body),
      '新功能與改進\n• 功能 A（#70）：說明 A。\n\n修正\n• 修正 B（#68）：說明 B。',
    );
  });

  test('英文介面取英文段落', () {
    expect(
      UpdateService.releaseChanges(_body, english: true),
      'New and improved\n• Feature A: Text A.\n\nFixes\n• Fix B: Text B.',
    );
  });

  test('找不到段落時回傳整份內文', () {
    expect(UpdateService.releaseChanges('只有一行'), '只有一行');
  });
}
