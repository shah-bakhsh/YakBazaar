import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show defaultTargetPlatform;
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'assistant_screen.dart';
import 'ai_model_screen.dart';
import 'adaptive_navigation.dart';
import 'brand.dart';
import 'data.dart';
import 'demo_catalog.dart';
import 'rules.dart';
import 'reservation_screens.dart';
import 'product_media.dart';
import 'photo_input_stub.dart' if (dart.library.js_interop) 'photo_input_web.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:typed_data';

class BusinessShell extends StatefulWidget {
  const BusinessShell({super.key, required this.shop, required this.repo,
    required this.onBusinessUpdated});
  final Map<String, dynamic> shop;
  final BazaarData repo;
  final VoidCallback onBusinessUpdated;

  @override
  State<BusinessShell> createState() => _BusinessShellState();
}

class _BusinessShellState extends State<BusinessShell> {
  int tab = 0;
  int revision = 0;
  String get shopId => widget.shop['id'].toString();
  void refresh() => setState(() => revision++);
  void navigate(int index) => setState(() { tab = index; revision++; });

  @override
  Widget build(BuildContext context) {
    final pages = <Widget>[
      DashboardPage(key: ValueKey('home$revision'), repo: widget.repo,
        business: widget.shop, onNavigate: navigate, onChanged: refresh),
      ProductsPage(key: ValueKey('products$revision'), repo: widget.repo,
        business: widget.shop, onChanged: refresh),
      SalesPage(key: ValueKey('sales$revision'), repo: widget.repo,
        business: widget.shop, onChanged: refresh),
      CustomersPage(key: ValueKey('customers$revision'), repo: widget.repo,
        business: widget.shop, onChanged: refresh),
      MorePage(key: ValueKey('more$revision'), repo: widget.repo,
        business: widget.shop, onChanged: widget.onBusinessUpdated),
    ];
    return Scaffold(
      appBar: AppBar(title: Row(children: [
        const BrandMark(size: 34), const SizedBox(width: 10),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(widget.shop['name']?.toString() ?? 'YakBazaar',
            overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 16,
              fontWeight: FontWeight.w800)),
          const Text('YakBazaar Business', style: TextStyle(fontSize: 11,
            fontWeight: FontWeight.w500, color: Palette.muted)),
        ])),
      ]), actions: [IconButton(
        tooltip: 'Refresh data', icon: const Icon(Icons.refresh), onPressed: refresh)]),
      body: AdaptiveBusinessNavigation(
        selectedIndex: tab,
        onDestinationSelected: navigate,
        child: pages[tab],
      ),
    );
  }
}

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key, required this.repo, required this.business,
    required this.onNavigate, required this.onChanged});
  final BazaarData repo;
  final Map<String, dynamic> business;
  final ValueChanged<int> onNavigate;
  final VoidCallback onChanged;
  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  late Future<List<List<Map<String, dynamic>>>> future;

  @override
  void initState() { super.initState(); load(); }
  void load() {
    final id = widget.business['id'].toString();
    future = Future.wait([
      widget.repo.products(id), widget.repo.sales(id),
      widget.repo.customers(id), widget.repo.creditEntries(id),
    ]);
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<List<List<Map<String, dynamic>>>>(
      future: future, builder: (context, snapshot) {
    if (!snapshot.hasData) return _futureState(snapshot, retry: () => setState(load));
    final data = snapshot.data!;
    final products = data[0], sales = data[1], customers = data[2], credits = data[3];
    final today = DateTime.now();
    final todayTotal = sales.where((s) {
      final d = DateTime.tryParse(s['created_at']?.toString() ?? '')?.toLocal();
      return d?.year == today.year && d?.month == today.month && d?.day == today.day;
    }).fold<double>(0, (s, e) => s + asMoney(e['total']));
    final low = products.where((p) => isLowStock(asCount(p['stock']),
      asCount(p['min_stock']))).toList();
    final outstanding = credits.fold<double>(0, (s, e) => s +
      (e['kind'] == 'payment' ? -asMoney(e['amount']) : asMoney(e['amount'])));
    return RefreshIndicator(onRefresh: () async {
      setState(load); await future;
    }, child: ListView(padding: const EdgeInsets.all(18), children: [
      const SizedBox(height: 8),
      Text('Welcome back 👋', style: Theme.of(context).textTheme.titleMedium?.copyWith(
        color: Palette.muted)),
      const SizedBox(height: 4),
      const Text('Your business at a glance', style: TextStyle(
        color: Palette.ink, fontSize: 25, fontWeight: FontWeight.w900)),
      const SizedBox(height: 22),
      Wrap(spacing: 12, runSpacing: 12, children: [
        MetricTile('Today\'s sales', formatMoney(todayTotal), Icons.payments_outlined),
        MetricTile('Products', products.length.toString(), Icons.inventory_2_outlined),
        MetricTile('Low stock', low.length.toString(), Icons.warning_amber_rounded),
        MetricTile('Credit balance', formatMoney(outstanding), Icons.account_balance_wallet_outlined),
      ]),
      const SizedBox(height: 27),
      SectionHeading('Quick actions', trailing: TextButton(
        onPressed: () => widget.onNavigate(4), child: const Text('More'))),
      Row(children: [
        Expanded(child: QuickAction(label: 'Add product', icon: Icons.add_box_outlined,
          onTap: () => widget.onNavigate(1))),
        const SizedBox(width: 12),
        Expanded(child: QuickAction(label: 'New sale', icon: Icons.shopping_bag_outlined,
          onTap: () => widget.onNavigate(2))),
      ]),
      const SizedBox(height: 28),
      SectionHeading('Stock alerts', trailing: TextButton(
        onPressed: () => widget.onNavigate(1), child: const Text('View inventory'))),
      if (low.isEmpty) const Card(child: ListTile(
        leading: Icon(Icons.check_circle_outline, color: Palette.green),
        title: Text('Your inventory looks healthy'),
        subtitle: Text('No products at or below their stock threshold.'),
      )),
      for (final p in low.take(4)) Card(child: ListTile(
        leading: const Icon(Icons.error_outline, color: Palette.red),
        title: Text(p['name']?.toString() ?? ''),
        subtitle: Text('Only ${asCount(p['stock'])} left · threshold ${asCount(p['min_stock'])}'),
      )),
      const SizedBox(height: 22),
      SectionHeading('Recent sales', trailing: TextButton(
        onPressed: () => widget.onNavigate(2), child: const Text('All sales'))),
      if (sales.isEmpty) const Card(child: ListTile(title: Text('No sales yet'),
        subtitle: Text('Record your first sale from the Sales tab.'))),
      for (final s in sales.take(4)) Card(child: ListTile(
        leading: CircleAvatar(backgroundColor: const Color(0xFFFFECE3),
          child: const Icon(Icons.receipt_long, color: Palette.red)),
        title: Text(formatMoney(asMoney(s['total']))),
        subtitle: Text(_niceDate(s['created_at'])),
        trailing: Text(s['payment_method'] == 'credit' ? 'Credit' : 'Cash'),
      )),
      const SizedBox(height: 12),
      Text('${customers.length} customers in your shop',
        style: const TextStyle(color: Palette.muted)),
    ]));
  });
}

class MetricTile extends StatelessWidget {
  const MetricTile(this.label, this.value, this.icon, {super.key});
  final String label, value;
  final IconData icon;
  @override
  Widget build(BuildContext context) => SizedBox(width: 156, child: Card(
    child: Padding(padding: const EdgeInsets.all(16), child: Column(
      crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, color: Palette.orange, size: 23),
        const SizedBox(height: 15),
        FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft,
          child: Text(value, style: const TextStyle(
            fontSize: 22, fontWeight: FontWeight.w900, color: Palette.ink))),
        const SizedBox(height: 5),
        Text(label, style: const TextStyle(fontSize: 12, color: Palette.muted)),
      ],
    )),
  ));
}

