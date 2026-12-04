import 'package:flutter_test/flutter_test.dart';
import 'package:yakbazaar/src/business_onboarding.dart';

void main() {
  test('returns an existing shop without inserting again', () async {
    var inserts = 0;
    final shop = await openOrCreateShop<Map<String, String>>(
      findExisting: () async => {'id': 'already-created'},
      createNew: () async { inserts++; return {'id': 'new'}; },
      isDuplicate: (_) => false,
    );
    expect(shop['id'], 'already-created');
    expect(inserts, 0);
  });

  test('creates a shop only when none exists', () async {
    final shop = await openOrCreateShop<Map<String, String>>(
      findExisting: () async => null,
      createNew: () async => {'id': 'created'},
      isDuplicate: (_) => false,
    );
    expect(shop['id'], 'created');
  });

  test('recovers an existing shop after a concurrent duplicate', () async {
    var reads = 0;
    final shop = await openOrCreateShop<Map<String, String>>(
      findExisting: () async {
        reads++;
        return reads == 1 ? null : {'id': 'already-created'};
      },
      createNew: () async => throw StateError('duplicate owner'),
      isDuplicate: (error) =>
          error is StateError && error.message == 'duplicate owner',
    );
    expect(shop['id'], 'already-created');
    expect(reads, 2);
  });

  test('does not hide unrelated insert errors', () async {
    await expectLater(
      openOrCreateShop<Map<String, String>>(
        findExisting: () async => null,
        createNew: () async => throw StateError('network failure'),
        isDuplicate: (_) => false,
      ),
      throwsA(isA<StateError>()),
    );
  });
}
