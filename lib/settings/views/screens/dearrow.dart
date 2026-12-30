import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:clipious/l10n/generated/app_localizations.dart';
import 'package:clipious/service.dart';
import 'package:clipious/settings/views/components/proxy_source_tile.dart';
import 'package:clipious/settings/views/components/settings_page.dart';
import 'package:clipious/utils.dart';
import 'package:settings_ui/settings_ui.dart';

@RoutePage()
class DeArrowSettingsScreen extends StatelessWidget {
  const DeArrowSettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    var locals = AppLocalizations.of(context)!;
    return buildSettingsPage(context,
        title: locals.deArrowSettingsTitle,
        body: (context, cubit, state, theme) => SettingsList(
              lightTheme: theme,
              darkTheme: theme,
              sections: [
                SettingsSection(
                  tiles: [
                    SettingsTile.switchTile(
                      title: const Text('DeArrow'),
                      description: Text(locals.deArrowSettingDescription),
                      initialValue: state.dearrow,
                      onToggle: (value) {
                        if (value) {
                          okCancelDialog(
                              context,
                              'DeArrow',
                              locals.deArrowWarning,
                              () => cubit.setDearrow(value));
                        } else {
                          return cubit.setDearrow(value);
                        }
                      },
                    ),
                    SettingsTile.switchTile(
                      title: Text(locals.deArrowReplaceThumbnails),
                      description:
                          Text(locals.deArrowReplaceThumbnailsDescription),
                      initialValue: state.dearrowThumbnails,
                      onToggle: cubit.setDearrowThumbnails,
                      enabled: state.dearrow,
                    ),
                    SettingsTile.switchTile(
                      title:
                          const Text('Replace with snapshots if no thumbnail'),
                      initialValue: state.dearrowThumbnailFallback,
                      onToggle: cubit.setDearrowThumbnailFallback,
                      enabled: state.dearrow && state.dearrowThumbnails,
                    ),
                    SettingsTile.switchTile(
                      title: const Text('Replace Titles'),
                      initialValue: state.dearrowTitles,
                      onToggle: cubit.setDearrowTitles,
                      enabled: state.dearrow,
                    ),
                    SettingsTile.switchTile(
                      title: Text(locals.deArrowNormalizeTitles),
                      initialValue: state.dearrowNormalizeTitles,
                      onToggle: cubit.setDearrowNormalizeTitles,
                      enabled: state.dearrow && state.dearrowTitles,
                    ),
                    CustomSettingsTile(
                      child: ProxySourceTile(
                        thirdParty: ThirdPartyService.deArrow,
                        publicSource: 'DeArrow API',
                      ),
                    ),
                  ],
                ),
              ],
            ));
  }
}
