import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:clipious/l10n/generated/app_localizations.dart';
import 'package:clipious/service.dart';
import 'package:clipious/settings/states/settings.dart';
import 'package:clipious/settings/views/components/dislike_server_dialog.dart';
import 'package:clipious/settings/views/components/proxy_source_tile.dart';
import 'package:clipious/settings/views/screens/settings.dart';
import 'package:settings_ui/settings_ui.dart';

@RoutePage()
class ReturnYoutubeDislikeSettingsScreen extends StatelessWidget {
  const ReturnYoutubeDislikeSettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    ColorScheme colorScheme = Theme.of(context).colorScheme;
    var locals = AppLocalizations.of(context)!;
    SettingsThemeData theme = settingsTheme(colorScheme);

    return Scaffold(
      appBar: AppBar(title: const Text('Return YouTube Dislike')),
      body: SafeArea(child:
          BlocBuilder<SettingsCubit, SettingsState>(builder: (context, state) {
        var cubit = context.read<SettingsCubit>();
        return SettingsList(
          lightTheme: theme,
          darkTheme: theme,
          sections: [
            SettingsSection(
              tiles: [
                SettingsTile.switchTile(
                  leading: const Icon(Icons.thumb_down),
                  title: Text(locals.enabled),
                  description: Text(locals.returnYoutubeDislikeDataDisclosure),
                  initialValue: state.useReturnYoutubeDislike,
                  onToggle: cubit.toggleReturnYoutubeDislike,
                ),
                SettingsTile(
                  enabled: state.useReturnYoutubeDislike,
                  leading: const Icon(Icons.network_ping),
                  title: Text(locals.rydCustomInstance),
                  description: Text(
                      '${state.returnYoutubeDislikeUrl.isNotEmpty ? '${locals.currentServer(state.returnYoutubeDislikeUrl)}\n' : ''}${locals.rydCustomInstanceDescription}'),
                  onPressed: (context) => showDislikeServerDialog(context),
                ),
                if (state.returnYoutubeDislikeUrl.isNotEmpty)
                  SettingsTile(
                    enabled: state.useReturnYoutubeDislike,
                    leading: const Icon(Icons.restore),
                    title: Text(locals.rydReset),
                    onPressed: (context) =>
                        cubit.setReturnYoutubeDislikeUrl(''),
                  ),
                if (state.useReturnYoutubeDislike)
                  CustomSettingsTile(
                    child: ProxySourceTile(
                      thirdParty: ThirdPartyService.returnYoutubeDislike,
                      publicSource: 'returnyoutubedislike.com',
                      custom: state.returnYoutubeDislikeUrl.trim().isNotEmpty,
                    ),
                  ),
              ],
            ),
          ],
        );
      })),
    );
  }
}