class QuickAction extends StatelessWidget {
  const QuickAction({super.key, required this.label, required this.icon, required this.onTap});
  final String label;
  final IconData icon;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Card(child: InkWell(
    borderRadius: BorderRadius.circular(20),
    onTap: onTap,
    child: Padding(padding: const EdgeInsets.symmetric(vertical: 19, horizontal: 14),
      child: Column(children: [Icon(icon, size: 27, color: Palette.orange),
        const SizedBox(height: 8), Text(label, style: const TextStyle(
          fontWeight: FontWeight.w700))])),
  ));
}

Widget _futureState(AsyncSnapshot<dynamic> snapshot, {required VoidCallback retry}) {
  if (snapshot.hasError) return EmptyState(title: 'Could not load your data',
    message: 'Your data could not be loaded. Check your connection and try again.',
    icon: Icons.cloud_off_outlined,
    action: ElevatedButton(onPressed: retry, child: const Text('Try again')));
  return const Center(child: CircularProgressIndicator());
}

String _niceDate(dynamic value) {
  final date = DateTime.tryParse(value?.toString() ?? '')?.toLocal();
  return date == null ? 'Unknown date' : DateFormat('MMM d, yyyy · h:mm a').format(date);
}

class ProductsPage extends StatefulWidget {
  const ProductsPage({super.key, required this.repo, required this.business,
    required this.onChanged});
  final BazaarData repo;
  final Map<String, dynamic> business;
  final VoidCallback onChanged;
  @override
  State<ProductsPage> createState() => _ProductsPageState();
}

class _ProductsPageState extends State<ProductsPage> {
  late Future<List<Map<String, dynamic>>> future;
  String search = '';
  String get id => widget.business['id'].toString();
  @override
  void initState() { super.initState(); load(); }
  void load() {
    future = widget.repo.products(id);
  }
  void refresh() { setState(load); widget.onChanged(); }

  Future<void> edit([Map<String, dynamic>? product]) async {
    final ok = await showModalBottomSheet<bool>(context: context, isScrollControlled: true,
      useSafeArea: true, backgroundColor: Palette.paper,
      builder: (context) => ProductEditor(repo: widget.repo, businessId: id, product: product));
    if (ok == true && mounted) refresh();
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(16),
    child: Column(children: [
      Row(children: [const Expanded(child: Text('Your products', style: TextStyle(
        fontWeight: FontWeight.w900, fontSize: 24, color: Palette.ink))),
        FilledButton.icon(onPressed: () => edit(), icon: const Icon(Icons.add),
          label: const Text('Add'))]),
      const SizedBox(height: 12),
      TextField(onChanged: (value) => setState(() => search = value.toLowerCase()),
        decoration: const InputDecoration(hintText: 'Search products',
          prefixIcon: Icon(Icons.search))),
      const SizedBox(height: 13),
      Expanded(child: FutureBuilder<List<Map<String, dynamic>>>(future: future,
        builder: (context, snapshot) {
          if (!snapshot.hasData) return _futureState(snapshot, retry: refresh);
          final products = snapshot.data!.where((e) =>
              e['name'].toString().toLowerCase().contains(search)).toList();
          if (products.isEmpty) return EmptyState(
            title: search.isEmpty ? 'No products yet' : 'Nothing found',
            message: search.isEmpty ? 'Add your first product to build an inventory.'
                : 'Try another product name.',
            action: search.isEmpty ? ElevatedButton(onPressed: () => edit(),
              child: const Text('Add a product')) : null);
          return RefreshIndicator(onRefresh: () async { refresh(); await future; },
            child: ListView.builder(itemCount: products.length, itemBuilder: (rowContext, index) {
              final p = products[index];
              final low = isLowStock(asCount(p['stock']), asCount(p['min_stock']));
              return Card(child: ListTile(
                onTap: () => edit(p),
                leading: SizedBox(width: 52, height: 52,
                  child: ProductPhoto(url: p['image_url']?.toString(), borderRadius: 10)),
                title: Text(p['name'].toString(), style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text('${p['category']} · ${asCount(p['stock'])} in stock${low ? ' · LOW' : ''}'),
                trailing: PopupMenuButton<String>(onSelected: (choice) async {
                  if (choice == 'edit') return edit(p);
                  try {
                    if (choice == 'publish') {
                      await widget.repo.publishProduct(widget.business, p);
                      if (context.mounted) toast(context, 'Published to YakBazaar Market');
                    } else if (choice == 'archive') {
                      final confirmed = await showDialog<bool>(
                        context: context,
                        builder: (dialogContext) => AlertDialog(
                          title: const Text('Archive this product?'),
                          content: Text(
                            '${p['name']} will disappear from active inventory and '
                            'from its public listing. Previous sales are kept.',
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(dialogContext, false),
                              child: const Text('Keep product'),
                            ),
                            FilledButton(
                              onPressed: () => Navigator.pop(dialogContext, true),
                              child: const Text('Archive'),
                            ),
                          ],
                        ),
                      );
                      if (confirmed != true) return;
                      await widget.repo.archiveProduct(id, p['id'].toString());
                      if (context.mounted) {
                        refresh();
                        toast(context, 'Product archived. Previous sales are preserved.');
                      }
                    }
                  } catch (error) {
                    final action = choice == 'publish' ? 'publish' : 'archive';
                    final code = error is PostgrestException ? error.code : null;
                    final hint = switch (code) {
                      '42501' || 'PGRST301' => 'Sign in again with the shop owner account.',
                      '23503' => 'Refresh inventory and select the product again.',
                      '23514' || '23502' => 'Check the product name, category and price.',
                      _ => 'Refresh inventory and check your connection.',
                    };
                    if (context.mounted) toast(context,
                      'Could not $action this product. $hint${code == null ? '' : ' ($code)'}');
                  }
                }, itemBuilder: (_) => const [
                  PopupMenuItem(value: 'edit', child: Text('Edit product')),
                  PopupMenuItem(value: 'publish', child: Text('Publish to Market')),
                  PopupMenuItem(value: 'archive', child: Text('Archive product')),
                ], child: const Icon(Icons.more_vert)),
              ));
            }));
        })),
    ]),
  );
}


class ProductEditor extends StatefulWidget {
  const ProductEditor({super.key, required this.repo, required this.businessId,
    this.product, this.picker});
  final ImagePicker? picker;
  final BazaarData repo;
  final String businessId;
  final Map<String, dynamic>? product;
  @override
  State<ProductEditor> createState() => _ProductEditorState();
}

class _ProductEditorState extends State<ProductEditor> {
  final form = GlobalKey<FormState>();
  late final TextEditingController name, category, sku, price, cost, stock,
      minStock, description;
  Uint8List? pickedBytes;
  String? pickedContentType;
  String? pickedExtension;
  String? imageUrl;
  bool saving = false;
  bool picking = false;
  String? photoError;

  @override
  void initState() {
    super.initState();
    final p = widget.product ?? {};
    name = TextEditingController(text: p['name']?.toString() ?? '');
    category = TextEditingController(text: p['category']?.toString() ?? 'General');
    sku = TextEditingController(text: p['sku']?.toString() ?? '');
    price = TextEditingController(text: p['price']?.toString() ?? '');
    cost = TextEditingController(text: p['cost']?.toString() ?? '0');
    stock = TextEditingController(text: p['stock']?.toString() ?? '0');
    minStock = TextEditingController(text: p['min_stock']?.toString() ?? '5');
    description = TextEditingController(text: p['description']?.toString() ?? '');
    imageUrl = p['image_url']?.toString();
  }

