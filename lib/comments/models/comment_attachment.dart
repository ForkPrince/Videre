import '../../utils/models/image_object.dart';

/// Media attached to a comment by the Invidious fork.
class CommentAttachment {
  final String? type;
  final List<ImageObject> imageThumbnails;
  final int? width;
  final int? height;
  final double? aspectRatio;
  final String? imageFormatHint;
  final bool? isGif;
  final String? externalImageId;
  final String? unavailableText;
  final String? audioUrl;
  final String? transcript;
  final String? transcriptHtml;

  const CommentAttachment({
    this.type,
    this.imageThumbnails = const [],
    this.width,
    this.height,
    this.aspectRatio,
    this.imageFormatHint,
    this.isGif,
    this.externalImageId,
    this.unavailableText,
    this.audioUrl,
    this.transcript,
    this.transcriptHtml,
  });

  bool get isImage => type == 'image';
  bool get isAudio => type == 'audio' || (audioUrl?.isNotEmpty ?? false);

  double? get effectiveAspectRatio {
    if (aspectRatio != null && aspectRatio!.isFinite && aspectRatio! > 0) {
      return aspectRatio;
    }
    final w = width, h = height;
    return w != null && h != null && w > 0 && h > 0 ? w / h : null;
  }

  factory CommentAttachment.fromJson(Map<String, dynamic> json) {
    final thumbnails = json['imageThumbnails'];
    return CommentAttachment(
      type: json['type'] as String?,
      imageThumbnails: [
        if (thumbnails is List)
          for (final row in thumbnails)
            if (row is Map && row['url'] is String)
              ImageObject(
                null,
                row['url'] as String,
                (row['width'] as num?)?.toInt() ?? 0,
                (row['height'] as num?)?.toInt() ?? 0,
              ),
      ],
      width: (json['width'] as num?)?.toInt(),
      height: (json['height'] as num?)?.toInt(),
      aspectRatio: (json['aspectRatio'] as num?)?.toDouble(),
      imageFormatHint: json['imageFormatHint'] as String?,
      isGif: json['isGif'] as bool?,
      externalImageId: json['externalImageId'] as String?,
      unavailableText: json['unavailableText'] as String?,
      audioUrl: json['audioUrl'] as String?,
      transcript: json['transcript'] as String?,
      transcriptHtml: json['transcriptHtml'] as String?,
    );
  }
}
