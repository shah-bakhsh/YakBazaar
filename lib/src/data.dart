import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import 'business_onboarding.dart';

class BazaarData {
  BazaarData(this.db);
  final SupabaseClient db;

  String get userId {
    final id = db.auth.currentUser?.id;
    if (id == null) throw StateError('Please sign in again.');
    return id;
  }

  Future<Map<String, dynamic>?> myBusiness() async {
    final result = await db.from('businesses').select()
        .eq('owner_id', userId).maybeSingle();
    return result;
  }

  Future<Map<String, dynamic>> createBusiness({
    required String name, required String city, String? phone,
  }) async {
    // A shop may already have been created by an earlier submit,
    // another browser tab, or a successful request whose UI was not refreshed.
    return openOrCreateShop<Map<String, dynamic>>(
      findExisting: myBusiness,
      createNew: () async => await db.from('businesses').insert({
        'owner_id': userId,
        'name': name.trim(),
        'city': city.trim(),
        'phone': phone?.trim(),
      }).select().single(),
      isDuplicate: (error) =>
          error is PostgrestException && error.code == '23505',
    );
  }

  Future<void> updateBusiness(String businessId, {
    required String name, required String city, String? phone,
  }) async {
    await db.from('businesses').update({
      'name': name.trim(), 'city': city.trim(), 'phone': phone?.trim(),
    }).eq('id', businessId);
  }

  Future<List<Map<String, dynamic>>> products(String businessId) async =>
      await db.from('products').select().eq('business_id', businessId)
          .eq('is_active', true).order('name');

  Future<void> saveProduct(String businessId, {
    String? id, required String name, required String category,
    String? sku, required double price, required double cost,
    required int stock, required int minStock,
    String description = '', String? imageUrl,
  }) async {
    final payload = {
      'business_id': businessId, 'name': name.trim(),
      'category': category.trim().isEmpty ? 'General' : category.trim(),
      'sku': (sku?.trim().isEmpty ?? true) ? null : sku!.trim(),
      'price': price, 'cost': cost, 'stock': stock, 'min_stock': minStock,
      'description': description.trim().isEmpty ? null : description.trim(),
      'image_url': imageUrl,
    };
    if (id == null) {
      await db.from('products').insert(payload);
    } else {
      await db.from('products').update(payload).eq('id', id).eq('business_id', businessId);
      // Keep a previously published storefront listing in sync with edits.
      await db.from('market_listings').update({
        'name': name.trim(),
        'price': price,
        'category': category.trim().isEmpty ? 'General' : category.trim(),
        'description': description.trim().isEmpty ? null : description.trim(),
        'image_url': imageUrl,
      }).eq('product_id', id).eq('business_id', businessId);
    }
  }

  /// Uploads a real merchant photograph to an owner-scoped Supabase folder.
  /// The storage.objects INSERT policy verifies ownership of the shop.
  Future<String> uploadProductPhoto(String businessId, Uint8List bytes, {
    required String contentType, required String extension,
  }) async {
    if (bytes.isEmpty || bytes.length > 4 * 1024 * 1024) {
      throw ArgumentError('Product photo must be between 1 byte and 4 MB.');
    }
    if (!['image/jpeg', 'image/png', 'image/webp'].contains(contentType)) {
      throw ArgumentError('Use a JPG, PNG or WebP product photograph.');
    }
    final path = '$userId/$businessId/'
      '${DateTime.now().toUtc().microsecondsSinceEpoch}-${bytes.length}.$extension';
    const bucket = 'yakbazaar-product-images';
    await db.storage.from(bucket).uploadBinary(path, bytes,
      fileOptions: FileOptions(contentType: contentType, upsert: false));
    return db.storage.from(bucket).getPublicUrl(path);
  }

  Future<void> archiveProduct(String businessId, String productId) async {
    await db.from('products').update({'is_active': false})
        .eq('id', productId).eq('business_id', businessId);
    await db.from('market_listings').update({'published': false})
        .eq('product_id', productId).eq('business_id', businessId);
  }

