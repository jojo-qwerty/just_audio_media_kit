import 'package:flutter_test/flutter_test.dart';
import 'package:just_audio_media_kit/src/load_state.dart';

void main() {
  group('TrackLoadState', () {
    test('cancel settles a pending load and invalidates its generation',
        () async {
      final state = TrackLoadState();
      final generation = state.begin(null);
      expect(state.isCurrent(generation), isTrue);

      expect(state.cancel(const Duration(seconds: 1)), isTrue);

      expect(state.isCurrent(generation), isFalse);
      await expectLater(
        state.future,
        completion(const Duration(seconds: 1)),
      );
    });

    test('cancel is a no-op once the load completed', () async {
      final state = TrackLoadState();
      final generation = state.begin(null);
      state.complete(const Duration(seconds: 2));

      expect(state.cancel(null), isFalse);
      expect(state.isCurrent(generation), isTrue);
      await expectLater(
        state.future,
        completion(const Duration(seconds: 2)),
      );
    });

    test('begin settles a superseded load and starts a new generation',
        () async {
      final state = TrackLoadState();
      final first = state.begin(null);
      final firstFuture = state.future;

      final second = state.begin(const Duration(seconds: 3));

      expect(second, first + 1);
      expect(state.isCurrent(first), isFalse);
      expect(state.isCurrent(second), isTrue);
      await expectLater(
        firstFuture,
        completion(const Duration(seconds: 3)),
      );

      expect(state.cancel(null), isTrue);
      await expectLater(state.future, completion(null));
    });

    test('a second cancel does not settle the load twice', () {
      final state = TrackLoadState();
      state.begin(null);

      expect(state.cancel(null), isTrue);
      expect(state.cancel(null), isFalse);
    });
  });

  group('matchesUriFragment', () {
    const uris = [
      'http://127.0.0.1:5000/audio/abc123.m4a',
      'http://127.0.0.1:5000/audio/def456.m4a',
    ];

    test('matches the media that owns the retiring track', () {
      expect(matchesUriFragment(uris, 'abc123'), isTrue);
      expect(matchesUriFragment(uris, 'def456'), isTrue);
    });

    test('does not match a track loaded into another player', () {
      expect(matchesUriFragment(uris, 'ffffff'), isFalse);
      expect(matchesUriFragment(const [], 'abc123'), isFalse);
    });

    test('a null fragment targets every player', () {
      expect(matchesUriFragment(uris, null), isTrue);
      expect(matchesUriFragment(const [], null), isTrue);
    });
  });
}
