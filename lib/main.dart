import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

const _ink = Color(0xFF211E1A);
const _gold = Color(0xFFB8945A);
const _cream = Color(0xFFF8F5F0);
const _muted = Color(0xFF817C74);
const _supabaseUrl = String.fromEnvironment(
  'SUPABASE_URL',
  defaultValue: 'https://ggznhxnsfngzswxztnkk.supabase.co',
);
const _supabaseAnonKey = String.fromEnvironment(
  'SUPABASE_ANON_KEY',
  defaultValue: 'sb_publishable_jogr_yVYxPcFD6gvmEz2fQ_iCmumPdJ',
);
const _whatsAppNumber = String.fromEnvironment('WHATSAPP_NUMBER', defaultValue: '233550571248');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(url: _supabaseUrl, publishableKey: _supabaseAnonKey);
  runApp(const PriscyApp());
}

final _supabase = Supabase.instance.client;

class ProductVariant {
  const ProductVariant({
    required this.id,
    required this.size,
    required this.colour,
    required this.stock,
    this.priceOverride,
  });
  final String id;
  final String size;
  final String colour;
  final int stock;
  final double? priceOverride;

  factory ProductVariant.fromMap(Map<String, dynamic> map) => ProductVariant(
        id: map['id'].toString(),
        size: map['size'].toString(),
        colour: map['colour'].toString(),
        stock: ((map['stock_qty'] as num?)?.toInt() ?? 0) -
            ((map['reserved_qty'] as num?)?.toInt() ?? 0),
        priceOverride: (map['price_override'] as num?)?.toDouble(),
      );
}

class SandalProduct {
  const SandalProduct({
    required this.id,
    required this.name,
    required this.category,
    required this.price,
    required this.description,
    required this.image,
    required this.variants,
    this.featured = false,
  });
  final String id;
  final String name;
  final String category;
  final double price;
  final String description;
  final String image;
  final List<ProductVariant> variants;
  final bool featured;

  factory SandalProduct.fromMap(Map<String, dynamic> map,
          {required List<ProductVariant> variants, required String image}) =>
      SandalProduct(
        id: map['id'].toString(),
        name: map['name'] as String,
        category: map['audience'].toString(),
        price: (map['base_price'] as num).toDouble(),
        description: (map['description'] ?? '') as String,
        image: image,
        variants: variants,
        featured: map['is_featured'] == true,
      );
}

class DeliveryZone {
  const DeliveryZone({required this.region, required this.city, required this.fee});
  final String region;
  final String city;
  final double fee;
  factory DeliveryZone.fromMap(Map<String, dynamic> map) => DeliveryZone(
        region: map['region'] as String,
        city: (map['city'] ?? '') as String,
        fee: (map['fee'] as num).toDouble(),
      );
}

class PriscyApp extends StatelessWidget {
  const PriscyApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Priscy Luxury Sandals',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          useMaterial3: true,
          scaffoldBackgroundColor: Colors.white,
          colorScheme: ColorScheme.fromSeed(seedColor: _gold, primary: _ink),
          fontFamily: 'Arial',
          appBarTheme: const AppBarTheme(backgroundColor: Colors.white, foregroundColor: _ink, elevation: 0),
          inputDecorationTheme: InputDecorationTheme(
            filled: true,
            fillColor: Colors.white,
            border: const OutlineInputBorder(borderRadius: BorderRadius.zero),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.zero, borderSide: BorderSide(color: Colors.grey.shade300)),
            focusedBorder: const OutlineInputBorder(borderRadius: BorderRadius.zero, borderSide: BorderSide(color: _gold)),
          ),
        ),
        home: const Storefront(),
      );
}

class Storefront extends StatefulWidget {
  const Storefront({super.key});
  @override
  State<Storefront> createState() => _StorefrontState();
}

class _StorefrontState extends State<Storefront> {
  int page = 0;
  String category = 'all';
  String query = '';
  List<SandalProduct> products = [];
  bool loading = true;
  String? loadError;
  String heroImage = 'https://images.unsplash.com/photo-1543163521-1bf539c55dd2?auto=format&fit=crop&w=2000&q=85';
  String heroHeadline = 'Elegance in Every Step.';
  String heroSubheadline = 'Thoughtfully crafted sandals for the moments that make life beautiful.';

