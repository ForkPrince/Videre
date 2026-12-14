import 'dart:async';

import 'package:clipious/comments/models/comment_voice_reply.dart';
import 'package:clipious/comments/views/components/comment_voice_reply.dart';
import 'package:flutter/foundation.dart'
    show debugDefaultTargetPlatformOverride;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:just_audio_platform_interface/just_audio_platform_interface.dart';

class _FakePlayer extends AudioPlayerPlatform {
  final events = StreamController<PlaybackEventMessage>.broadcast();

  _FakePlayer(super.id);

  PlaybackEventMessage _event(ProcessingStateMessage state) =>
      PlaybackEventMessage(
        processingState: state,
        updateTime: DateTime.now(),
        updatePosition: Duration.zero,
        bufferedPosition: Duration.zero,
        duration: const Duration(seconds: 30),
        icyMetadata: null,
        currentIndex: 0,
        androidAudioSessionId: null,
      );

  @override
  Stream<PlaybackEventMessage> get playbackEventMessageStream => events.stream;

  @override
  Future<LoadResponse> load(LoadRequest request) async {
    events.add(_event(ProcessingStateMessage.ready));
    return LoadResponse(duration: const Duration(seconds: 30));
  }

  void emitCompleted() => events.add(_event(ProcessingStateMessage.completed));

  @override
  Future<SeekResponse> seek(SeekRequest request) async => SeekResponse();

  @override
  Future<SetVolumeResponse> setVolume(SetVolumeRequest request) async =>
      SetVolumeResponse();

  @override
  Future<SetSpeedResponse> setSpeed(SetSpeedRequest request) async =>
      SetSpeedResponse();

  @override
  Future<SetShuffleModeResponse> setShuffleMode(
          SetShuffleModeRequest request) async =>
      SetShuffleModeResponse();

  @override
  Future<SetLoopModeResponse> setLoopMode(SetLoopModeRequest request) async =>
      SetLoopModeResponse();

  @override
  Future<SetPitchResponse> setPitch(SetPitchRequest request) async =>
      SetPitchResponse();

  @override
  Future<SetShuffleOrderResponse> setShuffleOrder(
          SetShuffleOrderRequest request) async =>
      SetShuffleOrderResponse();
}

class _FakePlatform extends JustAudioPlatform {
  _FakePlayer? player;

  @override
  Future<AudioPlayerPlatform> init(InitRequest request) async =>
      player = _FakePlayer(request.id);

  @override
  Future<DisposeAllPlayersResponse> disposeAllPlayers(
          DisposeAllPlayersRequest request) async =>
      DisposeAllPlayersResponse();

  @override
  Future<DisposePlayerResponse> disposePlayer(
      DisposePlayerRequest request) async {
    await player?.events.close();
    return DisposePlayerResponse();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('play button returns to play after the clip completes',
      (tester) async {
    final originalPlatform = JustAudioPlatform.instance;
    final platform = _FakePlatform();
    JustAudioPlatform.instance = platform;
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
            const MethodChannel('com.ryanheise.audio_session'),
            (_) async => null);
    addTearDown(() {
      JustAudioPlatform.instance = originalPlatform;
      debugDefaultTargetPlatformOverride = null;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
              const MethodChannel('com.ryanheise.audio_session'), null);
    });

    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(
        body: CommentVoiceReplyView(
          reply: CommentVoiceReply(
            transcript: 'Thanks!',
            audioUrl: 'https://example.com/voice.mp3',
          ),
        ),
      ),
    ));

    expect(find.byIcon(Icons.play_arrow), findsOneWidget);
    await tester.runAsync(() async {
      await tester.tap(find.byIcon(Icons.play_arrow));
      await Future<void>.delayed(const Duration(milliseconds: 300));
    });
    await tester.pump();
    expect(find.byIcon(Icons.pause), findsOneWidget);

    platform.player!.emitCompleted();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pump();

    expect(find.byIcon(Icons.play_arrow), findsOneWidget);
    expect(find.text('Thanks!'), findsOneWidget);

    debugDefaultTargetPlatformOverride = null;
  });
}
