import 'dart:ffi' show Abi;

import 'package:bili_tv_app/services/playback_perf.dart';
import 'package:bili_tv_app/services/settings_service.dart' show VideoCodec;
import 'package:flutter_test/flutter_test.dart';

void main() {
  networkStarvedTests();
  test('closestQn：沒有目標畫質時選不超過目標的最高畫質', () {
    expect(closestQn([64, 32, 16], 80), 64);
    expect(closestQn([16, 64, 32], 80), 64);
    expect(closestQn([116, 112, 80, 64], 120), 116);
    expect(closestQn([80, 64], 32), 64);
    expect(closestQn([80, 64, 16], 32), 16);
    expect(closestQn(<int>[], 80), isNull);
  });
  test('dropRate', () {
    expect(dropRate(30, 60, 10), closeTo(0.05, 1e-9));
    expect(dropRate(0, 60, 10), 0);
    expect(dropRate(10, 0, 10), 0);
  });

  test('nextLowerQn 取下一級較低畫質', () {
    expect(nextLowerQn([127, 120, 116, 112, 80, 74, 64], 120), 116);
    expect(nextLowerQn([120, 80, 64], 120), 80);
    expect(nextLowerQn([126, 125, 120, 116, 80], 126), 116);
    expect(nextLowerQn([127, 126, 120, 116], 127), 126);
    expect(nextLowerQn([116, 112, 80], 116), 112);
    expect(nextLowerQn([16, 32], 16), isNull);
  });

  test('isProcess32Bit', () {
    expect(isProcess32Bit(Abi.androidArm), isTrue);
    expect(isProcess32Bit(Abi.androidIA32), isTrue);
    expect(isProcess32Bit(Abi.androidArm64), isFalse);
  });

  test('cpuPercent', () {
    expect(
      cpuPercent(
        prevJiffies: 0,
        prevElapsedMs: 0,
        curJiffies: 400,
        curElapsedMs: 10000,
        hz: 100,
        cores: 4,
      ),
      closeTo(10, 1e-9),
    );
    expect(
      cpuPercent(
        prevJiffies: 0,
        prevElapsedMs: 0,
        curJiffies: 1,
        curElapsedMs: 0,
        hz: 100,
        cores: 4,
      ),
      isNull,
    );
  });

  test('formatPerfLine', () {
    final line = formatPerfLine(
      posSec: 123,
      droppedInterval: 12,
      droppedTotal: 340,
      rate: 0.02,
      offsetUs: -850,
      rendered: 600,
      bufSec: 8.2,
      bandwidthBps: 24e6,
      cpu: 45,
    );
    expect(
      line,
      't=123s drop=12/340 (2.0%) offset=-850us rendered=600 buf=8.2s bw=24Mbps cpu=45%',
    );
  });

  group('DowngradeTracker', () {
    test('連續兩個區間 > 15% 才降，一次只降一次', () {
      final t = DowngradeTracker();
      expect(t.record(0.2, enabled: true), isFalse);
      expect(t.record(0.2, enabled: true), isTrue);
      t.commitDowngrade();
      expect(t.record(0.2, enabled: true), isFalse);
    });

    test('中間有正常區間則重算；剛好 15% 不算', () {
      final t = DowngradeTracker();
      t.record(0.2, enabled: true);
      t.record(0.1, enabled: true);
      expect(t.record(0.2, enabled: true), isFalse);
      final u = DowngradeTracker();
      u.record(0.15, enabled: true);
      expect(u.record(0.15, enabled: true), isFalse);
    });

    test('每部最多 2 次、手動選畫質後不再降、關閉開關不降', () {
      final t = DowngradeTracker();
      for (var i = 0; i < 2; i++) {
        t.record(0.3, enabled: true);
        expect(t.record(0.3, enabled: true), isTrue);
        t.commitDowngrade();
      }
      t.record(0.3, enabled: true);
      expect(t.record(0.3, enabled: true), isFalse);

      final u = DowngradeTracker()..userPicked = true;
      u.record(0.3, enabled: true);
      expect(u.record(0.3, enabled: true), isFalse);

      final v = DowngradeTracker();
      v.record(0.3, enabled: false);
      expect(v.record(0.3, enabled: false), isFalse);
    });

    test('重建只重置區間，換片才重置次數', () {
      final t = DowngradeTracker();
      t.record(0.3, enabled: true);
      t.resetInterval();
      expect(t.record(0.3, enabled: true), isFalse);
      t.commitDowngrade();
      t.resetInterval();
      expect(t.autoCount, 1);
      t.resetForVideo();
      expect(t.autoCount, 0);
    });
  });

  group('autoCodecOrder', () {
    test('一般順序 AV1 > HEVC > AVC', () {
      expect(autoCodecOrder(fallbackToAvc: false, preferHevc: false), [
        'av1',
        'hevc',
        'avc',
      ]);
    });
    test('隧道 4K 高幀率 HEVC 優先', () {
      expect(autoCodecOrder(fallbackToAvc: false, preferHevc: true), [
        'hevc',
        'av1',
        'avc',
      ]);
    });
    test('fallbackToAvc 只回 avc', () {
      expect(autoCodecOrder(fallbackToAvc: true, preferHevc: true), ['avc']);
    });
    test('is4kHighFps', () {
      expect(is4kHighFps(height: 2160, fps: 60), isTrue);
      expect(is4kHighFps(height: 2160, fps: 0), isTrue);
      expect(is4kHighFps(height: 2160, fps: 30), isFalse);
      expect(is4kHighFps(height: 1080, fps: 60), isFalse);
    });
  });

  group('isDecoderStall', () {
    bool f({
      bool want = true,
      int? state = 2,
      int sec = 8,
      int? ahead = 10000,
    }) => isDecoderStall(
      playWhenReady: want,
      playbackState: state,
      bufferingFor: Duration(seconds: sec),
      bufferedAheadMs: ahead,
    );
    test('達門檻判定卡住', () => expect(f(), isTrue));
    test('使用者暫停不算', () => expect(f(want: false), isFalse));
    test('非緩衝狀態不算', () => expect(f(state: 3), isFalse));
    test('緩衝未滿 8 秒不算', () => expect(f(sec: 7), isFalse));
    test('已緩衝不足 10 秒不算（網路慢）', () => expect(f(ahead: 9999), isFalse));
    test('取不到已緩衝量不算', () => expect(f(ahead: null), isFalse));
  });

  group('nextStallCodec', () {
    test('av01 -> hevc', () {
      expect(nextStallCodec('av01.0.13M.08', {'av01'}), VideoCodec.hevc);
    });
    test('hev -> avc', () {
      expect(nextStallCodec('hev1.1.6.L153', {'hev'}), VideoCodec.avc);
    });
    test('avc -> null', () {
      expect(nextStallCodec('avc1.640034', {'avc'}), isNull);
    });
    test('已試過的家族跳過', () {
      expect(nextStallCodec('av01.0.13M.08', {'av01', 'hev'}), VideoCodec.avc);
      expect(nextStallCodec('av01.0.13M.08', {'av01', 'hev', 'avc'}), isNull);
    });
  });

  group('formatStallLog', () {
    test('有目標編碼', () {
      expect(
        formatStallLog(
          from: 'av01',
          to: 'hev',
          bufferingSec: 8,
          bufferedAheadSec: 12.34,
        ),
        '事件 解碼卡住 av01->hev 緩衝=8s 已緩衝=12.3s',
      );
    });
    test('已是 AVC', () {
      expect(
        formatStallLog(
          from: 'avc',
          to: null,
          bufferingSec: 9,
          bufferedAheadSec: 11,
        ),
        '事件 解碼卡住 已是 AVC，不再切換 緩衝=9s 已緩衝=11.0s',
      );
    });
  });

  group('isHdrStream', () {
    test('qn 125／126', () {
      expect(isHdrStream(qn: 125, codecs: 'avc1.640033'), isTrue);
      expect(isHdrStream(qn: 126, codecs: ''), isTrue);
    });
    test('HEVC Main10', () {
      expect(isHdrStream(qn: 120, codecs: 'hvc1.2.4.L153.90'), isTrue);
      expect(isHdrStream(qn: 80, codecs: 'hev1.2.4.L120.90'), isTrue);
      expect(isHdrStream(qn: 120, codecs: 'hev1.1.6.L153.90'), isFalse);
    });
    test('AV1 位元深度', () {
      expect(isHdrStream(qn: 80, codecs: 'av01.0.13M.10'), isTrue);
      expect(isHdrStream(qn: 80, codecs: 'av01.0.13M.12'), isTrue);
      expect(isHdrStream(qn: 80, codecs: 'av01.0.13M.08'), isFalse);
    });
    test('AVC 非 HDR', () {
      expect(isHdrStream(qn: 80, codecs: 'avc1.64001F'), isFalse);
    });
  });

  group('nonHdrFallbackQn', () {
    test('跳過 125／126 取最高較低畫質', () {
      expect(nonHdrFallbackQn([127, 126, 125, 120, 116, 80], 125), 120);
      expect(nonHdrFallbackQn([126, 125, 120, 80], 126), 120);
    });
    test('不選比目前高的', () {
      expect(nonHdrFallbackQn([120, 80, 64], 80), 64);
    });
    test('沒有更低畫質回 null', () {
      expect(nonHdrFallbackQn([126, 125], 125), isNull);
      expect(nonHdrFallbackQn(const [], 125), isNull);
    });
  });
}

