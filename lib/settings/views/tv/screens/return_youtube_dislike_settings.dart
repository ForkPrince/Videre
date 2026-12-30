import 'package:auto_route/annotations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:clipious/l10n/generated/app_localizations.dart';
import 'package:clipious/settings/states/settings.dart';
import 'package:clipious/settings/views/components/dislike_server_dialog.dart';
import 'package:clipious/settings/views/tv/screens/settings.dart';
import 'package:clipious/utils/views/tv/components/tv_overscan.dart';

@RoutePage()
class TvReturnYoutubeDislikeSettingsScreen extends StatelessWidget {
  const TvReturnYoutubeDislikeSettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    var locals = AppLocalizations.of(context)!;
    return Scaffold(
      body: Builder(
        builder: (context) {
          var settings = context.watch<SettingsCubit>();
          var state = settings.state;
          return TvOverscan(
            child: ListView(
              children: [
                SettingsTitle(title: 'Return YouTube Dislike'),
                SettingsTile(
                  title: locals.enabled,
                  description: locals.returnYoutubeDislikeDataDisclosure,
                  onSelected: (context) => settings.toggleReturnYoutubeDislike(
                    !state.useReturnYoutubeDislike,
                  ),
                  trailing: ExcludeFocus(
                    child: Switch(
                      onChanged: settings.toggleReturnYoutubeDislike,
                      value: state.useReturnYoutubeDislike,
                    ),
                  ),
                ),
                SettingsTile(
                  title: locals.rydCustomInstance,
                  description:
                      '${state.returnYoutubeDislikeUrl.isNotEmpty ? '${locals.currentServer(state.returnYoutubeDislikeUrl)}\n' : ''}${locals.rydCustomInstanceDescription}',
                  enabled: state.useReturnYoutubeDislike,
                  onSelected: (context) =>
                      showDislikeServerDialog(context, television: true),
                ),
                if (state.returnYoutubeDislikeUrl.isNotEmpty)
                  SettingsTile(
                    title: locals.rydReset,
                    enabled: state.useReturnYoutubeDislike,
                    onSelected: (context) =>
                        settings.setReturnYoutubeDislikeUrl(''),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}
