import 'package:bili_tv_app/services/api/videoshot_api.dart';
import 'package:bili_tv_app/services/crash_report_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('CrashReportService.isNativeViewCrash (#82)', () {
    const trace =
        'signal 11 (SIGSEGV), code SEGV_MAPERR, fault addr 0x0\n'
        '#00 pc 0x7a0cc6 base.apk!libflutter.so\n'
        '#01 pc 0x7a30b9 base.apk!libflutter.so\n';

    Map<String, dynamic> crash({
      String reason = 'native',
      int ts = 2000,
      String t = trace,
    }) => {'reason': reason, 'timestamp': ts, 'trace': t};

    test('原生模式播放中 libflutter 崩潰', () {
      expect(CrashReportService.isNativeViewCrash(crash(), 1000), isTrue);
    });

    test('沒有播放中標記', () {
      expect(CrashReportService.isNativeViewCrash(crash(), null), isFalse);
    });

    test('崩潰早於播放頁開啟', () {
      expect(
        CrashReportService.isNativeViewCrash(crash(ts: 500), 1000),
        isFalse,
      );
    });

    test('非原生崩潰', () {
      expect(
        CrashReportService.isNativeViewCrash(crash(reason: 'anr'), 1000),
        isFalse,
      );
    });

    test('頂層 frame 不在 libflutter.so', () {
      expect(
        CrashReportService.isNativeViewCrash(
          crash(t: '#00 pc 0x1234 libc.so (abort+12)\n#01 pc 0x1 libflutter.so'),
          1000,
        ),
        isFalse,
      );
    });

    test('Android 12 以下沒有堆疊：原生模式播放中原生崩潰仍判定', () {
      expect(CrashReportService.isNativeViewCrash(crash(t: ''), 1000), isTrue);
    });

    test('沒有崩潰紀錄', () {
      expect(CrashReportService.isNativeViewCrash(null, 1000), isFalse);
    });
  });

  group('SpriteFileService.candidates (#84)', () {
    test('bimp 主機有 boss 備援', () {
      expect(
        SpriteFileService.candidates(
          'https://bimp.hdslb.com/videoshotpvhdboss/1_a-0001.jpg',
        ),
        [
          'https://bimp.hdslb.com/videoshotpvhdboss/1_a-0001.jpg',
          'https://boss.hdslb.com/videoshotpvhdboss/1_a-0001.jpg',
        ],
      );
    });

    test('其他主機不變', () {
      const url = 'https://i0.hdslb.com/bfs/videoshot/1.jpg';
      expect(SpriteFileService.candidates(url), [url]);
    });
  });
}
