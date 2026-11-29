import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/admin_models.dart';
import '../../models/product.dart';
import '../../services/admin_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/money_text.dart';
import 'admin_product_form_screen.dart';
import 'admin_widgets.dart';

class AdminProductsTab extends StatefulWidget {
  const AdminProductsTab({super.key});

  @override
  State<AdminProductsTab> createState() => _AdminProductsTabState();
}

class _AdminProductsTabState extends State<AdminProductsTab> {
  List<Product>? _products;
  List<AdminCategory> _categories = const [];
  String? _error;
  String _search = '';
  String _filter = 'all';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final service = context.read<AdminService>();
      final results = await Future.wait<dynamic>([
        service.fetchAdminProducts(),
        service.fetchCategories(),
      ]);
      if (!mounted) return;
      setState(() {
        _products = results[0] as List<Product>;
        _categories = results[1] as List<AdminCategory>;
        _error = null;
      });
    } on AdminServiceException catch (e) {
      if (!mounted) return;
      setState(() => _error = e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = 'Could not load products.');
    }
  }

  Future<void> _openForm([Product? existing]) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => AdminProductFormScreen(
          existing: existing,
          categories: _categories,
        ),
      ),
    );
    if (saved == true) await _load();
  }

  Future<void> _editStock(Product p) async {
    final val = await promptAdminText(
      context,
      title: 'Update stock for ${p.name}',
      hintText: 'Quantity in stock',
      confirmLabel: 'Update',
      initialValue: '${p.stock}',
    );
    if (val == null || !mounted) return;
    final parsed = int.tryParse(val);
    if (parsed == null || parsed < 0) {
      showAdminSnack(context, 'Enter a valid non-negative integer.', error: true);
      return;
    }
    try {
      await context.read<AdminService>().updateProductStock(p.id, parsed);
      if (!mounted) return;
      showAdminSnack(context, 'Stock updated to $parsed.');
      await _load();
    } on AdminServiceException catch (e) {
      if (mounted) showAdminSnack(context, e.message, error: true);
    }
  }

  Future<void> _toggleArchive(Product p) async {
    final next = p.status == 'archived' ? 'published' : 'archived';
    try {
      await context.read<AdminService>().updateProductStatus(p.id, next);
      if (!mounted) return;
      showAdminSnack(
        context,
        next == 'archived' ? 'Product archived.' : 'Product published.',
      );
      await _load();
    } on AdminServiceException catch (e) {
      if (mounted) showAdminSnack(context, e.message, error: true);
    }
  }

  Future<void> _delete(Product p) async {
    final ok = await confirmAdminAction(
      context,
      title: 'Delete product?',
      message:
          'Delete "${p.name}" permanently? Reviews and images linked to it will also be removed.',
      confirmLabel: 'Delete',
      destructive: true,
    );
    if (!ok || !mounted) return;
    try {
      await context.read<AdminService>().deleteProduct(p.id);
      if (!mounted) return;
      showAdminSnack(context, 'Product deleted.');
      await _load();
    } on AdminServiceException catch (e) {
      if (mounted) showAdminSnack(context, e.message, error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_products == null && _error == null) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null && _products == null) {
      return AdminEmptyView(
        icon: Icons.inventory_2_outlined,
        title: 'Products unavailable',
        message: _error!,
        actionLabel: 'Retry',
        onAction: _load,
      );
    }

    final q = _search.trim().toLowerCase();
    final rows = (_products ?? const <Product>[]).where((p) {
      if (_filter == 'published' && p.status != 'published') return false;
      if (_filter == 'draft' && p.status != 'draft') return false;
      if (_filter == 'low_stock' && p.stock > 5) return false;
      if (_filter == 'archived' && p.status != 'archived') return false;
      if (q.isEmpty) return true;
      return p.name.toLowerCase().contains(q) ||
          (p.brand ?? '').toLowerCase().contains(q) ||
          (p.sku ?? '').toLowerCase().contains(q);
    }).toList();

    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AmalColors.navy,
        foregroundColor: Colors.white,
        onPressed: () => _openForm(),
        icon: const Icon(Icons.add),
        label: const Text('Add product'),
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 88),
          children: [
            TextField(
              decoration: const InputDecoration(
                hintText: 'Search product name, brand or SKU',
                prefixIcon: Icon(Icons.search),
              ),
              onChanged: (v) => setState(() => _search = v),
            ),
            const SizedBox(height: 10),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final item in const [
                    ('all', 'All'),
                    ('published', 'Published'),
                    ('low_stock', 'Low stock'),
                    ('draft', 'Draft'),
                    ('archived', 'Archived'),
                  ])
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(item.$2),
                        selected: _filter == item.$1,
                        onSelected: (_) => setState(() => _filter = item.$1),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            if (rows.isEmpty)
              const AdminEmptyView(
                icon: Icons.inventory_2_outlined,
                title: 'No matching products',
                message: 'Add a new product or adjust your filters.',
              )
            else
              for (final p in rows)
                AdminCard(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: Container(
                              width: 56,
                              height: 56,
                              color: const Color(0xFFF1F4F9),
                              child: (p.imageUrl ?? '').isNotEmpty
                                  ? CachedNetworkImage(
                                      imageUrl: p.imageUrl!,
                                      fit: BoxFit.cover,
                                      errorWidget: (_, _, _) => const Icon(
                                        Icons.image_not_supported_outlined,
                                        color: AmalColors.muted,
                                      ),
                                    )
                                  : const Icon(
                                      Icons.inventory_2_outlined,
                                      color: AmalColors.muted,
                                    ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  p.name,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 13.5,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  '${formatNaira(p.effectivePrice)} · stock ${p.stock} · ${p.soldCount} sold',
                                  style: const TextStyle(
                                    color: AmalColors.muted,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          AdminBadge(
                            label: p.status,
                            color: statusBadgeColor(p.status),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          TextButton.icon(
                            onPressed: () => _openForm(p),
                            icon: const Icon(Icons.edit_outlined, size: 16),
                            label: const Text('Edit'),
                          ),
                          TextButton.icon(
                            onPressed: () => _editStock(p),
                            icon: const Icon(
                              Icons.inventory_outlined,
                              size: 16,
                            ),
                            label: const Text('Stock'),
                          ),
                          TextButton(
                            onPressed: () => _toggleArchive(p),
                            child: Text(
                              p.status == 'archived' ? 'Publish' : 'Archive',
                            ),
                          ),
                          const Spacer(),
                          IconButton(
                            tooltip: 'Delete',
                            icon: const Icon(
                              Icons.delete_outline,
                              color: AmalColors.danger,
                              size: 20,
                            ),
                            onPressed: () => _delete(p),
                          ),
                        ],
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