void networkStarvedTests() {
  group('isNetworkStarved', () {
    bool f({bool pwr = true, int? st = 2, int sec = 9, int? ahead = 4000}) =>
        isNetworkStarved(
          playWhenReady: pwr,
          playbackState: st,
          bufferingFor: Duration(seconds: sec),
          bufferedAheadMs: ahead,
        );
    test('緩衝夠久且前方資料少 → true', () => expect(f(), isTrue));
    test('前方資料足夠 → false（交給解碼卡住判斷）', () {
      expect(f(ahead: 10000), isFalse);
    });
    test('緩衝時間不足、非緩衝狀態、未播放、無資料 → false', () {
      expect(f(sec: 7), isFalse);
      expect(f(st: 3), isFalse);
      expect(f(pwr: false), isFalse);
      expect(f(ahead: null), isFalse);
    });
  });

  group('isRepeatedRebuffer', () {
    final now = DateTime(2026, 1, 1, 12);
    test('60 秒內 3 次 → true', () {
      final l = [10, 30, 50].map((s) => now.subtract(Duration(seconds: s)));
      expect(isRepeatedRebuffer(l.toList(), now), isTrue);
    });
    test('超出時間窗或不足 3 次 → false', () {
      final l = [10, 30, 70].map((s) => now.subtract(Duration(seconds: s)));
      expect(isRepeatedRebuffer(l.toList(), now), isFalse);
      expect(isRepeatedRebuffer([now], now), isFalse);
    });
  });

  group('decideNetStarveAction', () {
    NetStarveAction d({
      bool btrActive = true,
      bool auto = true,
      int level = 0,
      int max = 2,
      double? cpu = 30,
    }) => decideNetStarveAction(
      btrActive: btrActive,
      autoThreads: auto,
      boostLevel: level,
      maxBoost: max,
      cpuPercent: cpu,
    );

    test('CPU 低且自動執行緒：增加執行緒', () {
      expect(d(), NetStarveAction.boostThreads);
      expect(d(level: 1), NetStarveAction.boostThreads);
    });
    test('CPU 達 60% 以上降畫質', () {
      expect(d(cpu: 60), NetStarveAction.lowerQuality);
      expect(d(cpu: 59.9), NetStarveAction.boostThreads);
    });
    test('CPU 未知、手動模式、已達上限：降畫質', () {
      expect(d(cpu: null), NetStarveAction.lowerQuality);
      expect(d(auto: false), NetStarveAction.lowerQuality);
      expect(d(level: 2), NetStarveAction.lowerQuality);
    });
    test('BTR 未使用：降畫質', () {
      expect(d(btrActive: false), NetStarveAction.lowerQuality);
    });
  });

  group('FrozenVideoDetector', () {
    test('影格不增加、位置前進，連續 3 次才判定，判定後重新起算', () {
      final d = FrozenVideoDetector();
      expect(d.update(playing: true, rendered: 100, positionMs: 0), isFalse);
      expect(d.update(playing: true, rendered: 100, positionMs: 2000), isFalse);
      expect(d.update(playing: true, rendered: 100, positionMs: 4000), isFalse);
      expect(d.update(playing: true, rendered: 100, positionMs: 6000), isTrue);
      expect(d.update(playing: true, rendered: 100, positionMs: 8000), isFalse);
    });
    test('影格有增加就不算', () {
      final d = FrozenVideoDetector();
      var r = 0;
      for (var i = 0; i < 6; i++) {
        r += 50;
        expect(
          d.update(playing: true, rendered: r, positionMs: i * 2000),
          isFalse,
        );
      }
    });
    test('位置沒前進（卡住而非只有畫面停）不算', () {
      final d = FrozenVideoDetector();
      for (var i = 0; i < 6; i++) {
        expect(
          d.update(playing: true, rendered: 10, positionMs: 5000),
          isFalse,
        );
      }
    });
    test('暫停或取不到影格數時重新起算', () {
      final d = FrozenVideoDetector();
      d.update(playing: true, rendered: 10, positionMs: 0);
      d.update(playing: true, rendered: 10, positionMs: 2000);
      d.update(playing: false, rendered: 10, positionMs: 4000);
      expect(d.update(playing: true, rendered: 10, positionMs: 6000), isFalse);
      expect(d.update(playing: true, rendered: -1, positionMs: 8000), isFalse);
    });
  });

  test('codecFamilyOf', () {
    expect(codecFamilyOf('avc1.640032'), VideoCodec.avc);
    expect(codecFamilyOf('hev1.1.6.L120.90'), VideoCodec.hevc);
    expect(codecFamilyOf('av01.0.08M.08'), VideoCodec.av1);
    expect(codecFamilyOf(''), isNull);
  });
}
