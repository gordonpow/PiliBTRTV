import 'dart:async';

import 'package:bili_tv_app/services/local_server.dart';
import 'package:bili_tv_app/services/phone_feedback_service.dart';
import 'package:bili_tv_app/services/report_status_service.dart';
import 'package:bili_tv_app/widgets/zh_material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';

/// 顯示開發者對某份回報的回覆，並引導使用者用手機回覆。
/// 開啟時即標記為已讀，之後同一則回覆不再主動跳出（回報紀錄仍可再開）。
Future<void> showReportReplyDialog(
  BuildContext context, {
  required String reportId,
  required ReportStatus status,
}) async {
  if (!context.mounted) return;
  // 不等待寫入：立即推出對話框，連按確定時第二次按鍵會落在新對話框上
  unawaited(ReportReplyService.markSeen(reportId, status));
  await showDialog<void>(
    context: context,
    builder: (_) => _ReportReplyDialog(reportId: reportId, status: status),
  );
}

enum _Stage { view, phone, sent }

class _ReportReplyDialog extends StatefulWidget {
  final String reportId;
  final ReportStatus status;
  const _ReportReplyDialog({required this.reportId, required this.status});

  @override
  State<_ReportReplyDialog> createState() => _ReportReplyDialogState();
}

class _ReportReplyDialogState extends State<_ReportReplyDialog> {
  static const _pink = Color(0xFFfb7299);
  final ScrollController _scroll = ScrollController();
  _Stage _stage = _Stage.view;
  bool _phoneReady = false;
  String? _phoneUrl;
  String _sentId = '';

  bool get _needInfo => widget.status.kind == ReportStatusKind.needInfo;

  @override
  void initState() {
    super.initState();
    PhoneFeedbackService.instance.lastSent.addListener(_onPhoneSent);
  }

  @override
  void dispose() {
    PhoneFeedbackService.instance.lastSent.removeListener(_onPhoneSent);
    PhoneFeedbackService.instance.stop();
    _scroll.dispose();
    super.dispose();
  }

  void _onPhoneSent() {
    final event = PhoneFeedbackService.instance.lastSent.value;
    if (event == null || !mounted || _stage != _Stage.phone) return;
    setState(() {
      _sentId = event.id;
      _stage = _Stage.sent;
    });
  }

  Future<void> _startPhoneReply() async {
    setState(() {
      _stage = _Stage.phone;
      _phoneReady = false;
      _phoneUrl = null;
    });
    String? url;
    try {
      await LocalServer.instance.refreshAddress();
      // 等待期間已按「返回」或關閉：不再產生有效代碼
      if (!mounted || _stage != _Stage.phone) return;
      url = PhoneFeedbackService.instance.start(replyTo: widget.reportId);
    } catch (_) {
      url = null;
    }
    if (!mounted || _stage != _Stage.phone) return;
    setState(() {
      _phoneUrl = url;
      _phoneReady = true;
    });
  }

  /// 上下鍵捲動回覆內容（按鈕在下方橫排，左右鍵切換按鈕）
  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is KeyUpEvent || !_scroll.hasClients) {
      return KeyEventResult.ignored;
    }
    final key = event.logicalKey;
    if (key != LogicalKeyboardKey.arrowUp &&
        key != LogicalKeyboardKey.arrowDown) {
      return KeyEventResult.ignored;
    }
    final delta = key == LogicalKeyboardKey.arrowDown ? 80.0 : -80.0;
    _scroll.jumpTo(
      (_scroll.offset + delta).clamp(0.0, _scroll.position.maxScrollExtent),
    );
    return KeyEventResult.handled;
  }

  Widget _btn(
    String label,
    VoidCallback onPressed, {
    bool primary = false,
    bool autofocus = false,
  }) {
    return TextButton(
      key: ValueKey('$_stage-$label'),
      autofocus: autofocus,
      onPressed: onPressed,
      style: ButtonStyle(
        backgroundColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.focused)
              ? _pink
              : Colors.white.withValues(alpha: 0.08),
        ),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: primary ? Colors.white : Colors.white70,
          fontWeight: primary ? FontWeight.bold : FontWeight.normal,
        ),
      ),
    );
  }

  Widget _phoneBody(TextStyle body) {
    if (!_phoneReady) {
      return const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 24,
            height: 24,
            child: CircularProgressIndicator(strokeWidth: 3),
          ),
          SizedBox(width: 16),
          Text('準備中…', style: TextStyle(color: Colors.white70)),
        ],
      );
    }
    final url = _phoneUrl;
    if (url == null) return Text('請把電視連上 Wi-Fi 或有線網路', style: body);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          color: Colors.white,
          child: QrImageView(data: url, size: 150),
        ),
        const SizedBox(width: 20),
        Flexible(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('用同一個 Wi-Fi 的手機掃描 QR 碼，或開啟網址：', style: body),
              const SizedBox(height: 6),
              Text(
                url,
                style: const TextStyle(
                  color: _pink,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 10),
              Text('在手機輸入回覆後送出，會連同診斷報告寄給開發者。', style: body),
              Text('網址 15 分鐘內有效，送出一次後即失效。', style: body),
            ],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    const body = TextStyle(color: Colors.white70, fontSize: 15, height: 1.5);
    final Widget content;
    final List<Widget> actions;
    switch (_stage) {
      case _Stage.view:
        content = Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('狀態：${widget.status.kind.label}', style: body),
            const SizedBox(height: 8),
            Text(
              widget.status.message ?? widget.status.note ?? '',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
                height: 1.6,
              ),
            ),
            if (_needInfo) ...[
              const SizedBox(height: 12),
              const Text('完成後請按「用手機回覆」告訴開發者結果。', style: body),
            ],
            const SizedBox(height: 8),
            const Text('之後可在「設定 → 關於軟體 → 回報紀錄」再次查看。', style: body),
          ],
        );
        actions = [
          _btn('用手機回覆', _startPhoneReply, primary: true, autofocus: _needInfo),
          _btn('知道了', () => Navigator.of(context).pop(), autofocus: !_needInfo),
        ];
      case _Stage.phone:
        content = _phoneBody(body);
        actions = [
          _btn(
            '返回',
            () => setState(() {
              PhoneFeedbackService.instance.stop();
              _stage = _Stage.view;
            }),
          ),
          _btn(
            '關閉',
            () => Navigator.of(context).pop(),
            primary: true,
            autofocus: true,
          ),
        ];
      case _Stage.sent:
        content = Text('已送出回覆（編號 $_sentId），謝謝！開發者會透過 Email 收到。', style: body);
        actions = [
          _btn(
            '完成',
            () => Navigator.of(context).pop(),
            primary: true,
            autofocus: true,
          ),
        ];
    }
    return Focus(
      canRequestFocus: false,
      onKeyEvent: _onKey,
      child: AlertDialog(
        backgroundColor: const Color(0xFF2A2A2A),
        title: Text(
          '開發者回覆了你的回報 ${widget.reportId}',
          style: const TextStyle(color: Colors.white),
        ),
        content: SizedBox(
          width: 600,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 420),
            child: SingleChildScrollView(controller: _scroll, child: content),
          ),
        ),
        actions: actions,
      ),
    );
  }
}
