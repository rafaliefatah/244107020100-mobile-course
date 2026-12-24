import 'dart:convert';
import 'dart:typed_data';

import 'package:campus_notify/core/failures/failure.dart';
import 'package:campus_notify/features/ai_assistant/data/data_sources/ai_api_key_data_source.dart';
import 'package:campus_notify/features/ai_assistant/data/data_sources/ai_remote_data_source.dart';
import 'package:campus_notify/features/ai_assistant/data/repositories/ai_assistant_repository_impl.dart';
import 'package:campus_notify/features/ai_assistant/domain/repositories/ai_assistant_repository.dart';
import 'package:campus_notify/features/ai_assistant/domain/usecases/ask_ai_assistant.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeKeyDataSource implements AiApiKeyDataSource {
  _FakeKeyDataSource(this.key);

  String? key;

  @override
  Future<String?> read() async => key;

  @override
  Future<void> save(String key) async {
    this.key = key.trim();
  }

  @override
  Future<void> clear() async {
    key = null;
  }
}

class _SpyAiRepository implements AiAssistantRepository {
  _SpyAiRepository({this.failure});

  final Failure? failure;
  int calls = 0;
  String? lastQuestion;
  String? lastSystemPrompt;

  @override
  Future<({String? answer, Failure? failure})> ask({
    required String question,
    required String systemPrompt,
  }) async {
    calls++;
    lastQuestion = question;
    lastSystemPrompt = systemPrompt;
    return (
      answer: failure == null ? 'Jadwal kuliah Senin pukul 08.00.' : null,
      failure: failure,
    );
  }
}

class _StubHttpClientAdapter implements HttpClientAdapter {
  _StubHttpClientAdapter({
    this.statusCode = 200,
    this.body = '{}',
    this.connectionError = false,
  });

  final int statusCode;
  final String body;
  final bool connectionError;
  RequestOptions? lastOptions;
  Map<String, dynamic>? lastRequestBody;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    lastOptions = options;
    if (requestStream != null) {
      final bytes = await requestStream.expand((chunk) => chunk).toList();
      lastRequestBody = jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>;
    }
    if (connectionError) {
      throw DioException(
        requestOptions: options,
        type: DioExceptionType.connectionError,
      );
    }
    return ResponseBody.fromString(body, statusCode);
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  test('sanitize menutupi NIK, nomor telepon, dan email', () {
    final result = AskAiAssistant.sanitize(
      'NIK 1234567890123456, HP 081234567890, email mahasiswa@polinema.ac.id',
    );
    expect(result, contains('[DATA_PRIBADI]'));
    expect(result, isNot(contains('1234567890123456')));
    expect(result, isNot(contains('081234567890')));
    expect(result, isNot(contains('mahasiswa@polinema.ac.id')));
  });

  test(
    'use case mengirim pertanyaan bersih + system prompt ke repository',
    () async {
      final repository = _SpyAiRepository();
      final useCase = AskAiAssistant(repository);

      final result = await useCase.call(
        '  Jadwal Senin untuk NIK 1234567890123456  ',
      );

      expect(result.failure, isNull);
      expect(result.answer, 'Jadwal kuliah Senin pukul 08.00.');
      expect(repository.calls, 1);
      expect(repository.lastQuestion, contains('[DATA_PRIBADI]'));
      expect(repository.lastQuestion, isNot(contains('1234567890123456')));
      expect(repository.lastSystemPrompt, AskAiAssistant.systemPrompt);
    },
  );

  test('use case menolak pertanyaan kosong dan terlalu panjang', () async {
    final repository = _SpyAiRepository();
    final useCase = AskAiAssistant(repository);

    final empty = await useCase.call('   ');
    expect(empty.failure, isA<LocalFailure>());
    expect(empty.failure?.message, 'Pertanyaan tidak boleh kosong.');

    final tooLong = await useCase.call('a' * 501);
    expect(tooLong.failure, isA<LocalFailure>());
    expect(tooLong.failure?.message, 'Pertanyaan maksimal 500 karakter.');
    expect(repository.calls, 0);
  });

  test('use case meneruskan failure dari repository', () async {
    final repository = _SpyAiRepository(
      failure: const ServerFailure('Layanan AI sibuk.'),
    );
    final useCase = AskAiAssistant(repository);

    final result = await useCase.call('Jadwal Senin?');

    expect(result.answer, isNull);
    expect(result.failure?.message, 'Layanan AI sibuk.');
    expect(repository.calls, 1);
  });

  test('repository menolak permintaan bila API key belum diatur', () async {
    final keyDataSource = _FakeKeyDataSource(null);
    final adapter = _StubHttpClientAdapter();
    final dio = Dio()..httpClientAdapter = adapter;
    final repository = AiAssistantRepositoryImpl(
      keyDataSource: keyDataSource,
      remoteDataSource: AiRemoteDataSource(dio: dio),
    );

    final result = await repository.ask(
      question: 'Jadwal kuliah?',
      systemPrompt: AskAiAssistant.systemPrompt,
    );

    expect(result.answer, isNull);
    expect(result.failure, isA<AuthenticationFailure>());
    expect(adapter.lastOptions, isNull);
  });