  Future<List<Map<String, dynamic>>> customers(String businessId) async =>
      await db.from('customers').select().eq('business_id', businessId).order('name');

  Future<void> addCustomer(String businessId, String name, String phone) async {
    await db.from('customers').insert({
      'business_id': businessId,
      'name': name.trim(), 'phone': phone.trim().isEmpty ? null : phone.trim(),
    });
  }

  Future<List<Map<String, dynamic>>> sales(String businessId) async =>
      await db.from('sales').select('*, sale_items(*)')
          .eq('business_id', businessId).order('created_at', ascending: false).limit(300);

  Future<String> recordSale(String businessId, {
    required List<Map<String, dynamic>> items,
    required String paymentMethod,
    String? customerId,
    double discount = 0,
  }) async {
    final response = await db.rpc('record_sale', params: {
      'p_business': businessId,
      'p_items': items,
      'p_payment_method': paymentMethod,
      'p_customer': customerId,
      'p_discount': discount,
    });
    return response.toString();
  }

  Future<List<Map<String, dynamic>>> creditEntries(String businessId) async =>
      await db.from('credit_entries').select().eq('business_id', businessId)
          .order('created_at', ascending: false).limit(400);

  Future<void> recordPayment(String businessId, String customerId,
      double amount, {String? note}) async {
    if (amount <= 0) throw ArgumentError('Payment must be positive.');
    await db.from('credit_entries').insert({
      'business_id': businessId, 'customer_id': customerId,
      'kind': 'payment', 'amount': amount,
      'note': note?.trim().isEmpty ?? true ? null : note!.trim(),
    });
  }

  Future<void> publishProduct(Map<String, dynamic> business,
      Map<String, dynamic> product) async {
    final data = {
      'business_id': business['id'], 'product_id': product['id'],
      'shop_name': business['name'], 'city': business['city'],
      'name': product['name'], 'price': product['price'],
      'category': product['category'] ?? 'General',
      'description': product['description'],
      'image_url': product['image_url'],
      'published': true,
    };
    await db.from('market_listings').upsert(data, onConflict: 'product_id');
  }

  /// Customers can only request pickup of published products.
  Future<String> requestReservation(String listingId, int quantity) async {
    final id = await db.rpc('request_reservation', params: {
      'p_listing': listingId,
      'p_quantity': quantity,
    });
    return id.toString();
  }

  /// Database function locks the relevant rows and checks the caller's role.
  Future<String> changeReservation(String reservationId, String action) async {
    final status = await db.rpc('change_reservation', params: {
      'p_reservation': reservationId,
      'p_action': action,
    });
    return status.toString();
  }

  Future<List<Map<String, dynamic>>> myReservations() async =>
      await db.from('reservations').select()
          .eq('customer_id', userId)
          .order('created_at', ascending: false).limit(100);

  Future<List<Map<String, dynamic>>> shopReservations(String businessId) async =>
      await db.from('reservations').select()
          .eq('business_id', businessId)
          .order('created_at', ascending: false).limit(200);

  /// Aggregated read-only merchant analytics. PostgreSQL verifies current user
  /// owns this shop and RLS limits the underlying data.
  Future<Map<String, dynamic>> assistantMetrics(String businessId) async {
    final response = await db.rpc('assistant_shop_metrics', params: {
      'p_business': businessId,
    });
    if (response is Map<String, dynamic>) return response;
    if (response is Map) return Map<String, dynamic>.from(response);
    throw StateError('Could not load your shop metrics.');
  }

  Future<List<Map<String, dynamic>>> marketplace({String search = ''}) async {
    var query = db.from('market_listings').select().eq('published', true);
    if (search.trim().isNotEmpty) {
      final safe = search.trim().replaceAll('%', r'\%').replaceAll('_', r'\_');
      query = query.ilike('name', '%$safe%');
    }
    return await query.order('created_at', ascending: false).limit(60);
  }
}
