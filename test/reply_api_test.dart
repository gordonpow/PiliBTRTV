import 'package:bili_tv_app/models/reply_item.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> _reply(int rpid, {String msg = 'hi', int rcount = 0}) => {
  'rpid': rpid,
  'ctime': 1700000000,
  'like': 5,
  'rcount': rcount,
  'member': {'uname': 'u$rpid'},
  'content': {'message': msg},
};

void main() {
  test('解析留言欄位', () {
    final page = parseReplyPage({
      'code': 0,
      'data': {
        'replies': [_reply(1, msg: '你好', rcount: 3)],
        'cursor': {
          'is_end': false,
          'pagination_reply': {'next_offset': 'abc'},
        },
      },
    }, firstPage: true)!;
    expect(page.items.length, 1);
    final r = page.items.first;
    expect(r.rpid, 1);
    expect(r.uname, 'u1');
    expect(r.message, '你好');
    expect(r.like, 5);
    expect(r.ctime, 1700000000);
    expect(r.replyCount, 3);
    expect(r.isTop, false);
    expect(page.nextOffset, 'abc');
    expect(page.isEnd, false);
  });

  test('置頂留言排最前並去重', () {
    final page = parseReplyPage({
      'code': 0,
      'data': {
        'replies': [_reply(2), _reply(9), _reply(3)],
        'top_replies': [_reply(9)],
        'upper': {'top': _reply(9)},
        'cursor': {
          'pagination_reply': {'next_offset': 'x'},
        },
      },
    }, firstPage: true)!;
    expect(page.items.map((e) => e.rpid), [9, 2, 3]);
    expect(page.items.first.isTop, true);
    expect(page.items.skip(1).every((e) => !e.isTop), true);
  });

  test('非第一頁不加入置頂留言', () {
    final page = parseReplyPage({
      'code': 0,
      'data': {
        'replies': [_reply(2)],
        'top_replies': [_reply(9)],
      },
    })!;
    expect(page.items.map((e) => e.rpid), [2]);
  });

  test('is_end 或 offset 為空代表沒有下一頁', () {
    final a = parseReplyPage({
      'code': 0,
      'data': {
        'replies': [_reply(1)],
        'cursor': {
          'is_end': true,
          'pagination_reply': {'next_offset': 'abc'},
        },
      },
    })!;
    expect(a.isEnd, true);
    final b = parseReplyPage({
      'code': 0,
      'data': {
        'replies': [_reply(1)],
        'cursor': {
          'is_end': false,
          'pagination_reply': {'next_offset': ''},
        },
      },
    })!;
    expect(b.isEnd, true);
    final c = parseReplyPage({
      'code': 0,
      'data': {'replies': <dynamic>[]},
    })!;
    expect(c.isEnd, true);
    expect(c.items, isEmpty);
  });

  test('欄位缺漏略過該則；code 非 0 回傳 null', () {
    final page = parseReplyPage({
      'code': 0,
      'data': {
        'replies': [
          {'ctime': 1},
          _reply(4),
        ],
      },
    })!;
    expect(page.items.map((e) => e.rpid), [4]);
    expect(parseReplyPage({'code': -400}), isNull);
  });

  test('解析表情與附圖', () {
    final page = parseReplyPage({
      'code': 0,
      'data': {
        'replies': [
          {
            'rpid': 9,
            'ctime': 1,
            'like': 0,
            'member': {'uname': 'x'},
            'content': {
              'message': '好耶[笑哭][doge]',
              'emote': {
                '[笑哭]': {
                  'url': 'http://i0.hdslb.com/a.png',
                  'meta': {'size': 1},
                },
                '[doge]': {
                  'url': '//i0.hdslb.com/b.png',
                  'meta': {'size': 2},
                },
              },
              'pictures': [
                {'img_src': 'http://i0.hdslb.com/p1.jpg'},
                {'img_src': ''},
              ],
            },
          },
        ],
        'cursor': {'is_end': true},
      },
    })!;
    final r = page.items.single;
    expect(r.emotes['[笑哭]']!.url, 'https://i0.hdslb.com/a.png');
    expect(r.emotes['[笑哭]']!.large, false);
    expect(r.emotes['[doge]']!.url, 'https://i0.hdslb.com/b.png');
    expect(r.emotes['[doge]']!.large, true);
    expect(r.pictures, ['https://i0.hdslb.com/p1.jpg']);
  });

  test('沒有表情與附圖時為空', () {
    final page = parseReplyPage({
      'code': 0,
      'data': {
        'replies': [_reply(1)],
        'cursor': {'is_end': true},
      },
    })!;
    expect(page.items.single.emotes, isEmpty);
    expect(page.items.single.pictures, isEmpty);
  });

  group('parseSubReplyPage', () {
    Map<String, dynamic> reply(int id) => {
      'rpid': id,
      'member': {'uname': 'u$id'},
      'content': {'message': 'm$id'},
    };

    test('解析回覆並依總數判斷是否還有下一頁', () {
      final page = parseSubReplyPage(
        {
          'code': 0,
          'data': {
            'page': {'num': 1, 'size': 2, 'count': 3},
            'replies': [reply(1), reply(2)],
          },
        },
        pn: 1,
        ps: 2,
      )!;
      expect(page.items.map((e) => e.rpid), [1, 2]);
      expect(page.items.first.message, 'm1');
      expect(page.isEnd, isFalse);
      expect(page.nextOffset, '2');

      final last = parseSubReplyPage(
        {
          'code': 0,
          'data': {
            'page': {'num': 2, 'size': 2, 'count': 3},
            'replies': [reply(3)],
          },
        },
        pn: 2,
        ps: 2,
      )!;
      expect(last.isEnd, isTrue);
    });

    test('replies 為 null 視為結束；錯誤碼回傳 null', () {
      final page = parseSubReplyPage(
        {
          'code': 0,
          'data': {
            'page': {'count': 0},
            'replies': null,
          },
        },
        pn: 1,
        ps: 20,
      )!;
      expect(page.items, isEmpty);
      expect(page.isEnd, isTrue);
      expect(parseSubReplyPage({'code': -404}, pn: 1, ps: 20), isNull);
    });
  });
}
