import 'package:flutter/foundation.dart';

import '../../globals.dart';
import '../../service.dart';

/// Session cache for the fork's account-level hidden videos.
class HiddenVideos extends ChangeNotifier {
  HiddenVideos._();

  static final instance = HiddenVideos._();
  static const _pageSize = 1500;

  final Set<String> _ids = {};
  Future<bool>? _loading;
  Service? _loadedService;

  bool contains(String videoId) => _ids.contains(videoId);

  Future<bool> ensureLoaded() {
    if (!identical(_loadedService, service)) {
      _loadedService = service;
      _ids.clear();
      _loading = null;
    }
    return _loading ??= _load();
  }

  Future<bool> _load() async {
    if (!await service.supportsHiddenVideos()) return false;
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
    _loadedService = null;
    notifyListeners();
  }
}
