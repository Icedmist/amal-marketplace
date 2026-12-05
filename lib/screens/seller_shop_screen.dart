import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../config/brand.dart';
import '../models/product.dart';
import '../services/catalog_service.dart';
import '../theme/app_theme.dart';
import '../widgets/empty_state.dart';
import '../widgets/product_card.dart';
import '../widgets/share_sheet.dart';
import 'product_detail_screen.dart';

class SellerShopScreen extends StatefulWidget {
  const SellerShopScreen({
    super.key,
    required this.sellerId,
    this.initialSeller,
  });

  final String sellerId;
  final PublicSeller? initialSeller;

  @override
  State<SellerShopScreen> createState() => _SellerShopScreenState();
}

class _SellerShopScreenState extends State<SellerShopScreen> {
  late Future<({PublicSeller? seller, List<Product> products})> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<({PublicSeller? seller, List<Product> products})> _load() async {
    final catalog = context.read<CatalogService>();
    final results = await Future.wait<dynamic>([
      widget.initialSeller != null
          ? Future.value(widget.initialSeller)
          : catalog.fetchSellerById(widget.sellerId),
      catalog.fetchSellerProducts(widget.sellerId),
    ]);
    return (
      seller: results[0] as PublicSeller?,
      products: results[1] as List<Product>,
    );
  }

  String _waDigits(String raw) {
    final digits = raw.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.startsWith('0')) return '234${digits.substring(1)}';
    return digits;
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<({PublicSeller? seller, List<Product> products})>(
      future: _future,
      builder: (context, snapshot) {
        final seller = snapshot.data?.seller ?? widget.initialSeller;
        final products = snapshot.data?.products ?? const <Product>[];
        final shopName = seller?.businessName ?? 'Seller Shop';
        final shareUrl = AmalBrand.sellerShopShareUrl(widget.sellerId);

        return Scaffold(
          appBar: AppBar(
            title: Text(shopName, maxLines: 1, overflow: TextOverflow.ellipsis),
            actions: [
              IconButton(
                tooltip: 'Share shop link',
                onPressed: () => showAmalShareSheet(
                  context,
                  title: 'Share $shopName',
                  shareText: 'Check out $shopName on AMAL Market Link!',
                  url: shareUrl,
                ),
                icon: const Icon(Icons.share_outlined),
              ),
            ],
          ),
          body: snapshot.connectionState != ConnectionState.done &&
                  products.isEmpty
              ? const Center(child: CircularProgressIndicator())
              : RefreshIndicator(
                  onRefresh: () async {
                    setState(() => _future = _load());
                    await _future;
                  },
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
                    children: [
                      Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(20),
                          gradient: const LinearGradient(
                            colors: [AmalColors.navyDeep, AmalColors.navy],
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                CircleAvatar(
                                  radius: 24,
                                  backgroundColor: AmalColors.gold.withValues(
                                    alpha: 0.25,
                                  ),
                                  child: const Icon(
                                    Icons.storefront_rounded,
                                    color: AmalColors.goldSoft,
                                    size: 26,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        shopName,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.w900,
                                          fontSize: 18,
                                        ),
                                      ),
                                      if ((seller?.locationLabel ?? '')
                                          .isNotEmpty)
                                        Text(
                                          seller!.locationLabel,
                                          style: const TextStyle(
                                            color: AmalColors.goldSoft,
                                            fontSize: 12.5,
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                ElevatedButton.icon(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AmalColors.gold,
                                    foregroundColor: AmalColors.navyDeep,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 10,
                                    ),
                                  ),
                                  onPressed: () => showAmalShareSheet(
                                    context,
                                    title: 'Share $shopName',
                                    shareText:
                                        'Shop from $shopName on AMAL Market Link:',
                                    url: shareUrl,
                                  ),
                                  icon: const Icon(Icons.share, size: 17),
                                  label: const Text('Share shop'),
                                ),
                                if (seller?.whatsappPublic == true &&
                                    (seller?.whatsapp ?? '').isNotEmpty)
                                  OutlinedButton.icon(
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: Colors.white,
                                      side: BorderSide(
                                        color: Colors.white.withValues(
                                          alpha: 0.45,
                                        ),
                                      ),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 14,
                                        vertical: 10,
                                      ),
                                    ),
                                    onPressed: () => launchUrl(
                                      Uri.parse(
                                        'https://wa.me/${_waDigits(seller!.whatsapp!)}',
                                      ),
                                      mode: LaunchMode.externalApplication,
                                    ),
                                    icon: const Icon(Icons.chat, size: 17),
                                    label: const Text('WhatsApp seller'),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),
                      Text(
                        '${products.length} product${products.length == 1 ? '' : 's'}',
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 10),
                      if (products.isEmpty)
                        const EmptyState(
                          icon: Icons.storefront_outlined,
                          title: 'No live products yet',
                          message:
                              'This seller has not published any products yet.',
                        )
                      else
                        GridView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 2,
                                mainAxisSpacing: 12,
                                crossAxisSpacing: 12,
                                childAspectRatio: 0.66,
                              ),
                          itemCount: products.length,
                          itemBuilder: (context, index) {
                            final p = products[index];
                            return ProductCard(
                              product: p,
                              onTap: () => Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => ProductDetailScreen(
                                    slug: p.slug,
                                    preview: p,
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                    ],
                  ),
                ),
        );
      },
    );
  }
}
