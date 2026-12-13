import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../models/admin_models.dart';
import '../../models/product.dart';
import '../../services/admin_service.dart';
import '../../theme/app_theme.dart';
import 'admin_widgets.dart';

class AdminProductFormScreen extends StatefulWidget {
  const AdminProductFormScreen({
    super.key,
    this.existing,
    required this.categories,
  });

  final Product? existing;
  final List<AdminCategory> categories;

  @override
  State<AdminProductFormScreen> createState() => _AdminProductFormScreenState();
}

class _AdminProductFormScreenState extends State<AdminProductFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _description;
  late final TextEditingController _brand;
  late final TextEditingController _sku;
  late final TextEditingController _price;
  late final TextEditingController _salePrice;
  late final TextEditingController _stock;
  late final TextEditingController _soldCount;
  late final TextEditingController _colors;
  late final TextEditingController _sizes;
  late final TextEditingController _imageUrl;
  late final TextEditingController _videoUrl;

  late String _categoryId;
  late String _status;
  late bool _isFeatured;
  late bool _isTrending;
  late bool _isNewArrival;
  late bool _isBestSeller;
  late bool _isFlashSale;
  late bool _isDailyDeal;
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
    _sku = TextEditingController(text: p?.sku ?? '');
    _price = TextEditingController(
      text: p == null ? '' : p.price.toStringAsFixed(0),
    );
    _salePrice = TextEditingController(
      text: p?.salePrice == null ? '' : p!.salePrice!.toStringAsFixed(0),
    );
    _stock = TextEditingController(text: '${p?.stock ?? 10}');
    _soldCount = TextEditingController(text: '${p?.soldCount ?? 0}');
    _colors = TextEditingController(text: p?.colors.join(', ') ?? '');
    _sizes = TextEditingController(text: p?.sizes.join(', ') ?? '');
    _imageUrl = TextEditingController(text: p?.imageUrl ?? '');
    _videoUrl = TextEditingController(text: p?.videoUrl ?? '');

    final validCatIds = widget.categories.map((c) => c.id).toSet();
    _categoryId = (p?.categoryId != null && validCatIds.contains(p!.categoryId))
        ? p.categoryId!
        : '';
    const validStatuses = ['published', 'draft', 'out_of_stock', 'archived'];
    _status = (p != null && validStatuses.contains(p.status))
        ? p.status
        : 'published';
    _isFeatured = p?.isFeatured ?? false;
    _isTrending = p?.isTrending ?? false;
    _isNewArrival = p?.isNewArrival ?? false;
    _isBestSeller = p?.isBestSeller ?? false;
    _isFlashSale = p?.isFlashSale ?? false;
    _isDailyDeal = p?.isDailyDeal ?? false;
  }

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    _brand.dispose();
    _sku.dispose();
    _price.dispose();
    _salePrice.dispose();
    _stock.dispose();
    _soldCount.dispose();
    _colors.dispose();
    _sizes.dispose();
    _imageUrl.dispose();
    _videoUrl.dispose();
    super.dispose();
  }

  List<String> _splitCsv(String raw) => raw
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
      final url = await context.read<AdminService>().uploadProductImage(
        bytes: bytes,
        fileName: picked.name,
      );
      if (!mounted) return;
      setState(() {
        _imageUrl.text = url;
      });
      showAdminSnack(context, 'Product photo uploaded.');
    } on AdminServiceException catch (e) {
      if (mounted) showAdminSnack(context, e.message, error: true);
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
    if (price == null || price < 0) {
      showAdminSnack(context, 'Enter a valid price.', error: true);
      return;
    }
    final saleText = _salePrice.text.trim();
    final salePrice = saleText.isEmpty ? null : double.tryParse(saleText);
    if (saleText.isNotEmpty && (salePrice == null || salePrice < 0)) {
      showAdminSnack(context, 'Enter a valid sale price.', error: true);
      return;
    }
    final stock = int.tryParse(_stock.text.trim()) ?? 0;
    final sold = int.tryParse(_soldCount.text.trim()) ?? 0;

    setState(() => _saving = true);
    try {
      await context.read<AdminService>().saveProduct(
        AdminProductDraft(
          id: widget.existing?.id,
          slug: widget.existing?.slug,
          name: _name.text.trim(),
          description: _description.text.trim(),
          brand: _brand.text.trim(),
          sku: _sku.text.trim(),
          categoryId: _categoryId.isEmpty ? null : _categoryId,
          price: price,
          salePrice: salePrice,
          stock: stock < 0 ? 0 : stock,
          soldCount: sold < 0 ? 0 : sold,
          colors: _splitCsv(_colors.text),
          sizes: _splitCsv(_sizes.text),
          imageUrl: _imageUrl.text.trim(),
          videoUrl: _videoUrl.text.trim(),
          status: _status,
          isFeatured: _isFeatured,
          isTrending: _isTrending,
          isNewArrival: _isNewArrival,
          isBestSeller: _isBestSeller,
          isFlashSale: _isFlashSale,
          isDailyDeal: _isDailyDeal,
        ),
      );
      if (!mounted) return;
      showAdminSnack(
        context,
        widget.existing == null ? 'Product created.' : 'Product updated.',
      );
      Navigator.of(context).pop(true);
    } on AdminServiceException catch (e) {
      if (mounted) showAdminSnack(context, e.message, error: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.existing != null;
    return Scaffold(
      appBar: AppBar(title: Text(isEdit ? 'Edit product' : 'Add product')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 36),
          children: [
            TextFormField(
              controller: _name,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Product name *'),
              validator: (v) => (v ?? '').trim().isEmpty
                  ? 'Product name is required'
                  : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _description,
              maxLines: 4,
              decoration: const InputDecoration(labelText: 'Description'),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _brand,
                    decoration: const InputDecoration(labelText: 'Brand'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextFormField(
                    controller: _sku,
                    decoration: const InputDecoration(labelText: 'SKU'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: _categoryId,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Category'),
                    items: [
                      const DropdownMenuItem(
                        value: '',
                        child: Text('Uncategorised'),
                      ),
                      for (final c in widget.categories)
                        DropdownMenuItem(value: c.id, child: Text(c.name)),
                    ],
                    onChanged: (v) => setState(() => _categoryId = v ?? ''),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: _status,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Status'),
                    items: const [
                      DropdownMenuItem(
                        value: 'published',
                        child: Text('Published'),
                      ),
                      DropdownMenuItem(value: 'draft', child: Text('Draft')),
                      DropdownMenuItem(
                        value: 'out_of_stock',
                        child: Text('Out of stock'),
                      ),
                      DropdownMenuItem(
                        value: 'archived',
                        child: Text('Archived'),
                      ),
                    ],
                    onChanged: (v) {
                      if (v != null) setState(() => _status = v);
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _price,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Price (₦) *'),
                    validator: (v) {
                      final n = double.tryParse((v ?? '').trim());
                      if (n == null || n < 0) return 'Enter a valid price';
                      return null;
                    },
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextFormField(
                    controller: _salePrice,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Sale price (₦)',
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _stock,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Stock *'),
                    validator: (v) {
                      final n = int.tryParse((v ?? '').trim());
                      if (n == null || n < 0) return 'Valid stock required';
                      return null;
                    },
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextFormField(
                    controller: _soldCount,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Units sold'),
                  ),
                ),
              ],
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
                labelText: 'Primary image URL',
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
                  height: 140,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => Container(
                    height: 60,
                    color: const Color(0xFFF1F4F9),
                    alignment: Alignment.center,
                    child: const Text(
                      'Image preview unavailable',
                      style: TextStyle(color: AmalColors.muted, fontSize: 12),
                    ),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 12),
            TextFormField(
              controller: _videoUrl,
              keyboardType: TextInputType.url,
              decoration: const InputDecoration(
                labelText: 'Video URL (optional)',
                hintText: 'https://…',
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Merchandising flags',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                FilterChip(
                  label: const Text('Featured'),
                  selected: _isFeatured,
                  onSelected: (v) => setState(() => _isFeatured = v),
                ),
                FilterChip(
                  label: const Text('Trending'),
                  selected: _isTrending,
                  onSelected: (v) => setState(() => _isTrending = v),
                ),
                FilterChip(
                  label: const Text('New arrival'),
                  selected: _isNewArrival,
                  onSelected: (v) => setState(() => _isNewArrival = v),
                ),
                FilterChip(
                  label: const Text('Best seller'),
                  selected: _isBestSeller,
                  onSelected: (v) => setState(() => _isBestSeller = v),
                ),
                FilterChip(
                  label: const Text('Flash sale'),
                  selected: _isFlashSale,
                  onSelected: (v) => setState(() => _isFlashSale = v),
                ),
                FilterChip(
                  label: const Text('Daily deal'),
                  selected: _isDailyDeal,
                  onSelected: (v) => setState(() => _isDailyDeal = v),
                ),
              ],
            ),
            const SizedBox(height: 22),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _saving ? null : _save,
                icon: _saving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.save_outlined),
                label: Text(
                  _status == 'published' ? 'Publish product' : 'Save product',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
