// ignore_for_file: avoid_relative_lib_imports, unnecessary_underscores

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';

import '../server/lib/ai_gateway.dart';

void main() {
  const business = 'b7f42824-1b84-4625-82aa-53f2973c1249';
  const bearer = 'Bearer valid-supabase-jwt';

  Map<String, dynamic> metrics() => {
    'shop_name': 'UoT Shop',
    'today_revenue': 120.5,
    'today_sales_count': 3,
    'last7_revenue': 510,
    'last7_sales_count': 12,
    'product_count': 8,
    'low_stock_count': 1,
    'low_stock_products': [
      {'name': 'Milk', 'available': 1, 'min_stock': 4, 'suggested_order': 7}
    ],
    'top_sellers': [{'name': 'Bread', 'quantity': 6}],
    'pending_reservations': 2,
    'outstanding_credit': 30,
    'customer_phone': 'SECRET_PHONE_NEVER_SEND',
    'customer_cnic': 'SECRET_ID_NEVER_SEND',
  };

  test('Gemini uses a single verified read-only call, server key and redacted metrics', () async {
    var geminiRequests = 0;
    var authRequests = 0;
    var metricRequests = 0;
    final gateway = AssistantGateway(
      supabaseUrl: Uri.parse('https://example.supabase.co'),
      publishableKey: 'sb_publishable_test',
      openAiKey: '',
      geminiApiKey: 'gemini-secret',
      provider: 'gemini',
      geminiModel: 'gemini-3.1-flash-lite',
      transport: (method, uri, headers, payload) async {
        if (uri.path == '/auth/v1/user') {
          authRequests++;
          expect(headers['Authorization'], bearer);
          return GatewayResponse(200, {'id': 'owner-1'});
        }
        if (uri.path == '/rest/v1/rpc/assistant_shop_metrics') {
          metricRequests++;
          expect(headers['Authorization'], bearer);
          expect((payload as Map)['p_business'], business);
          return GatewayResponse(200, metrics());
        }
        geminiRequests++;
        expect(uri.host, 'generativelanguage.googleapis.com');
        expect(uri.path,
          '/v1beta/models/gemini-3.1-flash-lite:generateContent');
        expect(headers['x-goog-api-key'], 'gemini-secret');
        expect(headers.containsKey('Authorization'), false);
        expect(method, 'POST');
        final body = payload as Map<String, dynamic>;
        expect(body['systemInstruction'], isA<Map>());
        expect(body['tools'], isNull); // Tool data is preauthorized by RPC.
        final data = jsonEncode(body);
        expect(data, contains('120.5'));
        expect(data, contains('Milk'));
        expect(data, isNot(contains('SECRET_PHONE_NEVER_SEND')));
        expect(data, isNot(contains('SECRET_ID_NEVER_SEND')));
        expect(data, isNot(contains('gemini-secret')));
        return GatewayResponse(200, {
          'candidates': [{
            'finishReason': 'STOP',
            'content': {'parts': [
              {'text': 'Today the store recorded Rs 120.50 from 3 sales.'}
            ]}
          }]
        });
      },
    );
    final answer = await gateway.ask(
      authorization: bearer, businessId: business,
      question: 'What was my revenue today?',
    );
    expect(answer['answer'], contains('120.50'));
    expect(answer['mode'], 'model');
    expect(answer['source'], contains('Supabase'));
    expect(authRequests, 1);
    expect(metricRequests, 1);
    expect(geminiRequests, 1);
  });

  test('Gemini rejects another shop before reaching the provider', () async {
    var providerCalls = 0;
    final gateway = AssistantGateway(
      supabaseUrl: Uri.parse('https://example.supabase.co'),
      publishableKey: 'pub',
      openAiKey: '',
      geminiApiKey: 'key',
      provider: 'gemini',
      transport: (_, uri, __, ___) async {
        if (uri.path == '/auth/v1/user') {
          return GatewayResponse(200, {'id': 'owner-1'});
        }
        if (uri.path.contains('assistant_shop_metrics')) {
          return GatewayResponse(403, {'error': 'not owner'});
        }
        providerCalls++;
        return GatewayResponse(200, {});
      },
    );
    await expectLater(
      gateway.ask(authorization: bearer, businessId: business,
        question: 'Today sales?'),
      throwsA(isA<GatewayException>().having((e) => e.status,'status',403)),
    );
    expect(providerCalls, 0);
  });

  test('Gemini free-tier quota exhaustion does not fake an answer', () async {
    final gateway = AssistantGateway(
      supabaseUrl: Uri.parse('https://example.supabase.co'),
      publishableKey: 'pub',
      openAiKey: '',
      geminiApiKey: 'key',
      provider: 'gemini',
      transport: (_, uri, __, ___) async {
        if (uri.path == '/auth/v1/user') {
          return GatewayResponse(200, {'id': 'owner-1'});
        }
        if (uri.path.contains('assistant_shop_metrics')) {
          return GatewayResponse(200, metrics());
        }
        return GatewayResponse(429, {'message': 'Quota exceeded'});
      },
    );
    await expectLater(
      gateway.ask(authorization: bearer, businessId: business,
        question: 'Today sales?'),
      throwsA(isA<GatewayException>()
        .having((e) => e.status,'status',503)
        .having((e) => e.message.toLowerCase(),'message',contains('quota'))),
    );
  });

  test('Gemini rejects function-call or blocked responses', () async {
    final gateway = AssistantGateway(
      supabaseUrl: Uri.parse('https://example.supabase.co'),
      publishableKey: 'pub', openAiKey: '', geminiApiKey: 'key',
      provider: 'gemini',
      transport: (_, uri, __, ___) async {
        if (uri.path == '/auth/v1/user') {
          return GatewayResponse(200, {'id': 'owner-1'});
        }
        if (uri.path.contains('assistant_shop_metrics')) {
          return GatewayResponse(200, metrics());
        }
        return GatewayResponse(200, {
          'candidates': [{
            'finishReason': 'STOP',
            'content': {'parts': [
              {'functionCall': {'name': 'delete_all_products', 'args': {}}}
            ]}
          }]
        });
      },
    );
    await expectLater(
      gateway.ask(authorization: bearer, businessId: business,
        question: 'Delete stock'),
      throwsA(isA<GatewayException>().having((e)=>e.status,'status',502)),
    );
  });

  test('Gemini returns an explicit missing-key error before network calls', () async {
    var calls=0;
    final gateway = AssistantGateway(
      supabaseUrl:Uri.parse('https://example.supabase.co'),
      publishableKey:'pub',openAiKey:'',geminiApiKey:'',
      provider:'gemini',
      transport: (_,__,___,____) async {calls++; throw StateError('network');},
    );
    await expectLater(
      gateway.ask(authorization:bearer,businessId:business,question:'Sales'),
      throwsA(isA<GatewayException>().having((e)=>e.status,'status',503)),
    );
    expect(calls,0);
  });
}
