import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../../globals.dart';

/// Session cache for the fork's account-level hidden videos.
class HiddenVideos extends ChangeNotifier {
  HiddenVideos._();

  static final instance = HiddenVideos._();
  static const _pageSize = 1500;

  final Set<String> _ids = {};
  Future<bool>? _loading;
  String? _loadedKey;

  bool contains(String videoId) => _ids.contains(videoId);

  Future<bool> ensureLoaded() async {
    // Hidden videos belong to one signed-in account on one instance. The
    // service object survives profile/server switches, so key the cache by
    // the selected server instead of by service identity.
    String? key;
    try {
      final server = await db.getCurrentlySelectedServer();
      key = jsonEncode([server.profileId, server.accountId, server.url]);
    } catch (_) {
      // No selected server (or no database in tests): keep the session cache.
    }
    if (key != null && key != _loadedKey) {
      _loadedKey = key;
      _ids.clear();
      _loading = null;
    }
    // A failed probe (offline, transient server error) must not stick for
    // the whole session; the next call retries.
    return _loading ??= _load().then((loaded) {
      if (!loaded) _loading = null;
      return loaded;
    });
  }

  Future<bool> _load() async {
    if (!await service.supportsHiddenVideos()) return false;
    _ids.clear();
    try {
      for (var page = 1; page <= 10; page++) {
        final ids = await service.getHiddenVideos(page: page);
        _ids.addAll(ids);
        if (ids.length < _pageSize) break;
      }
      notifyListeners();
    } catch (_) {
      return false;
    }
    return true;
  }

  Future<bool> toggle(String videoId) async {
    final hide = !_ids.contains(videoId);
    final changed = hide
        ? await service.hideVideo(videoId)
        : await service.unhideVideo(videoId);
    if (changed) {
      hide ? _ids.add(videoId) : _ids.remove(videoId);
      notifyListeners();
    }
    return changed;
  }

  @visibleForTesting
  void reset() {
    _ids.clear();
    _loading = null;
    _loadedKey = null;
    notifyListeners();
  }
}
