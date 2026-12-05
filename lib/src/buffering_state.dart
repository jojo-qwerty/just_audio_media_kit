import 'package:just_audio_platform_interface/just_audio_platform_interface.dart';

/// Whether mpv currently holds playable media for just_audio.
///
/// mpv lifts `paused-for-cache` as soon as the `moov` box of a remote file has
/// been parsed — potentially seconds before the first media packet is demuxed
/// (a slow remote serving a file with a large `moov` only reaches the `mdat`
/// box after finishing the metadata). Reporting `ready` in that window makes
/// just_audio interpolate the position from zero while mpv outputs silence,
/// which surfaces as a few seconds of silent playback followed by a jump back
/// to zero once the first audio frame finally arrives.
bool hasPlayableBuffer({
  required bool isBuffering,
  required bool mediaOpened,
  required Duration bufferedPosition,
  required Duration start,
}) {
  return !isBuffering && mediaOpened && bufferedPosition > start;
}

/// Maps mpv's buffering signal to the processing state reported to just_audio.
///
/// The returned state stays in loading/buffering until [hasPlayableBuffer] is
/// satisfied, so just_audio never interpolates the position while mpv is
/// silent. A completed player is only left for a genuine buffering signal,
/// keeping end-of-track semantics intact.
ProcessingStateMessage resolveBufferingState({
  required ProcessingStateMessage current,
  required bool isBuffering,
  required bool mediaOpened,
  required Duration bufferedPosition,
  required Duration start,
}) {
  if (current == ProcessingStateMessage.completed) {
    return isBuffering ? ProcessingStateMessage.buffering : current;
  }
  final effectivelyBuffering =
      isBuffering || !mediaOpened || bufferedPosition <= start;
  if (current == ProcessingStateMessage.loading) {
    return effectivelyBuffering
        ? ProcessingStateMessage.loading
        : ProcessingStateMessage.ready;
  }
  return effectivelyBuffering
      ? ProcessingStateMessage.buffering
      : ProcessingStateMessage.ready;
}
