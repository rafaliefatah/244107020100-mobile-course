import '../../../../core/failures/failure.dart';
import '../../domain/repositories/ai_assistant_repository.dart';
import '../data_sources/ai_api_key_data_source.dart';
import '../data_sources/ai_remote_data_source.dart';

class AiAssistantRepositoryImpl implements AiAssistantRepository {
  AiAssistantRepositoryImpl({
    required this._keyDataSource,
    required this._remoteDataSource,
  });

  final AiApiKeyDataSource _keyDataSource;
  final AiRemoteDataSource _remoteDataSource;
  final Map<String, String> _cache = {};

  int get cacheSize => _cache.length;

  @override
  Future<({String? answer, Failure? failure})> ask({
    required String question,
    required String systemPrompt,
  }) async {
    final cacheKey = question.trim().toLowerCase();
    final cached = _cache[cacheKey];
    if (cached != null) {
      return (answer: cached, failure: null);
    }
    final apiKey = await _keyDataSource.read();
    if (apiKey == null || apiKey.trim().isEmpty) {
      return (
        answer: null,
        failure: const AuthenticationFailure(
          'Kunci API AI belum diatur. Buka ikon kunci di Asisten AI.',
        ),
      );
    }
    try {
      final answer = await _remoteDataSource.generate(
        apiKey: apiKey.trim(),
        question: question,
        systemPrompt: systemPrompt,
      );
      _cache[cacheKey] = answer;
      return (answer: answer, failure: null);
    } on Failure catch (failure) {
      return (answer: null, failure: failure);
    }
  }
}
