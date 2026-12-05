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
