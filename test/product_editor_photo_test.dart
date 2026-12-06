import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:yakbazaar/src/business_screens.dart';
import 'package:yakbazaar/src/data.dart';

class _Gallery extends Fake implements ImagePicker {
  @override
  Future<XFile?> pickImage({
    required ImageSource source, double? maxWidth, double? maxHeight,
    int? imageQuality, CameraDevice preferredCameraDevice = CameraDevice.rear,
    bool requestFullMetadata = true,
  }) async {
    expect(source, ImageSource.gallery);
    return XFile.fromData(base64Decode(
      'iVBORw0KGgoAAAANSUhEUgAAAAQAAAAECAIAAAAmkwkpAAAAFElEQVR4nGNkYPjPAANMDEgANwcAMdMBB1sLEtoAAAAASUVORK5CYII=',
    ), name: 'product.png', mimeType: 'image/png');
  }
}

class _Merchant extends Fake implements BazaarData {
  String? savedPhoto;

  @override
  Future<String> uploadProductPhoto(String businessId, Uint8List bytes, {
    required String contentType, required String extension,
  }) async {
    expect(businessId, 'shop');
    expect(contentType, 'image/png');
    expect(extension, 'png');
    expect(bytes, isNotEmpty);
    return 'https://shop.example/product.png';
  }

  @override
  Future<void> saveProduct(String businessId, {
    String? id, required String name, required String category, String? sku,
    required double price, required double cost, required int stock,
    required int minStock, String description = '', String? imageUrl,
  }) async { savedPhoto = imageUrl; }
}

void main() {
  testWidgets('shopkeeper picks, previews and saves a photo on a phone layout',
      (tester) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final repo = _Merchant();
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: ProductEditor(
      repo: repo, businessId: 'shop', picker: _Gallery(),
      product: const {'id': 'product', 'name': 'Canvas bag', 'price': 120},
    ))));
    await tester.tap(find.text('Choose product photo'));
    await tester.pumpAndSettle();
    expect(find.text('Remove photo'), findsOneWidget);
    expect(find.byType(Image), findsOneWidget);
    await tester.ensureVisible(find.text('Save product'));
    await tester.tap(find.text('Save product'));
    await tester.pump();
    expect(repo.savedPhoto, 'https://shop.example/product.png');
  });
}