  @override
  void initState() {
    super.initState();
    _loadProducts();
  }

  Future<void> _loadProducts() async {
    setState(() {
      loading = true;
      loadError = null;
    });
    try {
      final settingsRows = await _supabase.from('site_settings').select('key,value').inFilter('key', ['hero', 'general']);
      for (final setting in settingsRows) {
        final value = Map<String, dynamic>.from(setting['value'] as Map);
        if (setting['key'] == 'hero') {
          heroHeadline = (value['headline'] ?? heroHeadline).toString();
          heroSubheadline = (value['subheadline'] ?? heroSubheadline).toString();
          heroImage = (value['banner_url'] ?? heroImage).toString();
        }
      }
      final rows = await _supabase
          .from('products')
          .select('id,name,audience,base_price,description,is_featured,created_at')
          .eq('is_active', true)
          .inFilter('audience', ['women', 'men', 'unisex'])
          .order('is_featured', ascending: false)
          .order('created_at', ascending: false);
      final ids = rows.map((row) => row['id'].toString()).toList();
      if (ids.isEmpty) {
        if (mounted) setState(() => products = []);
        return;
      }
      final imageRows = await _supabase
          .from('product_images')
          .select('product_id,url,sort_order')
          .inFilter('product_id', ids)
          .order('sort_order');
      final variantRows = await _supabase
          .from('product_variants')
          .select('id,product_id,size,colour,price_override,stock_qty,reserved_qty')
          .inFilter('product_id', ids)
          .gt('stock_qty', 0);
      final images = <String, String>{};
      for (final image in imageRows) {
        images.putIfAbsent(image['product_id'].toString(), () => image['url'].toString());
      }
      final variants = <String, List<ProductVariant>>{};
      for (final variant in variantRows) {
        final item = ProductVariant.fromMap(variant);
        if (item.stock > 0) {
          variants.putIfAbsent(variant['product_id'].toString(), () => []).add(item);
        }
      }
      final loaded = rows
          .map((row) => SandalProduct.fromMap(
                row,
                image: images[row['id'].toString()] ?? '',
                variants: variants[row['id'].toString()] ?? const [],
              ))
          .where((product) => product.variants.isNotEmpty)
          .toList();
      if (mounted) setState(() => products = loaded);
    } catch (error) {
      if (mounted) setState(() => loadError = 'Could not load products from Supabase. $error');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: Column(children: [
            Container(
              width: double.infinity,
              color: _ink,
              padding: const EdgeInsets.symmetric(vertical: 9),
              child: const Text('PRISCY LUXURY SANDALS  ·  ACCRA, GHANA', textAlign: TextAlign.center,
                  style: TextStyle(color: Color(0xFFF3EEE8), fontSize: 10, letterSpacing: 1.5)),
            ),
            _header(),
            Expanded(child: page == 0 ? _home() : page == 1 ? _shop() : page == 2 ? const AdminLoginScreen() : _shop()),
          ]),
        ),
      );

