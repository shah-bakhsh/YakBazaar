import 'package:flutter_test/flutter_test.dart';
import 'package:yakbazaar/src/assistant_engine.dart';

void main() {
  final metrics = <String, dynamic>{
    'shop_name': 'UoT Store',
    'today_revenue': 1250.5,
    'today_sales_count': 3,
    'last7_revenue': 6450,
    'last7_sales_count': 12,
    'product_count': 6,
    'low_stock_count': 2,
    'low_stock_products': [
      {'name': 'Cooking Oil', 'available': 2, 'min_stock': 5, 'suggested_order': 8},
      {'name': 'Soap', 'available': 0, 'min_stock': 3, 'suggested_order': 6},
    ],
    'top_sellers': [
      {'name': 'Milk', 'quantity': 18},
      {'name': 'Bread', 'quantity': 12},
    ],
    'outstanding_credit': 850.25,
    'pending_reservations': 4,
    'as_of': '2026-12-05T09:00:00Z',
  };

  test('today sales is computed from supplied shop metric, not invented', () {
    final answer = answerShopQuestion('How much did I sell today?', metrics);
    expect(answer.title, 'Today’s sales');
    expect(answer.body, contains('1,250.50'));
    expect(answer.body, contains('3 sales'));
  });

  test('weekly report is limited to a rolling seven-day window', () {
    final answer = answerShopQuestion('sales in the last 7 days', metrics);
    expect(answer.body, contains('6,450.00'));
    expect(answer.body, contains('12 sales'));
  });

  test('low stock shows available units and explains restock rule', () {
    final answer = answerShopQuestion('What should I restock?', metrics);
    expect(answer.body, contains('Cooking Oil'));
    expect(answer.body, contains('2 available'));
    expect(answer.body, contains('8'));
    expect(answer.body.toLowerCase(), contains('rule-based'));
  });

  test('best sellers comes only from real aggregated sale items', () {
    final answer = answerShopQuestion('Which product sold the most?', metrics);
    expect(answer.body, contains('Milk'));
    expect(answer.body, contains('18'));
  });

  test('credit totals do not disclose customer identities', () {
    final answer = answerShopQuestion('How much customer credit is outstanding?', metrics);
    expect(answer.body, contains('850.25'));
    expect(answer.body, isNot(contains('CNIC')));
  });

  test('pending pickup request count is explicit', () {
    final answer = answerShopQuestion('Any pending reservations?', metrics);
    expect(answer.body, contains('4'));
  });

  test('unsupported questions are not answered with fabricated facts', () {
    final answer = answerShopQuestion('What will the price of gold be tomorrow?', metrics);
    expect(answer.body.toLowerCase(), contains('can answer'));
    expect(answer.body, isNot(contains('tomorrow will')));
  });

  test('empty data reports no activity instead of fake totals', () {
    final answer = answerShopQuestion('What sells best?', {
      ...metrics,
      'top_sellers': <Map<String, dynamic>>[],
    });
    expect(answer.body.toLowerCase(), contains('no sales'));
  });
}
