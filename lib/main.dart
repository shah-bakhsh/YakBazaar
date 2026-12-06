import 'dart:async';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'src/brand.dart';
import 'src/business_screens.dart';
import 'src/data.dart';
import 'src/screens.dart';

// Publishable client settings are safe in source. Override with --dart-define.
const supabaseUrl = String.fromEnvironment(
  'SUPABASE_URL',
  defaultValue: 'https://rixlmcnthqveeoccmfry.supabase.co',
);
const supabaseKey = String.fromEnvironment(
  'SUPABASE_PUBLISHABLE_KEY',
  defaultValue: 'sb_publishable_mVNdq3R30INDfruzuhWDTg_buL6ITDO',
);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (supabaseUrl.isEmpty || supabaseKey.isEmpty) {
    runApp(MaterialApp(theme: yakTheme(), home: const SetupHelp()));
    return;
  }
  try {
    await Supabase.initialize(url: supabaseUrl, publishableKey: supabaseKey);
    runApp(const YakBazaarApp());
  } catch (error) {
    runApp(MaterialApp(theme: yakTheme(), home: Scaffold(
      body: Center(child: Padding(padding: const EdgeInsets.all(24),
        child: Text('Unable to connect to Supabase. Check your project URL and network.\n$error'))),
    )));
  }
}

class YakBazaarApp extends StatelessWidget {
  const YakBazaarApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'YakBazaar',
        theme: yakTheme(),
        home: const AppGate(),
      );
}

class SetupHelp extends StatelessWidget {
  const SetupHelp({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(child: Center(child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const BrandMark(size: 78),
            const SizedBox(height: 18),
            const Text('Connect your YakBazaar database',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 24),
              textAlign: TextAlign.center),
            const SizedBox(height: 10),
            const Text('Set SUPABASE_URL and SUPABASE_PUBLISHABLE_KEY using '
                '--dart-define-from-file=.env.local. '
                'Create a dedicated project and apply the SQL migration first.',
                textAlign: TextAlign.center),
          ]),
        ))),
      );
}

class AppGate extends StatefulWidget {
  const AppGate({super.key});
  @override
  State<AppGate> createState() => _AppGateState();
}

class _AppGateState extends State<AppGate> {
  late final BazaarData repo;
  late final StreamSubscription<AuthState> authSubscription;
  Session? session;
  Future<Map<String, dynamic>?>? businessFuture;

  @override
  void initState() {
    super.initState();
    repo = BazaarData(Supabase.instance.client);
    session = Supabase.instance.client.auth.currentSession;
    if (session != null) businessFuture = repo.myBusiness();
    authSubscription = Supabase.instance.client.auth.onAuthStateChange.listen((event) {
      if (!mounted) return;
      final newSession = event.session;
      if (session?.user.id != newSession?.user.id ||
          (session == null) != (newSession == null)) {
        setState(() {
          session = newSession;
          businessFuture = newSession == null ? null : repo.myBusiness();
        });
      }
    });
  }

  void reloadBusiness() {
    setState(() {
      businessFuture = repo.myBusiness();
    });
  }

  @override
  void dispose() {
    authSubscription.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (session == null) return const WelcomeScreen();
    return FutureBuilder<Map<String, dynamic>?>(
      future: businessFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }
        if (snapshot.hasError) {
          return Scaffold(body: EmptyState(
            title: 'Could not load your shop',
            message: snapshot.error.toString(),
            icon: Icons.wifi_off,
            action: ElevatedButton(onPressed: reloadBusiness,
              child: const Text('Try again')),
          ));
        }
        final shop = snapshot.data;
        if (shop == null) {
          // A customer account is a first-class experience. Joining YakBazaar
          // must never require becoming a merchant.
          return CustomerHomeScreen(repo: repo, onShopCreated: reloadBusiness);
        }
        return BusinessShell(shop: shop, repo: repo, onBusinessUpdated: reloadBusiness);
      },
    );
  }
}