  test(
    'cache lokal mencegah panggilan API berulang untuk pertanyaan sama',
    () async {
      final keyDataSource = _FakeKeyDataSource('TOKEN_PLACEHOLDER');
      final adapter = _StubHttpClientAdapter(
        body: jsonEncode({
          'candidates': [
            {
              'content': {
                'parts': [
                  {'text': 'Jadwal Senin pukul 08.00.'},
                ],
              },
            },
          ],
        }),
      );
      final dio = Dio()..httpClientAdapter = adapter;
      final repository = AiAssistantRepositoryImpl(
        keyDataSource: keyDataSource,
        remoteDataSource: AiRemoteDataSource(dio: dio),
      );

      final first = await repository.ask(
        question: 'Jadwal Senin?',
        systemPrompt: AskAiAssistant.systemPrompt,
      );
      final second = await repository.ask(
        question: '  jadwal senin?  ',
        systemPrompt: AskAiAssistant.systemPrompt,
      );

      expect(first.failure, isNull);
      expect(second.answer, 'Jadwal Senin pukul 08.00.');
      expect(repository.cacheSize, 1);
      expect(adapter.lastOptions, isNotNull);
      expect(
        adapter.lastOptions!.headers['x-goog-api-key'],
        'TOKEN_PLACEHOLDER',
      );
      expect(adapter.lastOptions!.uri.query, isEmpty);
      expect(
        adapter.lastRequestBody!['system_instruction']['parts'][0]['text'],
        AskAiAssistant.systemPrompt,
      );
    },
  );

  test(
    'respons AI kosong atau rusak dipetakan ke ServerFailure tanpa crash',
    () async {
      final adapter = _StubHttpClientAdapter(
        body: jsonEncode({'candidates': []}),
      );
      final dio = Dio()..httpClientAdapter = adapter;
      final remote = AiRemoteDataSource(dio: dio);

      await expectLater(
        remote.generate(
          apiKey: 'TOKEN_PLACEHOLDER',
          question: 'Jadwal?',
          systemPrompt: AskAiAssistant.systemPrompt,
        ),
        throwsA(
          isA<ServerFailure>().having(
            (failure) => failure.message,
            'message',
            contains('tidak mengembalikan jawaban'),
          ),
        ),
      );
    },
  );

  test('respons JSON rusak dipetakan ke ServerFailure tanpa melempar FormatException', () async {
    final dio = Dio()
      ..httpClientAdapter = _StubHttpClientAdapter(body: '<html>bad</html>');
    final remote = AiRemoteDataSource(dio: dio);

    await expectLater(
      remote.generate(
        apiKey: 'TOKEN_PLACEHOLDER',
        question: 'Jadwal?',
        systemPrompt: AskAiAssistant.systemPrompt,
      ),
      throwsA(isA<ServerFailure>()),
    );
  });

  test(
    'HTTP 401, 429, dan connection error menghasilkan pesan ramah',
    () async {
      final unauthorized = Dio()
        ..httpClientAdapter = _StubHttpClientAdapter(
          statusCode: 401,
          body: '{}',
        );
      await expectLater(
        AiRemoteDataSource(dio: unauthorized).generate(
          apiKey: 'TOKEN_PLACEHOLDER',
          question: 'Jadwal?',
          systemPrompt: AskAiAssistant.systemPrompt,
        ),
        throwsA(isA<AuthenticationFailure>()),
      );

      final rateLimited = Dio()
        ..httpClientAdapter = _StubHttpClientAdapter(
          statusCode: 429,
          body: '{}',
        );
      await expectLater(
        AiRemoteDataSource(dio: rateLimited).generate(
          apiKey: 'TOKEN_PLACEHOLDER',
          question: 'Jadwal?',
          systemPrompt: AskAiAssistant.systemPrompt,
        ),
        throwsA(
          isA<ServerFailure>().having(
            (failure) => failure.message,
            'message',
            contains('Batas permintaan'),
          ),
        ),
      );

      final offline = Dio()
        ..httpClientAdapter = _StubHttpClientAdapter(connectionError: true);
      await expectLater(
        AiRemoteDataSource(dio: offline).generate(
          apiKey: 'TOKEN_PLACEHOLDER',
          question: 'Jadwal?',
          systemPrompt: AskAiAssistant.systemPrompt,
        ),
        throwsA(
          isA<ServerFailure>().having(
            (failure) => failure.message,
            'message',
            contains('Tidak ada koneksi'),
          ),
        ),
      );
    },
  );
}