  @override
  void dispose() {
    for (final c in [name, category, sku, price, cost, stock, minStock,
      description]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> pickPhoto(ImageSource source, {Future<XFile?> Function()? readFile}) async {
    if (picking || saving) return;
    setState(() {
      picking = true;
      photoError = null;
    });
    try {
      final photo = readFile != null
          ? await readFile()
          : await (widget.picker ?? ImagePicker()).pickImage(source: source,
              maxWidth: 1600, maxHeight: 1600, imageQuality: 80);
      if (photo == null) return;
      final bytes = await photo.readAsBytes();
      if (bytes.isEmpty || bytes.length > maxProductImageBytes) {
        if (mounted) setState(() => photoError = 'Choose a photo up to 4 MB.');
        return;
      }
      final type = detectProductPhotoMime(bytes);
      if (type == null) {
        if (mounted) setState(() => photoError = 'Choose a JPG, PNG or WebP photo.');
        return;
      }
      if (!mounted) return;
      setState(() {
        pickedBytes = bytes;
        pickedContentType = type;
        pickedExtension = productPhotoExtension(type);
        imageUrl = null;
      });
    } catch (error) {
      debugPrint('Image picker failed: $error');
      if (mounted) setState(() => photoError = source == ImageSource.camera
        ? 'Could not open the camera. Check camera access or choose a saved photo.'
        : 'Could not open your photos. Try choosing the file again.');
    } finally {
      if (mounted) setState(() => picking = false);
    }
  }

  Future<void> save() async {
    if (picking || saving || !form.currentState!.validate()) return;
    setState(() => saving = true);
    try {
      var savedImageUrl = imageUrl;
      if (pickedBytes != null && savedImageUrl == null) {
        savedImageUrl = await widget.repo.uploadProductPhoto(
          widget.businessId, pickedBytes!,
          contentType: pickedContentType!,
          extension: pickedExtension!);
        imageUrl = savedImageUrl;
        if (mounted) setState(() => photoError = null);
      }
      await widget.repo.saveProduct(widget.businessId,
        id: widget.product?['id']?.toString(),
        name: name.text, category: category.text, sku: sku.text,
        price: double.parse(price.text), cost: double.parse(cost.text),
        stock: int.parse(stock.text), minStock: int.parse(minStock.text),
        description: description.text, imageUrl: savedImageUrl);
      if (mounted) Navigator.pop(context, true);
    } on StorageException catch (error) {
      if (mounted) setState(() => photoError = error.statusCode == '403'
        ? 'Photo upload was denied. Sign in as the owner of this shop and retry.'
        : 'The photo upload failed. Check your connection and tap Save product to retry.');
    } catch (error) {
      debugPrint('Could not save merchant product: $error');
      if (mounted) toast(context,
        'Could not save the product. Check your image, connection and shop permissions.');
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(left: 20, right: 20, top: 23,
      bottom: MediaQuery.viewInsetsOf(context).bottom + 23),
    child: SingleChildScrollView(child: Form(key: form,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(widget.product == null ? 'Add a product' : 'Edit product',
            style: const TextStyle(fontSize: 25,
              fontWeight: FontWeight.w900, color: Palette.ink)),
          const SizedBox(height: 7),
          const SizedBox(height: 18),
          if (pickedBytes != null || (imageUrl?.isNotEmpty ?? false))
            SizedBox(height: 140, child: pickedBytes != null
            ? ClipRRect(borderRadius: BorderRadius.circular(18),
                child: Image.memory(pickedBytes!, fit: BoxFit.cover))
            : ProductPhoto(url: imageUrl)),
          const SizedBox(height: 8),
          browserPhotoInput(
            enabled: !saving && !picking,
            onSelected: (readFile) => pickPhoto(ImageSource.gallery, readFile: readFile),
          ) ?? OutlinedButton.icon(
              onPressed: saving || picking ? null : () => pickPhoto(ImageSource.gallery),
              icon: const Icon(Icons.photo_library_outlined),
              label: Text(picking ? 'Opening picker…' : 'Choose product photo')),
            if (defaultTargetPlatform == TargetPlatform.android ||
                defaultTargetPlatform == TargetPlatform.iOS)
              browserPhotoInput(
                enabled: !saving && !picking,
                camera: true,
                onSelected: (readFile) => pickPhoto(ImageSource.camera, readFile: readFile),
              ) ?? OutlinedButton.icon(
                onPressed: saving || picking ? null : () => pickPhoto(ImageSource.camera),
                icon: const Icon(Icons.photo_camera_outlined),
                label: const Text('Take photo')),
          if (photoError != null)
            Semantics(liveRegion: true, child: Text(photoError!,
              style: TextStyle(color: Theme.of(context).colorScheme.error))),
          if (pickedBytes != null || (imageUrl?.isNotEmpty ?? false))
            Align(alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: saving ? null : () => setState(() {
                  photoError = null;
                  pickedBytes = null;
                  pickedContentType = null;
                  pickedExtension = null;
                  imageUrl = null;
                }),
                icon: const Icon(Icons.delete_outline, size: 18),
                label: const Text('Remove photo'))),
          const SizedBox(height: 5),
          const Text('Optional · JPG, PNG or WebP · Up to 4 MB',
            style: TextStyle(color: Palette.muted, fontSize: 12)),
          const SizedBox(height: 17),
          _field(name, 'Product name', requiredField: true),
          _field(category, 'Category', requiredField: true),
          TextFormField(controller: description,
            maxLines: 3, maxLength: 500,
            decoration: const InputDecoration(
              labelText: 'Product description (optional)',
              alignLabelWithHint: true),
            validator: (value) => (value?.length ?? 0) > 500
              ? 'Keep the description under 500 characters' : null),
          const SizedBox(height: 12),
          _field(sku, 'SKU / barcode (optional)'),
          Row(children: [
            Expanded(child: _field(price, 'Selling price (Rs)', number: true)),
            const SizedBox(width: 10),
            Expanded(child: _field(cost, 'Cost price (Rs)', number: true)),
          ]),
          Row(children: [
            Expanded(child: _field(stock, 'In stock', integer: true)),
            const SizedBox(width: 10),
            Expanded(child: _field(minStock, 'Low-stock alert', integer: true)),
          ]),
          const SizedBox(height: 12),
          FilledButton.icon(onPressed: saving || picking ? null : save,
            icon: saving
              ? const SizedBox(width: 18, height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2, color: Colors.white))
              : const Icon(Icons.check_circle_outline),
            label: Text(saving ? 'Saving product...' : 'Save product')),
          const SizedBox(height: 10),
        ],
      ),
    )),
  );
}

Widget _field(TextEditingController controller, String label,
    {bool number = false, bool integer = false, bool requiredField = false}) {
  return Padding(padding: const EdgeInsets.only(bottom: 12),
    child: TextFormField(controller: controller,
      keyboardType: number || integer ? const TextInputType.numberWithOptions(decimal: true)
        : TextInputType.text,
      decoration: InputDecoration(labelText: label),
      validator: (value) {
        final text = value?.trim() ?? '';
        if (requiredField && text.isEmpty) return 'Required';
        if (number && (double.tryParse(text) == null || double.parse(text) < 0))
          return 'Enter a positive price';
        if (integer && (int.tryParse(text) == null || int.parse(text) < 0))
          return 'Enter a whole number';
        return null;
      }),
  );
}

class SalesPage extends StatefulWidget {
  const SalesPage({super.key, required this.repo, required this.business,
    required this.onChanged});
  final BazaarData repo;
  final Map<String, dynamic> business;
  final VoidCallback onChanged;
  @override
  State<SalesPage> createState() => _SalesPageState();
}

class _SalesPageState extends State<SalesPage> {
  late Future<List<List<Map<String, dynamic>>>> future;
  String get businessId => widget.business['id'].toString();
  @override
  void initState() { super.initState(); load(); }
  void load() {
    future = Future.wait([
      widget.repo.products(businessId),
      widget.repo.customers(businessId),
      widget.repo.sales(businessId),
    ]);
  }
  void refresh() { setState(load); widget.onChanged(); }

