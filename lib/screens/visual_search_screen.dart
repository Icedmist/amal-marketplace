import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../models/product.dart';
import '../services/catalog_service.dart';
import '../state/recommendation_state.dart';
import '../theme/app_theme.dart';
import '../widgets/product_card.dart';
import 'product_detail_screen.dart';

/// Camera / gallery visual search screen: captures or picks a product photo,
/// extracts dominant colors on-device, lets the shopper optionally refine by
/// category or keyword, and finds matching products in the live AMAL catalog.
class VisualSearchScreen extends StatefulWidget {
  const VisualSearchScreen({super.key});

  @override
  State<VisualSearchScreen> createState() => _VisualSearchScreenState();
}

class _VisualSearchScreenState extends State<VisualSearchScreen> {
  final _picker = ImagePicker();
  final _keywordCtrl = TextEditingController();

  Uint8List? _photoBytes;
  List<String> _detectedColors = const [];
  List<CategoryItem> _categories = const [];
  String? _selectedCategoryId;
  List<Product>? _results;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadCategories();
  }

  @override
  void dispose() {
    _keywordCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadCategories() async {
    try {
      final cats = await context.read<CatalogService>().fetchCategories();
      if (!mounted) return;
      setState(() => _categories = cats);
    } catch (_) {}
  }

  Future<void> _pickPhoto(ImageSource source) async {
    try {
      final file = await _picker.pickImage(
        source: source,
        maxWidth: 720,
        imageQuality: 80,
      );
      if (file == null || !mounted) return;
      final bytes = await file.readAsBytes();
      final colors = await detectDominantColorNames(bytes);
      if (!mounted) return;
      setState(() {
        _photoBytes = bytes;
        _detectedColors = colors;
        _error = null;
      });
      await _runSearch();
    } catch (_) {
      if (!mounted) return;
      setState(
        () => _error =
            'Could not access the camera or gallery. Check app permissions and try again.',
      );
    }
  }

  Future<void> _runSearch() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final catalog = context.read<CatalogService>();
      final keyword = _keywordCtrl.text.trim();
      if (keyword.isNotEmpty) {
        try {
          await context.read<RecommendationState>().recordSearch(keyword);
        } catch (_) {}
      }

      final page = await catalog.fetchProducts(
        query: keyword.isEmpty ? null : keyword,
        categoryId: _selectedCategoryId,
        inStock: true,
        limit: 80,
      );

      final ranked = _scoreByVisualMatch(
        page.items,
        detectedColors: _detectedColors,
        keyword: keyword,
      );
      if (!mounted) return;
      setState(() {
        _results = ranked;
        _busy = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = 'Could not search the catalog right now. Try again.';
      });
    }
  }

  static List<Product> _scoreByVisualMatch(
    List<Product> items, {
    required List<String> detectedColors,
    required String keyword,
  }) {
    if (detectedColors.isEmpty && keyword.isEmpty) return items;
    final lowerColors = detectedColors.map((c) => c.toLowerCase()).toList();
    final scored = items.map((p) {
      var score = 0.0;
      final text =
          '${p.name} ${p.brand ?? ''} ${p.description ?? ''} ${p.colors.join(' ')}'
              .toLowerCase();
      for (var i = 0; i < lowerColors.length; i++) {
        final col = lowerColors[i];
        final weight = (lowerColors.length - i) * 3.0;
        if (p.colors.any((c) => c.toLowerCase().contains(col))) {
          score += weight * 2.5;
        } else if (text.contains(col)) {
          score += weight;
        }
      }
      if (keyword.isNotEmpty && p.name.toLowerCase().contains(keyword.toLowerCase())) {
        score += 6;
      }
      score += p.rating + (p.soldCount.clamp(0, 20) * 0.1);
      return (product: p, score: score);
    }).toList();
    scored.sort((a, b) => b.score.compareTo(a.score));
    return scored.map((e) => e.product).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Camera & Photo Search')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xFFE8ECF3)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_photoBytes != null) ...[
                  ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: Image.memory(
                      _photoBytes!,
                      height: 190,
                      width: double.infinity,
                      fit: BoxFit.cover,
                    ),
                  ),
                  const SizedBox(height: 12),
                ] else ...[
                  Container(
                    height: 140,
                    decoration: BoxDecoration(
                      color: AmalColors.surface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFFE2E6EE)),
                    ),
                    child: const Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.camera_alt_outlined,
                          size: 42,
                          color: AmalColors.navy,
                        ),
                        SizedBox(height: 8),
                        Text(
                          'Snap or upload a photo to find similar items',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: AmalColors.ink,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: _busy
                            ? null
                            : () => _pickPhoto(ImageSource.camera),
                        icon: const Icon(Icons.photo_camera_outlined, size: 18),
                        label: const Text('Take photo'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _busy
                            ? null
                            : () => _pickPhoto(ImageSource.gallery),
                        icon: const Icon(Icons.photo_library_outlined, size: 18),
                        label: const Text('Gallery'),
                      ),
                    ),
                  ],
                ),
                if (_detectedColors.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      const Text(
                        'Detected tones:',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AmalColors.muted,
                        ),
                      ),
                      for (final color in _detectedColors)
                        Chip(
                          label: Text(color),
                          visualDensity: VisualDensity.compact,
                        ),
                    ],
                  ),
                ],
                const SizedBox(height: 12),
                TextField(
                  controller: _keywordCtrl,
                  textInputAction: TextInputAction.search,
                  onSubmitted: (_) => _runSearch(),
                  decoration: InputDecoration(
                    labelText: 'Optional refinement (e.g. sneaker, bag, watch)',
                    suffixIcon: IconButton(
                      onPressed: _busy ? null : _runSearch,
                      icon: const Icon(Icons.search),
                    ),
                  ),
                ),
                if (_categories.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  SizedBox(
                    height: 38,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: const Text('All categories'),
                            selected: _selectedCategoryId == null,
                            onSelected: (_) {
                              setState(() => _selectedCategoryId = null);
                              if (_photoBytes != null || _results != null) {
                                _runSearch();
                              }
                            },
                          ),
                        ),
                        for (final c in _categories)
                          Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: ChoiceChip(
                              label: Text(c.name),
                              selected: _selectedCategoryId == c.id,
                              onSelected: (_) {
                                setState(() => _selectedCategoryId = c.id);
                                _runSearch();
                              },
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 14),
            Text(
              _error!,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AmalColors.danger),
            ),
          ],
          if (_busy) ...[
            const SizedBox(height: 28),
            const Center(child: CircularProgressIndicator()),
          ] else if (_results != null) ...[
            const SizedBox(height: 18),
            Text(
              '${_results!.length} similar item${_results!.length == 1 ? '' : 's'} found',
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
            ),
            const SizedBox(height: 10),
            if (_results!.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 20),
                child: Text(
                  'No close matches found. Try adding a keyword or picking another category.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AmalColors.muted),
                ),
              )
            else
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  childAspectRatio: 0.66,
                ),
                itemCount: _results!.length.clamp(0, 24),
                itemBuilder: (context, index) {
                  final p = _results![index];
                  return ProductCard(
                    product: p,
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) =>
                            ProductDetailScreen(slug: p.slug, preview: p),
                      ),
                    ),
                  );
                },
              ),
          ],
        ],
      ),
    );
  }
}

