import 'dart:async';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';
import 'package:river_player/river_player.dart';

/// Installs the libmpv-backed video player used on Linux desktop, where
/// river_player has no native implementation.
void installMediaKitVideoPlayer() {
  try {
    MediaKit.ensureInitialized();
    VideoPlayerPlatform.instance = MediaKitVideoPlayer();
  } catch (error) {
    // libmpv missing: keep the default platform so the app still starts.
    debugPrint('media_kit video player unavailable: $error');
  }
}

class MediaKitVideoPlayer extends VideoPlayerPlatform {
  final Map<int, _MediaKitVideo> _videos = {};
  int _nextTextureId = 1;

  _MediaKitVideo? _video(int? textureId) => _videos[textureId];

  @override
  Future<void> init() async {}

  @override
  Future<int?> create(
      {BetterPlayerBufferingConfiguration? bufferingConfiguration}) async {
    final id = _nextTextureId++;
    _videos[id] = _MediaKitVideo();
    return id;
  }

  @override
  Future<void> dispose(int? textureId) async {
    await _videos.remove(textureId)?.dispose();
  }

  @override
  Future<void> setDataSource(int? textureId, DataSource dataSource) async {
    await _video(textureId)?.open(dataSource);
  }

  @override
  Stream<VideoEvent> videoEventsFor(int? textureId) =>
      _video(textureId)?.events.stream ?? const Stream.empty();

  @override
  Future<void> preCache(DataSource dataSource, int preCacheSize) async {}

  @override
  Future<void> stopPreCache(String url, String? cacheKey) async {}

  @override
  Future<void> setLooping(int? textureId, bool looping) async {
    await _video(textureId)
        ?.player
        .setPlaylistMode(looping ? PlaylistMode.single : PlaylistMode.none);
  }

  @override
  Future<void> play(int? textureId) async {
    await _video(textureId)?.player.play();
  }

  @override
  Future<void> pause(int? textureId) async {
    await _video(textureId)?.player.pause();
  }

  @override
  Future<void> setVolume(int? textureId, double volume) async {
    await _video(textureId)?.player.setVolume(volume.clamp(0.0, 1.0) * 100);
  }

  @override
  Future<void> setSpeed(int? textureId, double speed) async {
    await _video(textureId)?.player.setRate(speed);
  }

  @override
  Future<void> setPitch(int? textureId, double pitch) async {
    await _video(textureId)?.player.setPitch(pitch);
  }

  @override
  Future<void> seekTo(int? textureId, Duration? position) async {
    if (position != null) await _video(textureId)?.player.seek(position);
  }

  @override
  Future<Duration> getPosition(int? textureId) async =>
      _video(textureId)?.player.state.position ?? Duration.zero;

  @override
  Future<DateTime?> getAbsolutePosition(int? textureId) async => null;

  @override
  Future<void> setAudioTrack(int? textureId, String? name, int? index) async {
    final player = _video(textureId)?.player;
    final tracks = player?.state.tracks.audio ?? const <AudioTrack>[];
    if (player == null || tracks.isEmpty) return;
    final track = index != null && index >= 0 && index < tracks.length
        ? tracks[index]
        : tracks.firstWhere((track) => track.title == name,
            orElse: () => tracks.first);
    await player.setAudioTrack(track);
  }

  @override
  Future<void> setMixWithOthers(int? textureId, bool mixWithOthers) async {}

  @override
  Future<void> setTrackParameters(
      int? textureId, int? width, int? height, int? bitrate) async {}

  @override
  Future<void> clearCache() async {}

  @override
  Widget buildView(int? textureId) {
    final video = _video(textureId);
    if (video == null) return const SizedBox.shrink();
    return Video(
      controller: video.controller,
      controls: NoVideoControls,
      fit: BoxFit.contain,
      // river_player owns the player's screen wake lock.
      wakelock: false,
    );
  }
}

class _MediaKitVideo {
  // Diagnose a black video surface without a rebuild:
  //   VIDERE_LINUX_VIDEO_DEBUG=1       mp4/mpv logs and player events
  //   VIDERE_LINUX_SOFTWARE_VIDEO=1    CPU rendering instead of OpenGL
  //   VIDERE_LINUX_MPV_HWDEC=no       software decoding
  static final bool _debug =
      Platform.environment['VIDERE_LINUX_VIDEO_DEBUG'] == '1';
  static final VideoControllerConfiguration _controllerConfiguration =
      VideoControllerConfiguration(
    enableHardwareAcceleration:
        Platform.environment['VIDERE_LINUX_SOFTWARE_VIDEO'] != '1',
    hwdec: Platform.environment['VIDERE_LINUX_MPV_HWDEC'],
  );