  Future<void> newSale(List<Map<String, dynamic>> products,
      List<Map<String, dynamic>> customers) async {
    final ok = await showModalBottomSheet<bool>(context: context,
      backgroundColor: Palette.paper, useSafeArea: true, isScrollControlled: true,
      builder: (_) => SaleEditor(repo: widget.repo, shopId: businessId,
        products: products, customers: customers));
    if (ok == true && mounted) refresh();
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<List<List<Map<String, dynamic>>>>(
    future: future, builder: (context, snapshot) {
      if (!snapshot.hasData) return _futureState(snapshot, retry: refresh);
      final products = snapshot.data![0], customers = snapshot.data![1], sales = snapshot.data![2];
      return Padding(padding: const EdgeInsets.all(16), child: Column(children: [
        Row(children: [const Expanded(child: Text('Sales', style: TextStyle(
          fontSize: 24, fontWeight: FontWeight.w900))),
          FilledButton.icon(onPressed: products.isEmpty ? null : () => newSale(products, customers),
            icon: const Icon(Icons.add), label: const Text('New sale'))]),
        const SizedBox(height: 17),
        Expanded(child: sales.isEmpty ? EmptyState(
          title: 'Start making sales', message: products.isEmpty
            ? 'Add a product before recording a sale.'
            : 'Record your first sale to track business performance.',
          icon: Icons.receipt_long_outlined,
          action: products.isEmpty ? null : ElevatedButton(
            onPressed: () => newSale(products, customers), child: const Text('Create sale')))
          : ListView.builder(itemCount: sales.length, itemBuilder: (context, index) {
              final sale = sales[index];
              final items = (sale['sale_items'] as List<dynamic>?) ?? [];
              return Card(child: ExpansionTile(
                leading: CircleAvatar(backgroundColor: const Color(0xFFFFEDE4),
                  child: const Icon(Icons.receipt_long, color: Palette.red)),
                title: Text(formatMoney(asMoney(sale['total'])),
                  style: const TextStyle(fontWeight: FontWeight.w800)),
                subtitle: Text(_niceDate(sale['created_at'])),
                trailing: Text(sale['payment_method'] == 'credit' ? 'Credit' : 'Cash'),
                children: [
                  for (final item in items) ListTile(
                    dense: true, title: Text(item['product_name']?.toString() ?? ''),
                    subtitle: Text('Quantity ${item['quantity']}'),
                    trailing: Text(formatMoney(asMoney(item['line_total'])))),
                  if (asMoney(sale['discount']) > 0) ListTile(
                    dense: true, title: const Text('Discount'),
                    trailing: Text('-${formatMoney(asMoney(sale['discount']))}')),
                ],
              ));
            })),
      ]));
    },
  );
}

class SaleEditor extends StatefulWidget {
  const SaleEditor({super.key, required this.repo, required this.shopId,
    required this.products, required this.customers});
  final BazaarData repo;
  final String shopId;
  final List<Map<String, dynamic>> products;
  final List<Map<String, dynamic>> customers;
  @override
  State<SaleEditor> createState() => _SaleEditorState();
}

class _SaleEditorState extends State<SaleEditor> {
  final cart = <String, int>{};
  final discount = TextEditingController(text: '0');
  String paymentMethod = 'cash';
  String? customerId;
  bool saving = false;

  @override
  void dispose() { discount.dispose(); super.dispose(); }

  int available(Map<String, dynamic> product) =>
      asCount(product['stock']) - asCount(product['reserved_stock']);

  double get subtotal {
    return widget.products.fold<double>(0, (sum, product) {
      final qty = cart[product['id'].toString()] ?? 0;
      return sum + qty * asMoney(product['price']);
    });
  }

  Future<void> save() async {
    if (cart.isEmpty || saving) return;
    final discountValue = double.tryParse(discount.text.trim());
    if (discountValue == null || !discountValue.isFinite || discountValue < 0 || discountValue > subtotal) {
      toast(context, 'Enter a valid discount within the sale total.'); return;
    }
    if (paymentMethod == 'credit' && customerId == null) {
      toast(context, 'Choose a customer for a credit sale.'); return;
    }
    setState(() => saving = true);
    try {
      final items = cart.entries.map((entry) => {
        'product_id': entry.key, 'quantity': entry.value,
      }).toList();
      await widget.repo.recordSale(widget.shopId, items: items,
        customerId: paymentMethod == 'credit' ? customerId : null, discount: discountValue,
        paymentMethod: paymentMethod);
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) toast(context, 'Sale not recorded: $e');
    } finally { if (mounted) setState(() => saving = false); }
  }

  @override
  Widget build(BuildContext context) => SizedBox(
    height: MediaQuery.sizeOf(context).height * .90,
    child: Padding(padding: EdgeInsets.only(left: 18, right: 18, top: 18,
      bottom: MediaQuery.viewInsetsOf(context).bottom + 14),
      child: Column(children: [
        const Text('New sale', style: TextStyle(fontSize: 23, fontWeight: FontWeight.w900)),
        const SizedBox(height: 9),
        Expanded(child: ListView(children: [
          const SectionHeading('Choose products'),
          if (!widget.products.any((p) => available(p) > 0))
            const Text('All stock is sold or reserved for pickup.'),
          for (final product in widget.products) if (available(product) > 0)
            Card(child: ListTile(
              title: Text(product['name'].toString()),
              subtitle: Text('${formatMoney(asMoney(product['price']))} · ${available(product)} available'),
              trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                IconButton(tooltip: 'Decrease quantity', icon: const Icon(Icons.remove_circle_outline),
                  onPressed: (cart[product['id'].toString()] ?? 0) == 0 ? null : () {
                    setState(() {
                      final key = product['id'].toString();
                      final newQty = cart[key]! - 1;
                      if (newQty == 0) { cart.remove(key); } else { cart[key] = newQty; }
                    });
                  }),
                Text('${cart[product['id'].toString()] ?? 0}'),
                IconButton(tooltip: 'Increase quantity', icon: const Icon(Icons.add_circle_outline),
                  onPressed: (cart[product['id'].toString()] ?? 0) >= available(product)
                    ? null : () => setState(() {
                      final key = product['id'].toString();
                      cart[key] = (cart[key] ?? 0) + 1;
                    })),
              ]),
            )),
          const SizedBox(height: 16),
          const SectionHeading('Payment'),
          DropdownButtonFormField<String>(initialValue: paymentMethod,
            decoration: const InputDecoration(labelText: 'Payment method'),
            items: const [DropdownMenuItem(value: 'cash', child: Text('Cash')),
              DropdownMenuItem(value: 'credit', child: Text('Customer credit'))],
            onChanged: (value) => setState(() => paymentMethod = value ?? 'cash')),
          if (paymentMethod == 'credit') ...[
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(initialValue: customerId,
              decoration: const InputDecoration(labelText: 'Customer'),
              items: [for (final customer in widget.customers)
                DropdownMenuItem(value: customer['id'].toString(),
                  child: Text(customer['name'].toString()))],
              onChanged: (value) => setState(() => customerId = value)),
            if (widget.customers.isEmpty) const Padding(
              padding: EdgeInsets.all(12), child: Text('Add a customer first from the Customers tab.',
                style: TextStyle(color: Palette.red))),
          ],
          const SizedBox(height: 12),
          TextField(controller: discount, onChanged: (_) => setState(() {}), keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(labelText: 'Discount (Rs)')),
          const SizedBox(height: 12),
        ])),
        const Divider(),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          const Text('Subtotal', style: TextStyle(color: Palette.muted)),
          Text(formatMoney(subtotal), style: const TextStyle(fontWeight: FontWeight.w700)),
        ]),
        const SizedBox(height: 6),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          const Text('Total', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 20)),
          Text(formatMoney((subtotal - (double.tryParse(discount.text) ?? 0)).clamp(0, double.infinity)),
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
        ]),
        const SizedBox(height: 12),
        SizedBox(width: double.infinity, child: ElevatedButton(
          onPressed: cart.isEmpty || saving ? null : save,
          child: Text(saving ? 'Processing...' : 'Confirm sale'))),
      ]),
    ),
  );
}

