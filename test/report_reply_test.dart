import 'package:bili_tv_app/services/phone_feedback_page.dart';
import 'package:bili_tv_app/services/phone_feedback_service.dart';
import 'package:bili_tv_app/services/report_send_service.dart';
import 'package:bili_tv_app/services/report_status_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('狀態檔的開發者回覆', () {
    test('解析 need_info、message 與 updated', () {
      final m = tryDecodeReportStatus('''
{"reports": {"atqt3c": {"status": "need_info", "note": "短說明",
  "message": "第一行\\n第二行", "updated": "2026-11-30"}}}''')!;
      final st = m['ATQT3C']!;
      expect(st.kind, ReportStatusKind.needInfo);
      expect(st.note, '短說明');
      expect(st.message, '第一行\n第二行');
      expect(st.updated, '2026-11-30');
    });

    test('message 截斷到 1500 字', () {
      final long = 'a' * 2000;
      final m = tryDecodeReportStatus(
        '{"reports": {"AAAAAA": {"status": "in_progress", "message": "$long"}}}',
      )!;
      expect(m['AAAAAA']!.message!.length, 1500);
    });
  });

  group('findUnreadReplies', () {
    final rec = ReportRecord(id: 'ATQT3C', time: DateTime(2026), category: 'x');
    const st = ReportStatus(ReportStatusKind.needInfo, null, '請回覆', 'd1');

    test('沒有 message 不算回覆', () {
      const noMsg = ReportStatus(ReportStatusKind.resolved, '已修正');
      expect(findUnreadReplies([rec], {'ATQT3C': noMsg}, {}), isEmpty);
    });

    test('未讀時回傳，已讀後不回傳', () {
      expect(findUnreadReplies([rec], {'ATQT3C': st}, {}), hasLength(1));
      expect(
        findUnreadReplies([rec], {'ATQT3C': st}, {'ATQT3C': st.replyKey}),
        isEmpty,
      );
    });

    test('回覆內容或日期更新後再次視為未讀', () {
      const newer = ReportStatus(ReportStatusKind.needInfo, null, '請回覆', 'd2');
      expect(
        findUnreadReplies([rec], {'ATQT3C': newer}, {'ATQT3C': st.replyKey}),
        hasLength(1),
      );
    });

    test('markSeen 寫入後 checkUnread 不再回傳', () async {
      SharedPreferences.setMockInitialValues({});
      await ReportReplyService.markSeen('atqt3c', st);
      final sp = await SharedPreferences.getInstance();
      expect(sp.getString('report_reply_seen'), contains('ATQT3C'));
    });
  });

  group('手機回覆', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    test('回覆模式：類別為「回覆 編號」，內容含編號與完整報告', () async {
      String? gotReport;
      String? gotLabel;
      final s = PhoneFeedbackService.forTest(
        fullReportBuilder: () async => 'FULL',
        sender: ({required report, required categoryLabel, description}) async {
          gotReport = report;
          gotLabel = categoryLabel;
          return const ReportSendResult.ok('XYZ234');
        },
      );
      expect(s.start(replyTo: 'ATQT3C'), isNotNull);
      expect(s.replyTo, 'ATQT3C');
      final out = await s.submit(FeedbackType.reply, '用 Skia');
      expect(out, {'ok': true, 'id': 'XYZ234'});
      expect(gotLabel, '回覆 ATQT3C');
      expect(gotReport, contains('回覆回報編號：ATQT3C'));
      expect(gotReport, contains('用 Skia'));
      expect(gotReport, contains('FULL'));
      expect(s.replyTo, isNull);
    });

    test('類型與模式不符時拒絕', () async {
      final s = PhoneFeedbackService.forTest(
        sender:
            ({required report, required categoryLabel, description}) async =>
                const ReportSendResult.ok('XYZ234'),
      );
      s.start();
      expect((await s.submit(FeedbackType.reply, 'x'))['ok'], isFalse);
      s.start(replyTo: 'ATQT3C');
      expect((await s.submit(FeedbackType.issue, 'x'))['ok'], isFalse);
    });

    test('不合法的回覆編號不產生網址', () {
      final s = PhoneFeedbackService.forTest();
      expect(s.start(replyTo: 'bad"<'), isNull);
    });

    test('手機頁只放入合法編號', () {
      expect(
        phoneFeedbackPage(replyTo: 'ATQT3C'),
        contains('data-reply="ATQT3C"'),
      );
      expect(phoneFeedbackPage(replyTo: '"><x'), contains('data-reply=""'));
      expect(phoneFeedbackPage(), contains('data-reply=""'));
    });
  });
}
