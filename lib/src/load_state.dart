import 'dart:async';

/// Whether cancelling the track identified by [uriFragment] applies to a
/// player that currently holds [mediaUris].
///
/// A null fragment targets every player (used for global teardown).
bool matchesUriFragment(Iterable<String> mediaUris, String? uriFragment) {
  if (uriFragment == null) return true;
  return mediaUris.any((uri) => uri.contains(uriFragment));
}

/// Tracks the in-flight load of a [MediaKitPlayer].
///
/// just_audio waits for `load()` to settle before an interrupted activation
/// can unwind. When a track is intentionally cancelled (its proxy streams are
/// aborted), mpv may never emit the buffering event that would settle the
/// load, so the cancellation has to settle it explicitly.
class TrackLoadState {
  Completer<Duration?>? _completer;
  int _generation = 0;

  /// Generation of the load currently in flight.
  int get generation => _generation;

  /// Future that settles once the current load reaches a playable state.
  Future<Duration?>? get future => _completer?.future;

  /// Whether [generation] still belongs to the load in flight.
  bool isCurrent(int generation) => generation == _generation;

  /// Starts a new load generation.
  ///
  /// Any previous pending load is settled with [previousDuration] so that a
  /// superseded activation does not wait forever. Returns the new generation.
  int begin(Duration? previousDuration) {
    final previous = _completer;
    _completer = Completer<Duration?>();
    final generation = ++_generation;
    if (previous != null && !previous.isCompleted) {
      previous.complete(previousDuration);
    }
    return generation;
  }

  /// Settles the pending load because the media became playable.
  void complete(Duration? duration) {
    final completer = _completer;
    if (completer != null && !completer.isCompleted) {
      completer.complete(duration);
    }
  }

  /// Abandons the in-flight load because its media was cancelled.
  ///
  /// Invalidates the current generation so late results from the abandoned
  /// open are ignored. Returns `true` when there was a pending load to settle.
  bool cancel(Duration? duration) {
    final completer = _completer;
    if (completer == null || completer.isCompleted) return false;
    _generation++;
    completer.complete(duration);
    return true;
  }
}
