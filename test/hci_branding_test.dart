import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yakbazaar/src/brand.dart';
import 'package:yakbazaar/src/adaptive_navigation.dart';
import 'package:yakbazaar/src/screens.dart';
import 'package:yakbazaar/src/business_screens.dart';

void main() {
  test('official colors match YakBazaar brand identity', () {
    expect(Palette.green, const Color(0xFF0B5D47));
    expect(Palette.orange, const Color(0xFFFF7A00));
    expect(Palette.red, const Color(0xFF8B1E2D));
    expect(Palette.paper, const Color(0xFFF5E9D9));
  });

  testWidgets('brand mark uses the supplied artwork asset', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(body: Center(child: BrandMark(size: 72))),
    ));
    expect(find.byType(Image), findsOneWidget);
  });

  testWidgets('welcome explains the product and exposes guest browsing', (tester) async {
    tester.view.physicalSize = const Size(390, 840);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const MaterialApp(home: WelcomeScreen()));

    expect(find.text('Every Shop Digital. Every Customer Connected.'), findsOneWidget);
    expect(find.text('Browse local products'), findsOneWidget);
    expect(find.text('Explore the demo catalog'), findsOneWidget);
    expect(find.text('Create my shop'), findsOneWidget);
  });

  testWidgets('public product detail shows verified fields without fake checkout', (tester) async {
    tester.view.physicalSize = const Size(390, 840);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const MaterialApp(
      home: PublicListingDetailsScreen(listing: {
        'name': 'Headphones',
        'shop_name': 'UoT Electronics',
        'city': 'Turbat',
        'price': 2500,
      }),
    ));

    expect(find.text('Headphones'), findsOneWidget);
    expect(find.text('UoT Electronics'), findsOneWidget);
    expect(find.text('Turbat'), findsOneWidget);
    expect(find.text('Rs 2500.00'), findsOneWidget);
    expect(find.textContaining('A request is not a confirmed order'), findsOneWidget);
    expect(find.text('Buy now'), findsNothing);
    expect(find.text('Request pickup reservation'), findsOneWidget);
  });

  testWidgets('small screens use labeled bottom navigation', (tester) async {
    tester.view.physicalSize = const Size(400, 820);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(MaterialApp(home: Scaffold(
      body: AdaptiveBusinessNavigation(
        selectedIndex: 0,
        onDestinationSelected: (_) {},
        child: const Text('Dashboard content'),
      ),
    )));

    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.byType(NavigationRail), findsNothing);
    expect(find.text('Dashboard content'), findsOneWidget);
  });

  testWidgets('desktop screens use a labeled navigation rail', (tester) async {
    tester.view.physicalSize = const Size(1300, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    var tab = -1;
    await tester.pumpWidget(MaterialApp(home: Scaffold(
      body: AdaptiveBusinessNavigation(
        selectedIndex: 0,
        onDestinationSelected: (value) => tab = value,
        child: const Text('Dashboard content'),
      ),
    )));

    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    await tester.tap(find.text('Products').first);
    expect(tab, 1);
  });
}
