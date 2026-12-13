import 'package:clipious/videos/models/dearrow.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('formatTitle', () {
    test('matches DeArrow.js casing', () {
      expect(
          DeArrow.formatTitle('this is a TEST title'), 'This Is a Test Title');
      expect(DeArrow.formatTitle('chapter 1: the beginning'),
          'Chapter 1: The Beginning');
      expect(DeArrow.formatTitle('civil war II'), 'Civil War II');
      expect(DeArrow.formatTitle('rock & roll'), 'Rock & Roll');
      expect(DeArrow.formatTitle('Hello 😀 > world'), 'Hello World');
      expect(DeArrow.formatTitle(''), '');
      expect(DeArrow.formatTitle(null), isNull);
    });
  });

  group('DeArrow modes', () {
    test('current accepts the first title; DeArrow.js filters votes', () {
      final branding = DeArrow(
          titles: [DeArrowTitle(title: 'community title', votes: -5)],
          thumbnails: []);
      expect(
          branding.titleFor(DeArrowMode.current,
              normalize: false, original: 'original'),
          'community title');
      expect(
          branding.titleFor(DeArrowMode.dearrowJs,
              normalize: false, original: 'original'),
          'original');
      expect(
          branding.titleFor(DeArrowMode.dearrowJs,
              normalize: true, original: 'original'),
          'Original');

      final locked = DeArrow(titles: [
        DeArrowTitle(title: 'locked title', votes: -5, locked: true)
      ], thumbnails: []);
      expect(
          locked.titleFor(DeArrowMode.dearrowJs,
              normalize: false, original: 'original'),
          'locked title');
    });

    test('thumbnail times follow the selected mode', () {
      final branding =
          DeArrow(titles: [], thumbnails: [DeArrowThumbnail(timestamp: 12.5)])
            ..videoId = 'video'
            ..videoDuration = 100
            ..randomTime = 0.25;
      expect(
          branding.thumbnailUrlFor(DeArrowMode.current), contains('time=12.5'));
      expect(branding.thumbnailUrlFor(DeArrowMode.dearrowJs),
          contains('time=12.5'));

      final untimed = DeArrow(titles: [], thumbnails: [DeArrowThumbnail()])
        ..videoId = 'video'
        ..videoDuration = 100
        ..randomTime = 0.25;
      expect(untimed.thumbnailUrlFor(DeArrowMode.current),
          isNot(contains('time=')));
      expect(untimed.thumbnailUrlFor(DeArrowMode.dearrowJs),
          contains('time=25.0'));

      final original = DeArrow(
          titles: [],
          thumbnails: [DeArrowThumbnail(timestamp: 1, original: true)])
        ..videoId = 'video';
      expect(original.thumbnailUrlFor(DeArrowMode.dearrowJs),
          isNot(contains('time=')));
    });
  });
}
