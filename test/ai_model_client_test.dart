import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:yakbazaar/src/ai_model_client.dart';

void main() {
  const shop = 'b7f42824-1b84-4625-82aa-53f2973c1249';
  test('model client sends current JWT, shop ID and question, not provider key', () async {
    var calls = 0;
    final client = YakModelClient(
      serverUrl: Uri.parse('http://127.0.0.1:8088'),
      httpClient: MockClient((request) async {
        calls++;
        expect(request.url.path, '/v1/assistant/query');
        expect(request.headers['authorization'], 'Bearer user-jwt');
        expect(request.headers['content-type'], contains('application/json'));
        expect(jsonDecode(request.body), {
          'business_id': shop,
          'question': 'What sold well this week?',
        });
        expect(request.body.toLowerCase(), isNot(contains('openai_api_key')));
        return http.Response(jsonEncode({
          'answer': 'Four units of Milk sold this week.',
          'mode': 'model',
          'source': 'Verified, read-only Supabase shop metrics',
        }), 200, headers: {'content-type': 'application/json'});
      }),
    );

    final answer = await client.ask(
      token:'user-jwt',businessId:shop,question:'What sold well this week?',
    );
    expect(answer.text, contains('Milk'));
    expect(answer.mode, 'model');
    expect(calls, 1);
  });

  test('failed server connection is a visible error, never a fake AI answer', () async {
    final client = YakModelClient(
      serverUrl: Uri.parse('http://127.0.0.1:8088'),
      httpClient: MockClient((request) async =>
        http.Response(jsonEncode({'error':'Model mode is not configured on the server.'}),
          503, headers: {'content-type':'application/json'})),
    );
    await expectLater(
      client.ask(token:'jwt',businessId:shop,question:'What sold well?'),
      throwsA(isA<YakModelException>().having((e)=>e.message,'message',
        contains('not configured'))),
    );
  });

  test('rejects non-model responses instead of relabeling rule-based replies', () async {
    final client = YakModelClient(
      serverUrl: Uri.parse('http://127.0.0.1:8088'),
      httpClient: MockClient((request) async =>
        http.Response(jsonEncode({'answer':'Some static text','mode':'rule'}),
          200)),
    );
    await expectLater(
      client.ask(token:'jwt',businessId:shop,question:'Sales?'),
      throwsA(isA<YakModelException>()),
    );
  });
}
