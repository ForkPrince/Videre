import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:clipious/l10n/generated/app_localizations.dart';
import 'package:clipious/service.dart';
import 'package:clipious/settings/states/settings.dart';
import 'package:clipious/settings/views/components/proxy_source_tile.dart';
import 'package:clipious/settings/views/screens/settings.dart';
import 'package:clipious/utils.dart';
import 'package:settings_ui/settings_ui.dart';

@RoutePage()
class ReturnYoutubeDislikeSettingsScreen extends StatelessWidget {
  const ReturnYoutubeDislikeSettingsScreen({super.key});

  customRydInstanceDialog(BuildContext context) {
    var cubit = context.read<SettingsCubit>();
    var controller =
        TextEditingController(text: cubit.state.returnYoutubeDislikeUrl);
    showDialog(
      context: context,
      builder: (BuildContext context) {
        var locals = AppLocalizations.of(context)!;
        return AlertDialog(
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: controller,
                decoration: InputDecoration(label: Text(locals.rydCustomInstance)),
              ),
              Text(
                locals.rydCustomInstanceDescription,
                style: Theme.of(context).textTheme.bodySmall,
              )
            ],
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () {
                controller.text = '';
                cubit.setReturnYoutubeDislikeUrl('');
                Navigator.of(context).pop();
              },
              child: Text(locals.rydReset),
            ),
            TextButton(
              onPressed: () {
                cubit.setReturnYoutubeDislikeUrl(controller.text);
                Navigator.of(context).pop();
              },
              child: Text(locals.ok),
            ),
          ],
        );
      },
    );
  }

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
                  onPressed: (context) => customRydInstanceDialog(context),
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
