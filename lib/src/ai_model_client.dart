import 'dart:convert';

import 'package:http/http.dart' as http;

/// Real model answers are delivered ONLY by an authenticated Dart backend.
class YakModelReply {
  const YakModelReply({
    required this.text,
    required this.mode,
    required this.source,
  });

  final String text;
  final String mode;
  final String source;
}

class YakModelException implements Exception {
  const YakModelException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Flutter client keeps only the public server URL and the signed-in user's
/// existing Supabase access token. OpenAI secrets never reach Flutter.
class YakModelClient {
  YakModelClient({
    required this.serverUrl,
    http.Client? httpClient,
  }) : _client = httpClient ?? http.Client();

  final Uri serverUrl;
  final http.Client _client;

  Future<YakModelReply> ask({
    required String token,
    required String businessId,
    required String question,
  }) async {
    if (token.trim().isEmpty) {
      throw const YakModelException('Sign in again to use AI mode.');
    }
    if (question.trim().isEmpty || question.length > 500) {
      throw const YakModelException('Ask a question up to 500 characters.');
    }
    if (serverUrl.host.isEmpty ||
        (serverUrl.scheme != 'https' &&
         !(serverUrl.scheme == 'http' &&
            (serverUrl.host == 'localhost' ||
             serverUrl.host == '127.0.0.1' ||
             serverUrl.host == '10.0.2.2')))) {
      throw const YakModelException(
        'Configure a secure HTTPS AI server or localhost development URL.',
      );
    }
    try {
      final response = await _client.post(
        serverUrl.resolve('/v1/assistant/query'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'business_id': businessId,
          'question': question.trim(),
        }),
      ).timeout(const Duration(seconds: 35));

      final decoded = jsonDecode(response.body);
      if (decoded is! Map) {
        throw const YakModelException('The AI server returned invalid data.');
      }
      if (response.statusCode != 200) {
        final error = decoded['error'];
        throw YakModelException(error is String && error.isNotEmpty
          ? error : 'AI request failed. Please try again.');
      }
      if (decoded['mode'] != 'model' ||
          decoded['answer'] is! String ||
          (decoded['answer'] as String).trim().isEmpty) {
        throw const YakModelException(
          'The server did not return a verified model answer.',
        );
      }
      return YakModelReply(
        text: (decoded['answer'] as String).trim(),
        mode: 'model',
        source: decoded['source']?.toString() ??
            'Authorized shop data from Supabase',
      );
    } on YakModelException {
      rethrow;
    } on FormatException {
      throw const YakModelException('The AI server returned invalid JSON.');
    } catch (_) {
      throw const YakModelException(
        'Could not reach the AI server. Start the Dart backend and '
        'check its address, or use Smart Insights instead.',
      );
    }
  }

  void close() => _client.close();
}