  Widget _header() => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 15),
        child: Row(children: [
          InkWell(
            onTap: () => setState(() => page = 0),
            child: const Column(children: [
              Text('PRISCY', style: TextStyle(fontFamily: 'Georgia', fontSize: 24, letterSpacing: 3)),
              Text('LUXURY SANDALS', style: TextStyle(fontSize: 8, letterSpacing: 3)),
            ]),
          ),
          const Spacer(),
          if (MediaQuery.sizeOf(context).width > 640) ...[
            TextButton(onPressed: () => setState(() => page = 0), child: const Text('HOME')),
            TextButton(onPressed: () => setState(() { category = 'all'; page = 1; }), child: const Text('SHOP')),
            TextButton(onPressed: () => setState(() { category = 'men'; page = 1; }), child: const Text('MEN')),
            TextButton(onPressed: () => setState(() { category = 'women'; page = 1; }), child: const Text('WOMEN')),
            TextButton(onPressed: () => setState(() => page = 2), child: const Text('ADMIN')),
          ] else
            PopupMenuButton<String>(
              onSelected: (value) => setState(() {
                if (value == 'admin') { page = 2; } else if (value == 'home') { page = 0; } else { page = 1; category = value; }
              }),
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'home', child: Text('Home')),
                PopupMenuItem(value: 'all', child: Text('Shop all')),
                PopupMenuItem(value: 'men', child: Text('Men')),
                PopupMenuItem(value: 'women', child: Text('Women')),
                PopupMenuItem(value: 'admin', child: Text('Admin login')),
              ],
            ),
          IconButton(onPressed: () => setState(() { category = 'all'; page = 1; }), icon: const Icon(Icons.shopping_bag_outlined)),
        ]),
      );

  Widget _home() {
    final width = MediaQuery.sizeOf(context).width;
    final featured = products.where((item) => item.featured).take(4).toList();
    return ListView(children: [
      Container(
        height: width < 600 ? 460 : 590,
        decoration: BoxDecoration(image: DecorationImage(
            image: NetworkImage(heroImage), fit: BoxFit.cover)),
        child: Container(
          color: _ink.withValues(alpha: .38),
          padding: EdgeInsets.symmetric(horizontal: width < 600 ? 26 : width * .11, vertical: 70),
          alignment: Alignment.centerLeft,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [
              const Text('MADE FOR THE WAY YOU MOVE', style: TextStyle(color: Colors.white, letterSpacing: 2, fontSize: 10)),
              const SizedBox(height: 18),
              Text(heroHeadline, style: const TextStyle(fontFamily: 'Georgia', height: 1.08, fontSize: 55, color: Colors.white)),
              const SizedBox(height: 15),
              Text(heroSubheadline, style: const TextStyle(color: Colors.white, height: 1.6)),
              const SizedBox(height: 25),
              Wrap(spacing: 10, children: [
                _button('SHOP MEN', () => setState(() { category = 'men'; page = 1; })),
                _button('SHOP WOMEN', () => setState(() { category = 'women'; page = 1; }), outlined: true),
              ]),
            ]),
          ),
        ),
      ),
      _sectionTitle('FIND YOUR FIT', 'Shop the collection', 'VIEW ALL', () => setState(() { category = 'all'; page = 1; })),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Wrap(spacing: 14, runSpacing: 14, children: [
          _categoryCard('Women’s Collection', 'EFFORTLESSLY ELEGANT', 'women'),
          _categoryCard('Men’s Collection', 'CRAFTED WITH PURPOSE', 'men'),
        ]),
      ),
      _sectionTitle('A FEW FAVOURITES', 'The Priscy edit', 'SHOP ALL', () => setState(() { category = 'all'; page = 1; })),
      if (loading) const Center(child: Padding(padding: EdgeInsets.all(30), child: CircularProgressIndicator()))
      else if (loadError != null) _errorMessage(loadError!, _loadProducts)
      else if (featured.isEmpty) const Padding(padding: EdgeInsets.all(26), child: Text('No featured sandals are available right now.', textAlign: TextAlign.center))
      else _productGrid(featured),
      Container(color: _cream, padding: const EdgeInsets.all(42), child: const Column(children: [
        Text('THE PRISCY PROMISE', style: TextStyle(color: _gold, letterSpacing: 2, fontSize: 10)),
        SizedBox(height: 12),
        Text('Made to move with you.', textAlign: TextAlign.center, style: TextStyle(fontFamily: 'Georgia', fontSize: 36)),
        SizedBox(height: 8),
        Text('Considered design, lasting comfort and the quiet confidence of Ghanaian style.', textAlign: TextAlign.center, style: TextStyle(color: _muted)),
      ])),
      Container(color: _ink, padding: const EdgeInsets.all(28), child: const Text(
          'PRISCY  ·  LUXURY SANDALS\n\nAccra, Ghana  ·  WhatsApp ordering available\n© 2026 Priscy Luxury Sandals',
          textAlign: TextAlign.center, style: TextStyle(color: Colors.white70, height: 1.8, fontSize: 12))),
    ]);
  }

  Widget _errorMessage(String message, VoidCallback retry) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(children: [Text(message, textAlign: TextAlign.center), TextButton(onPressed: retry, child: const Text('RETRY'))]),
      );

  Widget _sectionTitle(String eyebrow, String title, String action, VoidCallback onTap) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 42, 24, 20),
        child: Row(children: [
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(eyebrow, style: const TextStyle(color: _gold, fontSize: 10, letterSpacing: 2)),
            const SizedBox(height: 7),
            Text(title, style: const TextStyle(fontFamily: 'Georgia', fontSize: 29)),
          ])),
          TextButton(onPressed: onTap, child: Text(action, style: const TextStyle(fontSize: 10, letterSpacing: 1))),
        ]),
      );

  Widget _categoryCard(String name, String eyebrow, String value) {
    final width = MediaQuery.sizeOf(context).width;
    return InkWell(
      onTap: () => setState(() { category = value; page = 1; }),
      child: Container(
        width: width > 800 ? (width - 70) / 2 : width - 48,
        height: 240,
        decoration: const BoxDecoration(color: _cream, image: DecorationImage(
            image: NetworkImage('https://images.unsplash.com/photo-1539109136881-3be0616acf4b?auto=format&fit=crop&w=1000&q=80'), fit: BoxFit.cover)),
        alignment: Alignment.bottomLeft,
        padding: const EdgeInsets.all(20),
        child: Text('$eyebrow\n$name  →', style: const TextStyle(color: Colors.white, height: 2, fontFamily: 'Georgia', fontSize: 22)),
      ),
    );
  }

  Widget _productGrid(List<SandalProduct> items) {
    final width = MediaQuery.sizeOf(context).width;
    final count = width < 600 ? 2 : width < 1000 ? 3 : 4;
    final cardWidth = (width - (count + 1) * 18) / count;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18),
      child: Wrap(spacing: 12, runSpacing: 20, children: items.map((product) => SizedBox(
        width: cardWidth,
        child: InkWell(onTap: () => _showProduct(product), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          AspectRatio(aspectRatio: .82, child: product.image.isEmpty
              ? Container(color: _cream, child: const Icon(Icons.spa_outlined, size: 42, color: _gold))
              : Image.network(product.image, fit: BoxFit.cover, errorBuilder: (_, __, ___) => Container(color: _cream, child: const Icon(Icons.spa_outlined, size: 42, color: _gold)))),
          const SizedBox(height: 9),
          Text(product.name, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontFamily: 'Georgia', fontSize: 16)),
          Text('GH₵ ${product.price.toStringAsFixed(2)}', style: const TextStyle(fontSize: 13)),
          Text('${product.variants.length} in-stock options', style: const TextStyle(color: _muted, fontSize: 10)),
        ])),
      )).toList()),
    );
  }

  Widget _shop() {
    final visible = products.where((product) {
      final categoryMatches = category == 'all' || product.category == category || product.category == 'unisex';
      return categoryMatches && product.name.toLowerCase().contains(query.toLowerCase());
    }).toList();
    return Column(children: [
      Padding(padding: const EdgeInsets.all(22), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('THE FULL COLLECTION', style: TextStyle(color: _gold, fontSize: 10, letterSpacing: 2)),
        const SizedBox(height: 8),
        const Text('Shop all sandals', style: TextStyle(fontFamily: 'Georgia', fontSize: 32)),
        const SizedBox(height: 16),
        TextField(decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Search sandals...'), onChanged: (value) => setState(() => query = value)),
        const SizedBox(height: 12),
        Wrap(spacing: 8, children: ['all', 'women', 'men'].map((value) => ChoiceChip(
          label: Text(value == 'all' ? 'All sandals' : '${value[0].toUpperCase()}${value.substring(1)}’s'),
          selected: category == value,
          onSelected: (_) => setState(() => category = value),
        )).toList()),
      ])),
      Expanded(child: loading
          ? const Center(child: CircularProgressIndicator())
          : loadError != null
              ? _errorMessage(loadError!, _loadProducts)
              : visible.isEmpty
                  ? const Center(child: Text('No products found. Try another search.'))
                  : SingleChildScrollView(child: _productGrid(visible))),
    ]);
  }

  Widget _button(String text, VoidCallback onTap, {bool outlined = false}) => OutlinedButton(
        onPressed: onTap,
        style: OutlinedButton.styleFrom(
          backgroundColor: outlined ? Colors.transparent : _ink,
          foregroundColor: Colors.white,
          side: BorderSide(color: outlined ? Colors.white : _ink),
          shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 17),
        ),
        child: Text(text, style: const TextStyle(fontSize: 10, letterSpacing: 1.3)),
      );

  void _showProduct(SandalProduct product) => showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        builder: (sheetContext) => ProductSheet(product: product, onOrder: (variant, quantity) {
          Navigator.pop(sheetContext);
          Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => CheckoutScreen(product: product, variant: variant, quantity: quantity)));
        }),
      );
}

