import 'dart:async';

import 'package:clipious/globals.dart';
import 'package:clipious/videos/models/db/dearrow_cache.dart';
import 'package:clipious/videos/models/video.dart';
import 'package:json_annotation/json_annotation.dart';

import '../../settings/models/db/settings.dart';
import '../../utils/interfaces/db.dart';
import '../../utils/invidious_image.dart';

part 'dearrow.g.dart';

enum DeArrowMode {
  current,
  dearrowJs;

  static DeArrowMode? fromStorage(String? value) =>
      values.where((mode) => mode.name == value).firstOrNull;
}

class _EnrichmentDeadline {
  final _expired = Completer<void>();

  bool get expired => _expired.isCompleted;

  void expire() => _expired.complete();

  Future<T?> wait<T>(Future<T> work) =>
      Future.any<T?>([work, _expired.future.then<T?>((_) => null)]);
}

@JsonSerializable()
class DeArrow {
  static final _smallWords = RegExp(
      r'^(a|an|and|as|at|but|by|for|if|in|nor|of|on|or|per|the|to|via)$',
      caseSensitive: false);
  static final _roman = RegExp(
      r'^m{0,4}(?:cm|cd|d?c{0,3})(?:xc|xl|l?x{0,3})(?:ix|iv|v?i{0,3})$',
      caseSensitive: false);
  static final _romanOnly = RegExp(r'^[ivx]+$', caseSensitive: false);
  static final _emoji = RegExp(
      r'[\u{1F300}-\u{1FAFF}\u{2600}-\u{27BF}\u{FE0F}\u{200D}\u{231A}-\u{231B}\u{23E9}-\u{23FA}\u{25AA}-\u{25FE}\u{2934}-\u{2935}\u{2B05}-\u{2B55}\u{3030}\u{303D}\u{3297}\u{3299}]',
      unicode: true);
  static final _nonLetters = RegExp(r'^[^a-z]+|[^a-z]+$', caseSensitive: false);
  static final _ampersandLetter = RegExp(r'&([a-z])');

  final List<DeArrowTitle> titles;
  final List<DeArrowThumbnail> thumbnails;

  @JsonKey(includeFromJson: false, includeToJson: false)
  late final String videoId;

  /// Branding metadata used by DeArrow.js thumbnail selection.
  @JsonKey(includeFromJson: false, includeToJson: false)
  double? videoDuration;

  @JsonKey(includeFromJson: false, includeToJson: false)
  double? randomTime;

  /// Set when the selected Invidious instance proxies DeArrow.
  @JsonKey(includeFromJson: false, includeToJson: false)
  String? thumbnailProxyBase;

  String? thumbnailUrlFor(DeArrowMode mode) {
    if (thumbnails.isEmpty) return null;
    final time = _thumbnailTime(mode);
    final proxy = thumbnailProxyBase;
    if (proxy != null) {
      return '$proxy$videoId${time == null ? '' : '?time=$time'}';
    }
    return 'https://dearrow-thumb.ajay.app/api/v1/getThumbnail?videoID=$videoId'
        '${time == null ? '' : '&time=$time'}';
  }

  String? _thumbnailTime(DeArrowMode mode) {
    final thumbnail = thumbnails.firstOrNull;
    if (thumbnail == null) return null;
    if (mode == DeArrowMode.current) return thumbnail.timestamp?.toString();
    final valid = thumbnail.votes >= 0 || thumbnail.locked;
    if (!valid || thumbnail.original) return null;
    final time =
        thumbnail.timestamp ?? ((videoDuration ?? 0) * (randomTime ?? 0));
    return time.toString();
  }

  String? titleFor(DeArrowMode mode,
      {required bool normalize, required String? original}) {
    final first = titles.firstOrNull;
    final accepted = first != null &&
        (mode == DeArrowMode.current || first.votes >= 0 || first.locked);
    final title =
        accepted && (first.title?.isNotEmpty ?? false) ? first.title : null;
    final value = title ?? original;
    return normalize ? formatTitle(value) : value;
  }

