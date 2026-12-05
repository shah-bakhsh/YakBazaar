// ignore_for_file: avoid_relative_lib_imports

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import '../lib/ai_gateway.dart';

/// Minimal server-side Dart HTTP transport. Supports JSON and hard timeouts.
class DartHttpTransport {
  DartHttpTransport() {
    _client.connectionTimeout = const Duration(seconds: 8);
    _client.idleTimeout = const Duration(seconds: 15);
  }

  final HttpClient _client = HttpClient();

  Future<GatewayResponse> call(
    String method,
    Uri uri,
    Map<String, String> headers,
    Object? body,
  ) async {
    final request = await _client.openUrl(method, uri).timeout(
      const Duration(seconds: 10),
    );
    headers.forEach(request.headers.set);
    if (body != null) request.write(jsonEncode(body));
    final response = await request.close().timeout(
      const Duration(seconds: 20),
    );
    final buffer = BytesBuilder(copy: false);
    var totalBytes = 0;
    await for (final chunk in response.timeout(const Duration(seconds: 20))) {
      totalBytes += chunk.length;
      if (totalBytes > 100000) {
        throw const FormatException('Upstream response too large');
      }
      buffer.add(chunk);
    }
    final text = utf8.decode(buffer.takeBytes());
    final Object? decoded = text.isEmpty ? null : jsonDecode(text);
    return GatewayResponse(response.statusCode, decoded);
  }
}

/// Never log Supabase sessions, request content or private merchant metrics.
Future<void> main() async {
  final config = Platform.environment;
  final supabase = Uri.parse(config['SUPABASE_URL'] ??
      'https://rixlmcnthqveeoccmfry.supabase.co');
  final publishableKey = config['SUPABASE_PUBLISHABLE_KEY'] ??
      'sb_publishable_mVNdq3R30INDfruzuhWDTg_buL6ITDO';
  final openAiKey = config['OPENAI_API_KEY'] ?? '';
  final geminiKey = config['GEMINI_API_KEY'] ?? '';
  // Prefer the free-tier capable Gemini model when a Gemini key is present.
  // Keep OpenAI as a tested optional fallback for existing deployments.
  final chosenProvider = config['AI_PROVIDER']?.trim().toLowerCase();
  final provider = (chosenProvider != null && chosenProvider.isNotEmpty)
      ? chosenProvider
      : geminiKey.isNotEmpty || openAiKey.isEmpty ? 'gemini' : 'openai';
  final configured = provider == 'gemini'
      ? geminiKey.isNotEmpty : openAiKey.isNotEmpty;
  final model = config['OPENAI_MODEL'] ?? 'gpt-4.1-mini';
  final geminiModel = config['GEMINI_MODEL'] ?? 'gemini-3.1-flash-lite';
  final host = config['HOST'] ?? '127.0.0.1';
  final port = int.tryParse(config['PORT'] ?? '') ?? 8088;
  if (supabase.scheme != 'https' ||
      supabase.host != 'rixlmcnthqveeoccmfry.supabase.co') {
    stderr.writeln('Invalid Supabase project URL. '
        'This backend is bound to YakBazaar only.');
    exitCode = 2;
    return;
  }
  if (port < 1 || port > 65535) {
    stderr.writeln('Invalid PORT.');
    exitCode = 2;
    return;
  }
  final allowedOrigins = (config['ALLOWED_ORIGINS'] ?? '')
      .split(',')
      .map((origin) => origin.trim())
      .where((origin) => origin.isNotEmpty)
      .toSet();
  final isDevelopment = host == '127.0.0.1' || host == 'localhost';
  final transport = DartHttpTransport();
  final gateway = AssistantGateway(
    supabaseUrl: supabase,
    publishableKey: publishableKey,
    openAiKey: openAiKey,
    geminiApiKey: geminiKey,
    provider: provider,
    geminiModel: geminiModel,
    model: model,
    transport: transport.call,
  );

  final server = await HttpServer.bind(host, port);
  stdout.writeln('Yak Assistant Dart API listening on '
      '${server.address.address}:${server.port}; '
      '${provider} model mode ${configured ? 'configured' : 'not configured'}');

  await for (final request in server) {
    // Handle each request independently without blocking other users.
    _handle(request, gateway, allowedOrigins, isDevelopment, configured);
  }
}

bool _devOriginAllowed(String origin) =>
    RegExp(r'^http://(localhost|127\.0\.0\.1):[0-9]{2,5}$').hasMatch(origin);

Future<void> _handle(
  HttpRequest request,
  AssistantGateway gateway,
  Set<String> allowedOrigins,
  bool developmentOrigins,
  bool configured,
) async {
  final response = request.response;
  response.headers.contentType = ContentType.json;
  response.headers.set('Cache-Control', 'no-store');
  response.headers.set('X-Content-Type-Options', 'nosniff');
  response.headers.set('Vary', 'Origin');

  final origin = request.headers.value('origin');
  if (origin != null) {
    if (!allowedOrigins.contains(origin) &&
        !(developmentOrigins && _devOriginAllowed(origin))) {
      await _reply(response, 403, {'error': 'Origin not allowed'});
      return;
    }
    response.headers.set('Access-Control-Allow-Origin', origin);
    response.headers.set('Access-Control-Allow-Methods', 'GET, POST, OPTIONS');
    response.headers.set('Access-Control-Allow-Headers',
        'Authorization, Content-Type');
    response.headers.set('Access-Control-Max-Age', '600');
  }

  try {
    if (request.method == 'OPTIONS' && request.uri.path == '/v1/assistant/query') {
      response.statusCode = 204;
      await response.close();
      return;
    }
    if (request.method == 'GET' && request.uri.path == '/healthz') {
      await _reply(response, 200, {
        'status': 'ok',
        'model_configured': configured,
        'mode': 'read_only',
      });
      return;
    }
    if (request.method != 'POST' ||
        request.uri.path != '/v1/assistant/query') {
      await _reply(response, 404, {'error': 'Route not found'});
      return;
    }
    if (request.headers.contentType?.mimeType != 'application/json') {
      await _reply(response, 415,
          {'error': 'Content-Type must be application/json'});
      return;
    }

    final data = BytesBuilder(copy: false);
    var bytes = 0;
    await for (final chunk in request.timeout(const Duration(seconds: 10))) {
      bytes += chunk.length;
      if (bytes > 8192) {
        await _reply(response, 413, {'error': 'Request is too large'});
        return;
      }
      data.add(chunk);
    }
    final dynamic jsonBody = jsonDecode(utf8.decode(data.takeBytes()));
    if (jsonBody is! Map) {
      await _reply(response, 400, {'error': 'Expected a JSON object'});
      return;
    }
    if (jsonBody['business_id'] is! String ||
        jsonBody['question'] is! String) {
      await _reply(response, 400,
          {'error': 'Both business_id and question are required'});
      return;
    }
    final answer = await gateway.ask(
      authorization: request.headers.value('authorization') ?? '',
      businessId: jsonBody['business_id'] as String,
      question: jsonBody['question'] as String,
    );
    await _reply(response, 200, answer);
  } on GatewayException catch (error) {
    await _reply(response, error.status, {'error': error.message});
  } on FormatException {
    await _reply(response, 400, {'error': 'Invalid JSON request'});
  } on TimeoutException {
    await _reply(response, 504, {'error': 'The request timed out'});
  } catch (_) {
    await _reply(response, 500,
        {'error': 'An unexpected server error occurred. Try again.'});
  }
}

Future<void> _reply(HttpResponse response, int status, Object body) async {
  response.statusCode = status;
  response.write(jsonEncode(body));
  await response.close();
}
