import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../config/brand.dart';
import '../../models/admin_models.dart';
import '../../models/product.dart';
import '../../services/catalog_service.dart';
import '../../state/auth_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/money_text.dart';
import '../../widgets/share_sheet.dart';
import '../admin/admin_widgets.dart';

class SellerDashboardScreen extends StatefulWidget {
  const SellerDashboardScreen({super.key});

  @override
  State<SellerDashboardScreen> createState() => _SellerDashboardScreenState();
}

class _SellerDashboardScreenState extends State<SellerDashboardScreen> {
  List<Product>? _products;
  List<CategoryItem> _categories = const [];
  double _totalSales = 0;
  double _availableEarnings = 0;
  double _settledEarnings = 0;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final auth = context.read<AuthController>();
    final sellerId = auth.sellerId;
    if (sellerId == null) {
      setState(() => _error = 'No seller profile found on this account.');
      return;
    }
    try {
      final supabase = context.read<SupabaseClient>();
      final catalog = context.read<CatalogService>();
      final results = await Future.wait<dynamic>([
        supabase
            .from('products')
            .select(
              'id,name,slug,description,brand,sku,image_url,video_url,price,sale_price,stock,colors,sizes,specifications,status,rating,review_count,sold_count,category_id,subcategory_id,seller_id,is_featured,is_trending,is_new_arrival,is_best_seller,is_flash_sale,is_daily_deal,flash_ends_at,weight_kg,created_at',
            )
            .eq('seller_id', sellerId)
            .order('created_at', ascending: false),
        catalog.fetchCategories(),
        supabase
            .from('seller_transactions')
            .select('gross_amount,seller_amount,settlement_status')
            .eq('seller_id', sellerId),
      ]);
      if (!mounted) return;
      final products = (results[0] as List)
          .map((e) => Product.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
      final cats = results[1] as List<CategoryItem>;
      double sales = 0;
      double avail = 0;
      double settled = 0;
      for (final tx in results[2] as List) {
        final m = tx as Map;
        final st = '${m['settlement_status'] ?? ''}';
        if (st == 'refunded') continue;
        sales += (m['gross_amount'] as num?)?.toDouble() ?? 0;
        final share = (m['seller_amount'] as num?)?.toDouble() ?? 0;
        if (st == 'eligible') avail += share;
        if (st == 'settled') settled += share;
      }
      setState(() {
        _products = products;
        _categories = cats;
        _totalSales = sales;
        _availableEarnings = avail;
        _settledEarnings = settled;
        _error = null;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = 'Could not load your seller dashboard.');
    }
  }

  Future<void> _openProductEditor([Product? existing]) async {
    final auth = context.read<AuthController>();
    if (!auth.isApprovedSeller || auth.sellerId == null) return;
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => _SellerProductFormScreen(
          sellerId: auth.sellerId!,
          categories: _categories,
          existing: existing,
        ),
      ),
    );
    if (saved == true) await _load();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthController>();
    final sellerId = auth.sellerId;

