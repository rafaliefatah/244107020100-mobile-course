import 'dart:convert';

import 'package:dio/dio.dart';

import '../../../../core/failures/failure.dart';

class AiRemoteDataSource {
  AiRemoteDataSource({
    required this._dio,
    this.endpoint = 'https://generativelanguage.googleapis.com/v1beta/models/gemini-pro:generateContent',
  });
  final Dio _dio;
  final String endpoint;

  Future<String> generate({
    required String apiKey,
    required String question,
    required String systemPrompt,
  }) async {
    try {
      final response = await _dio.post<dynamic>(
        endpoint,
        options: Options(
          headers: {
            'x-goog-api-key': apiKey,
            'Content-Type': 'application/json',
          },
          connectTimeout: const Duration(seconds: 8),
          receiveTimeout: const Duration(seconds: 15),
        ),
        data: {
          'system_instruction': {
            'parts': [
              {'text': systemPrompt},
            ],
          },
          'contents': [
            {
              'role': 'user',
              'parts': [
                {'text': question},
              ],
            },
          ],
        },
      );
      return _extractText(response.data);
    } on DioException catch (error) {
      throw _mapError(error);
    }
  }

  String _extractText(Object? data) {
    Object? decoded = data;
    if (data is String) {
      try {
        decoded = jsonDecode(data);
      } on FormatException {
        throw const ServerFailure('Respons AI tidak valid.');
      }
    }
    if (decoded is! Map<String, dynamic>) {
      throw const ServerFailure('Respons AI tidak valid.');
    }
    final candidates = decoded['candidates'];
    if (candidates is! List || candidates.isEmpty) {
      throw const ServerFailure('AI tidak mengembalikan jawaban. Coba lagi.');
    }
    final first = candidates.first;
    if (first is! Map<String, dynamic>) {
      throw const ServerFailure('Respons AI tidak valid.');
    }
    final content = first['content'];
    if (content is! Map<String, dynamic>) {
      throw const ServerFailure('Respons AI tidak valid.');
    }
    final parts = content['parts'];
    if (parts is! List) {
      throw const ServerFailure('Respons AI tidak valid.');
    }
    final text = parts
        .whereType<Map<String, dynamic>>()
        .map((part) => part['text']?.toString() ?? '')
        .join()
        .trim();
    if (text.isEmpty) {
      throw const ServerFailure('Jawaban AI kosong. Coba lagi.');
    }
    return text;
  }

  Failure _mapError(DioException error) {
    if (error.type == DioExceptionType.connectionTimeout ||
        error.type == DioExceptionType.receiveTimeout ||
        error.type == DioExceptionType.sendTimeout) {
      return const ServerFailure('Layanan AI terlalu lama merespons.');
    }
    if (error.type == DioExceptionType.connectionError) {
      return const ServerFailure('Tidak ada koneksi ke layanan AI.');
    }
    final status = error.response?.statusCode;
    if (status == 401 || status == 403) {
      return const AuthenticationFailure('Kunci API AI tidak valid.');
    }
    if (status == 429) {
      return const ServerFailure(
        'Batas permintaan AI tercapai. Coba lagi nanti.',
      );
    }
    return ServerFailure(
      'Gagal memanggil AI API: ${status ?? 'tidak diketahui'}',
    );
  }
}
