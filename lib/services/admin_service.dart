import 'dart:typed_data';

import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/admin_models.dart';
import '../models/order.dart';
import '../models/product.dart';

class AdminServiceException implements Exception {
  AdminServiceException(this.message);

  final String message;

  @override
  String toString() => message;
}

abstract class AdminService {
  Future<AdminOverviewStats> fetchOverview();

  Future<List<AdminOrder>> fetchOrders();
  Future<void> updateOrderStatus(String orderId, String status);
  Future<void> markOrderPaid(String orderId);

  Future<List<Product>> fetchAdminProducts();
  Future<void> saveProduct(AdminProductDraft draft);
  Future<String> uploadProductImage({
    required Uint8List bytes,
    required String fileName,
  });
  Future<void> updateProductStock(String productId, int stock);
  Future<void> updateProductStatus(String productId, String status);
  Future<void> deleteProduct(String productId);

  Future<List<AdminCategory>> fetchCategories();
  Future<void> createCategory({
    required String name,
    String? icon,
    int? sortOrder,
  });
  Future<void> updateCategory({
    required String id,
    required String name,
    String? icon,
    bool? isActive,
    int? sortOrder,
  });
  Future<void> deleteCategory(String id);

  Future<List<AdminCoupon>> fetchCoupons();
  Future<void> createCoupon({
    required String code,
    int? percentOff,
    double? amountOff,
    double minOrder = 0,
    int? usageLimit,
    DateTime? expiresAt,
    bool isActive = true,
  });
  Future<void> toggleCoupon(String id, bool isActive);
  Future<void> deleteCoupon(String id);

  Future<List<AdminBanner>> fetchBanners();
  Future<void> createBanner({
    required String title,
    String? subtitle,
    String? imageUrl,
    String? linkUrl,
    int sortOrder = 0,
    bool isActive = true,
  });
  Future<void> toggleBanner(String id, bool isActive);
  Future<void> deleteBanner(String id);

  Future<List<AdminFlashSale>> fetchFlashSales();
  Future<void> createFlashSale({
    required String title,
    required DateTime startsAt,
    required DateTime endsAt,
    bool isActive = true,
  });
  Future<void> toggleFlashSale(String id, bool isActive);
  Future<void> deleteFlashSale(String id);

  Future<({List<AdminSeller> sellers, List<AdminSellerProduct> products})>
  fetchSellersAndProducts();
  Future<void> updateSellerStatus(
    String sellerId,
    String status, {
    String? reason,
  });
  Future<void> updateSellerProductReview(
    String productId,
    String reviewStatus, {
    String? note,
  });

  Future<List<AdminCustomer>> fetchCustomers();

  Future<List<AdminReview>> fetchReviews();
  Future<void> deleteReview(String reviewId);

  Future<AdminFinanceReport> fetchFinanceReport();

  Future<AdminSetupBundle> fetchSetupBundle();
  Future<void> saveNotificationSettings(AdminNotificationSettings settings);
}

class SupabaseAdminService implements AdminService {
  SupabaseAdminService(this._supabase);

  final SupabaseClient _supabase;

  static const _adminProductColumns =
      'id,name,slug,description,brand,sku,image_url,video_url,price,sale_price,'
      'stock,colors,sizes,specifications,status,rating,review_count,sold_count,'
      'category_id,subcategory_id,is_featured,is_trending,is_new_arrival,'
      'is_best_seller,is_flash_sale,is_daily_deal,flash_ends_at,weight_kg,created_at';

  Never _fail(Object error, String fallback) {
    if (error is PostgrestException) {
      final lower = error.message.toLowerCase();
      if (lower.contains('duplicate key') || lower.contains('unique')) {
        throw AdminServiceException(
          'An item with this name, slug, or code already exists.',
        );
      }
      if (lower.contains('row-level security') ||
          lower.contains('permission denied')) {
        throw AdminServiceException(
          'You do not have permission to perform this action.',
        );
      }
      throw AdminServiceException(fallback);
    }
    if (error is StorageException) {
      throw AdminServiceException(
        'Could not upload photo. Please check your connection and try again.',
      );
    }
    if (error is AdminServiceException) throw error;
    throw AdminServiceException(fallback);
  }