  /// Port of the title casing in Invidious' DeArrow.js.
  static String? formatTitle(String? text) {
    if (text == null || text.isEmpty) return text;
    final words = text
        .replaceAll(_emoji, '')
        .replaceAll('>', '')
        .split(RegExp(r'\s+'))
        .where((word) => word.isNotEmpty)
        .toList();
    final last = words.length - 1;
    return [
      for (var i = 0; i < words.length; i++)
        if (i > 0 &&
            i < last &&
            !words[i - 1].endsWith(':') &&
            _smallWords.hasMatch(words[i]))
          words[i].toLowerCase()
        else if (_isRoman(words[i]))
          words[i].toUpperCase()
        else
          _upper(words[i].toLowerCase()).replaceAllMapped(
              _ampersandLetter, (match) => '&${match[1]!.toUpperCase()}')
    ].join(' ');
  }

  static bool _isRoman(String word) {
    final bare = word.replaceAll(_nonLetters, '');
    return bare.length > 1 &&
        _roman.hasMatch(bare) &&
        (bare == bare.toUpperCase() || _romanOnly.hasMatch(bare));
  }

  static String _upper(String text) => text.replaceFirstMapped(
      RegExp(r'^[^a-z]*[a-z]'), (match) => match[0]!.toUpperCase());

  DeArrow({required this.titles, required this.thumbnails});

  factory DeArrow.fromJson(Map<String, dynamic> json) =>
      _$DeArrowFromJson(json);

  Map<String, dynamic> toJson() => _$DeArrowToJson(this);

  static bool thumbnailsEnabled(IDbClient owner) =>
      owner.getSettings(dearrowSettingName)?.value == 'true' &&
      owner.getSettings(dearrowThumbnailsSettingName)?.value == 'true';

  static DeArrowCache? cachedMetadata(IDbClient owner, String videoId) {
    try {
      return owner.getDeArrowCache(videoId);
    } catch (_) {
      // An unreadable optional cache entry can be fetched again.
      return null;
    }
  }

  static Future<List<Video>> processVideos(List<Video>? videos,
      {IDbClient? owner, Duration? timeout}) async {
    final database = db;
    final library = owner ?? database.forProfile(database.profileId);
    final profile = library.profileId;
    final api = service;
    bool current() =>
        identical(db, database) &&
        database.profileId == profile &&
        identical(service, api) &&
        library.getSettings(dearrowSettingName)?.value == 'true';
    if (videos != null && current()) {
      final doThumbnails = thumbnailsEnabled(library);
      final mode = DeArrowMode.fromStorage(
              library.getSettings(dearrowTitleModeSettingName)?.value) ??
          DeArrowMode.current;
      final normalize =
          library.getSettings(dearrowNormalizeTitlesSettingName)?.value ==
              'true';
      final instanceOrigin = await _instanceOrigin(database);
      final deadline = timeout == null ? null : _EnrichmentDeadline();
      final timer = deadline == null ? null : Timer(timeout!, deadline.expire);
      try {
        // Let each row keep the metadata it already received when the shared
        // budget ends, even when another row or an optional thumbnail stalls.
        return await Future.wait(videos.map((video) => _deArrowVideo(
                video,
                doThumbnails,
                library,
                deadline,
                current,
                mode,
                normalize,
                instanceOrigin)
            .catchError((Object _) => video)));
      } finally {
        timer?.cancel();
      }
    } else {
      return videos ?? [];
    }
  }

  static Future<String?> _instanceOrigin(IDbClient database) async {
    try {
      final server = await database.getCurrentlySelectedServer();
      return Uri.tryParse(server.url)?.origin;
    } catch (_) {
      return null;
    }
  }

  static bool _trustedThumbnail(String url, String? instanceOrigin) =>
      isDeArrowThumbnailUrl(url) ||
      (instanceOrigin != null &&
          url.startsWith(
              '$instanceOrigin/api/v1/third-party/dearrow/thumbnail/'));

