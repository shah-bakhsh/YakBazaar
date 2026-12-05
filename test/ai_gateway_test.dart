// ignore_for_file: avoid_relative_lib_imports

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import '../server/lib/ai_gateway.dart';

void main() {
  const shop = 'b7f42824-1b84-4625-82aa-53f2973c1249';
  const auth = 'Bearer supabase-user-access-token';
  const modelUrl = 'https://api.openai.com/v1/responses';

  Map<String, dynamic> metrics = {
    'shop_name': 'UoT Shop',
    'as_of': '2026-12-05T10:00:00Z',
    'today_revenue': 14300.00,
    'today_sales_count': 2,
    'last7_revenue': 14300.00,
    'last7_sales_count': 2,
    'product_count': 2,
    'low_stock_count': 0,
    'low_stock_products': <dynamic>[],
    'top_sellers': [{'name': 'Milk', 'quantity': 4}],
    'outstanding_credit': 0,
    'pending_reservations': 0,
    'customer_phone': '+92-000-0000000', // Must never be forwarded.
  };

  test('real model flow authenticates then fetches metrics with user JWT and calls only read tool', () async {
    final calls = <Map<String, dynamic>>[];
    final gateway = AssistantGateway(
      supabaseUrl: Uri.parse('https://example.supabase.co'),
      publishableKey: 'sb_publishable_test',
      openAiKey: 'fake-provider-secret',
      transport: (method, uri, headers, payload) async {
        calls.add({
          'method': method, 'uri': uri.toString(),
          'headers': headers, 'body': payload,
        });
        if (uri.path == '/auth/v1/user') {
          expect(headers['Authorization'], auth);
          return GatewayResponse(200, {'id': 'user-123'});
        }
        if (uri.path == '/rest/v1/rpc/assistant_shop_metrics') {
          expect(headers['Authorization'], auth);
          expect((payload as Map)['p_business'], shop);
          return GatewayResponse(200, metrics);
        }
        if (uri.toString() == modelUrl) {
          expect(headers['Authorization'], 'Bearer fake-provider-secret');
          final body = payload as Map<String, dynamic>;
          expect(body['store'], false);
          final input = body['input'] as List;
          if (input.any((element) => element is Map && element['type'] == 'function_call_output')) {
            expect(jsonEncode(body), isNot(contains('customer_phone')));
            expect(jsonEncode(body), isNot(contains('+92-000')));
            expect(body['tools'], isNull);
            return GatewayResponse(200, {
              'output': [
                {'type': 'message', 'content': [
                  {'type': 'output_text',
                   'text': 'Your recorded revenue today is Rs 14,300 from two sales.'}
                ]}
              ],
            });
          }
          final tools = body['tools'] as List;
          expect(tools, hasLength(1));
          expect((tools.first as Map)['name'], 'get_shop_metrics');
          expect(body['tool_choice'], {'type':'function','name':'get_shop_metrics'});
          return GatewayResponse(200, {
            'output': [
              {'type': 'function_call', 'name': 'get_shop_metrics',
               'arguments': '{}', 'call_id': 'call_test123'}
            ],
          });
        }
        throw StateError('Unexpected request $uri');
      },
    );

    final result = await gateway.ask(
      authorization: auth, businessId: shop, question: 'What did we earn today?',
    );
    expect(result['mode'], 'model');
    expect(result['answer'], contains('14,300'));
    expect(result['source'], contains('Supabase'));
    expect(calls.map((c)=>c['uri']), contains(modelUrl));
    expect(calls.where((c)=>c['uri']==modelUrl), hasLength(2));
  });

  test('missing bearer token fails before any outgoing request', () async {
    var requests = 0;
    final gateway = AssistantGateway(
      supabaseUrl: Uri.parse('https://example.supabase.co'),
      publishableKey: 'pub', openAiKey:'key',
      transport: (_, _, _, _) async {requests++; throw StateError('Should not call');},
    );
    await expectLater(
      gateway.ask(authorization:'',businessId:shop,question:'sales'),
      throwsA(isA<GatewayException>().having((e)=>e.status,'status',401)),
    );
    expect(requests,0);
  });

  test('unauthorized shop is rejected without calling a model', () async {
    var modelCalls = 0;
    final gateway = AssistantGateway(
      supabaseUrl: Uri.parse('https://example.supabase.co'),
      publishableKey: 'pub', openAiKey:'key',
      transport: (method,uri,headers,body) async {
        if(uri.path=='/auth/v1/user') return GatewayResponse(200,{'id':'user-1'});
        if(uri.path.contains('assistant_shop_metrics')) return GatewayResponse(403,{'message':'Not authorized'});
        modelCalls++;
        return GatewayResponse(200,{});
      },
    );
    await expectLater(
      gateway.ask(authorization:auth,businessId:shop,question:'sales'),
      throwsA(isA<GatewayException>().having((e)=>e.status,'status',403)),
    );
    expect(modelCalls,0);
  });

  test('never runs a write tool suggested by the model', () async {
    var modelCalls = 0;
    final gateway=AssistantGateway(
      supabaseUrl:Uri.parse('https://example.supabase.co'),
      publishableKey:'pub',openAiKey:'key',
      transport:(method,uri,headers,body) async {
        if(uri.path=='/auth/v1/user') return GatewayResponse(200,{'id':'user-1'});
        if(uri.path.contains('assistant_shop_metrics')) return GatewayResponse(200,metrics);
        modelCalls++;
        return GatewayResponse(200,{'output':[
          {'type':'function_call','name':'delete_all_products','call_id':'call_bad','arguments':'{}'}
        ]});
      },
    );
    await expectLater(
      gateway.ask(authorization:auth,businessId:shop,question:'delete all products'),
      throwsA(isA<GatewayException>().having((e)=>e.status,'status',502)),
    );
    expect(modelCalls,1);
  });

  test('rejects oversized user questions and invalid business ids', () async {
    final gateway=AssistantGateway(
      supabaseUrl:Uri.parse('https://example.supabase.co'),
      publishableKey:'pub',openAiKey:'key',
      transport:(_,_,_,_) async=>throw StateError('Should not call'),
    );
    await expectLater(
      gateway.ask(authorization:auth,businessId:shop,question:'x'*501),
      throwsA(isA<GatewayException>().having((e)=>e.status,'status',400)),
    );
    await expectLater(
      gateway.ask(authorization:auth,businessId:'../other',question:'sales'),
      throwsA(isA<GatewayException>().having((e)=>e.status,'status',400)),
    );
  });

  test('missing provider secret is an explicit configuration error', () async {
    final gateway=AssistantGateway(
      supabaseUrl:Uri.parse('https://example.supabase.co'),
      publishableKey:'pub',openAiKey:'',
      transport:(_,_,_,_) async=>throw StateError('Should not call'),
    );
    await expectLater(
      gateway.ask(authorization:auth,businessId:shop,question:'sales'),
      throwsA(isA<GatewayException>().having((e)=>e.status,'status',503)),
    );
  });

  test('rate limit prevents excessive paid model requests for same user', () async {
    var providerCalls=0;
    final gateway=AssistantGateway(
      supabaseUrl:Uri.parse('https://example.supabase.co'),
      publishableKey:'pub',openAiKey:'key',
      transport:(method,uri,headers,body) async {
        if(uri.path=='/auth/v1/user') return GatewayResponse(200,{'id':'user-1'});
        if(uri.path.contains('assistant_shop_metrics')) return GatewayResponse(200,metrics);
        providerCalls++;
        final input=(body as Map)['input'] as List;
        if(input.any((e)=>e is Map && e['type']=='function_call_output')){
          return GatewayResponse(200,{'output':[{
            'type':'message','content':[{'type':'output_text','text':'Sales verified.'}]
          }]});
        }
        return GatewayResponse(200,{'output':[{
          'type':'function_call','name':'get_shop_metrics','arguments':'{}','call_id':'call_ok'
        }]});
      },
    );
    for(var i=0;i<8;i++){
      final response=await gateway.ask(
        authorization:auth,businessId:shop,question:'sales',
      );
      expect(response['mode'],'model');
    }
    await expectLater(
      gateway.ask(authorization:auth,businessId:shop,question:'sales'),
      throwsA(isA<GatewayException>().having((e)=>e.status,'status',429)),
    );
    expect(providerCalls,16);
  });
}