/// Samples a downscaled photo to extract up to 3 dominant product color names.
Future<List<String>> detectDominantColorNames(Uint8List bytes) async {
  try {
    final codec = await ui.instantiateImageCodec(
      bytes,
      targetWidth: 32,
      targetHeight: 32,
    );
    final frame = await codec.getNextFrame();
    final data = await frame.image.toByteData(
      format: ui.ImageByteFormat.rawRgba,
    );
    frame.image.dispose();
    if (data == null) return const [];

    final counts = <String, int>{};
    final pixels = data.buffer.asUint8List();
    for (var i = 0; i + 3 < pixels.length; i += 4) {
      if (pixels[i + 3] < 128) continue;
      final name = classifyRgbColor(pixels[i], pixels[i + 1], pixels[i + 2]);
      counts[name] = (counts[name] ?? 0) + 1;
    }
    final sorted = counts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return sorted.take(3).map((e) => e.key).toList();
  } catch (_) {
    return const [];
  }
}

String classifyRgbColor(int r, int g, int b) {
  final hsv = HSVColor.fromColor(Color.fromARGB(255, r, g, b));
  final v = hsv.value;
  final s = hsv.saturation;
  final h = hsv.hue;

  if (v < 0.18) return 'Black';
  if (s < 0.14) {
    if (v > 0.85) return 'White';
    if (v > 0.58) return 'Silver';
    return 'Grey';
  }
  if (h < 15 || h >= 345) return v < 0.5 ? 'Brown' : 'Red';
  if (h < 40) return v < 0.55 ? 'Brown' : 'Orange';
  if (h < 65) return s > 0.45 ? 'Gold' : 'Yellow';
  if (h < 165) return 'Green';
  if (h < 255) return v < 0.45 ? 'Navy' : 'Blue';
  if (h < 305) return 'Purple';
  return 'Pink';
}
