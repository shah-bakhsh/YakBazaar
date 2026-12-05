import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'brand.dart';
import 'business_screens.dart';
import 'data.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(child: LayoutBuilder(builder: (context, constraints) {
          return SingleChildScrollView(child: Center(child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Padding(padding: const EdgeInsets.all(24), child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 24),
                const Row(children: [BrandMark(size: 46), SizedBox(width: 12),
                  Text('YakBazaar', style: TextStyle(fontWeight: FontWeight.w900,
                    fontSize: 25, color: Palette.ink))]),
                SizedBox(height: constraints.maxHeight > 650 ? 76 : 28),
                Container(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(color: const Color(0xFFE7F1EA),
                    borderRadius: BorderRadius.circular(30)),
                  child: const Text('BUILT FOR LOCAL BUSINESS', style: TextStyle(
                    color: Palette.green, fontWeight: FontWeight.w800, fontSize: 11,
                    letterSpacing: 1.2))),
                const SizedBox(height: 22),
                Text('Your shop.\nA smarter future.',
                  style: TextStyle(color: Palette.ink, fontWeight: FontWeight.w900,
                    fontSize: constraints.maxWidth < 440 ? 37 : 47,
                    height: 1.12)),
                const SizedBox(height: 19),
                const Text('Every Shop Digital. Every Customer Connected.',
                  style: TextStyle(color: Palette.green, fontWeight: FontWeight.w700,
                    fontSize: 16, height: 1.5)),
                const SizedBox(height: 12),
                const Text('Keep products, sales, and customer credit in one '
                  'straightforward workspace. Customers can browse products '
                  'that local shops choose to publish.',
                  style: TextStyle(color: Palette.muted, fontSize: 16, height: 1.55)),
                const SizedBox(height: 32),
                _HeroPanel(),
                const SizedBox(height: 32),
                SizedBox(width: double.infinity, child: ElevatedButton.icon(
                  onPressed: () => Navigator.push(context,
                    MaterialPageRoute(builder: (_) => const AuthScreen(register: true))),
                  icon: const Icon(Icons.arrow_forward),
                  label: const Text('Create my shop'),
                )),
                const SizedBox(height: 10),
                SizedBox(width: double.infinity, child: OutlinedButton.icon(
                  onPressed: () => Navigator.push(context, MaterialPageRoute(
                    builder: (_) => MarketplaceScreen(
                      repo: BazaarData(Supabase.instance.client),
                    ),
                  )),
                  icon: const Icon(Icons.search),
                  label: const Text('Browse public marketplace'),
                )),
                const SizedBox(height: 10),
                SizedBox(width: double.infinity, child: OutlinedButton.icon(
                  onPressed: () => Navigator.push(context,
                    MaterialPageRoute(builder: (_) => const AuthScreen(register: true))),
                  icon: const Icon(Icons.person_add_alt_outlined),
                  label: const Text('Create a free customer account'),
                )),
                const SizedBox(height: 10),
                SizedBox(width: double.infinity, child: TextButton(
                  onPressed: () => Navigator.push(context,
                    MaterialPageRoute(builder: (_) => const AuthScreen(register: false))),
                  child: const Text('Already have an account? Sign in'),
                )),
                const SizedBox(height: 18),
                const Center(child: Text('Simple. Secure. Made for merchants.',
                  style: TextStyle(color: Palette.muted, fontSize: 12))),
              ],
            )),
          )));
        })),
      );
}

class _HeroPanel extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(23),
        decoration: BoxDecoration(
          gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
            colors: [Palette.green, Color(0xFF137A5F)]),
          borderRadius: BorderRadius.circular(28),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Row(children: [Icon(Icons.auto_graph, color: Colors.white, size: 27),
            Spacer(), Icon(Icons.more_horiz, color: Colors.white)]),
          const SizedBox(height: 27),
          const Text('One workspace for every sale', style: TextStyle(
            color: Colors.white, fontWeight: FontWeight.w900, fontSize: 22)),
          const SizedBox(height: 9),
          const Text('A simple flow from inventory to payment.',
            style: TextStyle(color: Colors.white, fontSize: 14)),
          const SizedBox(height: 18),
          Wrap(spacing: 8, runSpacing: 8, children: const [
            _HeroTag(Icons.inventory_2_outlined, 'Inventory'),
            _HeroTag(Icons.receipt_long_outlined, 'Sales'),
            _HeroTag(Icons.people_outline, 'Customers'),
            _HeroTag(Icons.insights_outlined, 'Insights'),
          ]),
        ]),
      );
}

class _HeroTag extends StatelessWidget {
  const _HeroTag(this.icon, this.text);
  final IconData icon;
  final String text;
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(color: const Color(0x33FFFFFF),
          borderRadius: BorderRadius.circular(24)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, color: Colors.white, size: 16),
          const SizedBox(width: 6),
          Text(text, style: const TextStyle(color: Colors.white, fontSize: 12,
            fontWeight: FontWeight.w700)),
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
                Text(registering ? 'Create your YakBazaar account to manage your shop.'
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
    appBar: AppBar(actions: [TextButton(onPressed: () => Supabase.instance.client.auth.signOut(),
      child: const Text('Sign out'))]),
    body: SafeArea(child: Center(child: SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 460),
        child: Form(key: form, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const BrandMark(size: 68), const SizedBox(height: 22),
          const Text('Tell us about your shop',
            style: TextStyle(fontSize: 30, fontWeight: FontWeight.w900, color: Palette.ink)),
          const SizedBox(height: 8),
          const Text('Just a few details and your workspace is ready.',
            style: TextStyle(color: Palette.muted)),
          const SizedBox(height: 30),
          TextFormField(controller: name,
            decoration: const InputDecoration(labelText: 'Shop name',
              prefixIcon: Icon(Icons.storefront_outlined)),
            validator: (value) => (value?.trim().length ?? 0) < 2
              ? 'Please enter your shop name' : null),
          const SizedBox(height: 15),
          TextFormField(controller: city,
            decoration: const InputDecoration(labelText: 'City',
              prefixIcon: Icon(Icons.location_city_outlined)),
            validator: (value) => (value?.trim().isEmpty ?? true) ? 'City is required' : null),
          const SizedBox(height: 15),
          TextFormField(controller: phone, keyboardType: TextInputType.phone,
            decoration: const InputDecoration(labelText: 'Shop phone (optional)',
              prefixIcon: Icon(Icons.phone_outlined))),
          const SizedBox(height: 26),
          SizedBox(width: double.infinity, child: ElevatedButton(
            onPressed: saving ? null : save,
            child: Text(saving ? 'Opening workspace...' : 'Open my business workspace'))),
          const SizedBox(height: 12),
          SizedBox(width: double.infinity, child: OutlinedButton.icon(
            onPressed: saving ? null : () => Navigator.push(context,
              MaterialPageRoute(builder: (_) => MarketplaceScreen(repo: widget.repo))),
            icon: const Icon(Icons.storefront_outlined),
            label: const Text('I am a customer · Browse YakBazaar Market'))),
        ])),
      ),
    ))),
  );
}
