import 'package:clipious/comments/models/comment.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Map<String, dynamic> base() => {
        'author': 'Author',
        'authorThumbnails': <Object?>[],
        'authorId': 'channel',
        'authorUrl': 'https://example/channel',
        'isEdited': false,
        'content': 'text',
        'publishedText': 'now',
        'likeCount': 1,
        'commentId': 'comment',
        'authorIsChannelOwner': false,
      };

  test('parses image attachments and leaves stock comments unchanged', () {
    expect(Comment.fromJson(base()).attachment, isNull);

    final comment = Comment.fromJson({
      ...base(),
      'attachment': {
        'type': 'image',
        'imageThumbnails': [
          {'url': 'https://example/image.webp', 'width': 220, 'height': 166}
        ],
        'width': 220,
        'height': 166,
        'aspectRatio': 1.325,
        'isGif': true,
        'unavailableText': 'GIF unavailable',
      },
    });

    final attachment = comment.attachment!;
    expect(attachment.isImage, isTrue);
    expect(attachment.isGif, isTrue);
    expect(attachment.imageThumbnails.single.url, 'https://example/image.webp');
    expect(attachment.effectiveAspectRatio, 1.325);
  });

  test('parses voice replies with transcript and audio', () {
    final comment = Comment.fromJson({
      ...base(),
      'voiceReply': {
        'transcript': 'Thanks!',
        'transcriptHtml': '<b>Thanks!</b>',
        'unavailableText': 'Voice reply unavailable',
        'audioUrl': 'https://example/voice.mp3',
      },
    });

    final reply = comment.voiceReply!;
    expect(reply.hasTranscript, isTrue);
    expect(reply.hasAudio, isTrue);
    expect(reply.audioUrl, 'https://example/voice.mp3');
  });
}
