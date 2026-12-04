import 'package:flutter_test/flutter_test.dart';
import 'package:yakbazaar/src/rules.dart';

void main() {
  test('sold quantity reduces on hand stock', () {
    expect(remainingStock(12, 4), 8);
  });

  test('cannot sell more than available', () {
    expect(() => remainingStock(2, 3), throwsArgumentError);
  });

  test('low-stock products include items at threshold', () {
    expect(isLowStock(4, 4), isTrue);
    expect(isLowStock(8, 4), isFalse);
  });

  test('sale total includes discount without dropping below zero', () {
    expect(saleTotal([SaleLine(3, 120), SaleLine(1, 50)], 10), 400);
    expect(saleTotal([SaleLine(1, 10)], 20), 0);
  });

  test('customer balance is charges minus payments', () {
    expect(creditBalance([CreditEvent(150, 'charge'), CreditEvent(60, 'payment')]), 90);
  });
}