class CustomersPage extends StatefulWidget {
  const CustomersPage({super.key, required this.repo, required this.business,
    required this.onChanged});
  final BazaarData repo;
  final Map<String, dynamic> business;
  final VoidCallback onChanged;
  @override
  State<CustomersPage> createState() => _CustomersPageState();
}

class _CustomersPageState extends State<CustomersPage> {
  late Future<List<List<Map<String, dynamic>>>> future;
  String get id => widget.business['id'].toString();
  @override
  void initState() { super.initState(); load(); }
  void load() {
    future = Future.wait([widget.repo.customers(id), widget.repo.creditEntries(id)]);
  }
  void refresh() { setState(load); widget.onChanged(); }

  Future<void> addCustomer() async {
    final changed = await showModalBottomSheet<bool>(context: context,
      useSafeArea: true, isScrollControlled: true, backgroundColor: Palette.paper,
      builder: (context) => CustomerEditor(repo: widget.repo, shopId: id));
    if (changed == true && mounted) refresh();
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<List<List<Map<String, dynamic>>>>(
    future: future, builder: (context, snapshot) {
      if (!snapshot.hasData) return _futureState(snapshot, retry: refresh);
      final customers = snapshot.data![0], ledger = snapshot.data![1];
      return Padding(padding: const EdgeInsets.all(16), child: Column(children: [
        Row(children: [const Expanded(child: Text('Customers', style: TextStyle(
          fontWeight: FontWeight.w900, fontSize: 24))),
          FilledButton.icon(onPressed: addCustomer, icon: const Icon(Icons.person_add_alt),
            label: const Text('Add'))]),
        const SizedBox(height: 14),
        Expanded(child: customers.isEmpty ? EmptyState(title: 'Keep customers close',
          message: 'Add customers to track credit and record their payments.',
          icon: Icons.people_outline, action: ElevatedButton(
            onPressed: addCustomer, child: const Text('Add customer')))
          : ListView.builder(itemCount: customers.length, itemBuilder: (context, index) {
              final customer = customers[index];
              final entries = ledger.where((e) => e['customer_id'] == customer['id']).toList();
              final balance = creditBalance(entries.map((e) => CreditEvent(
                asMoney(e['amount']), e['kind'].toString())).toList());
              return Card(child: ListTile(
                leading: const CircleAvatar(child: Icon(Icons.person_outline)),
                title: Text(customer['name'].toString()),
                subtitle: Text('${customer['phone'] ?? 'No phone'} · Due ${formatMoney(balance)}'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () async {
                  final changed = await showModalBottomSheet<bool>(context: context,
                    isScrollControlled: true, useSafeArea: true,
                    backgroundColor: Palette.paper,
                    builder: (_) => CustomerLedger(repo: widget.repo, shopId: id,
                      customer: customer, entries: entries));
                  if (changed == true && mounted) refresh();
                },
              ));
            })),
      ]));
    },
  );
}

class CustomerEditor extends StatefulWidget {
  const CustomerEditor({super.key, required this.repo, required this.shopId});
  final BazaarData repo;
  final String shopId;
  @override
  State<CustomerEditor> createState() => _CustomerEditorState();
}

class _CustomerEditorState extends State<CustomerEditor> {
  final name = TextEditingController();
  final phone = TextEditingController();
  bool saving = false;
  @override
  void dispose() { name.dispose(); phone.dispose(); super.dispose(); }
  Future<void> save() async {
    if (name.text.trim().isEmpty || saving) {
      toast(context, 'Customer name is required.'); return;
    }
    setState(() => saving = true);
    try {
      await widget.repo.addCustomer(widget.shopId, name.text, phone.text);
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) toast(context, 'Could not add customer: $e');
    } finally { if (mounted) setState(() => saving = false); }
  }
  @override
  Widget build(BuildContext context) => SingleChildScrollView(padding: EdgeInsets.only(
    left: 20, right: 20, top: 24, bottom: MediaQuery.viewInsetsOf(context).bottom + 24),
    child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [const Text('Add customer', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900)),
        const SizedBox(height: 20),
        TextField(controller: name, textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.next, decoration: const InputDecoration(labelText: 'Full name')),
        const SizedBox(height: 12),
        TextField(controller: phone, keyboardType: TextInputType.phone,
          decoration: const InputDecoration(labelText: 'Phone (optional)')),
        const SizedBox(height: 18),
        ElevatedButton(onPressed: saving ? null : save,
          child: Text(saving ? 'Saving...' : 'Save customer'))]),
  );
}

class CustomerLedger extends StatefulWidget {
  const CustomerLedger({super.key, required this.repo, required this.shopId,
    required this.customer, required this.entries});
  final BazaarData repo;
  final String shopId;
  final Map<String, dynamic> customer;
  final List<Map<String, dynamic>> entries;
  @override
  State<CustomerLedger> createState() => _CustomerLedgerState();
}

class _CustomerLedgerState extends State<CustomerLedger> {
  final amount = TextEditingController();
  bool saving = false;
  @override
  void dispose() { amount.dispose(); super.dispose(); }

  double get balance => creditBalance(widget.entries.map((e) =>
    CreditEvent(asMoney(e['amount']), e['kind'].toString())).toList());

  Future<void> pay() async {
    final value = double.tryParse(amount.text);
    if (value == null || value <= 0 || value > balance) {
      toast(context, 'Enter a payment between 0 and the outstanding balance.'); return;
    }
    setState(() => saving = true);
    try {
      await widget.repo.recordPayment(widget.shopId, widget.customer['id'].toString(), value);
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) toast(context, 'Payment could not be saved: $e');
    } finally { if (mounted) setState(() => saving = false); }
  }

  @override
  Widget build(BuildContext context) => SizedBox(
    height: MediaQuery.sizeOf(context).height * .75,
    child: Padding(padding: EdgeInsets.only(left: 20, right: 20, top: 22,
      bottom: MediaQuery.viewInsetsOf(context).bottom + 22),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(widget.customer['name'].toString(),
          style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900)),
        const SizedBox(height: 8),
        Text('Outstanding: ${formatMoney(balance)}',
          style: const TextStyle(color: Palette.red, fontWeight: FontWeight.w800)),
        const SizedBox(height: 17),
        if (balance > 0) ...[
          TextField(controller: amount, keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(labelText: 'Payment amount (Rs)')),
          const SizedBox(height: 10),
          SizedBox(width: double.infinity, child: ElevatedButton(onPressed: saving ? null : pay,
            child: Text(saving ? 'Saving...' : 'Record payment'))),
          const SizedBox(height: 17),
        ],
        const SectionHeading('Credit history'),
        Expanded(child: widget.entries.isEmpty
          ? const EmptyState(title: 'No transactions', message: 'Credit sales and payments appear here.')
          : ListView.builder(itemCount: widget.entries.length,
              itemBuilder: (context, index) {
                final e = widget.entries[index];
                return ListTile(
                  leading: Icon(e['kind'] == 'charge' ? Icons.arrow_upward : Icons.arrow_downward,
                    color: e['kind'] == 'charge' ? Palette.red : Palette.green),
                  title: Text(e['kind'] == 'charge' ? 'Credit sale' : 'Payment received'),
                  subtitle: Text(_niceDate(e['created_at'])),
                  trailing: Text(formatMoney(asMoney(e['amount']))));
              })),
      ]),
    ),
  );
}

