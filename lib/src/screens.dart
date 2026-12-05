import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'brand.dart';
import 'business_screens.dart';
import 'data.dart';


class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  void _openMarket(BuildContext context, {bool demo = false}) => Navigator.push(context,
    MaterialPageRoute(builder: (_) => MarketplaceScreen(
      repo: BazaarData(Supabase.instance.client),
      initialDemo: demo,
    )));

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(child: LayoutBuilder(builder: (context, viewport) =>
      SingleChildScrollView(
        child: Center(child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1160),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 20),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(children: [
                const BrandMark(size: 49),
                const SizedBox(width: 12),
                const Expanded(child: Text('YakBazaar', style: TextStyle(
                  fontWeight: FontWeight.w900, fontSize: 25, color: Palette.ink,
                ))),
                TextButton(onPressed: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const AuthScreen(register: false))),
                  child: const Text('Sign in')),
              ]),
              const SizedBox(height: 38),
              LayoutBuilder(builder: (context, bounds) {
                final isWide = bounds.maxWidth >= 840;
                final message = Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                      decoration: BoxDecoration(color: const Color(0xFFFFE8D6),
                        borderRadius: BorderRadius.circular(30)),
                      child: const Text('LOCAL COMMERCE, MADE SIMPLE',
                        style: TextStyle(color: Palette.red,
                          fontWeight: FontWeight.w900, letterSpacing: 1.05, fontSize: 11)),
                    ),
                    const SizedBox(height: 20),
                    Text('Your neighborhood.\nYour marketplace.',
                      style: TextStyle(
                        fontWeight: FontWeight.w900, color: Palette.ink,
                        fontSize: isWide ? 54 : 39, height: 1.12)),
                    const SizedBox(height: 14),
                    const Text('Every Shop Digital. Every Customer Connected.',
                      style: TextStyle(color: Palette.green,
                        fontSize: 16, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 13),
                    const Text('Discover products from local merchants, request pickup, '
                      'and give your shop the tools to grow. Real listings come '
                      'directly from the shops that publish them.',
                      style: TextStyle(fontSize: 16, color: Palette.muted, height: 1.6)),
                    const SizedBox(height: 27),
                    Wrap(spacing: 12, runSpacing: 12, children: [
                      FilledButton.icon(
                        onPressed: () => _openMarket(context),
                        icon: const Icon(Icons.shopping_bag_outlined),
                        label: const Text('Browse local products')),
                      OutlinedButton.icon(
                        onPressed: () => Navigator.push(context,
                          MaterialPageRoute(builder: (_) => const AuthScreen(register: true))),
                        icon: const Icon(Icons.storefront),
                        label: const Text('Create my shop')),
                    ]),
                    const SizedBox(height: 8),
                    TextButton.icon(
                      onPressed: () => _openMarket(context, demo: true),
                      icon: const Icon(Icons.collections_outlined),
                      label: const Text('Explore the demo catalog'),
                    ),
                    TextButton.icon(
                      onPressed: () => Navigator.push(context,
                        MaterialPageRoute(builder: (_) => const AuthScreen(register: true))),
                      icon: const Icon(Icons.person_outline),
                      label: const Text('Create a free customer account')),
                  ],
                );
                return isWide
                    ? Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
                        Expanded(flex: 6, child: message),
                        const SizedBox(width: 42),
                        const Expanded(flex: 5, child: _ShowcasePanel()),
                      ])
                    : Column(children: [
                        message,
                        const SizedBox(height: 26),
                        const _ShowcasePanel(),
                      ]);
              }),
              const SizedBox(height: 42),
              const SectionHeading('Made for the way you shop and sell'),
              const SizedBox(height: 4),
              Wrap(spacing: 12, runSpacing: 12, children: const [
                _LandingFeature(icon: Icons.travel_explore_outlined,
                  title: 'Explore nearby', description: 'Browse real products from local shops.'),
                _LandingFeature(icon: Icons.event_available_outlined,
                  title: 'Reserve for pickup', description: 'Ask a shop to hold an item before visiting.'),
                _LandingFeature(icon: Icons.storefront_outlined,
                  title: 'Grow your shop', description: 'Manage sales, stock and customer credit.'),
              ]),
              const SizedBox(height: 33),
              const Text('YakBazaar · Made for local commerce',
                textAlign: TextAlign.center,
                style: TextStyle(color: Palette.muted, fontSize: 12)),
              const SizedBox(height: 16),
            ]),
          ),
        )),
      ),
    )),
  );
}