  static String _monthKey(DateTime dt) =>
      '${dt.year}-${dt.month.toString().padLeft(2, '0')}';

  static String _maskAccount(String? number) {
    final clean = (number ?? '').trim();
    if (clean.length <= 4) return clean;
    return '••••${clean.substring(clean.length - 4)}';
  }

  @override
  Future<AdminOverviewStats> fetchOverview() async {
    try {
      final results = await Future.wait<dynamic>([
        _supabase
            .from('products')
            .select(_adminProductColumns)
            .order('created_at', ascending: false)
            .limit(1000),
        _supabase
            .from('orders')
            .select(
              'id,reference,total,status,payment_status,payment_method,customer_name,created_at',
            )
            .order('created_at', ascending: false)
            .limit(500),
        _supabase
            .from('payments')
            .select(
              'id,order_id,provider,provider_tx_id,tx_ref,amount,status,verified_at,created_at,customer_email,orders(reference,customer_name,status)',
            )
            .order('created_at', ascending: false)
            .limit(10),
        _supabase.from('profiles').select('id').limit(2000),
      ]);

      final productRows = (results[0] as List)
          .map((e) => Product.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
      final orderRows = (results[1] as List)
          .map((e) => OrderSummary.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
      final paymentRows = (results[2] as List)
          .map((e) => AdminPayment.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
      final customerCount = (results[3] as List).length;

      final now = DateTime.now();
      final thisKey = _monthKey(now);
      final prevKey = _monthKey(DateTime(now.year, now.month - 1, 1));

      double thisMonthRev = 0;
      double prevMonthRev = 0;
      int paidOrders = 0;
      int pendingPayments = 0;

      for (final o in orderRows) {
        final isRevenue = o.paymentStatus == 'paid' && o.status != 'cancelled';
        if (isRevenue) {
          paidOrders++;
          if (o.createdAt != null) {
            final key = _monthKey(o.createdAt!.toLocal());
            if (key == thisKey) thisMonthRev += o.total;
            if (key == prevKey) prevMonthRev += o.total;
          }
        }
        if (o.paymentStatus == 'pending' && o.status != 'cancelled') {
          pendingPayments++;
        }
      }

      final activeProducts =
          productRows.where((p) => p.status == 'published').length;
      final lowStock =
          productRows.where((p) => p.stock > 0 && p.stock <= 5).length;
      final outOfStock = productRows.where((p) => p.stock <= 0).length;
      final unitsSold = productRows.fold<int>(0, (sum, p) => sum + p.soldCount);

      final bestSellers = [...productRows]
        ..sort((a, b) => b.soldCount.compareTo(a.soldCount));
      final needsAttention = productRows
          .where((p) => p.stock <= 5 && p.status != 'archived')
          .toList()
        ..sort((a, b) => a.stock.compareTo(b.stock));

      return AdminOverviewStats(
        productCount: productRows.length,
        activeProducts: activeProducts,
        lowStock: lowStock,
        outOfStock: outOfStock,
        orderCount: orderRows.length,
        paidOrders: paidOrders,
        pendingPayments: pendingPayments,
        customersCount: customerCount,
        unitsSold: unitsSold,
        thisMonthRevenue: thisMonthRev,
        prevMonthRevenue: prevMonthRev,
        bestSellers: bestSellers.take(5).toList(),
        needsAttention: needsAttention.take(6).toList(),
        recentOrders: orderRows.take(6).toList(),
        recentPayments: paymentRows,
      );
    } catch (error) {
      _fail(error, 'Could not load admin overview.');
    }
  }

  @override
  Future<List<AdminOrder>> fetchOrders() async {
    try {
      final rows = await _supabase
          .from('orders')
          .select('*, order_items(*), payments(tx_ref,status,verified_at)')
          .order('created_at', ascending: false)
          .limit(300);
      return (rows as List)
          .map((e) => AdminOrder.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    } catch (error) {
      _fail(error, 'Could not load orders.');
    }
  }

  @override
  Future<void> updateOrderStatus(String orderId, String status) async {
    try {
      await _supabase.from('orders').update({'status': status}).eq('id', orderId);
    } catch (error) {
      _fail(error, 'Could not update order status.');
    }
  }

  @override
  Future<void> markOrderPaid(String orderId) async {
    try {
      final existing = await _supabase
          .from('orders')
          .select('status')
          .eq('id', orderId)
          .single();
      final currentStatus = '${existing['status'] ?? 'pending'}';
      if (currentStatus == 'cancelled') {
        throw AdminServiceException(
          'Change this order from cancelled before marking it paid.',
        );
      }
      await _supabase
          .from('orders')
          .update({
            'payment_status': 'paid',
            if (currentStatus == 'pending') 'status': 'confirmed',
          })
          .eq('id', orderId);
    } catch (error) {
      _fail(error, 'Could not mark order as paid.');
    }
  }

  @override
  Future<List<Product>> fetchAdminProducts() async {
    try {
      final rows = await _supabase
          .from('products')
          .select(_adminProductColumns)
          .order('created_at', ascending: false)
          .limit(300);
      return (rows as List)
          .map((e) => Product.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    } catch (error) {
      _fail(error, 'Could not load products.');
    }
  }

  @override
  Future<void> saveProduct(AdminProductDraft draft) async {
    try {
      final isUpdate = draft.id != null && draft.id!.isNotEmpty;
      final payload = draft.toPayload(isUpdate: isUpdate);
      String productId;
      if (isUpdate) {
        productId = draft.id!;
        await _supabase.from('products').update(payload).eq('id', productId);
      } else {
        final inserted = await _supabase
            .from('products')
            .insert(payload)
            .select('id')
            .single();
        productId = '${inserted['id']}';
      }

      final imageUrl = (draft.imageUrl ?? '').trim();
      if (imageUrl.isNotEmpty) {
        try {
          await _supabase
              .from('product_images')
              .update({'is_primary': false})
              .eq('product_id', productId);
          final existingImg = await _supabase
              .from('product_images')
              .select('id')
              .eq('product_id', productId)
              .eq('image_url', imageUrl)
              .maybeSingle();
          if (existingImg != null) {
            await _supabase
                .from('product_images')
                .update({'is_primary': true, 'sort_order': 0})
                .eq('id', existingImg['id']);
          } else {
            await _supabase.from('product_images').insert({
              'product_id': productId,
              'image_url': imageUrl,
              'is_primary': true,
              'sort_order': 0,
            });
          }
        } catch (_) {
          // Product row is already saved; gallery sync is best-effort.
        }
      }
    } catch (error) {
      _fail(error, 'Could not save product.');
    }
  }

  @override
  Future<String> uploadProductImage({
    required Uint8List bytes,
    required String fileName,
  }) async {
    try {
      final ext = fileName.contains('.')
          ? fileName.split('.').last.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '')
          : 'jpg';
      final safeExt = ext.isEmpty ? 'jpg' : ext;
      final contentType = switch (safeExt) {
        'png' => 'image/png',
        'webp' => 'image/webp',
        'gif' => 'image/gif',
        _ => 'image/jpeg',
      };
      final path =
          'products/${DateTime.now().millisecondsSinceEpoch}_${slugifyText(fileName.split('.').first)}.$safeExt';
      await _supabase.storage.from('product-images').uploadBinary(
        path,
        bytes,
        fileOptions: FileOptions(contentType: contentType, upsert: false),
      );
      return _supabase.storage.from('product-images').getPublicUrl(path);
    } catch (error) {
      _fail(error, 'Could not upload product photo.');
    }
  }

  @override
  Future<void> updateProductStock(String productId, int stock) async {
    try {
      await _supabase
          .from('products')
          .update({
            'stock': stock < 0 ? 0 : stock,
            if (stock <= 0) 'status': 'out_of_stock',
          })
          .eq('id', productId);
    } catch (error) {
      _fail(error, 'Could not update stock.');
    }
  }

  @override
  Future<void> updateProductStatus(String productId, String status) async {
    try {
      await _supabase
          .from('products')
          .update({'status': status})
          .eq('id', productId);
    } catch (error) {
      _fail(error, 'Could not update product status.');
    }
  }

  @override
  Future<void> deleteProduct(String productId) async {
    try {
      await _supabase.from('products').delete().eq('id', productId);
    } catch (error) {
      _fail(error, 'Could not delete product.');
    }
  }

  @override
  Future<List<AdminCategory>> fetchCategories() async {
    try {
      final results = await Future.wait<dynamic>([
        _supabase
            .from('categories')
            .select('id,name,slug,icon,sort_order,is_active')
            .order('sort_order', ascending: true),
        _supabase.from('products').select('category_id').limit(2000),
      ]);
      final counts = <String, int>{};
      for (final row in results[1] as List) {
        final cid = (row as Map)['category_id'] as String?;
        if (cid != null) counts[cid] = (counts[cid] ?? 0) + 1;
      }
      return (results[0] as List)
          .map((e) {
            final map = Map<String, dynamic>.from(e as Map);
            final id = '${map['id'] ?? ''}';
            return AdminCategory.fromJson(map, productCount: counts[id] ?? 0);
          })
          .toList();
    } catch (error) {
      _fail(error, 'Could not load categories.');
    }
  }

  @override
  Future<void> createCategory({
    required String name,
    String? icon,
    int? sortOrder,
  }) async {
    try {
      await _supabase.from('categories').insert({
        'name': name.trim(),
        'slug': slugifyText(name),
        'icon': (icon ?? '').trim().isEmpty ? null : icon!.trim(),
        'sort_order': sortOrder ?? 0,
      });
    } catch (error) {
      _fail(error, 'Could not create category.');
    }
  }

  @override
  Future<void> updateCategory({
    required String id,
    required String name,
    String? icon,
    bool? isActive,
    int? sortOrder,
  }) async {
    try {
      await _supabase
          .from('categories')
          .update({
            'name': name.trim(),
            'slug': slugifyText(name),
            'icon': (icon ?? '').trim().isEmpty ? null : icon!.trim(),
            'is_active': ?isActive,
            'sort_order': ?sortOrder,
          })
          .eq('id', id);
    } catch (error) {
      _fail(error, 'Could not update category.');
    }
  }

  @override
  Future<void> deleteCategory(String id) async {
    try {
      await _supabase.from('categories').delete().eq('id', id);
    } catch (error) {
      _fail(error, 'Could not delete category.');
    }
  }

  @override
  Future<List<AdminCoupon>> fetchCoupons() async {
    try {
      final rows = await _supabase
          .from('coupons')
          .select('*')
          .order('created_at', ascending: false);
      return (rows as List)
          .map((e) => AdminCoupon.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    } catch (error) {
      _fail(error, 'Could not load coupons.');
    }
  }

  @override
  Future<void> createCoupon({
    required String code,
    int? percentOff,
    double? amountOff,
    double minOrder = 0,
    int? usageLimit,
    DateTime? expiresAt,
    bool isActive = true,
  }) async {
    try {
      await _supabase.from('coupons').insert({
        'code': code.trim().toUpperCase(),
        'percent_off': percentOff,
        'amount_off': amountOff,
        'min_order': minOrder,
        'usage_limit': usageLimit,
        'expires_at': expiresAt?.toUtc().toIso8601String(),
        'is_active': isActive,
      });
    } catch (error) {
      _fail(error, 'Could not create coupon.');
    }
  }

  @override
  Future<void> toggleCoupon(String id, bool isActive) async {
    try {
      await _supabase
          .from('coupons')
          .update({'is_active': isActive})
          .eq('id', id);
    } catch (error) {
      _fail(error, 'Could not update coupon.');
    }
  }

  @override
  Future<void> deleteCoupon(String id) async {
    try {
      await _supabase.from('coupons').delete().eq('id', id);
    } catch (error) {
      _fail(error, 'Could not delete coupon.');
    }
  }

  @override
  Future<List<AdminBanner>> fetchBanners() async {
    try {
      final rows = await _supabase
          .from('banners')
          .select('*')
          .order('sort_order', ascending: true);
      return (rows as List)
          .map((e) => AdminBanner.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    } catch (error) {
      _fail(error, 'Could not load banners.');
    }
  }

  @override
  Future<void> createBanner({
    required String title,
    String? subtitle,
    String? imageUrl,
    String? linkUrl,
    int sortOrder = 0,
    bool isActive = true,
  }) async {
    try {
      await _supabase.from('banners').insert({
        'title': title.trim(),
        'subtitle': (subtitle ?? '').trim().isEmpty ? null : subtitle!.trim(),
        'image_url': (imageUrl ?? '').trim().isEmpty ? null : imageUrl!.trim(),
        'link_url': (linkUrl ?? '').trim().isEmpty ? null : linkUrl!.trim(),
        'sort_order': sortOrder,
        'is_active': isActive,
      });
    } catch (error) {
      _fail(error, 'Could not create banner.');
    }
  }

  @override
  Future<void> toggleBanner(String id, bool isActive) async {
    try {
      await _supabase
          .from('banners')
          .update({'is_active': isActive})
          .eq('id', id);
    } catch (error) {
      _fail(error, 'Could not update banner.');
    }
  }

  @override
  Future<void> deleteBanner(String id) async {
    try {
      await _supabase.from('banners').delete().eq('id', id);
    } catch (error) {
      _fail(error, 'Could not delete banner.');
    }
  }

  @override
  Future<List<AdminFlashSale>> fetchFlashSales() async {
    try {
      final rows = await _supabase
          .from('flash_sales')
          .select('*')
          .order('ends_at', ascending: false);
      return (rows as List)
          .map(
            (e) =>
                AdminFlashSale.fromJson(Map<String, dynamic>.from(e as Map)),
          )
          .toList();
    } catch (error) {
      _fail(error, 'Could not load flash sales.');
    }
  }

  @override
  Future<void> createFlashSale({
    required String title,
    required DateTime startsAt,
    required DateTime endsAt,
    bool isActive = true,
  }) async {
    try {
      await _supabase.from('flash_sales').insert({
        'title': title.trim(),
        'starts_at': startsAt.toUtc().toIso8601String(),
        'ends_at': endsAt.toUtc().toIso8601String(),
        'is_active': isActive,
      });
    } catch (error) {
      _fail(error, 'Could not create flash sale.');
    }
  }

  @override
  Future<void> toggleFlashSale(String id, bool isActive) async {
    try {
      await _supabase
          .from('flash_sales')
          .update({'is_active': isActive})
          .eq('id', id);
    } catch (error) {
      _fail(error, 'Could not update flash sale.');
    }
  }

  @override
  Future<void> deleteFlashSale(String id) async {
    try {
      await _supabase.from('flash_sales').delete().eq('id', id);
    } catch (error) {
      _fail(error, 'Could not delete flash sale.');
    }
  }

  @override
  Future<({List<AdminSeller> sellers, List<AdminSellerProduct> products})>
  fetchSellersAndProducts() async {
    try {
      final results = await Future.wait<dynamic>([
        _supabase
            .from('sellers')
            .select('*')
            .order('created_at', ascending: false),
        _supabase
            .from('seller_payout_accounts')
            .select(
              'seller_id,bank_name,account_number,account_name,subaccount_active',
            ),
        _supabase
            .from('seller_transactions')
            .select(
              'seller_id,gross_amount,commission_amount,seller_amount,settlement_status',
            ),
        _supabase
            .from('products')
            .select(
              'id,seller_id,name,slug,price,image_url,review_status,review_note,created_at,sellers(id,business_name)',
            )
            .not('seller_id', 'is', null)
            .order('created_at', ascending: false)
            .limit(200),
      ]);

      final sellerRows = results[0] as List;
      final accountRows = results[1] as List;
      final ledgerRows = results[2] as List;
      final productRows = results[3] as List;

      final byAccount = <String, Map<String, dynamic>>{};
      for (final a in accountRows) {
        final m = Map<String, dynamic>.from(a as Map);
        byAccount['${m['seller_id']}'] = m;
      }

      final products = productRows.map((p) {
        final m = Map<String, dynamic>.from(p as Map);
        final sellerMap = m['sellers'] is Map
            ? Map<String, dynamic>.from(m['sellers'] as Map)
            : null;
        return AdminSellerProduct(
          id: '${m['id'] ?? ''}',
          sellerId: '${m['seller_id'] ?? ''}',
          sellerName: '${sellerMap?['business_name'] ?? 'Seller'}',
          name: '${m['name'] ?? 'Untitled'}',
          slug: '${m['slug'] ?? ''}',
          price: (m['price'] as num?)?.toDouble() ?? 0,
          imageUrl: m['image_url'] as String?,
          reviewStatus: '${m['review_status'] ?? 'pending_review'}',
          reviewNote: m['review_note'] as String?,
          createdAt: m['created_at'] != null
              ? DateTime.tryParse('${m['created_at']}')
              : null,
        );
      }).toList();

      final sellers = sellerRows.map((s) {
        final m = Map<String, dynamic>.from(s as Map);
        final id = '${m['id'] ?? ''}';
        final account = byAccount[id];
        double sales = 0;
        double commission = 0;
        double available = 0;
        double settled = 0;
        for (final tx in ledgerRows) {
          final tm = tx as Map;
          if ('${tm['seller_id']}' != id) continue;
          final st = '${tm['settlement_status'] ?? ''}';
          if (st == 'refunded') continue;
          sales += (tm['gross_amount'] as num?)?.toDouble() ?? 0;
          commission += (tm['commission_amount'] as num?)?.toDouble() ?? 0;
          final share = (tm['seller_amount'] as num?)?.toDouble() ?? 0;
          if (st == 'eligible') available += share;
          if (st == 'settled') settled += share;
        }
        return AdminSeller(
          id: id,
          businessName: '${m['business_name'] ?? ''}',
          fullName: '${m['full_name'] ?? ''}',
          email: '${m['email'] ?? ''}',
          phone: '${m['phone'] ?? ''}',
          city: '${m['city'] ?? ''}',
          state: '${m['state'] ?? ''}',
          country: '${m['country'] ?? 'Nigeria'}',
          status: '${m['status'] ?? 'pending'}',
          rejectionReason: m['rejection_reason'] as String?,
          createdAt: m['created_at'] != null
              ? DateTime.tryParse('${m['created_at']}')
              : null,
          bankName: account?['bank_name'] as String?,
          accountMasked: account == null
              ? null
              : _maskAccount(account['account_number'] as String?),
          accountName: account?['account_name'] as String?,
          splitReady: account?['subaccount_active'] == true,
          productCount: products.where((p) => p.sellerId == id).length,
          sales: sales,
          commission: commission,
          available: available,
          settled: settled,
        );
      }).toList();

      return (sellers: sellers, products: products);
    } catch (error) {
      _fail(error, 'Could not load sellers.');
    }
  }

  @override
  Future<void> updateSellerStatus(
    String sellerId,
    String status, {
    String? reason,
  }) async {
    try {
      await _supabase
          .from('sellers')
          .update({
            'status': status,
            'rejection_reason': (reason ?? '').trim().isEmpty
                ? null
                : reason!.trim(),
          })
          .eq('id', sellerId);
    } catch (error) {
      _fail(error, 'Could not update seller status.');
    }
  }

  @override
  Future<void> updateSellerProductReview(
    String productId,
    String reviewStatus, {
    String? note,
  }) async {
    try {
      await _supabase
          .from('products')
          .update({
            'review_status': reviewStatus,
            'review_note': (note ?? '').trim().isEmpty ? null : note!.trim(),
            if (reviewStatus == 'approved') 'status': 'published',
          })
          .eq('id', productId);
    } catch (error) {
      _fail(error, 'Could not update seller product status.');
    }
  }

  @override
  Future<List<AdminCustomer>> fetchCustomers() async {
    try {
      final results = await Future.wait<dynamic>([
        _supabase
            .from('profiles')
            .select('id,full_name,phone,email,created_at')
            .order('created_at', ascending: false)
            .limit(500),
        _supabase
            .from('orders')
            .select('user_id,total,payment_status,created_at')
            .not('user_id', 'is', null)
            .limit(2000),
        _supabase.from('user_roles').select('user_id,role'),
      ]);

      final rolesByUser = <String, List<String>>{};
      for (final r in results[2] as List) {
        final m = r as Map;
        final uid = '${m['user_id']}';
        rolesByUser.putIfAbsent(uid, () => []).add('${m['role']}');
      }

      final orderStats =
          <String, ({int orders, int paid, double spend, DateTime? last})>{};
      for (final o in results[1] as List) {
        final m = o as Map;
        final uid = m['user_id'] as String?;
        if (uid == null) continue;
        final prev =
            orderStats[uid] ?? (orders: 0, paid: 0, spend: 0.0, last: null);
        final isPaid = m['payment_status'] == 'paid';
        final created = m['created_at'] != null
            ? DateTime.tryParse('${m['created_at']}')
            : null;
        final last = (prev.last == null ||
                (created != null && created.isAfter(prev.last!)))
            ? created
            : prev.last;
        orderStats[uid] = (
          orders: prev.orders + 1,
          paid: prev.paid + (isPaid ? 1 : 0),
          spend: prev.spend + (isPaid ? ((m['total'] as num?)?.toDouble() ?? 0) : 0),
          last: last,
        );
      }

      return (results[0] as List).map((p) {
        final m = Map<String, dynamic>.from(p as Map);
        final id = '${m['id'] ?? ''}';
        final st = orderStats[id];
        return AdminCustomer(
          id: id,
          fullName: m['full_name'] as String?,
          email: m['email'] as String?,
          phone: m['phone'] as String?,
          createdAt: m['created_at'] != null
              ? DateTime.tryParse('${m['created_at']}')
              : null,
          roles: rolesByUser[id] ?? const [],
          ordersCount: st?.orders ?? 0,
          paidOrdersCount: st?.paid ?? 0,
          totalSpend: st?.spend ?? 0,
          lastOrderAt: st?.last,
        );
      }).toList();
    } catch (error) {
      _fail(error, 'Could not load customers.');
    }
  }

  @override
  Future<List<AdminReview>> fetchReviews() async {
    try {
      final rows = await _supabase
          .from('reviews')
          .select(
            'id,rating,comment,author_name,is_verified,created_at,product_id,products(name,slug)',
          )
          .order('created_at', ascending: false)
          .limit(300);
      return (rows as List)
          .map((e) => AdminReview.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    } catch (error) {
      _fail(error, 'Could not load reviews.');
    }
  }

  @override
  Future<void> deleteReview(String reviewId) async {
    try {
      await _supabase.from('reviews').delete().eq('id', reviewId);
    } catch (error) {
      _fail(error, 'Could not delete review.');
    }
  }

  @override
  Future<AdminFinanceReport> fetchFinanceReport() async {
    try {
      final results = await Future.wait<dynamic>([
        _supabase
            .from('payments')
            .select(
              'id,order_id,provider,provider_tx_id,tx_ref,amount,status,verified_at,created_at,customer_email,orders(reference,customer_name,status)',
            )
            .order('created_at', ascending: false)
            .limit(300),
        _supabase
            .from('orders')
            .select('total,status,payment_status,created_at')
            .order('created_at', ascending: false)
            .limit(1000),
        _supabase
            .from('seller_transactions')
            .select('commission_amount,seller_amount,settlement_status')
            .limit(1000),
        _supabase
            .from('seller_settlements')
            .select('*')
            .order('requested_at', ascending: false)
            .limit(100),
        _supabase.from('sellers').select('id,business_name'),
      ]);

      final payments = (results[0] as List)
          .map((e) => AdminPayment.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();

      final buckets = <String, ({String label, double revenue, int paid})>{};
      double totalPaidRevenue = 0;
      int totalPaidOrders = 0;
      for (final o in results[1] as List) {
        final m = o as Map;
        if (m['payment_status'] != 'paid' || m['status'] == 'cancelled') {
          continue;
        }
        final amt = (m['total'] as num?)?.toDouble() ?? 0;
        totalPaidRevenue += amt;
        totalPaidOrders++;
        final dt = m['created_at'] != null
            ? DateTime.tryParse('${m['created_at']}')?.toLocal()
            : null;
        if (dt != null) {
          final key = _monthKey(dt);
          final label = DateFormat('MMMM yyyy').format(dt);
          final prev = buckets[key] ?? (label: label, revenue: 0.0, paid: 0);
          buckets[key] = (
            label: label,
            revenue: prev.revenue + amt,
            paid: prev.paid + 1,
          );
        }
      }

      final sortedKeys = buckets.keys.toList()..sort((a, b) => b.compareTo(a));
      final monthly = sortedKeys.map((key) {
        final b = buckets[key]!;
        return MonthlyRevenueBucket(
          key: key,
          label: b.label,
          revenue: b.revenue,
          paidOrders: b.paid,
        );
      }).toList();

      double totalCommission = 0;
      double totalSellerEarnings = 0;
      for (final tx in results[2] as List) {
        final m = tx as Map;
        if (m['settlement_status'] == 'refunded') continue;
        totalCommission += (m['commission_amount'] as num?)?.toDouble() ?? 0;
        totalSellerEarnings += (m['seller_amount'] as num?)?.toDouble() ?? 0;
      }

      final sellerNames = <String, String>{};
      for (final s in results[4] as List) {
        final m = s as Map;
        sellerNames['${m['id']}'] = '${m['business_name'] ?? 'Seller'}';
      }

      final settlements = (results[3] as List).map((r) {
        final m = Map<String, dynamic>.from(r as Map);
        return AdminSettlement(
          id: '${m['id'] ?? ''}',
          sellerName: sellerNames['${m['seller_id']}'] ?? 'Seller',
          amount: (m['amount'] as num?)?.toDouble() ?? 0,
          status: '${m['status'] ?? 'pending'}',
          bankName: m['bank_name'] as String?,
          accountMasked: m['account_number_masked'] as String?,
          accountName: m['account_name'] as String?,
          requestedAt: m['requested_at'] != null
              ? DateTime.tryParse('${m['requested_at']}')
              : null,
          processedAt: m['processed_at'] != null
              ? DateTime.tryParse('${m['processed_at']}')
              : null,
          adminNote: m['admin_note'] as String?,
        );
      }).toList();

      return AdminFinanceReport(
        payments: payments,
        monthlyRevenue: monthly,
        settlements: settlements,
        totalPaidRevenue: totalPaidRevenue,
        totalPaidOrders: totalPaidOrders,
        totalCommission: totalCommission,
        totalSellerEarnings: totalSellerEarnings,
      );
    } catch (error) {
      _fail(error, 'Could not load finance report.');
    }
  }

  @override
  Future<AdminSetupBundle> fetchSetupBundle() async {
    try {
      final results = await Future.wait<dynamic>([
        _supabase
            .from('notification_settings')
            .select('*')
            .eq('id', true)
            .maybeSingle(),
        _supabase
            .from('marketplace_settings')
            .select('*')
            .eq('id', true)
            .maybeSingle(),
        _supabase
            .from('audit_logs')
            .select('id,action,entity,entity_id,actor_email,created_at')
            .order('created_at', ascending: false)
            .limit(40),
        _supabase.from('categories').select('id').eq('is_active', true),
        _supabase.from('products').select('id').eq('status', 'published'),
        _supabase.from('banners').select('id').eq('is_active', true),
        _supabase.from('coupons').select('id').eq('is_active', true),
        _supabase.from('flash_sales').select('id').eq('is_active', true),
        _supabase.from('sellers').select('id').eq('status', 'pending'),
        _supabase.from('orders').select('id').eq('status', 'pending'),
      ]);

      final notifMap = results[0] as Map<String, dynamic>?;
      final marketMap = results[1] as Map<String, dynamic>?;
      final audits = (results[2] as List)
          .map(
            (e) => AdminAuditEntry.fromJson(Map<String, dynamic>.from(e as Map)),
          )
          .toList();

      return AdminSetupBundle(
        notificationSettings: notifMap == null
            ? null
            : AdminNotificationSettings.fromJson(notifMap),
        marketplaceSettings: marketMap == null
            ? null
            : AdminMarketplaceSettings.fromJson(marketMap),
        auditLog: audits,
        categoriesCount: (results[3] as List).length,
        publishedProductsCount: (results[4] as List).length,
        activeBannersCount: (results[5] as List).length,
        activeCouponsCount: (results[6] as List).length,
        activeFlashSalesCount: (results[7] as List).length,
        pendingSellersCount: (results[8] as List).length,
        pendingOrdersCount: (results[9] as List).length,
      );
    } catch (error) {
      _fail(error, 'Could not load setup configuration.');
    }
  }

  @override
  Future<void> saveNotificationSettings(
    AdminNotificationSettings settings,
  ) async {
    try {
      await _supabase
          .from('notification_settings')
          .update(settings.toJson())
          .eq('id', true);
    } catch (error) {
      _fail(error, 'Could not save notification settings.');
    }
  }
}