class ProductSheet extends StatefulWidget {
  const ProductSheet({super.key, required this.product, required this.onOrder});
  final SandalProduct product;
  final void Function(ProductVariant variant, int quantity) onOrder;
  @override
  State<ProductSheet> createState() => _ProductSheetState();
}

class _ProductSheetState extends State<ProductSheet> {
  ProductVariant? selected;
  int quantity = 1;
  @override
  void initState() { super.initState(); if (widget.product.variants.isNotEmpty) selected = widget.product.variants.first; }
  @override
  Widget build(BuildContext context) => SafeArea(child: Padding(
    padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
    child: SingleChildScrollView(padding: const EdgeInsets.all(22), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      if (widget.product.image.isNotEmpty) Image.network(widget.product.image, height: 260, width: double.infinity, fit: BoxFit.cover),
      const SizedBox(height: 17),
      Text(widget.product.name, style: const TextStyle(fontFamily: 'Georgia', fontSize: 26)),
      Text('GH₵ ${(selected?.priceOverride ?? widget.product.price).toStringAsFixed(2)}', style: const TextStyle(fontSize: 17)),
      const SizedBox(height: 10),
      Text(widget.product.description, style: const TextStyle(color: _muted, height: 1.5)),
      const SizedBox(height: 16),
      const Text('COLOUR'),
      Wrap(spacing: 7, children: widget.product.variants.map((variant) => variant.colour).toSet().map((colour) => ChoiceChip(
        label: Text(colour), selected: selected?.colour == colour,
        onSelected: (_) => setState(() { selected = widget.product.variants.firstWhere((item) => item.colour == colour && item.size == selected?.size, orElse: () => widget.product.variants.firstWhere((item) => item.colour == colour)); quantity = 1; }),
      )).toList()),
      const SizedBox(height: 10),
      const Text('SIZE'),
      Wrap(spacing: 6, children: widget.product.variants.where((v) => v.colour == selected?.colour).map((variant) => ChoiceChip(
        label: Text(variant.size), selected: selected?.id == variant.id,
        onSelected: (_) => setState(() { selected = variant; quantity = 1; }),
      )).toList()),
      if (selected != null) Text('Available: ${selected!.stock}', style: const TextStyle(color: _muted, fontSize: 12)),
      Row(children: [
        IconButton(onPressed: () => setState(() => quantity = (quantity - 1).clamp(1, 20).toInt()), icon: const Icon(Icons.remove)),
        Text('$quantity'),
        IconButton(onPressed: selected == null || quantity >= selected!.stock ? null : () => setState(() => quantity++), icon: const Icon(Icons.add)),
        const Spacer(),
        FilledButton(
          onPressed: selected == null || selected!.stock < 1 ? null : () => widget.onOrder(selected!, quantity),
          style: FilledButton.styleFrom(backgroundColor: _ink, shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero)),
          child: const Text('CONTINUE TO ORDER'),
        ),
      ]),
    ])),
  ));
}

