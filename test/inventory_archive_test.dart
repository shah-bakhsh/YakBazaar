import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yakbazaar/src/business_screens.dart';
import 'package:yakbazaar/src/data.dart';

class _Shop extends Fake implements BazaarData {
  bool archived = false;

  @override
  Future<List<Map<String, dynamic>>> products(String businessId) async =>
      archived ? [] : [
        {'id': 'product', 'name': 'Canvas bag', 'stock': 5, 'min_stock': 2,
         'category': 'Bags'},
      ];

  @override
  Future<void> archiveProduct(String businessId, String productId) async {
    archived = true;
  }
}

void main() {
  testWidgets('confirmed archive refreshes inventory and reports success',
      (tester) async {
    final shop = _Shop();
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: ProductsPage(
      repo: shop, business: const {'id': 'shop'}, onChanged: () {},
    ))));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.more_vert));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Archive product'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Archive'));
    await tester.pumpAndSettle();
    expect(shop.archived, isTrue);
    expect(find.text('No products yet'), findsOneWidget);
    expect(find.textContaining('Product archived.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
