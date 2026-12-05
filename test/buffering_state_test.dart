import 'package:flutter_test/flutter_test.dart';
import 'package:just_audio_media_kit/src/buffering_state.dart';
import 'package:just_audio_platform_interface/just_audio_platform_interface.dart';

void main() {
  group('hasPlayableBuffer', () {
    test('requires opened media, no buffering and buffered data', () {
      const buffer = Duration(seconds: 5);
      const start = Duration.zero;

      expect(
        hasPlayableBuffer(
          isBuffering: false,
          mediaOpened: true,
          bufferedPosition: buffer,
          start: start,
        ),
        isTrue,
      );
      expect(
        hasPlayableBuffer(
          isBuffering: true,
          mediaOpened: true,
          bufferedPosition: buffer,
          start: start,
        ),
        isFalse,
      );
      expect(
        hasPlayableBuffer(
          isBuffering: false,
          mediaOpened: false,
          bufferedPosition: buffer,
          start: start,
        ),
        isFalse,
      );
      expect(
        hasPlayableBuffer(
          isBuffering: false,
          mediaOpened: true,
          bufferedPosition: Duration.zero,
          start: start,
        ),
        isFalse,
      );
    });

    test('honors clipping source start offsets', () {
      const start = Duration(seconds: 10);

      expect(
        hasPlayableBuffer(
          isBuffering: false,
          mediaOpened: true,
          bufferedPosition: const Duration(seconds: 12),
          start: start,
        ),
        isTrue,
      );
      expect(
        hasPlayableBuffer(
          isBuffering: false,
          mediaOpened: true,
          bufferedPosition: const Duration(seconds: 10),
          start: start,
        ),
        isFalse,
      );
    });
  });

  group('resolveBufferingState', () {
    test('keeps loading while mpv has only parsed container metadata', () {
      // mpv lifted paused-for-cache right after parsing the moov box, but no
      // media packet has been demuxed yet. The player must not report ready.
      expect(
        resolveBufferingState(
          current: ProcessingStateMessage.loading,
          isBuffering: false,
          mediaOpened: true,
          bufferedPosition: Duration.zero,
          start: Duration.zero,
        ),
        ProcessingStateMessage.loading,
      );
    });

    test('becomes ready once the demuxer cache holds media', () {
      expect(
        resolveBufferingState(
          current: ProcessingStateMessage.loading,
          isBuffering: false,
          mediaOpened: true,
          bufferedPosition: const Duration(seconds: 1),
          start: Duration.zero,
        ),
        ProcessingStateMessage.ready,
      );
    });

    test('stays loading while mpv is still buffering or opening', () {
      expect(
        resolveBufferingState(
          current: ProcessingStateMessage.loading,
          isBuffering: true,
          mediaOpened: true,
          bufferedPosition: const Duration(seconds: 1),
          start: Duration.zero,
        ),
        ProcessingStateMessage.loading,
      );
      expect(
        resolveBufferingState(
          current: ProcessingStateMessage.loading,
          isBuffering: false,
          mediaOpened: false,
          bufferedPosition: const Duration(seconds: 1),
          start: Duration.zero,
        ),
        ProcessingStateMessage.loading,
      );
    });

    test('reports buffering when a ready player runs out of cache', () {
      expect(
        resolveBufferingState(
          current: ProcessingStateMessage.ready,
          isBuffering: false,
          mediaOpened: true,
          bufferedPosition: Duration.zero,
          start: Duration.zero,
        ),
        ProcessingStateMessage.buffering,
      );
      expect(
        resolveBufferingState(
          current: ProcessingStateMessage.ready,
          isBuffering: true,
          mediaOpened: true,
          bufferedPosition: const Duration(seconds: 1),
          start: Duration.zero,
        ),
        ProcessingStateMessage.buffering,
      );
      expect(
        resolveBufferingState(
          current: ProcessingStateMessage.buffering,
          isBuffering: false,
          mediaOpened: true,
          bufferedPosition: const Duration(seconds: 1),
          start: Duration.zero,
        ),
        ProcessingStateMessage.ready,
      );
    });

    test('keeps completed state unless mpv signals buffering again', () {
      expect(
        resolveBufferingState(
          current: ProcessingStateMessage.completed,
          isBuffering: false,
          mediaOpened: true,
          bufferedPosition: Duration.zero,
          start: Duration.zero,
        ),
        ProcessingStateMessage.completed,
      );
      expect(
        resolveBufferingState(
          current: ProcessingStateMessage.completed,
          isBuffering: true,
          mediaOpened: true,
          bufferedPosition: Duration.zero,
          start: Duration.zero,
        ),
        ProcessingStateMessage.buffering,
      );
    });
  });
}