class MorePage extends StatelessWidget {
  const MorePage({super.key, required this.repo, required this.business,
    required this.onChanged});
  final BazaarData repo;
  final Map<String, dynamic> business;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) => ListView(padding: const EdgeInsets.all(18), children: [
    const SizedBox(height: 9),
    const Text('More for your business', style: TextStyle(
      fontSize: 24, fontWeight: FontWeight.w900, color: Palette.ink)),
    const SizedBox(height: 18),
    _MenuRow(Icons.event_available_outlined, 'Pickup requests',
      'Confirm, decline, and complete customer reservations',
      onTap: () => Navigator.push(context, MaterialPageRoute(
        builder: (_) => ReservationHistoryScreen(
          repo: repo, merchant: true, businessId: business['id'].toString(),
        ),
      )),
    ),
    _MenuRow(Icons.bar_chart_rounded, 'Business reports',
      'Sales totals and product performance', onTap: () => Navigator.push(context,
        MaterialPageRoute(builder: (_) => ReportsScreen(repo: repo, shopId: business['id'].toString())))),
    _MenuRow(Icons.question_answer_outlined, 'Yak Assistant',
      'Ask about real sales, stock, credit, and pickup requests',
      onTap: () => Navigator.push(context, MaterialPageRoute(
        builder: (_) => YakAssistantScreen(
          repo: repo,
          businessId: business['id'].toString(),
        ),
      )),
    ),
    _MenuRow(Icons.auto_awesome_outlined, 'Yak Assistant · AI model',
      'Natural-language explanations via the secure Dart server',
      onTap: () => Navigator.push(context, MaterialPageRoute(
        builder: (_) => YakModelAssistantScreen(
          businessId: business['id'].toString(),
        ),
      )),
    ),
    _MenuRow(Icons.auto_awesome_outlined, 'Smart insights',
      'Inventory and selling suggestions', onTap: () => Navigator.push(context,
        MaterialPageRoute(builder: (_) => InsightsScreen(repo: repo, shopId: business['id'].toString())))),
    _MenuRow(Icons.storefront_outlined, 'YakBazaar Market',
      'Browse publicly listed products', onTap: () => Navigator.push(context,
        MaterialPageRoute(builder: (_) => MarketplaceScreen(repo: repo)))),
    _MenuRow(Icons.settings_outlined, 'Shop settings',
      'Update your shop name and city', onTap: () async {
        final result = await Navigator.push<bool>(context, MaterialPageRoute(
          builder: (_) => ShopSettingsScreen(repo: repo, shop: business)));
        if (result == true) onChanged();
      }),
    const SizedBox(height: 24),
    const Card(child: Padding(padding: EdgeInsets.all(17), child: Column(
      crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('YakBazaar Business · Early Access', style: TextStyle(
          fontWeight: FontWeight.w900, color: Palette.ink)),
        SizedBox(height: 6),
        Text('Sales and stock are recorded in your own shop account. '
          'Model-backed explanations use the configured Dart API. Online payments are not offered; pickup requests need shop confirmation.',
          style: TextStyle(color: Palette.muted)),
      ]))),
    const SizedBox(height: 12),
    OutlinedButton.icon(onPressed: () async => Supabase.instance.client.auth.signOut(),
      icon: const Icon(Icons.logout), label: const Text('Sign out')),
  ]);
}

class _MenuRow extends StatelessWidget {
  const _MenuRow(this.icon, this.title, this.subtitle, {required this.onTap});
  final IconData icon;
  final String title, subtitle;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Card(child: ListTile(
    onTap: onTap,
    leading: CircleAvatar(backgroundColor: const Color(0xFFFFECE3),
      child: Icon(icon, color: Palette.red)),
    title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
    subtitle: Text(subtitle), trailing: const Icon(Icons.chevron_right),
  ));
}

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key, required this.repo, required this.shopId});
  final BazaarData repo;
  final String shopId;
  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  late Future<List<List<Map<String, dynamic>>>> future;
  @override
  void initState() {
    super.initState();
    future = Future.wait([widget.repo.sales(widget.shopId),
      widget.repo.products(widget.shopId)]);
  }
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Business reports')),
    body: FutureBuilder<List<List<Map<String, dynamic>>>>(future: future,
      builder: (context, snapshot) {
        if (!snapshot.hasData) return _futureState(snapshot, retry: () => setState(() {
          future = Future.wait([widget.repo.sales(widget.shopId), widget.repo.products(widget.shopId)]);
        }));
        final sales = snapshot.data![0], products = snapshot.data![1];
        final revenue = sales.fold<double>(0, (s, e) => s + asMoney(e['total']));
        final cash = sales.where((s) => s['payment_method'] == 'cash')
          .fold<double>(0, (sum, s) => sum + asMoney(s['total']));
        final stockValue = products.fold<double>(0, (s, p) =>
          s + asCount(p['stock']) * asMoney(p['cost']));
        final quantities = <String, int>{};
        for (final sale in sales) {
          for (final raw in (sale['sale_items'] as List<dynamic>? ?? [])) {
            final item = raw as Map<String, dynamic>;
            final name = item['product_name'].toString();
            quantities[name] = (quantities[name] ?? 0) + asCount(item['quantity']);
          }
        }
        final top = quantities.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
        final max = top.isEmpty ? 1 : top.first.value;
        return ListView(padding: const EdgeInsets.all(18), children: [
          const Text('How is your shop doing?', style: TextStyle(
            fontSize: 25, fontWeight: FontWeight.w900)),
          const SizedBox(height: 16),
          Wrap(spacing: 12, runSpacing: 12, children: [
            MetricTile('Total sales', formatMoney(revenue), Icons.trending_up),
            MetricTile('Cash sales', formatMoney(cash), Icons.payments_outlined),
            MetricTile('Sale records', '${sales.length}', Icons.receipt_long_outlined),
            MetricTile('Stock cost value', formatMoney(stockValue), Icons.inventory_2_outlined),
          ]),
          const SizedBox(height: 26), const SectionHeading('Most sold products'),
          if (top.isEmpty) const EmptyState(title: 'No data to report',
            message: 'Complete some sales to see product performance.'),
          for (final product in top.take(6)) Card(child: Padding(
            padding: const EdgeInsets.all(14), child: Column(children: [
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                Expanded(child: Text(product.key)), Text('${product.value} sold')]),
              const SizedBox(height: 9),
              LinearProgressIndicator(value: product.value / max, minHeight: 7,
                borderRadius: BorderRadius.circular(8)),
            ]))),
          const SizedBox(height: 18),
          const Text('Reports summarize up to the 300 most recent recorded sales.',
            style: TextStyle(color: Palette.muted, fontSize: 12)),
        ]);
      }),
  );
}

class InsightsScreen extends StatefulWidget {
  const InsightsScreen({super.key, required this.repo, required this.shopId});
  final BazaarData repo;
  final String shopId;
  @override
  State<InsightsScreen> createState() => _InsightsScreenState();
}

class _InsightsScreenState extends State<InsightsScreen> {
  late Future<List<List<Map<String, dynamic>>>> future;
  @override
  void initState() { super.initState();
    future = Future.wait([widget.repo.products(widget.shopId), widget.repo.sales(widget.shopId)]);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Smart insights')),
    body: FutureBuilder<List<List<Map<String, dynamic>>>>(future: future,
      builder: (context, snapshot) {
        if (!snapshot.hasData) return _futureState(snapshot, retry: () => setState(() {
          future = Future.wait([widget.repo.products(widget.shopId), widget.repo.sales(widget.shopId)]);
        }));
        final products = snapshot.data![0], sales = snapshot.data![1];
        final low = products.where((p) => isLowStock(asCount(p['stock']),
          asCount(p['min_stock']))).toList();
        final messages = <String>[
          if (low.isEmpty) 'Inventory check: no products are currently below their configured low-stock threshold.',
          for (final p in low.take(5))
            '${p['name']} has ${asCount(p['stock'])} units left. Consider restocking toward your target.',
          if (sales.isEmpty) 'Record a few sales to begin seeing which products move most frequently.',
          if (products.isEmpty) 'Your first step is to create your product catalog.',
        ];
        return ListView(padding: const EdgeInsets.all(18), children: [
          const Row(children: [Icon(Icons.auto_awesome, color: Palette.orange),
            SizedBox(width: 10), Expanded(child: Text('Actionable suggestions',
              style: TextStyle(fontWeight: FontWeight.w900, fontSize: 23)))]),
          const SizedBox(height: 12),
          const Text('Suggestions are generated from your real shop data with '
            'transparent inventory rules. No external AI model is connected yet.',
            style: TextStyle(color: Palette.muted)),
          const SizedBox(height: 18),
          for (final item in messages) Card(child: ListTile(
            leading: const Icon(Icons.lightbulb_outline, color: Palette.orange),
            title: Text(item))),
          const SizedBox(height: 12),
          const Card(child: ListTile(
            leading: Icon(Icons.lock_outline, color: Palette.muted),
            title: Text('AI Business Copilot — planned'),
            subtitle: Text('Future model-powered questions, controlled tool actions, '
              'receipt OCR and demand forecasting require a secure backend and evaluation.'),
          )),
        ]);
      }),
  );
}


