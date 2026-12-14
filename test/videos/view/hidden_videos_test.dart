import 'package:clipious/globals.dart';
import 'package:clipious/service.dart';
import 'package:clipious/settings/models/db/server.dart';
import 'package:clipious/utils/sembast_sqflite_database.dart';
import 'package:clipious/videos/states/hidden_videos.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

class _FakeService extends Service {
  _FakeService()
      : super(httpClient: MockClient((_) async => http.Response('', 200)));

  final hidden = <String>{};
  bool supported = true;

  @override
  Future<bool> supportsHiddenVideos() async => supported;

  @override
  Future<List<String>> getHiddenVideos(
          {int page = 1, int maxResults = 1500}) async =>
      hidden.toList();

  @override
  Future<bool> hideVideo(String videoId) async {
    hidden.add(videoId);
    return true;
  }

  @override
  Future<bool> unhideVideo(String videoId) async {
    hidden.remove(videoId);
    return true;
  }
}

void main() {
  final previousService = service;
  late _FakeService fake;

  setUp(() {
    fake = _FakeService();
    service = fake;
    HiddenVideos.instance.reset();
  });

  tearDown(() {
    service = previousService;
    HiddenVideos.instance.reset();
  });

  test('loads hidden ids once and toggles them optimistically', () async {
    fake.hidden.add('one');

    expect(await HiddenVideos.instance.ensureLoaded(), isTrue);
    expect(HiddenVideos.instance.contains('one'), isTrue);

    expect(await HiddenVideos.instance.toggle('one'), isTrue);
    expect(HiddenVideos.instance.contains('one'), isFalse);

    expect(await HiddenVideos.instance.toggle('two'), isTrue);
    expect(HiddenVideos.instance.contains('two'), isTrue);
  });

  test('stays unavailable when the server does not implement the API',
      () async {
    fake.supported = false;

    expect(await HiddenVideos.instance.ensureLoaded(), isFalse);
    expect(HiddenVideos.instance.contains('one'), isFalse);
  });

  test('a failed load is retried on the next call', () async {
    fake.supported = false;
    expect(await HiddenVideos.instance.ensureLoaded(), isFalse);

    fake.supported = true;
    fake.hidden.add('one');
    expect(await HiddenVideos.instance.ensureLoaded(), isTrue);
    expect(HiddenVideos.instance.contains('one'), isTrue);
  });

  test('switching the selected server reloads hidden ids', () async {
    final owner = db = await SembastSqfDb.createInMemory();
    addTearDown(owner.close);
    await owner.useServer(const Server(url: 'https://a.example'));
    fake.hidden.add('one');
    expect(await HiddenVideos.instance.ensureLoaded(), isTrue);
    expect(HiddenVideos.instance.contains('one'), isTrue);

    fake.hidden
      ..remove('one')
      ..add('two');
    await owner.useServer(const Server(url: 'https://b.example'));

    expect(await HiddenVideos.instance.ensureLoaded(), isTrue);
    expect(HiddenVideos.instance.contains('one'), isFalse);
    expect(HiddenVideos.instance.contains('two'), isTrue);
  });
}
