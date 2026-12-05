import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:yakbazaar/src/business_screens.dart';
import 'package:yakbazaar/src/data.dart';

class _TestBazaarData extends BazaarData {
  _TestBazaarData() : super(SupabaseClient('https://test.example', 'test-key'));

  int calls = 0;

  @override
  Future<List<Map<String, dynamic>>> marketplace({String search = ''}) async {
    calls++;
    return [
      {
        'name': 'Merchant listing',
        'category': 'General',
        'shop_name': 'Merchant shop',
        'price': 500,
      },
    ];
  }
}

void main() {
  testWidgets(
    'Demo photos, filtering and details work without live inventory',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(360, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final repo = _TestBazaarData();
      addTearDown(repo.db.dispose);
      await tester.pumpWidget(
        MaterialApp(home: MarketplaceScreen(repo: repo, initialDemo: true)),
      );
      await tester.pumpAndSettle();

      expect(repo.calls, 0);
      expect(find.text('Wireless headphones'), findsOneWidget);
      expect(
        find.byWidgetPredicate(
          (widget) =>
              widget is Image &&
              widget.image is AssetImage &&
              (widget.image as AssetImage).assetName.endsWith(
                'headphones.webp',
              ),
        ),
        findsOneWidget,
      );

      await tester.tap(find.widgetWithText(ChoiceChip, 'Electronics'));
      await tester.pumpAndSettle();
      expect(find.text('Canvas daypack'), findsNothing);

      await tester.enterText(find.byType(TextField), 'canvas');
      await tester.tap(find.byTooltip('Search products'));
      await tester.pumpAndSettle();
      expect(find.text('Canvas daypack'), findsOneWidget);
      expect(find.text('Wireless headphones'), findsNothing);

      await tester.tap(find.text('Canvas daypack'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Pickup unavailable'), findsOneWidget);
      expect(find.text('Request pickup reservation'), findsNothing);

      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Local shops'));
      await tester.pumpAndSettle();
      expect(repo.calls, 1);
      expect(find.text('Merchant listing'), findsOneWidget);
      expect(find.text('Canvas daypack'), findsNothing);

      await tester.tap(find.text('Merchant listing'));
      await tester.pumpAndSettle();
      expect(find.text('Request pickup reservation'), findsOneWidget);
    },
  );
}
