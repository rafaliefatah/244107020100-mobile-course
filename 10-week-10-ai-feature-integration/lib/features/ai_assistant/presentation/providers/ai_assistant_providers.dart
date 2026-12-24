import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/failures/failure.dart';
import '../../../../core/network/dio_provider.dart';
import '../../data/data_sources/ai_api_key_data_source.dart';
import '../../data/data_sources/ai_remote_data_source.dart';
import '../../data/repositories/ai_assistant_repository_impl.dart';
import '../../domain/entities/ai_message.dart';
import '../../domain/repositories/ai_assistant_repository.dart';
import '../../domain/usecases/ask_ai_assistant.dart';

final aiApiKeyDataSourceProvider = Provider<AiApiKeyDataSource>(
  (ref) => AiApiKeyDataSource(),
);

final aiRemoteDataSourceProvider = Provider<AiRemoteDataSource>(
  (ref) => AiRemoteDataSource(dio: ref.watch(dioProvider)),
);

final aiAssistantRepositoryProvider = Provider<AiAssistantRepository>(
  (ref) => AiAssistantRepositoryImpl(
    keyDataSource: ref.watch(aiApiKeyDataSourceProvider),
    remoteDataSource: ref.watch(aiRemoteDataSourceProvider),
  ),
);

final askAiAssistantProvider = Provider<AskAiAssistant>(
  (ref) => AskAiAssistant(ref.watch(aiAssistantRepositoryProvider)),
);

class AiChatState {
  const AiChatState({
    this.messages = const <AiMessage>[],
    this.isLoading = false,
    this.failure,
  });

  final List<AiMessage> messages;
  final bool isLoading;
  final Failure? failure;

  AiChatState copyWith({
    List<AiMessage>? messages,
    bool? isLoading,
    Failure? failure,
    bool clearFailure = false,
  }) {
    return AiChatState(
      messages: messages ?? this.messages,
      isLoading: isLoading ?? this.isLoading,
      failure: clearFailure ? null : (failure ?? this.failure),
    );
  }
}

class AiAssistantController extends Notifier<AiChatState> {
  @override
  AiChatState build() => const AiChatState();

  Future<Failure?> ask(String question) async {
    final trimmed = question.trim();
    if (trimmed.isEmpty || state.isLoading) {
      return const LocalFailure('Pertanyaan tidak boleh kosong.');
    }
    final userMessage = AiMessage(
      role: AiMessageRole.user,
      text: trimmed,
      createdAt: DateTime.now(),
    );
    state = state.copyWith(
      messages: [...state.messages, userMessage],
      isLoading: true,
      clearFailure: true,
    );
    final result = await ref.read(askAiAssistantProvider).call(trimmed);
    if (result.failure case final failure?) {
      state = state.copyWith(isLoading: false, failure: failure);
      return failure;
    }
    final answer = AiMessage(
      role: AiMessageRole.assistant,
      text: result.answer ?? 'Maaf, saya belum bisa menjawab.',
      createdAt: DateTime.now(),
    );
    state = state.copyWith(
      messages: [...state.messages, answer],
      isLoading: false,
      clearFailure: true,
    );
    return null;
  }

  Future<void> saveApiKey(String key) =>
      ref.read(aiApiKeyDataSourceProvider).save(key);

  Future<void> clearApiKey() => ref.read(aiApiKeyDataSourceProvider).clear();

  void clearChat() => state = const AiChatState();
}

final aiAssistantControllerProvider =
    NotifierProvider<AiAssistantController, AiChatState>(
      AiAssistantController.new,
    );
