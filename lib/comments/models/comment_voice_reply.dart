/// Audio reply attached to a comment by the Invidious fork.
class CommentVoiceReply {
  final String? transcript;
  final String? transcriptHtml;
  final String? unavailableText;
  final String? audioUrl;

  const CommentVoiceReply({
    this.transcript,
    this.transcriptHtml,
    this.unavailableText,
    this.audioUrl,
  });

  bool get hasTranscript => (transcript?.isNotEmpty ?? false);
  bool get hasAudio => audioUrl?.isNotEmpty ?? false;

  factory CommentVoiceReply.fromJson(Map<String, dynamic> json) =>
      CommentVoiceReply(
        transcript: json['transcript'] as String?,
        transcriptHtml: json['transcriptHtml'] as String?,
        unavailableText: json['unavailableText'] as String?,
        audioUrl: json['audioUrl'] as String?,
      );
}