  final Player player = Player(
      configuration: PlayerConfiguration(
          logLevel: _debug ? MPVLogLevel.debug : MPVLogLevel.error));
  late final VideoController controller;
  final StreamController<VideoEvent> events =
      StreamController<VideoEvent>.broadcast();
  final List<StreamSubscription<dynamic>> _subscriptions = [];
  Completer<void>? _ready;
  String? _key;
  bool _initialized = false;
  bool _opening = false;

  _MediaKitVideo() {
    // Create the video output before any media is opened so libmpv renders
    // into the Flutter texture from the first frame.
    controller =
        VideoController(player, configuration: _controllerConfiguration);
    _listen(player.stream.duration, (_) => _maybeInitialized());
    _listen(player.stream.width, (width) {
      if (_debug) debugPrint('media_kit width: $width');
      _maybeInitialized();
    });
    _listen(player.stream.height, (height) {
      if (_debug) debugPrint('media_kit height: $height');
      _maybeInitialized();
    });
    if (_debug) {
      _listen(player.stream.videoParams, (params) {
        debugPrint('media_kit video params: ${params.w}x${params.h} '
            'display ${params.dw}x${params.dh} rotate=${params.rotate}');
      });
    }
    _listen(player.stream.buffering, (buffering) {
      events.add(VideoEvent(
          eventType: buffering
              ? VideoEventType.bufferingStart
              : VideoEventType.bufferingEnd,
          key: _key));
    });
    _listen(player.stream.completed, (completed) {
      if (!completed) return;
      events.add(VideoEvent(eventType: VideoEventType.completed, key: _key));
    });
    _listen(player.stream.error, (error) {
      if (_debug) debugPrint('media_kit error: $error');
      events.addError(error);
    });
    if (_debug) {
      _listen(
          player.stream.log,
          (log) =>
              debugPrint('media_kit ${log.prefix} ${log.level}: ${log.text}'));
    }
  }

  void _listen<T>(Stream<T> stream, void Function(T value) onData) {
    _subscriptions.add(stream.listen(onData));
  }

  Future<void> open(DataSource dataSource) async {
    _key = dataSource.key;
    _initialized = false;
    if (_debug) {
      debugPrint(
          'media_kit opening ${dataSource.uri ?? dataSource.asset} (${dataSource.sourceType.name})');
    }
    final ready = _ready = Completer<void>();
    final headers = <String, String>{
      for (final entry in (dataSource.headers ?? const {}).entries)
        if (entry.value != null) entry.key: entry.value!,
    };
    final media = switch (dataSource.sourceType) {
      DataSourceType.asset => Media(
          'asset://${dataSource.package == null ? '' : 'packages/${dataSource.package}/'}${dataSource.asset}',
          httpHeaders: headers),
      DataSourceType.network =>
        Media(dataSource.uri ?? '', httpHeaders: headers),
      DataSourceType.file => Media(dataSource.uri ?? ''),
    };
    _opening = true;
    try {
      await player.open(media, play: false);
      if (dataSource.videoOnly) await player.setAudioTrack(AudioTrack.no());
      if (dataSource.initialPosition case final position?) {
        await player.seek(position);
      }
    } finally {
      _opening = false;
    }
    _maybeInitialized();
    if (!_initialized) {
      // Live and audio-only streams may report no size. BetterPlayer needs a
      // size to mount the video surface, so fall back to 16:9 after a wait.
      await ready.future.timeout(const Duration(seconds: 5), onTimeout: () {});
      if (!_initialized) {
        _emitInitialized(
            duration: player.state.duration,
            width: (player.state.width ?? 0) > 0 ? player.state.width : 640,
            height: (player.state.height ?? 0) > 0 ? player.state.height : 360);
      }
    }
  }

  void _maybeInitialized() {
    if (_opening || _initialized) return;
    final duration = player.state.duration;
    final width = (player.state.width ?? 0) > 0 ? player.state.width : null;
    final height = (player.state.height ?? 0) > 0 ? player.state.height : null;
    // Duration alone is not enough: the video widget needs both dimensions.
    if (width == null || height == null) return;
    _emitInitialized(duration: duration, width: width, height: height);
  }

  void _emitInitialized({Duration? duration, int? width, int? height}) {
    _initialized = true;
    final size = width != null && height != null
        ? Size(width.toDouble(), height.toDouble())
        : null;
    events.add(VideoEvent(
      eventType: VideoEventType.initialized,
      key: _key,
      duration: duration ?? player.state.duration,
      size: size,
      position: player.state.position,
      isLiveStream: (duration ?? player.state.duration) == Duration.zero,
    ));
    if (_debug) {
      debugPrint('media_kit initialized: duration=$duration size=$size');
    }
    final ready = _ready;
    if (ready != null && !ready.isCompleted) ready.complete();
  }

  Future<void> dispose() async {
    for (final subscription in _subscriptions) {
      await subscription.cancel();
    }
    await events.close();
    await player.dispose();
  }
}