class _ShowcasePanel extends StatelessWidget {
  const _ShowcasePanel();

  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minHeight: 310),
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        begin: Alignment.topLeft, end: Alignment.bottomRight,
        colors: [Palette.green, Color(0xFF167A59), Palette.ink]),
      borderRadius: BorderRadius.circular(30),
    ),
    padding: const EdgeInsets.all(23),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Row(children: [
        BrandMark(size: 52), Spacer(),
        Icon(Icons.location_on_outlined, color: Colors.white70),
        SizedBox(width: 4), Text('Local first',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
      ]),
      const SizedBox(height: 22),
      const Text('Discover. Reserve.\nSupport local.',
        style: TextStyle(color: Colors.white, height: 1.22,
          fontSize: 26, fontWeight: FontWeight.w900)),
      const SizedBox(height: 13),
      const Text('Find products and the people behind them.',
        style: TextStyle(color: Color(0xFFEAF6F0), fontSize: 14)),
      const SizedBox(height: 22),
      Row(children: [
        for (final asset in [
          'assets/demo/headphones.webp',
          'assets/demo/mugs.webp',
        ])
          Expanded(child: Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: AspectRatio(
                aspectRatio: 1.2,
                child: Image.asset(asset, fit: BoxFit.cover,
                  excludeFromSemantics: true),
              ),
            ),
          )),
      ]),
      const SizedBox(height: 10),
      const Text('Preview from the demo catalog',
        style: TextStyle(color: Color(0xFFCEEEE3), fontSize: 12)),
    ]),
  );
}

class _LandingFeature extends StatelessWidget {
  const _LandingFeature({required this.icon, required this.title,
    required this.description});
  final IconData icon;
  final String title;
  final String description;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(maxWidth: 350),
    child: Card(child: Padding(
      padding: const EdgeInsets.all(18),
      child: Row(children: [
        CircleAvatar(
          radius: 24,
          backgroundColor: const Color(0xFFFFEFE0),
          child: Icon(icon, color: Palette.red)),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: const TextStyle(
            fontWeight: FontWeight.w900, color: Palette.ink)),
          const SizedBox(height: 4),
          Text(description, style: const TextStyle(
            fontSize: 12, color: Palette.muted)),
        ])),
      ]),
    )),
  );
}

class CustomerHomeScreen extends StatelessWidget {
  const CustomerHomeScreen({
    super.key,
    required this.repo,
    required this.onShopCreated,
  });

