import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:yakbazaar/src/business_screens.dart';
import 'package:yakbazaar/src/data.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized().ensureSemantics();
  runApp(MaterialApp(home: Scaffold(body: ProductEditor(
    repo: BazaarData(SupabaseClient('https://example.invalid', 'test')),
    businessId: 'local-test',
  ))));
}
