import 'package:flutter_test/flutter_test.dart';
import 'package:yakbazaar/src/reservation_rules.dart';

void main() {
  test('customer can request and cancel only active reservations', () {
    expect(reservationCanCancel('pending'), isTrue);
    expect(reservationCanCancel('confirmed'), isTrue);
    expect(reservationCanCancel('fulfilled'), isFalse);
    expect(reservationCanCancel('rejected'), isFalse);
  });

  test('merchant sees precisely the allowed actions for each state', () {
    expect(reservationMerchantActions('pending'), ['confirm', 'reject']);
    expect(reservationMerchantActions('confirmed'), ['fulfill', 'cancel']);
    expect(reservationMerchantActions('fulfilled'), isEmpty);
  });

  test('status names are readable for a nontechnical customer', () {
    expect(reservationStatusLabel('pending'), 'Awaiting shop confirmation');
    expect(reservationStatusLabel('confirmed'), 'Ready for pickup');
    expect(reservationStatusLabel('fulfilled'), 'Picked up');
    expect(reservationStatusLabel('cancelled'), 'Cancelled');
  });

  test('a requested quantity must be a small positive integer', () {
    expect(isValidReservationQuantity(1), isTrue);
    expect(isValidReservationQuantity(20), isTrue);
    expect(isValidReservationQuantity(0), isFalse);
    expect(isValidReservationQuantity(21), isFalse);
  });
}