    if (sellerId == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Seller Dashboard')),
        body: AdminEmptyView(
          icon: Icons.storefront_outlined,
          title: 'Seller account required',
          message:
              'This account is not registered as a seller on AMAL yet.',
          actionLabel: 'Back',
          onAction: () => Navigator.of(context).pop(),
        ),
      );
    }

    if (!auth.isApprovedSeller) {
      return Scaffold(
        appBar: AppBar(title: const Text('Seller Dashboard')),
        body: AdminEmptyView(
          icon: Icons.hourglass_top_rounded,
          title: 'Seller status: ${auth.sellerStatus ?? 'pending'}',
          message:
              'Your seller application for ${auth.sellerBusinessName ?? 'your business'} is currently ${auth.sellerStatus ?? 'pending'}. Once approved, you can upload products directly here.',
          actionLabel: 'Back',
          onAction: () => Navigator.of(context).pop(),
        ),
      );
    }

    final shopName = auth.sellerBusinessName ?? 'My AMAL Shop';
    final shareUrl = AmalBrand.sellerShopShareUrl(sellerId);

    return Scaffold(
      appBar: AppBar(
        title: Text(shopName, maxLines: 1, overflow: TextOverflow.ellipsis),
        actions: [
          IconButton(
            tooltip: 'Share my shop link',
            onPressed: () => showAmalShareSheet(
              context,
              title: 'Share $shopName',
              shareText: 'Shop from $shopName on AMAL Market Link!',
              url: shareUrl,
            ),
            icon: const Icon(Icons.share_outlined),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AmalColors.navy,
        foregroundColor: Colors.white,
        onPressed: () => _openProductEditor(),
        icon: const Icon(Icons.add),
        label: const Text('Add product'),
      ),
      body: _products == null && _error == null
          ? const Center(child: CircularProgressIndicator())
          : _error != null && _products == null
          ? AdminEmptyView(
              icon: Icons.storefront_outlined,
              title: 'Seller portal unavailable',
              message: _error!,
              actionLabel: 'Retry',
              onAction: _load,
            )
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 88),
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(18),
                      gradient: const LinearGradient(
                        colors: [AmalColors.navyDeep, AmalColors.navy],
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'VERIFIED SELLER PORTAL',
                          style: TextStyle(
                            color: AmalColors.goldSoft,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.5,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          shopName,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 10),
                        OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.white,
                            side: BorderSide(
                              color: Colors.white.withValues(alpha: 0.45),
                            ),
                          ),
                          onPressed: () => showAmalShareSheet(
                            context,
                            title: 'Share $shopName',
                            shareText:
                                'Check out my products on AMAL Market Link:',
                            url: shareUrl,
                          ),
                          icon: const Icon(Icons.share_outlined, size: 17),
                          label: const Text('Share shop link'),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  GridView.count(
                    crossAxisCount: 2,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                    childAspectRatio: 2.1,
                    children: [
                      AdminStatTile(
                        label: 'My products',
                        value: '${_products!.length}',
                      ),
                      AdminStatTile(
                        label: 'Total sales',
                        value: formatNaira(_totalSales),
                        valueColor: AmalColors.navy,
                      ),
                      AdminStatTile(
                        label: 'Available',
                        value: formatNaira(_availableEarnings),
                        valueColor: AmalColors.success,
                      ),
                      AdminStatTile(
                        label: 'Settled',
                        value: formatNaira(_settledEarnings),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'My products',
                    style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
                  ),
                  const SizedBox(height: 10),
                  if (_products!.isEmpty)
                    const AdminEmptyView(
                      icon: Icons.inventory_2_outlined,
                      title: 'No products yet',
                      message:
                          'Tap "Add product" to list your first item on AMAL.',
                    )
                  else
                    for (final p in _products!)
                      AdminCard(
                        margin: const EdgeInsets.only(bottom: 10),
                        child: Row(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: Container(
                                width: 52,
                                height: 52,
                                color: const Color(0xFFF1F4F9),
                                child: (p.imageUrl ?? '').isNotEmpty
                                    ? CachedNetworkImage(
                                        imageUrl: p.imageUrl!,
                                        fit: BoxFit.cover,
                                        errorWidget: (_, _, _) => const Icon(
                                          Icons.inventory_2_outlined,
                                        ),
                                      )
                                    : const Icon(Icons.inventory_2_outlined),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    p.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  Text(
                                    '${formatNaira(p.effectivePrice)} · stock ${p.stock}',
                                    style: const TextStyle(
                                      color: AmalColors.muted,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              tooltip: 'Share product',
                              icon: const Icon(Icons.share_outlined, size: 19),
                              onPressed: () => showAmalShareSheet(
                                context,
                                title: 'Share ${p.name}',
                                shareText:
                                    '${p.name} — ${formatNaira(p.effectivePrice)} on AMAL:',
                                url: AmalBrand.productShareUrl(p.slug),
                              ),
                            ),
                            IconButton(
                              tooltip: 'Edit',
                              icon: const Icon(Icons.edit_outlined, size: 19),
                              onPressed: () => _openProductEditor(p),
                            ),
                          ],
                        ),
                      ),
                ],
              ),
            ),
    );
  }
}