  static Future<Video> _deArrowVideo(
      Video video,
      bool doThumbnails,
      IDbClient library,
      _EnrichmentDeadline? deadline,
      bool Function() current,
      DeArrowMode mode,
      bool normalize,
      String? instanceOrigin) async {
    final variant = '${mode.name}:$normalize';
    final cache = cachedMetadata(library, video.videoId);
    final cacheMatches =
        cache?.variant == variant || cache?.variant == null && !normalize;
    var result = video;
    if (cache != null) {
      if (cacheMatches && cache.title != null) {
        result = result.copyWith(title: cache.title, deArrowed: true);
      }
      if (!doThumbnails) return result;
      if (cacheMatches &&
          cache.url != null &&
          _trustedThumbnail(cache.url!, instanceOrigin)) {
        return result.copyWith(deArrowThumbnailUrl: cache.url, deArrowed: true);
      }
    }

    final api = service;
    final lookup = api.getDeArrow(video.videoId);
    final deArrow =
        deadline == null ? await lookup : await deadline.wait(lookup);
    if (!current()) return video;
    if (deadline?.expired == true) return result;
    final title =
        deArrow?.titleFor(mode, normalize: normalize, original: video.title);
    if (title != null && title != video.title) {
      result = result.copyWith(title: title, deArrowed: true);
    }
    String? verifiedThumbnail;
    final thumbnail = doThumbnails && thumbnailsEnabled(library)
        ? deArrow?.thumbnailUrlFor(mode)
        : null;
    if (thumbnail != null && _trustedThumbnail(thumbnail, instanceOrigin)) {
      // The instance proxy is trusted; a HEAD probe is both redundant and
      // unsupported by the GET-only proxy routes.
      final proxied = deArrow?.thumbnailProxyBase != null;
      final check = proxied
          ? Future<bool>.value(true)
          : api.testDeArrowThumbnail(thumbnail);
      final available =
          deadline == null ? await check : await deadline.wait(check);
      if (!current()) return video;
      if (deadline?.expired == true) return result;
      if (available == true && thumbnailsEnabled(library)) {
        verifiedThumbnail = thumbnail;
        result =
            result.copyWith(deArrowThumbnailUrl: thumbnail, deArrowed: true);
      }
    }

    final newCache = DeArrowCache(video.videoId)
      ..title = title ?? (cacheMatches ? cache?.title : null)
      ..url = verifiedThumbnail
      ..variant = variant;
    if (newCache.title != null || newCache.url != null) {
      try {
        final write = library
            .upsertDeArrowCache(newCache)
            .timeout(const Duration(seconds: 1));
        if (deadline == null) {
          await write;
        } else {
          await deadline.wait(write);
        }
      } catch (_) {
        // Once metadata is ready, a cache failure can leave it usable.
      }
    }
    if (!current()) return video;
    return verifiedThumbnail != null && !thumbnailsEnabled(library)
        ? result.copyWith(deArrowThumbnailUrl: null)
        : result;
  }
}

@JsonSerializable()
class DeArrowTitle {
  final String? title;
  final bool original;
  final int votes;
  final bool locked;
  @JsonKey(name: 'UUID')
  final String? uuid;

  DeArrowTitle(
      {this.title,
      this.original = false,
      this.votes = 0,
      this.locked = false,
      this.uuid});

  factory DeArrowTitle.fromJson(Map<String, dynamic> json) =>
      _$DeArrowTitleFromJson(json);

  Map<String, dynamic> toJson() => _$DeArrowTitleToJson(this);
}

@JsonSerializable()
class DeArrowThumbnail {
  final double? timestamp;
  final bool original;
  final int votes;
  final bool locked;
  @JsonKey(name: 'UUID')
  final String? uuid;

  DeArrowThumbnail(
      {this.timestamp,
      this.original = false,
      this.votes = 0,
      this.locked = false,
      this.uuid});

  factory DeArrowThumbnail.fromJson(Map<String, dynamic> json) =>
      _$DeArrowThumbnailFromJson(json);

  Map<String, dynamic> toJson() => _$DeArrowThumbnailToJson(this);
}