class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key, required this.product, required this.variant, required this.quantity});
  final SandalProduct product;
  final ProductVariant variant;
  final int quantity;
  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final form = GlobalKey<FormState>();
  final name = TextEditingController();
  final phone = TextEditingController();
  final whatsapp = TextEditingController();
  final address = TextEditingController();
  final city = TextEditingController();
  String fulfilment = 'delivery';
  bool sending = false;
  String error = '';
  List<DeliveryZone> zones = [];
  DeliveryZone? zone;
  @override
  void initState() { super.initState(); _loadZones(); }
  Future<void> _loadZones() async {
    try {
      final rows = await _supabase.from('delivery_zones').select('region,city,fee').eq('is_active', true).order('region');
      if (mounted) setState(() { zones = rows.map((row) => DeliveryZone.fromMap(row)).toList(); if (zones.isNotEmpty) zone = zones.first; });
    } catch (_) { if (mounted) setState(() => error = 'Unable to load delivery options. Choose pickup or retry later.'); }
  }
  @override
  void dispose() { name.dispose(); phone.dispose(); whatsapp.dispose(); address.dispose(); city.dispose(); super.dispose(); }

  Future<void> placeOrder() async {
    if (!(form.currentState?.validate() ?? false)) return;
    if (fulfilment == 'delivery' && zone == null) { setState(() => error = 'No delivery zones are currently available.'); return; }
    setState(() { sending = true; error = ''; });
    try {
      final payload = await _supabase.rpc('create_flutter_order', params: {
        'p_items': [{'variant_id': widget.variant.id, 'quantity': widget.quantity}],
        'p_customer_name': name.text.trim(),
        'p_customer_phone': phone.text.trim(),
        'p_customer_whatsapp': whatsapp.text.trim().isEmpty ? phone.text.trim() : whatsapp.text.trim(),
        'p_delivery_method': fulfilment,
        'p_region': fulfilment == 'delivery' ? zone?.region : null,
        'p_city': fulfilment == 'delivery' ? city.text.trim() : null,
        'p_address': fulfilment == 'delivery' ? address.text.trim() : null,
        'p_landmark': null,
        'p_notes': null,
      });
      final orderNumber = payload['order_number'].toString();
      final total = (payload['total'] as num).toDouble();
      final message = 'Hello Priscy, please confirm order $orderNumber. ${widget.product.name}, size ${widget.variant.size}, colour ${widget.variant.colour}, quantity ${widget.quantity}. Total GH₵ ${total.toStringAsFixed(2)}. Customer: ${name.text.trim()}. ${fulfilment == 'delivery' ? 'Delivery to ${address.text.trim()}, ${city.text.trim()}, ${zone?.region}.' : 'Pickup.'}';
      if (_whatsAppNumber.isNotEmpty) {
        final number = _whatsAppNumber.replaceAll(RegExp(r'[^0-9]'), '');
        await launchUrl(Uri.parse('https://wa.me/$number?text=${Uri.encodeComponent(message)}'), mode: LaunchMode.externalApplication);
      }
      if (mounted) await showDialog<void>(context: context, builder: (dialogContext) => AlertDialog(
        title: const Text('Order created'),
        content: Text('Reference $orderNumber. Your order is awaiting confirmation. ${_whatsAppNumber.isEmpty ? 'The official WhatsApp number has not been configured.' : ''}'),
        actions: [TextButton(onPressed: () { Navigator.pop(dialogContext); Navigator.pop(context); }, child: const Text('DONE'))],
      ));
    } catch (exception) {
      if (mounted) setState(() => error = exception.toString().replaceFirst('Exception: ', ''));
    } finally { if (mounted) setState(() => sending = false); }
  }

  @override
  Widget build(BuildContext context) => ListView(padding: const EdgeInsets.all(22), children: [
    const Text('ALMOST YOURS', style: TextStyle(color: _gold, letterSpacing: 2, fontSize: 10)),
    const SizedBox(height: 8),
    const Text('Order details', style: TextStyle(fontFamily: 'Georgia', fontSize: 34)),
    ListTile(contentPadding: EdgeInsets.zero, title: Text(widget.product.name), subtitle: Text('${widget.variant.colour} · Size ${widget.variant.size} · Qty ${widget.quantity}'), trailing: Text('GH₵ ${((widget.variant.priceOverride ?? widget.product.price) * widget.quantity).toStringAsFixed(2)}')),
    Form(key: form, child: Column(children: [
      _field('FULL NAME', name, 'Your name'),
      _field('PHONE NUMBER', phone, '024 000 0000', type: TextInputType.phone),
      _field('WHATSAPP IF DIFFERENT', whatsapp, 'Optional', required: false, type: TextInputType.phone),
      const SizedBox(height: 12),
      const Align(alignment: Alignment.centerLeft, child: Text('FULFILMENT', style: TextStyle(fontSize: 11))),
      Wrap(
        spacing: 8,
        children: ['delivery', 'pickup'].map((value) => ChoiceChip(
          label: Text(value == 'delivery' ? 'Delivery' : 'Pickup'),
          selected: fulfilment == value,
          onSelected: (_) => setState(() => fulfilment = value),
        )).toList(),
      ),
      if (fulfilment == 'delivery') ...[
        DropdownButtonFormField<DeliveryZone>(
          initialValue: zone,
          decoration: const InputDecoration(labelText: 'DELIVERY REGION'),
          items: zones.map((item) => DropdownMenuItem(value: item, child: Text('${item.region} · GH₵ ${item.fee.toStringAsFixed(2)}'))).toList(),
          onChanged: (value) => setState(() => zone = value),
          validator: (value) => value == null ? 'Choose a delivery region' : null,
        ),
        _field('TOWN / CITY', city, 'Accra'),
        _field('DELIVERY ADDRESS', address, 'House number, street and area'),
      ],
      const SizedBox(height: 10),
      Text(fulfilment == 'delivery' ? 'Delivery fee is based on the selected delivery zone.' : 'Pickup details will be confirmed on WhatsApp.', style: const TextStyle(color: _muted, fontSize: 12)),
      if (error.isNotEmpty) Padding(padding: const EdgeInsets.all(12), child: Text(error, style: const TextStyle(color: Colors.red))),
      const SizedBox(height: 12),
      SizedBox(width: double.infinity, child: FilledButton(onPressed: sending ? null : placeOrder, style: FilledButton.styleFrom(backgroundColor: _ink, shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero), padding: const EdgeInsets.all(17)), child: Text(sending ? 'SAVING ORDER…' : 'PLACE ORDER & CONFIRM ON WHATSAPP'))),
    ])),
  ]);

  Widget _field(String label, TextEditingController controller, String hint, {TextInputType type = TextInputType.text, bool required = true}) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 7),
    child: TextFormField(controller: controller, keyboardType: type, validator: (value) => required && (value == null || value.trim().isEmpty) ? 'Required' : null, decoration: InputDecoration(labelText: label, hintText: hint)),
  );
}