class MarketplaceScreen extends StatefulWidget {
  const MarketplaceScreen({
    super.key,
    required this.repo,
    this.embedded = false,
    this.initialDemo = false,
  });
  final BazaarData repo;
  final bool initialDemo;

  /// When inside the signed-in customer shell, avoid two nested app bars.
  final bool embedded;
  @override
  State<MarketplaceScreen> createState() => _MarketplaceScreenState();
}

class _MarketplaceScreenState extends State<MarketplaceScreen> {
  Future<List<Map<String, dynamic>>>? future;
  late bool demo;
  final searchController = TextEditingController();
  String query = '';
  String category = 'All';

  @override
  void initState() {
    super.initState();
    demo = widget.initialDemo;
    if (!demo) load();
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  void load() {
    future = widget.repo.marketplace(search: query);
  }
  void search(String text) => setState(() {
    query = text.trim();
    category = 'All';
    if (!demo) load();
  });
  void refresh() => setState(load);

  void changeCatalog(bool showDemo) => setState(() {
    demo = showDemo;
    query = '';
    category = 'All';
    searchController.clear();
    if (!demo) load();
  });

  void _reservations() {
    if (Supabase.instance.client.auth.currentUser == null) {
      toast(context, 'Sign in to view your reservations.');
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) =>
            ReservationHistoryScreen(repo: widget.repo, merchant: false),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: widget.embedded
        ? null
        : AppBar(
            title: const Text('YakBazaar Market'),
            actions: [
              IconButton(
                onPressed: demo ? null : refresh,
                tooltip: 'Refresh listings',
                icon: const Icon(Icons.refresh_outlined),
              ),
              IconButton(
                onPressed: _reservations,
                tooltip: 'My reservations',
                icon: const Icon(Icons.event_note_outlined),
              ),
            ],
          ),
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1220),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: _CatalogButton(
                            label: 'Local shops',
                            icon: Icons.storefront_outlined,
                            selected: !demo,
                            onPressed: () => changeCatalog(false),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _CatalogButton(
                            label: 'Demo catalog',
                            icon: Icons.collections_outlined,
                            selected: demo,
                            onPressed: () => changeCatalog(true),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: searchController,
                      textInputAction: TextInputAction.search,
                      onSubmitted: search,
                      decoration: InputDecoration(
                        hintText: demo
                            ? 'Search demo products'
                            : 'Search local products',
                        prefixIcon: const Icon(Icons.search),
                        suffixIcon: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (query.isNotEmpty)
                              IconButton(
                                tooltip: 'Clear search',
                                onPressed: () {
                                  searchController.clear();
                                  search('');
                                },
                                icon: const Icon(Icons.clear),
                              ),
                            IconButton(
                              tooltip: 'Search products',
                              onPressed: () => search(searchController.text),
                              icon: const Icon(Icons.arrow_forward),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: demo
                    ? _catalog(demoCatalog)
                    : FutureBuilder<List<Map<String, dynamic>>>(
                        future: future,
                        builder: (context, snapshot) {
                          if (snapshot.hasError)
                            return EmptyState(
                              title: 'Could not load local listings',
                              message: 'Check your connection and try again.',
                              icon: Icons.wifi_off_outlined,
                              action: FilledButton(
                                onPressed: refresh,
                                child: const Text('Try again'),
                              ),
                            );
                          if (!snapshot.hasData) {
                            return const Center(
                              child: CircularProgressIndicator(),
                            );
                          }
                          return RefreshIndicator(
                            onRefresh: () async {
                              refresh();
                              try {
                                await future;
                              } catch (_) {
                                // FutureBuilder shows the retry state.
                              }
                            },
                            child: _catalog(snapshot.data!),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    ),
  );

  Widget _catalog(List<Map<String, dynamic>> items) {
    final term = query.toLowerCase();
    final all = demo && term.isNotEmpty
        ? items
              .where(
                (item) => ['name', 'category', 'shop_name'].any(
                  (key) => item[key].toString().toLowerCase().contains(term),
                ),
              )
              .toList()
        : items;
    final categories = <String>{
      for (final item in all)
        if ((item['category']?.toString() ?? '').trim().isNotEmpty)
          item['category'].toString().trim(),
    }.toList()..sort();
    final shown = category == 'All'
        ? all
        : all
              .where((p) => p['category']?.toString().trim() == category)
              .toList();
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                query.isEmpty
                    ? (demo
                          ? 'Explore the demo catalog'
                          : 'Shop the neighborhood')
                    : 'Results for “$query”',
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  color: Palette.ink,
                ),
              ),
            ),
            if (!demo && widget.embedded)
              IconButton(
                tooltip: 'My reservations',
                onPressed: _reservations,
                icon: const Icon(Icons.event_available_outlined),
              ),
          ],
        ),
        if (demo)
          const Text(
            'Sample shops, photos and prices. Demo products are for browsing.',
            style: TextStyle(color: Palette.muted, height: 1.4),
          ),
        const SizedBox(height: 6),
        Text(
          '${shown.length} ${shown.length == 1 ? 'product' : 'products'}',
          style: const TextStyle(fontSize: 12, color: Palette.muted),
        ),
        if (categories.isNotEmpty) ...[
          const SizedBox(height: 14),
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                for (final option in ['All', ...categories])
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(option),
                      selected: category == option,
                      onSelected: (_) => setState(() => category = option),
                    ),
                  ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 12),
        if (shown.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 32),
            child: EmptyState(
              title: 'No listings found',
              message: demo
                  ? 'Try a different product name or category.'
                  : 'Try another search or check back for new listings.',
              icon: Icons.storefront_outlined,
            ),
          )
        else
          LayoutBuilder(
            builder: (context, constraints) {
              final count = constraints.maxWidth >= 950
                  ? 4
                  : constraints.maxWidth >= 650
                  ? 3
                  : constraints.maxWidth >= 310
                  ? 2
                  : 1;
              const gap = 12.0;
              final cardWidth =
                  (constraints.maxWidth - gap * (count - 1)) / count;
              return Wrap(
                spacing: gap,
                runSpacing: 12,
                children: [
                  for (final listing in shown)
                    SizedBox(
                      width: cardWidth,
                      child: _MarketplaceListingCard(
                        listing: listing,
                        demo: demo,
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => PublicListingDetailsScreen(
                              listing: listing,
                              demo: demo,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        const SizedBox(height: 20),
        if (!demo)
          const Text(
            'Request pickup from a shop. Reservations require shop confirmation; '
            'payment is made to the shop when you collect your order.',
            style: TextStyle(fontSize: 12, color: Palette.muted, height: 1.5),
            textAlign: TextAlign.center,
          ),
      ],
    );
  }
}

class _CatalogButton extends StatelessWidget {
  const _CatalogButton({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onPressed,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Semantics(
    selected: selected,
    child: selected
        ? FilledButton.icon(
            onPressed: onPressed,
            icon: Icon(icon),
            label: Text(label),
          )
        : OutlinedButton.icon(
            onPressed: onPressed,
            icon: Icon(icon),
            label: Text(label),
          ),
  );
}

Widget _listingPhoto(
  Map<String, dynamic> listing, {
  required bool demo,
  required double radius,
  BoxFit fit = BoxFit.cover,
}) {
  if (!demo) {
    return ProductPhoto(
      url: listing['image_url']?.toString(),
      borderRadius: radius,
      fit: fit,
    );
  }
  return ClipRRect(
    borderRadius: BorderRadius.circular(radius),
    child: Image.asset(
      listing['image_asset'] as String,
      fit: fit,
      semanticLabel: 'Illustrative photo of ${listing['name']}',
    ),
  );
}

class _MarketplaceListingCard extends StatelessWidget {
  const _MarketplaceListingCard({
    required this.listing,
    required this.onTap,
    required this.demo,
  });
  final bool demo;
  final Map<String, dynamic> listing;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Card(
    margin: EdgeInsets.zero,
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AspectRatio(
            aspectRatio: 1.15,
            child: _listingPhoto(listing, demo: demo, radius: 0),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 11, 12, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  listing['category']?.toString() ?? 'General',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Palette.red,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  listing['name']?.toString() ?? 'Product',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Palette.ink,
                    fontWeight: FontWeight.w900,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  formatMoney(asMoney(listing['price'])),
                  style: const TextStyle(
                    color: Palette.green,
                    fontWeight: FontWeight.w900,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  '${listing['shop_name'] ?? 'Local shop'} · ${listing['city'] ?? ''}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Palette.muted, fontSize: 11),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

/// Shows published shop products and read-only demo product previews.
class PublicListingDetailsScreen extends StatelessWidget {
  const PublicListingDetailsScreen({
    super.key,
    required this.listing,
    this.demo = false,
  });
  final bool demo;
  final Map<String, dynamic> listing;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Product details')),
    bottomNavigationBar: demo
        ? null
        : SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 9, 20, 12),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  icon: const Icon(Icons.event_available_outlined),
                  label: const Text('Request pickup reservation'),
                  onPressed: () async {
                    final client = Supabase.instance.client;
                    if (client.auth.currentUser == null) {
                      toast(context, 'Sign in first to reserve a product.');
                      return;
                    }
                    final sent = await showModalBottomSheet<bool>(
                      context: context,
                      isScrollControlled: true,
                      useSafeArea: true,
                      backgroundColor: Colors.white,
                      builder: (_) => ReservationRequestSheet(
                        repo: BazaarData(client),
                        listing: listing,
                      ),
                    );
                    if (sent == true && context.mounted) {
                      toast(
                        context,
                        'Request sent. The shop must confirm it before pickup.',
                      );
                    }
                  },
                ),
              ),
            ),
          ),
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1040),
          child: LayoutBuilder(builder: (context, bounds) {
            final wide = bounds.maxWidth >= 760;
            final photo = AspectRatio(
              aspectRatio: 1,
              child: _listingPhoto(listing, demo: demo, radius: 20, fit: BoxFit.contain),
            );
            final details = Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
              if (demo) ...[
                const SizedBox(height: 14),
                const Text(
                  'Demo product · Sample price · Pickup unavailable',
                  style: TextStyle(color: Palette.muted),
                ),
              ],
              const SizedBox(height: 22),
              Text(
                listing['category']?.toString() ?? 'Local product',
                style: const TextStyle(
                  color: Palette.red,
                  fontWeight: FontWeight.w800,
                  fontSize: 12,
                  letterSpacing: .6,
                ),
              ),
              const SizedBox(height: 7),
              Text(
                listing['name']?.toString() ?? 'Product',
                style: const TextStyle(
                  color: Palette.ink,
                  fontSize: 30,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                formatMoney(asMoney(listing['price'])),
                style: const TextStyle(
                  color: Palette.green,
                  fontWeight: FontWeight.w900,
                  fontSize: 27,
                ),
              ),
              if ((listing['description']?.toString() ?? '')
                  .trim()
                  .isNotEmpty) ...[
                const SizedBox(height: 14),
                Text(
                  listing['description'].toString(),
                  style: const TextStyle(color: Palette.muted, height: 1.5),
                ),
              ],
              const SizedBox(height: 22),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    children: [
                      ListTile(
                        leading: const Icon(
                          Icons.storefront_outlined,
                          color: Palette.green,
                        ),
                        title: Text(
                          listing['shop_name']?.toString() ?? 'Shop',
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                        subtitle: Text(
                          demo ? 'Sample shop' : 'Published by this shop',
                        ),
                      ),
                      const Divider(height: 1),
                      ListTile(
                        leading: const Icon(
                          Icons.location_on_outlined,
                          color: Palette.green,
                        ),
                        title: Text(
                          listing['city']?.toString() ?? 'City not specified',
                        ),
                        subtitle: Text(
                          demo ? 'Sample location' : 'Pickup city',
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 18),
              if (!demo)
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(18),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(Icons.info_outline, color: Palette.green),
                        SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'A request is not a confirmed order. The shop will verify '
                            'availability. Pay cash only when you collect the item; '
                            'YakBazaar does not process online payments.',
                            style: TextStyle(color: Palette.ink, height: 1.5),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              const SizedBox(height: 12),
              const SizedBox(height: 8),
              if (!demo)
                Center(
                  child: TextButton.icon(
                    onPressed: () {
                      if (Supabase.instance.client.auth.currentUser == null) {
                        toast(context, 'Sign in to view your reservations.');
                        return;
                      }
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => ReservationHistoryScreen(
                            repo: BazaarData(Supabase.instance.client),
                            merchant: false,
                          ),
                        ),
                      );
                    },
                    icon: const Icon(Icons.history),
                    label: const Text('My reservations'),
                  ),
                ),
              ],
            );
            return ListView(
              padding: const EdgeInsets.all(20),
              children: [
                if (wide)
                  Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Expanded(child: photo),
                    const SizedBox(width: 32),
                    Expanded(child: details),
                  ])
                else ...[photo, details],
              ],
            );
          }),
        ),
      ),
    ),
  );
}

