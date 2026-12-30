import 'package:flutter/material.dart';
import 'package:settings_ui/settings_ui.dart';

import '../../../globals.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../service.dart';

/// Shows where a third-party feature is served from: the selected instance's
/// optional proxy, a custom instance, or the public service.
class ProxySourceTile extends StatefulWidget {
  final ThirdPartyService thirdParty;
  final String publicSource;
  final bool custom;

  const ProxySourceTile({
    super.key,
    required this.thirdParty,
    required this.publicSource,
    this.custom = false,
  });

  @override
  State<ProxySourceTile> createState() => _ProxySourceTileState();
}

class _ProxySourceTileState extends State<ProxySourceTile> {
  late final Future<bool?> _proxied =
      service.thirdPartyProxyAvailable(widget.thirdParty);

  @override
  Widget build(BuildContext context) {
    final locals = AppLocalizations.of(context)!;
    if (widget.custom) {
      return _tile(Icons.link, locals.thirdPartySourceCustom);
    }
    return FutureBuilder<bool?>(
      future: _proxied,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return _tile(
              Icons.cloud_sync_outlined, locals.thirdPartySourceChecking);
        }
        return switch (snapshot.data) {
          true => _tile(Icons.dns_outlined, locals.thirdPartySourceInstance),
          false => _tile(
              Icons.public, locals.thirdPartySourcePublic(widget.publicSource)),
          null => _tile(Icons.cloud_off, locals.thirdPartySourceUnavailable),
        };
      },
    );
  }

  Widget _tile(IconData icon, String source) => SettingsTile(
        leading: Icon(icon),
        title: Text(AppLocalizations.of(context)!.thirdPartySourceTitle),
        description: Text(source),
      );
}