class AdminLoginScreen extends StatefulWidget {
  const AdminLoginScreen({super.key});
  @override
  State<AdminLoginScreen> createState() => _AdminLoginScreenState();
}

class _AdminLoginScreenState extends State<AdminLoginScreen> {
  final email = TextEditingController();
  final password = TextEditingController();
  String message = '';
  bool busy = false;
  bool authorized = false;
  Future<void> login() async {
    setState(() { busy = true; message = ''; });
    try {
      final result = await _supabase.auth.signInWithPassword(email: email.text.trim(), password: password.text);
      final profile = await _supabase.from('profiles').select('role').eq('id', result.user!.id).maybeSingle();
      if (profile == null || profile['role'].toString() != 'admin') {
        await _supabase.auth.signOut();
        throw Exception('This account is not authorized for admin access.');
      }
      if (mounted) setState(() { authorized = true; message = 'Signed in as administrator.'; });
    } catch (exception) {
      if (mounted) setState(() => message = exception.toString().replaceFirst('Exception: ', ''));
    } finally { if (mounted) setState(() => busy = false); }
  }
  @override
  void dispose() { email.dispose(); password.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) => Center(child: ConstrainedBox(
    constraints: const BoxConstraints(maxWidth: 440),
    child: Card(color: Colors.white, margin: const EdgeInsets.all(20), child: Padding(padding: const EdgeInsets.all(28), child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('PRISCY', style: TextStyle(fontFamily: 'Georgia', fontSize: 27, letterSpacing: 3)),
      const Text('LUXURY SANDALS', style: TextStyle(fontSize: 9, letterSpacing: 3)),
      const SizedBox(height: 28),
      Text(authorized ? 'You’re signed in.' : 'Welcome back.', style: const TextStyle(fontFamily: 'Georgia', fontSize: 29)),
      if (!authorized) ...[
        const SizedBox(height: 15),
        TextField(controller: email, keyboardType: TextInputType.emailAddress, decoration: const InputDecoration(labelText: 'EMAIL ADDRESS')),
        const SizedBox(height: 12),
        TextField(controller: password, obscureText: true, decoration: const InputDecoration(labelText: 'PASSWORD')),
        const SizedBox(height: 14),
        SizedBox(width: double.infinity, child: FilledButton(onPressed: busy ? null : login, style: FilledButton.styleFrom(backgroundColor: _ink), child: Text(busy ? 'SIGNING IN…' : 'SIGN IN'))),
      ],
      if (message.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 12), child: Text(message)),
    ]))),
  ));
}