class ShopSettingsScreen extends StatefulWidget {
  const ShopSettingsScreen({super.key, required this.repo, required this.shop});
  final BazaarData repo;
  final Map<String, dynamic> shop;
  @override
  State<ShopSettingsScreen> createState() => _ShopSettingsScreenState();
}

class _ShopSettingsScreenState extends State<ShopSettingsScreen> {
  late final TextEditingController name, city, phone;
  bool saving = false;
  @override
  void initState() {
    super.initState();
    name = TextEditingController(text: widget.shop['name']?.toString());
    city = TextEditingController(text: widget.shop['city']?.toString());
    phone = TextEditingController(text: widget.shop['phone']?.toString());
  }
  @override
  void dispose() { name.dispose(); city.dispose(); phone.dispose(); super.dispose(); }
  Future<void> save() async {
    if (name.text.trim().length < 2 || city.text.trim().isEmpty || saving) {
      toast(context, 'Enter a valid shop name and city.'); return;
    }
    setState(() => saving = true);
    try {
      await widget.repo.updateBusiness(widget.shop['id'].toString(),
        name: name.text, city: city.text, phone: phone.text);
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) toast(context, 'Could not update shop: $e');
    } finally { if (mounted) setState(() => saving = false); }
  }
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Shop settings')),
    body: ListView(padding: const EdgeInsets.all(20), children: [
      const BrandMark(size: 58), const SizedBox(height: 20),
      TextField(controller: name, decoration: const InputDecoration(labelText: 'Shop name')),
      const SizedBox(height: 14),
      TextField(controller: city, decoration: const InputDecoration(labelText: 'City')),
      const SizedBox(height: 14),
      TextField(controller: phone, keyboardType: TextInputType.phone,
        decoration: const InputDecoration(labelText: 'Phone')),
      const SizedBox(height: 18),
      ElevatedButton(onPressed: saving ? null : save,
        child: Text(saving ? 'Saving...' : 'Save changes')),
    ]),
  );
}
