import 'package:clipious/videos/models/dearrow.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('formatTitle', () {
    test('matches DeArrow casing', () {
      expect(
        DeArrow.formatTitle('this is a TEST title'),
        'This Is a Test Title',
      );
      expect(
        DeArrow.formatTitle('chapter 1: the beginning'),
        'Chapter 1: The Beginning',
      );
      expect(DeArrow.formatTitle('civil war II'), 'Civil War II');
      expect(DeArrow.formatTitle('rock & roll'), 'Rock & Roll');
      expect(DeArrow.formatTitle('Hello 😀 > world'), 'Hello World');
      expect(DeArrow.formatTitle(''), '');
      expect(DeArrow.formatTitle(null), isNull);
    });
  });

  group('DeArrow', () {
    test('uses accepted community title and formats it', () {
      final branding = DeArrow(
        titles: [DeArrowTitle(title: 'a BETTER title', votes: 1)],
        thumbnails: [],
      );
      expect(branding.titleFor('original title'), 'A Better Title');
    });

    test('keeps formatted original when title is not accepted', () {
      final branding = DeArrow(
        titles: [DeArrowTitle(title: 'community title', votes: -5)],
        thumbnails: [],
      );
      expect(branding.titleFor('original title'), 'Original Title');
    });

    test('accepts locked title even with negative votes', () {
      final locked = DeArrow(
        titles: [DeArrowTitle(title: 'locked title', votes: -5, locked: true)],
        thumbnails: [],
      );
      expect(locked.titleFor('original title'), 'Locked Title');
    });

    test('thumbnail uses timestamp when available', () {
      final branding =
          DeArrow(titles: [], thumbnails: [DeArrowThumbnail(timestamp: 12.5)])
            ..videoId = 'video'
            ..videoDuration = 100
            ..randomTime = 0.25;
      expect(branding.thumbnailUrlFor(), contains('time=12.5'));
    });

    test('thumbnail falls back to random time from duration', () {
      final untimed = DeArrow(titles: [], thumbnails: [DeArrowThumbnail()])
        ..videoId = 'video'
        ..videoDuration = 100
        ..randomTime = 0.25;
      expect(untimed.thumbnailUrlFor(), contains('time=25.0'));
    });

    test('original thumbnail is not replaced', () {
      final original =
          DeArrow(
              titles: [],
              thumbnails: [DeArrowThumbnail(timestamp: 1, original: true)],
            )
            ..videoId = 'video'
            ..videoDuration = 100
            ..randomTime = 0.25;
      expect(original.thumbnailUrlFor(), isNull);
    });

    test('snapshot fallback can be disabled', () {
      final untimed = DeArrow(titles: [], thumbnails: [DeArrowThumbnail()])
        ..videoId = 'video'
        ..videoDuration = 100
        ..randomTime = 0.25;
      expect(untimed.thumbnailUrlFor(allowFallback: false), isNull);
      expect(
        untimed.thumbnailUrlFor(allowFallback: true),
        contains('time=25.0'),
      );
    });

    test('title replacement and normalization can be disabled', () {
      final branding = DeArrow(
        titles: [DeArrowTitle(title: 'a BETTER title', votes: 1)],
        thumbnails: [],
      );
      expect(
        branding.titleFor(
          'original title',
          replaceTitles: false,
          normalize: false,
        ),
        'original title',
      );
      expect(
        branding.titleFor(
          'original title',
          replaceTitles: false,
          normalize: true,
        ),
        'Original Title',
      );
      expect(
        branding.titleFor(
          'original title',
          replaceTitles: true,
          normalize: false,
        ),
        'a BETTER title',
      );
    });
  });
}
