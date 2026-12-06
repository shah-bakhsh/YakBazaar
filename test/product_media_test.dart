import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yakbazaar/src/product_media.dart';

void main() {
  test('merchant photos accept only safe image extensions', () {
    expect(productPhotoContentType('new-arrival.JPG'), 'image/jpeg');
    expect(productPhotoContentType('shoes.png'), 'image/png');
    expect(productPhotoContentType('dress.webp'), 'image/webp');
    expect(productPhotoContentType('installer.exe'), isNull);
    expect(productPhotoContentType('fake.jpg.exe'), isNull);
    expect(productPhotoExtension('image/webp'), 'webp');
    expect(productPhotoExtension('image/jpeg'), 'jpg');
    expect(maxProductImageBytes, 4194304);
  });

  test('product photo upload validates image bytes, not only extensions', () {
    expect(detectProductPhotoMime(Uint8List.fromList(
      [0xFF, 0xD8, 0xFF, 0xE0])), 'image/jpeg');
    expect(detectProductPhotoMime(Uint8List.fromList(
      [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A])), 'image/png');
    expect(detectProductPhotoMime(Uint8List.fromList(
      [0x52, 0x49, 0x46, 0x46, 0, 0, 0, 0,
       0x57, 0x45, 0x42, 0x50])), 'image/webp');
    expect(detectProductPhotoMime(Uint8List.fromList([0, 1, 2, 3])), isNull);
  });

  testWidgets('product without a real uploaded image shows honest fallback',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(body: SizedBox(
        width: 220, height: 220,
        child: ProductPhoto(),
      )),
    ));
    expect(find.text('Photo coming soon'), findsOneWidget);
    expect(find.byIcon(Icons.inventory_2_outlined), findsOneWidget);
  });

  testWidgets('inventory thumbnail fits its 52 pixel slot', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body:
      SizedBox.square(dimension: 52, child: ProductPhoto()))));
    expect(tester.takeException(), isNull);
    expect(find.bySemanticsLabel('Product photo unavailable'), findsOneWidget);
  });

  testWidgets('insecure product image address is not fetched', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(body: SizedBox(
        width: 220, height: 220,
        child: ProductPhoto(url: 'http://tracking.example/image.png'),
      )),
    ));
    expect(find.text('Photo coming soon'), findsOneWidget);
    expect(find.byType(Image), findsNothing);
  });
}
