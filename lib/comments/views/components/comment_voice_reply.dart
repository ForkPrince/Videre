import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';

import '../../models/comment_voice_reply.dart';

/// Renders a fork comment voice reply's transcript and, when the server
/// exposes an audio URL, a small play/pause control.
class CommentVoiceReplyView extends StatefulWidget {
  final CommentVoiceReply reply;

  const CommentVoiceReplyView({super.key, required this.reply});

  @override
  State<CommentVoiceReplyView> createState() => _CommentVoiceReplyViewState();
}

class _CommentVoiceReplyViewState extends State<CommentVoiceReplyView> {
  AudioPlayer? _player;
  bool _loaded = false;
  bool _playing = false;
  String? _error;

  Future<void> _toggle() async {
    final url = widget.reply.audioUrl;
    if (url == null || url.isEmpty) return;
    final player = _player ??= AudioPlayer();
    try {
      if (_playing) {
        await player.pause();
      } else {
        if (!_loaded) {
          await player.setUrl(url);
          _loaded = true;
        }
        await player.play();
      }
      if (mounted) setState(() => _playing = !_playing);
    } catch (error) {
      if (mounted) {
        setState(() {
          _error = widget.reply.unavailableText ?? 'Audio unavailable';
        });
      }
    }
  }

  @override
  void dispose() {
    _player?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final reply = widget.reply;
    final text =
        reply.hasTranscript ? reply.transcript! : reply.unavailableText ?? '';
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (reply.hasAudio)
            IconButton.filledTonal(
              tooltip: _playing ? 'Pause' : 'Play',
              onPressed: _toggle,
              icon: Icon(_playing ? Icons.pause : Icons.play_arrow),
            ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(left: 8, top: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(text,
                      style: const TextStyle(fontStyle: FontStyle.italic)),
                  if (_error != null)
                    Text(_error!, style: TextStyle(color: colors.error)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
