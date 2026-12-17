import 'dart:js_interop';
import 'dart:js_interop_unsafe';

void stopAllWebMediaTracks() {
  try {
    final doc = globalContext.getProperty('document'.toJS);
    if (doc == null || !doc.isA<JSObject>()) return;
    final videos = (doc as JSObject).callMethod(
      'querySelectorAll'.toJS,
      'video'.toJS,
    );
    if (videos == null || !videos.isA<JSObject>()) return;
    final videoList = videos as JSObject;
    final lengthVal = videoList.getProperty('length'.toJS);
    final length =
        lengthVal != null && lengthVal.isA<JSNumber>()
            ? (lengthVal as JSNumber).toDartInt
            : 0;
    for (var i = 0; i < length; i++) {
      final video = videoList.getProperty(i.toString().toJS);
      if (video == null || !video.isA<JSObject>()) continue;
      final videoEl = video as JSObject;
      final stream = videoEl.getProperty('srcObject'.toJS);
      if (stream != null && stream.isA<JSObject>()) {
        final tracks = (stream as JSObject).callMethod('getTracks'.toJS);
        if (tracks != null && tracks.isA<JSObject>()) {
          final trackList = tracks as JSObject;
          final trackCountVal = trackList.getProperty('length'.toJS);
          final trackCount =
              trackCountVal != null && trackCountVal.isA<JSNumber>()
                  ? (trackCountVal as JSNumber).toDartInt
                  : 0;
          for (var j = 0; j < trackCount; j++) {
            final track = trackList.getProperty(j.toString().toJS);
            if (track != null && track.isA<JSObject>()) {
              (track as JSObject).callMethod('stop'.toJS);
            }
          }
        }
        videoEl.setProperty('srcObject'.toJS, null);
      }
    }
  } catch (_) {}
}