class _SellerProductFormScreen extends StatefulWidget {
  const _SellerProductFormScreen({
    required this.sellerId,
    required this.categories,
    this.existing,
  });

  final String sellerId;
  final List<CategoryItem> categories;
  final Product? existing;

  @override
  State<_SellerProductFormScreen> createState() =>
      _SellerProductFormScreenState();
}

class _SellerProductFormScreenState extends State<_SellerProductFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _description;
  late final TextEditingController _brand;
  late final TextEditingController _price;
  late final TextEditingController _stock;
  late final TextEditingController _colors;
  late final TextEditingController _sizes;
  late final TextEditingController _imageUrl;
  late String _categoryId;
  bool _saving = false;
  bool _uploadingPhoto = false;
  final _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    final p = widget.existing;
    _name = TextEditingController(text: p?.name ?? '');
    _description = TextEditingController(text: p?.description ?? '');
    _brand = TextEditingController(text: p?.brand ?? '');
    _price = TextEditingController(
      text: p == null ? '' : p.price.toStringAsFixed(0),
    );
    _stock = TextEditingController(text: '${p?.stock ?? 10}');
    _colors = TextEditingController(text: p?.colors.join(', ') ?? '');
    _sizes = TextEditingController(text: p?.sizes.join(', ') ?? '');
    _imageUrl = TextEditingController(text: p?.imageUrl ?? '');
    final validCats = widget.categories.map((c) => c.id).toSet();
    _categoryId = (p?.categoryId != null && validCats.contains(p!.categoryId))
        ? p.categoryId!
        : '';
  }

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    _brand.dispose();
    _price.dispose();
    _stock.dispose();
    _colors.dispose();
    _sizes.dispose();
    _imageUrl.dispose();
    super.dispose();
  }

  List<String> _csv(String raw) => raw
      .split(',')
      .map((s) => s.trim())
      .where((s) => s.isNotEmpty)
      .toList();

  Future<void> _pickAndUploadPhoto(ImageSource source) async {
    if (_uploadingPhoto) return;
    try {
      final picked = await _picker.pickImage(
        source: source,
        maxWidth: 1600,
        imageQuality: 85,
      );
      if (picked == null || !mounted) return;
      setState(() => _uploadingPhoto = true);
      final bytes = await picked.readAsBytes();
      if (!mounted) return;
      final supabase = context.read<SupabaseClient>();
      final ext = picked.name.contains('.')
          ? picked.name
                .split('.')
                .last
                .toLowerCase()
                .replaceAll(RegExp(r'[^a-z0-9]'), '')
          : 'jpg';
      final safeExt = ext.isEmpty ? 'jpg' : ext;
      final contentType = switch (safeExt) {
        'png' => 'image/png',
        'webp' => 'image/webp',
        _ => 'image/jpeg',
      };
      final path =
          'sellers/${widget.sellerId}/${DateTime.now().millisecondsSinceEpoch}.$safeExt';
      await supabase.storage.from('product-images').uploadBinary(
        path,
        bytes,
        fileOptions: FileOptions(contentType: contentType, upsert: false),
      );
      final url = supabase.storage.from('product-images').getPublicUrl(path);
      if (!mounted) return;
      setState(() => _imageUrl.text = url);
      showAdminSnack(context, 'Product photo uploaded.');
    } catch (_) {
      if (mounted) {
        showAdminSnack(
          context,
          'Could not upload photo. Please try again.',
          error: true,
        );
      }
    } finally {
      if (mounted) setState(() => _uploadingPhoto = false);
    }
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final price = double.tryParse(_price.text.trim());
    final stock = int.tryParse(_stock.text.trim());
    if (price == null || price < 0 || stock == null || stock < 0) {
      showAdminSnack(context, 'Enter valid price and stock.', error: true);
      return;
    }
    setState(() => _saving = true);
    try {
      final supabase = context.read<SupabaseClient>();
      final payload = {
        'name': _name.text.trim(),
        'slug': widget.existing?.slug ??
            '${slugifyText(_name.text)}-${DateTime.now().millisecondsSinceEpoch % 10000}',
        'description': _description.text.trim().isEmpty
            ? null
            : _description.text.trim(),
        'brand': _brand.text.trim().isEmpty ? null : _brand.text.trim(),
        'category_id': _categoryId.isEmpty ? null : _categoryId,
        'price': price,
        'stock': stock,
        'colors': _csv(_colors.text),
        'sizes': _csv(_sizes.text),
        'image_url': _imageUrl.text.trim().isEmpty
            ? null
            : _imageUrl.text.trim(),
        'status': 'published',
        'owner_type': 'seller',
        'seller_id': widget.sellerId,
      };
      if (widget.existing != null) {
        await supabase
            .from('products')
            .update(payload)
            .eq('id', widget.existing!.id);
      } else {
        await supabase.from('products').insert(payload);
      }
      if (!mounted) return;
      showAdminSnack(
        context,
        widget.existing == null ? 'Product listed!' : 'Product updated!',
      );
      Navigator.of(context).pop(true);
    } catch (_) {
      if (mounted) {
        showAdminSnack(
          context,
          'Could not save product. Please check your connection and try again.',
          error: true,
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.existing == null ? 'List product' : 'Edit product'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 36),
          children: [
            TextFormField(
              controller: _name,
              decoration: const InputDecoration(labelText: 'Product name *'),
              validator: (v) =>
                  (v ?? '').trim().isEmpty ? 'Name is required' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _description,
              maxLines: 4,
              decoration: const InputDecoration(labelText: 'Description'),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _categoryId,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Category'),
              items: [
                const DropdownMenuItem(value: '', child: Text('Uncategorised')),
                for (final c in widget.categories)
                  DropdownMenuItem(value: c.id, child: Text(c.name)),
              ],
              onChanged: (v) => setState(() => _categoryId = v ?? ''),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _price,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Price (₦) *'),
                    validator: (v) => double.tryParse((v ?? '').trim()) == null
                        ? 'Valid price required'
                        : null,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextFormField(
                    controller: _stock,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Stock *'),
                    validator: (v) => int.tryParse((v ?? '').trim()) == null
                        ? 'Valid stock required'
                        : null,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _brand,
              decoration: const InputDecoration(labelText: 'Brand (optional)'),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _colors,
              decoration: const InputDecoration(
                labelText: 'Colors (comma separated)',
                hintText: 'Black, Gold, Blue',
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _sizes,
              decoration: const InputDecoration(
                labelText: 'Sizes (comma separated)',
                hintText: 'S, M, L, XL',
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _imageUrl,
              keyboardType: TextInputType.url,
              decoration: const InputDecoration(
                labelText: 'Image URL',
                hintText: 'https://…',
              ),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _uploadingPhoto
                        ? null
                        : () => _pickAndUploadPhoto(ImageSource.gallery),
                    icon: _uploadingPhoto
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.photo_library_outlined, size: 18),
                    label: Text(
                      _uploadingPhoto ? 'Uploading…' : 'Choose photo',
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _uploadingPhoto
                        ? null
                        : () => _pickAndUploadPhoto(ImageSource.camera),
                    icon: const Icon(Icons.photo_camera_outlined, size: 18),
                    label: const Text('Take photo'),
                  ),
                ),
              ],
            ),
            if (_imageUrl.text.trim().startsWith('http')) ...[
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.network(
                  _imageUrl.text.trim(),
                  height: 130,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => const SizedBox.shrink(),
                ),
              ),
            ],
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: _saving ? null : _save,
              icon: const Icon(Icons.publish_outlined),
              label: Text(_saving ? 'Saving…' : 'Publish product'),
            ),
          ],
        ),
      ),
    );
  }
}