  final BazaarData repo;
  final VoidCallback onShopCreated;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Row(children: [
      BrandMark(size: 36), SizedBox(width: 10),
      Text('YakBazaar Market', style: TextStyle(fontWeight: FontWeight.w900)),
    ]), actions: [
      IconButton(
        tooltip: 'Sign out',
        onPressed: () => Supabase.instance.client.auth.signOut(),
        icon: const Icon(Icons.logout_outlined)),
    ]),
    body: Column(children: [
      Padding(padding: const EdgeInsets.fromLTRB(16, 10, 16, 2),
        child: Card(
          color: const Color(0xFFFFF0E3),
          child: Padding(padding: const EdgeInsets.all(13), child: Row(children: [
            const Expanded(child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Have a shop?',
                  style: TextStyle(color: Palette.ink, fontWeight: FontWeight.w900)),
                SizedBox(height: 2),
                Text('Join as a merchant in a few steps.',
                  style: TextStyle(color: Palette.muted, fontSize: 12)),
              ])),
            FilledButton(
              onPressed: () => Navigator.push(context, MaterialPageRoute(
                builder: (_) => CreateShopScreen(
                  repo: repo, onCreated: () {
                    Navigator.pop(context);
                    onShopCreated();
                  }))),
              child: const Text('Create shop')),
          ])),
        )),
      Expanded(child: MarketplaceScreen(repo: repo, embedded: true)),
    ]),
  );
}

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key, required this.register});
  final bool register;
  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final form = GlobalKey<FormState>();
  final email = TextEditingController();
  final password = TextEditingController();
  bool registering = false;
  bool submitting = false;
  bool obscured = true;

  @override
  void initState() {
    super.initState();
    registering = widget.register;
  }

  Future<void> submit() async {
    if (!form.currentState!.validate() || submitting) return;
    setState(() => submitting = true);
    try {
      final auth = Supabase.instance.client.auth;
      if (registering) {
        final response = await auth.signUp(
          email: email.text.trim(), password: password.text,
        );
        if (!mounted) return;
        if (response.session == null) {
          toast(context, 'Check your email to confirm your account, then sign in.');
          setState(() => registering = false);
        } else {
          Navigator.of(context).popUntil((route) => route.isFirst);
        }
      } else {
        await auth.signInWithPassword(email: email.text.trim(), password: password.text);
        if (mounted) Navigator.of(context).popUntil((route) => route.isFirst);
      }
    } on AuthException catch (error) {
      if (mounted) toast(context, error.message);
    } catch (_) {
      if (mounted) toast(context, 'Could not connect. Check your connection and try again.');
    } finally {
      if (mounted) setState(() => submitting = false);
    }
  }

  @override
  void dispose() {
    email.dispose();
    password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(),
        body: SafeArea(child: Center(child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 420),
            child: Form(key: form, child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const BrandMark(size: 60),
                const SizedBox(height: 22),
                Text(registering ? 'Start something great.' : 'Welcome back.',
                  style: const TextStyle(fontWeight: FontWeight.w900,
                    fontSize: 31, color: Palette.ink)),
                const SizedBox(height: 10),
                Text(registering ? 'Create an account to shop locally or open your own business.'
                    : 'Sign in to keep your business moving.',
                  style: const TextStyle(color: Palette.muted)),
                const SizedBox(height: 30),
                TextFormField(controller: email,
                  keyboardType: TextInputType.emailAddress,
                  autofillHints: const [AutofillHints.email],
                  decoration: const InputDecoration(labelText: 'Email address',
                    prefixIcon: Icon(Icons.mail_outline)),
                  validator: (value) => value == null || !value.contains('@')
                    ? 'Enter a valid email' : null),
                const SizedBox(height: 15),
                TextFormField(controller: password, obscureText: obscured,
                  autofillHints: [registering ? AutofillHints.newPassword : AutofillHints.password],
                  decoration: InputDecoration(labelText: 'Password',
                    prefixIcon: const Icon(Icons.lock_outline),
                    suffixIcon: IconButton(onPressed: () => setState(() => obscured = !obscured),
                      icon: Icon(obscured ? Icons.visibility_outlined : Icons.visibility_off_outlined))),
                  validator: (value) => value == null || value.length < 8
                    ? 'Use at least 8 characters' : null),
                const SizedBox(height: 22),
                SizedBox(width: double.infinity, child: ElevatedButton(
                  onPressed: submitting ? null : submit,
                  child: Text(submitting ? 'Please wait...' :
                    (registering ? 'Create account' : 'Sign in')))),
                const SizedBox(height: 10),
                Center(child: TextButton(
                  onPressed: submitting ? null : () => setState(() => registering = !registering),
                  child: Text(registering ? 'Already have an account? Sign in'
                    : 'New to YakBazaar? Create account'))),
              ],
            )),
          ),
        ))),
      );
}

class CreateShopScreen extends StatefulWidget {
  const CreateShopScreen({super.key, required this.repo, required this.onCreated});
  final BazaarData repo;
  final VoidCallback onCreated;
  @override
  State<CreateShopScreen> createState() => _CreateShopScreenState();
}

class _CreateShopScreenState extends State<CreateShopScreen> {
  final form = GlobalKey<FormState>();
  final name = TextEditingController();
  final city = TextEditingController(text: 'Turbat');
  final phone = TextEditingController();
  bool saving = false;

