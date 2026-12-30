import 'package:auto_route/annotations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:clipious/l10n/generated/app_localizations.dart';
import 'package:clipious/settings/states/settings.dart';
import 'package:clipious/settings/views/tv/screens/settings.dart';
import 'package:clipious/utils/views/tv/components/tv_button.dart';
import 'package:clipious/utils/views/tv/components/tv_overscan.dart';
import 'package:clipious/utils/views/tv/components/tv_text_field.dart';
import 'package:clipious/utils/views/tv/dialogs.dart';

@RoutePage()
class TvReturnYoutubeDislikeSettingsScreen extends StatelessWidget {
  const TvReturnYoutubeDislikeSettingsScreen({super.key});

  void showCustomRydUrl(BuildContext context) {
    var locals = AppLocalizations.of(context)!;
    var cubit = context.read<SettingsCubit>();
    final controller =
        TextEditingController(text: cubit.state.returnYoutubeDislikeUrl);

    showTvDialog(
      title: locals.rydCustomInstance,
      context: context,
      actions: [
        TvButton(
          onPressed: (context) {
            controller.text = '';
            cubit.setReturnYoutubeDislikeUrl('');
            Navigator.pop(context);
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 16),
            child: Text(locals.rydReset),
          ),
        ),
        TvButton(
          onPressed: (context) async {
            String newUrl = controller.text.trim();
            if (newUrl.isNotEmpty &&
                !newUrl.startsWith('http://') &&
                !newUrl.startsWith('https://')) {
              showTvAlertdialog(
                context,
                locals.error,
                [Text(locals.rydCustomInstanceDescription)],
              );
              return;
            }
            if (newUrl.isNotEmpty && !newUrl.endsWith('/')) {
              newUrl += '/';
            }
            cubit.setReturnYoutubeDislikeUrl(newUrl);
            Navigator.of(context).pop();
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 16),
            child: Text(locals.save),
          ),
        ),
      ],
      builder: (BuildContext context) => [
        Padding(
          padding: const EdgeInsets.all(8.0),
          child: TvTextField(
            autofocus: true,
            controller: controller,
            decoration: InputDecoration(label: Text(locals.rydCustomInstance)),
          ),
        ),
      ],
    );
  }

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
                  onSelected: (context) => showCustomRydUrl(context),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
