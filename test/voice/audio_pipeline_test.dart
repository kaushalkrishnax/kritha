import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:kritha/features/chat/dictation_controller.dart';
import 'package:kritha/services/silero_vad_service.dart';

void main() {
  group('PcmPreRollRingBuffer', () {
    test('flushes buffered frames in chronological order without wrap', () {
      final buffer = PcmPreRollRingBuffer(capacityBytes: 25600);
      buffer.addFrame([1, 2, 3, 4]);
      buffer.addFrame([5, 6, 7, 8]);

      final drained = buffer.drainInOrder();
      expect(drained, Uint8List.fromList([1, 2, 3, 4, 5, 6, 7, 8]));
      expect(buffer.length, 0);
      expect(buffer.drainInOrder(), isEmpty);
    });

    test('retains most recent 800ms (25600 bytes) in chronological order on wrap', () {
      final buffer = PcmPreRollRingBuffer(capacityBytes: 10);
      buffer.addFrame([1, 2, 3, 4, 5, 6]);
      buffer.addFrame([7, 8, 9, 10, 11, 12]);

      final drained = buffer.drainInOrder();
      expect(drained, Uint8List.fromList([3, 4, 5, 6, 7, 8, 9, 10, 11, 12]));
      expect(buffer.length, 0);
    });

    test('default capacity is 25600 bytes (800ms at 16kHz mono PCM16)', () {
      final buffer = PcmPreRollRingBuffer();
      expect(buffer.capacityBytes, 25600);
    });
  });

  group('RmsSilenceDetector', () {
    test('does not trigger before speech starts or during soft voice', () {
      final detector = RmsSilenceDetector(
        speechStartThreshold: 0.018,
        silenceThreshold: 0.012,
        silenceFramesRequired: 35,
      );

      for (var i = 0; i < 40; i++) {
        expect(detector.accept(0.005), isFalse);
      }
      expect(detector.hasSpeechStarted, isFalse);

      expect(detector.accept(0.03), isFalse);
      expect(detector.hasSpeechStarted, isTrue);

      for (var i = 0; i < 40; i++) {
        expect(detector.accept(0.014), isFalse);
      }
    });

    test('triggers auto-send only after near-zero silence persists ~1.1s', () {
      final detector = RmsSilenceDetector(
        speechStartThreshold: 0.018,
        silenceThreshold: 0.012,
        silenceFramesRequired: 35,
      );

      expect(detector.accept(0.05), isFalse);
      for (var i = 0; i < 34; i++) {
        expect(detector.accept(0.008), isFalse);
      }
      expect(detector.accept(0.008), isTrue);
    });

    test('computeNormalizedRms computes accurate normalized RMS', () {
      final silent = Int16List(512);
      expect(RmsSilenceDetector.computeNormalizedRms(silent), 0.0);

      final loud = Int16List.fromList(List.filled(512, 16384));
      expect(
        RmsSilenceDetector.computeNormalizedRms(loud),
        closeTo(0.5, 0.001),
      );
    });
  });
}