  @override
  void dispose() { name.dispose(); city.dispose(); phone.dispose(); super.dispose(); }

  Future<void> save() async {
    if (!form.currentState!.validate() || saving) return;
    setState(() => saving = true);
    try {
      await widget.repo.createBusiness(name: name.text,
        city: city.text, phone: phone.text);
      if (!mounted) return;
      widget.onCreated();
    } catch (error) {
      debugPrint('Could not open YakBazaar workspace: $error');
      if (mounted) {
        toast(context, 'Could not open your shop. Check your connection and try again.');
      }
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Create your shop'),
      actions: [TextButton.icon(
        onPressed: () => Supabase.instance.client.auth.signOut(),
        icon: const Icon(Icons.logout_outlined, size: 18),
        label: const Text('Sign out'))]),
    body: SafeArea(child: Center(child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 740),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(key: form, child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.all(23),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Palette.green, Color(0xFF217D5E)]),
                borderRadius: BorderRadius.circular(24)),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const BrandMark(size: 57),
                const SizedBox(height: 20),
                const Text('STEP 1 OF 3 · GET STARTED',
                  style: TextStyle(color: Color(0xFFFFDBB3),
                    fontWeight: FontWeight.w900, fontSize: 11,
                    letterSpacing: 1)),
                const SizedBox(height: 9),
                const Text('Your shop starts here.',
                  style: TextStyle(color: Colors.white,
                    fontSize: 29, fontWeight: FontWeight.w900)),
                const SizedBox(height: 7),
                const Text('Create your workspace, add products, '
                  'then choose what to publish to local customers.',
                  style: TextStyle(color: Color(0xFFEAF8F0), height: 1.5)),
                const SizedBox(height: 16),
                const Wrap(spacing: 7, runSpacing: 7, children: [
                  Chip(label: Text('1 · Shop details')),
                  Chip(label: Text('2 · Add products')),
                  Chip(label: Text('3 · Publish listings')),
                ]),
              ]),
            ),
            const SizedBox(height: 24),
            const Text('Tell us about your business',
              style: TextStyle(fontWeight: FontWeight.w900,
                fontSize: 23, color: Palette.ink)),
            const SizedBox(height: 7),
            const Text('Customers see your shop name and city in public listings. '
              'Your phone is optional.',
              style: TextStyle(color: Palette.muted, height: 1.5)),
            const SizedBox(height: 21),
            TextFormField(
              controller: name,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Shop name',
                hintText: 'The name customers know',
                prefixIcon: Icon(Icons.storefront_outlined)),
              validator: (value) => (value?.trim().length ?? 0) < 2
                ? 'Enter a shop name with at least 2 characters' : null),
            const SizedBox(height: 14),
            TextFormField(
              controller: city,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'City',
                prefixIcon: Icon(Icons.location_city_outlined)),
              validator: (value) => (value?.trim().isEmpty ?? true)
                ? 'City is required' : null),
            const SizedBox(height: 14),
            TextFormField(
              controller: phone, keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                labelText: 'Business phone (optional)',
                prefixIcon: Icon(Icons.phone_outlined))),
            const SizedBox(height: 24),
            SizedBox(width: double.infinity, child: FilledButton.icon(
              onPressed: saving ? null : save,
              icon: saving
                ? const SizedBox(width: 18, height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2, color: Colors.white))
                : const Icon(Icons.arrow_forward_rounded),
              label: Text(saving ? 'Opening your shop...' : 'Create shop workspace'))),
            const SizedBox(height: 12),
            SizedBox(width: double.infinity, child: OutlinedButton.icon(
              onPressed: saving ? null : () => Navigator.push(context,
                MaterialPageRoute(builder: (_) =>
                  MarketplaceScreen(repo: widget.repo))),
              icon: const Icon(Icons.shopping_bag_outlined),
              label: const Text('Browse the marketplace instead'))),
            const SizedBox(height: 14),
            const Text('Only one shop per account is supported in this release. '
              'You can update your shop details later.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: Palette.muted)),
          ],
        )),
      ),
    ))),
  );
}
