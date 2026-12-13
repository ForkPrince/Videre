import 'package:flutter/material.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../../models/video.dart';
import '../../states/hidden_videos.dart';

/// Hide/unhide action for the fork's account-level hidden video API. Renders
/// nothing when the selected server or account does not support it.
class HideVideoButton extends StatefulWidget {
  final Video video;

  const HideVideoButton({super.key, required this.video});

  @override
  State<HideVideoButton> createState() => _HideVideoButtonState();
}

class _HideVideoButtonState extends State<HideVideoButton> {
  late final Future<bool> _supported = HiddenVideos.instance.ensureLoaded();

  Future<void> _toggle(bool hidden, AppLocalizations locals) async {
    final changed = await HiddenVideos.instance.toggle(widget.video.videoId);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(!changed
          ? locals.videoHideFailed
          : hidden
              ? locals.videoUnhidden
              : locals.videoHidden),
      duration: const Duration(seconds: 1),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final locals = AppLocalizations.of(context)!;
    return FutureBuilder<bool>(
      future: _supported,
      builder: (context, snapshot) {
        if (snapshot.data != true) return const SizedBox.shrink();
        return ListenableBuilder(
          listenable: HiddenVideos.instance,
          builder: (context, _) {
            final hidden = HiddenVideos.instance.contains(widget.video.videoId);
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton.filledTonal(
                  key: const ValueKey('video-hide-toggle'),
                  onPressed: () => _toggle(hidden, locals),
                  icon: Icon(hidden ? Icons.visibility : Icons.visibility_off),
                ),
                Text(hidden ? locals.unhideVideo : locals.hideVideo),
              ],
            );
          },
        );
      },
    );
  }
}
