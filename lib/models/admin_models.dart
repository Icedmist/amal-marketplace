import 'order.dart';
import 'product.dart';

double _toDouble(dynamic value) {
  if (value is num) return value.toDouble();
  return double.tryParse('${value ?? ''}') ?? 0;
}

int _toInt(dynamic value) {
  if (value is num) return value.toInt();
  return int.tryParse('${value ?? ''}') ?? 0;
}

DateTime? _toDate(dynamic value) {
  if (value == null) return null;
  return DateTime.tryParse('$value');
}

String slugifyText(String input) {
  final lower = input.trim().toLowerCase();
  final cleaned = lower
      .replaceAll(RegExp(r'[^a-z0-9\s-]'), '')
      .replaceAll(RegExp(r'[\s_-]+'), '-')
      .replaceAll(RegExp(r'^-+|-+$'), '');
  return cleaned.isEmpty ? 'item-${DateTime.now().millisecondsSinceEpoch}' : cleaned;
}

/* ---------------------------------------------------------------- overview */

class AdminOverviewStats {
  const AdminOverviewStats({
    required this.productCount,
    required this.activeProducts,
    required this.lowStock,
    required this.outOfStock,
    required this.orderCount,
    required this.paidOrders,
    required this.pendingPayments,
    required this.customersCount,
    required this.unitsSold,
    required this.thisMonthRevenue,
    required this.prevMonthRevenue,
    required this.bestSellers,
    required this.needsAttention,
    required this.recentOrders,
    required this.recentPayments,
  });

  final int productCount;
  final int activeProducts;
  final int lowStock;
  final int outOfStock;
  final int orderCount;
  final int paidOrders;
  final int pendingPayments;
  final int customersCount;
  final int unitsSold;
  final double thisMonthRevenue;
  final double prevMonthRevenue;
  final List<Product> bestSellers;
  final List<Product> needsAttention;
  final List<OrderSummary> recentOrders;
  final List<AdminPayment> recentPayments;

  int? get monthOverMonthPercent {
    if (prevMonthRevenue <= 0) return null;
    return (((thisMonthRevenue - prevMonthRevenue) / prevMonthRevenue) * 100)
        .round();
  }
}

/* ------------------------------------------------------------------ orders */

class AdminOrder {
  const AdminOrder({
    required this.id,
    required this.reference,
    required this.customerName,
    required this.customerPhone,
    this.customerEmail,
    required this.deliveryAddress,
    required this.deliveryCity,
    required this.deliveryState,
    required this.deliveryMethod,
    required this.paymentMethod,
    required this.paymentStatus,
    required this.status,
    required this.subtotal,
    required this.discount,
    required this.deliveryFee,
    required this.total,
    this.createdAt,
    this.txRef,
    this.verifiedAt,
    this.items = const [],
  });

  final String id;
  final String reference;
  final String customerName;
  final String customerPhone;
  final String? customerEmail;
  final String deliveryAddress;
  final String deliveryCity;
  final String deliveryState;
  final String deliveryMethod;
  final String paymentMethod;
  final String paymentStatus;
  final String status;
  final double subtotal;
  final double discount;
  final double deliveryFee;
  final double total;
  final DateTime? createdAt;
  final String? txRef;
  final DateTime? verifiedAt;
  final List<OrderLine> items;

  factory AdminOrder.fromJson(Map<String, dynamic> json) {
    final rawItems = json['order_items'];
    final rawPayments = json['payments'];
    String? txRef;
    DateTime? verifiedAt;
    if (rawPayments is List && rawPayments.isNotEmpty) {
      final first = rawPayments.first;
      if (first is Map) {
        txRef = first['tx_ref'] as String?;
        verifiedAt = _toDate(first['verified_at']);
      }
    }
    return AdminOrder(
      id: '${json['id'] ?? ''}',
      reference: '${json['reference'] ?? ''}',
      customerName: '${json['customer_name'] ?? ''}',
      customerPhone: '${json['customer_phone'] ?? ''}',
      customerEmail: json['customer_email'] as String?,
      deliveryAddress: '${json['delivery_address'] ?? ''}',
      deliveryCity: '${json['delivery_city'] ?? ''}',
      deliveryState: '${json['delivery_state'] ?? ''}',
      deliveryMethod: '${json['delivery_method'] ?? 'standard'}',
      paymentMethod: '${json['payment_method'] ?? 'whatsapp'}',
      paymentStatus: '${json['payment_status'] ?? 'pending'}',
      status: '${json['status'] ?? 'pending'}',
      subtotal: _toDouble(json['subtotal']),
      discount: _toDouble(json['discount']),
      deliveryFee: _toDouble(json['delivery_fee']),
      total: _toDouble(json['total']),
      createdAt: _toDate(json['created_at']),
      txRef: txRef,
      verifiedAt: verifiedAt,
      items: rawItems is List
          ? rawItems
                .whereType<Map>()
                .map((e) => OrderLine.fromJson(Map<String, dynamic>.from(e)))
                .toList()
          : const [],
    );
  }
}

/* ---------------------------------------------------------------- products */

class AdminProductDraft {
  const AdminProductDraft({
    this.id,
    this.slug,
    required this.name,
    this.description,
    this.brand,
    this.sku,
    this.categoryId,
    required this.price,
    this.salePrice,
    required this.stock,
    this.soldCount = 0,
    this.colors = const [],
    this.sizes = const [],
    this.imageUrl,
    this.videoUrl,
    this.status = 'published',
    this.isFeatured = false,
    this.isTrending = false,
    this.isNewArrival = false,
    this.isBestSeller = false,
    this.isFlashSale = false,
    this.isDailyDeal = false,
  });

  final String? id;
  final String? slug;
  final String name;
  final String? description;
  final String? brand;
  final String? sku;
  final String? categoryId;
  final double price;
  final double? salePrice;
  final int stock;
  final int soldCount;
  final List<String> colors;
  final List<String> sizes;
  final String? imageUrl;
  final String? videoUrl;
  final String status;
  final bool isFeatured;
  final bool isTrending;
  final bool isNewArrival;
  final bool isBestSeller;
  final bool isFlashSale;
  final bool isDailyDeal;

  Map<String, dynamic> toPayload({bool isUpdate = false}) {
    final explicitSlug = (slug ?? '').trim();
    final generatedSlug =
        '${slugifyText(name)}-${(DateTime.now().millisecondsSinceEpoch % 100000).toRadixString(36)}';
    return {
      'name': name.trim(),
      if (!isUpdate)
        'slug': explicitSlug.isNotEmpty ? explicitSlug : generatedSlug
      else if (explicitSlug.isNotEmpty)
        'slug': explicitSlug,
      'description': (description ?? '').trim().isEmpty
          ? null
          : description!.trim(),
      'brand': (brand ?? '').trim().isEmpty ? null : brand!.trim(),
      'sku': (sku ?? '').trim().isEmpty ? null : sku!.trim(),
      'category_id': (categoryId ?? '').trim().isEmpty ? null : categoryId,
      'price': price,
      'sale_price': salePrice,
      'stock': stock,
      'sold_count': soldCount < 0 ? 0 : soldCount,
      'colors': colors,
      'sizes': sizes,
      'image_url': (imageUrl ?? '').trim().isEmpty ? null : imageUrl!.trim(),
      'video_url': (videoUrl ?? '').trim().isEmpty ? null : videoUrl!.trim(),
      'status': status,
      'is_featured': isFeatured,
      'is_trending': isTrending,
      'is_new_arrival': isNewArrival,
      'is_best_seller': isBestSeller,
      'is_flash_sale': isFlashSale,
      'is_daily_deal': isDailyDeal,
    };
  }
}

/* -------------------------------------------------------------- categories */

class AdminCategory {
  const AdminCategory({
    required this.id,
    required this.name,
    required this.slug,
    this.icon,
    required this.sortOrder,
    required this.isActive,
    this.productCount = 0,
  });

  final String id;
  final String name;
  final String slug;
  final String? icon;
  final int sortOrder;
  final bool isActive;
  final int productCount;

  factory AdminCategory.fromJson(
    Map<String, dynamic> json, {
    int productCount = 0,
  }) {
    return AdminCategory(
      id: '${json['id'] ?? ''}',
      name: '${json['name'] ?? 'Category'}',
      slug: '${json['slug'] ?? ''}',
      icon: json['icon'] as String?,
      sortOrder: _toInt(json['sort_order']),
      isActive: json['is_active'] != false,
      productCount: productCount,
    );
  }
}

/* -------------------------------------------------------------- promotions */

class AdminCoupon {
  const AdminCoupon({
    required this.id,
    required this.code,
    this.percentOff,
    this.amountOff,
    required this.minOrder,
    this.usageLimit,
    required this.usedCount,
    this.expiresAt,
    required this.isActive,
  });

  final String id;
  final String code;
  final int? percentOff;
  final double? amountOff;
  final double minOrder;
  final int? usageLimit;
  final int usedCount;
  final DateTime? expiresAt;
  final bool isActive;

  bool get isExpired =>
      expiresAt != null && expiresAt!.isBefore(DateTime.now());

  factory AdminCoupon.fromJson(Map<String, dynamic> json) {
    return AdminCoupon(
      id: '${json['id'] ?? ''}',
      code: '${json['code'] ?? ''}',
      percentOff: json['percent_off'] == null
          ? null
          : _toInt(json['percent_off']),
      amountOff: json['amount_off'] == null
          ? null
          : _toDouble(json['amount_off']),
      minOrder: _toDouble(json['min_order']),
      usageLimit: json['usage_limit'] == null
          ? null
          : _toInt(json['usage_limit']),
      usedCount: _toInt(json['used_count']),
      expiresAt: _toDate(json['expires_at']),
      isActive: json['is_active'] != false,
    );
  }
}

class AdminBanner {
  const AdminBanner({
    required this.id,
    required this.title,
    this.subtitle,
    this.imageUrl,
    this.linkUrl,
    required this.sortOrder,
    required this.isActive,
  });

  final String id;
  final String title;
  final String? subtitle;
  final String? imageUrl;
  final String? linkUrl;
  final int sortOrder;
  final bool isActive;

  factory AdminBanner.fromJson(Map<String, dynamic> json) {
    return AdminBanner(
      id: '${json['id'] ?? ''}',
      title: '${json['title'] ?? ''}',
      subtitle: json['subtitle'] as String?,
      imageUrl: json['image_url'] as String?,
      linkUrl: json['link_url'] as String?,
      sortOrder: _toInt(json['sort_order']),
      isActive: json['is_active'] != false,
    );
  }
}

class AdminFlashSale {
  const AdminFlashSale({
    required this.id,
    required this.title,
    required this.startsAt,
    required this.endsAt,
    required this.isActive,
  });

  final String id;
  final String title;
  final DateTime startsAt;
  final DateTime endsAt;
  final bool isActive;

  String get stateLabel {
    if (!isActive) return 'Inactive';
    final now = DateTime.now();
    if (now.isBefore(startsAt)) return 'Upcoming';
    if (now.isAfter(endsAt)) return 'Ended';
    return 'Live';
  }

  factory AdminFlashSale.fromJson(Map<String, dynamic> json) {
    return AdminFlashSale(
      id: '${json['id'] ?? ''}',
      title: '${json['title'] ?? ''}',
      startsAt: _toDate(json['starts_at']) ?? DateTime.now(),
      endsAt: _toDate(json['ends_at']) ?? DateTime.now(),
      isActive: json['is_active'] != false,
    );
  }
}

/* ----------------------------------------------------------------- sellers */

class AdminSeller {
  const AdminSeller({
    required this.id,
    required this.businessName,
    required this.fullName,
    required this.email,
    required this.phone,
    required this.city,
    required this.state,
    required this.country,
    required this.status,
    this.rejectionReason,
    this.createdAt,
    this.bankName,
    this.accountMasked,
    this.accountName,
    this.splitReady = false,
    this.productCount = 0,
    this.sales = 0,
    this.commission = 0,
    this.available = 0,
    this.settled = 0,
  });

  final String id;
  final String businessName;
  final String fullName;
  final String email;
  final String phone;
  final String city;
  final String state;
  final String country;
  final String status;
  final String? rejectionReason;
  final DateTime? createdAt;
  final String? bankName;
  final String? accountMasked;
  final String? accountName;
  final bool splitReady;
  final int productCount;
  final double sales;
  final double commission;
  final double available;
  final double settled;
}

class AdminSellerProduct {
  const AdminSellerProduct({
    required this.id,
    required this.sellerId,
    required this.sellerName,
    required this.name,
    required this.slug,
    required this.price,
    this.imageUrl,
    required this.reviewStatus,
    this.reviewNote,
    this.createdAt,
  });

  final String id;
  final String sellerId;
  final String sellerName;
  final String name;
  final String slug;
  final double price;
  final String? imageUrl;
  final String reviewStatus;
  final String? reviewNote;
  final DateTime? createdAt;
}

/* --------------------------------------------------------------- customers */

class AdminCustomer {
  const AdminCustomer({
    required this.id,
    this.fullName,
    this.email,
    this.phone,
    this.createdAt,
    this.roles = const [],
    this.ordersCount = 0,
    this.paidOrdersCount = 0,
    this.totalSpend = 0,
    this.lastOrderAt,
  });

  final String id;
  final String? fullName;
  final String? email;
  final String? phone;
  final DateTime? createdAt;
  final List<String> roles;
  final int ordersCount;
  final int paidOrdersCount;
  final double totalSpend;
  final DateTime? lastOrderAt;
}

/* ----------------------------------------------------------------- reviews */

class AdminReview {
  const AdminReview({
    required this.id,
    required this.productId,
    this.productName,
    this.productSlug,
    required this.rating,
    this.comment,
    this.authorName,
    required this.isVerified,
    this.createdAt,
  });

  final String id;
  final String productId;
  final String? productName;
  final String? productSlug;
  final int rating;
  final String? comment;
  final String? authorName;
  final bool isVerified;
  final DateTime? createdAt;

  factory AdminReview.fromJson(Map<String, dynamic> json) {
    final prod = json['products'] is Map
        ? Map<String, dynamic>.from(json['products'] as Map)
        : null;
    return AdminReview(
      id: '${json['id'] ?? ''}',
      productId: '${json['product_id'] ?? ''}',
      productName: prod?['name'] as String?,
      productSlug: prod?['slug'] as String?,
      rating: _toInt(json['rating']).clamp(1, 5),
      comment: json['comment'] as String?,
      authorName: json['author_name'] as String?,
      isVerified: json['is_verified'] == true,
      createdAt: _toDate(json['created_at']),
    );
  }
}

/* ------------------------------------------------------- payments/revenue */

class AdminPayment {
  const AdminPayment({
    required this.id,
    required this.orderId,
    this.orderReference,
    this.customerName,
    this.customerEmail,
    required this.provider,
    this.providerTxId,
    this.txRef,
    required this.amount,
    required this.status,
    this.verifiedAt,
    this.createdAt,
    this.orderStatus,
  });

  final String id;
  final String orderId;
  final String? orderReference;
  final String? customerName;
  final String? customerEmail;
  final String provider;
  final String? providerTxId;
  final String? txRef;
  final double amount;
  final String status;
  final DateTime? verifiedAt;
  final DateTime? createdAt;
  final String? orderStatus;

  bool get isVerified => status == 'paid' && verifiedAt != null;

  factory AdminPayment.fromJson(Map<String, dynamic> json) {
    final order = json['orders'] is Map
        ? Map<String, dynamic>.from(json['orders'] as Map)
        : null;
    return AdminPayment(
      id: '${json['id'] ?? ''}',
      orderId: '${json['order_id'] ?? ''}',
      orderReference: order?['reference'] as String?,
      customerName: order?['customer_name'] as String?,
      customerEmail: json['customer_email'] as String?,
      provider: '${json['provider'] ?? 'paystack'}',
      providerTxId: json['provider_tx_id'] as String?,
      txRef: json['tx_ref'] as String?,
      amount: _toDouble(json['amount']),
      status: '${json['status'] ?? 'pending'}',
      verifiedAt: _toDate(json['verified_at']),
      createdAt: _toDate(json['created_at']),
      orderStatus: order?['status'] as String?,
    );
  }
}

class MonthlyRevenueBucket {
  const MonthlyRevenueBucket({
    required this.key,
    required this.label,
    required this.revenue,
    required this.paidOrders,
  });

  final String key;
  final String label;
  final double revenue;
  final int paidOrders;

  double get averageOrderValue => paidOrders == 0 ? 0 : revenue / paidOrders;
}

class AdminSettlement {
  const AdminSettlement({
    required this.id,
    required this.sellerName,
    required this.amount,
    required this.status,
    this.bankName,
    this.accountMasked,
    this.accountName,
    this.requestedAt,
    this.processedAt,
    this.adminNote,
  });

  final String id;
  final String sellerName;
  final double amount;
  final String status;
  final String? bankName;
  final String? accountMasked;
  final String? accountName;
  final DateTime? requestedAt;
  final DateTime? processedAt;
  final String? adminNote;
}

class AdminFinanceReport {
  const AdminFinanceReport({
    required this.payments,
    required this.monthlyRevenue,
    required this.settlements,
    required this.totalPaidRevenue,
    required this.totalPaidOrders,
    required this.totalCommission,
    required this.totalSellerEarnings,
  });

  final List<AdminPayment> payments;
  final List<MonthlyRevenueBucket> monthlyRevenue;
  final List<AdminSettlement> settlements;
  final double totalPaidRevenue;
  final int totalPaidOrders;
  final double totalCommission;
  final double totalSellerEarnings;

  double get averageOrderValue =>
      totalPaidOrders == 0 ? 0 : totalPaidRevenue / totalPaidOrders;
}

/* ----------------------------------------------------------- setup/settings */

class AdminNotificationSettings {
  const AdminNotificationSettings({
    required this.emailEnabled,
    required this.whatsappEnabled,
    required this.newProductEnabled,
    required this.promotionsEnabled,
    required this.sendMode,
    required this.batchWindowMinutes,
    required this.maxPerCustomerPerDay,
  });

  final bool emailEnabled;
  final bool whatsappEnabled;
  final bool newProductEnabled;
  final bool promotionsEnabled;
  final String sendMode;
  final int batchWindowMinutes;
  final int maxPerCustomerPerDay;

  factory AdminNotificationSettings.fromJson(Map<String, dynamic> json) {
    return AdminNotificationSettings(
      emailEnabled: json['email_enabled'] == true,
      whatsappEnabled: json['whatsapp_enabled'] == true,
      newProductEnabled: json['new_product_enabled'] == true,
      promotionsEnabled: json['promotions_enabled'] == true,
      sendMode: '${json['send_mode'] ?? 'immediate'}',
      batchWindowMinutes: _toInt(json['batch_window_minutes']),
      maxPerCustomerPerDay: _toInt(json['max_per_customer_per_day']).clamp(1, 50),
    );
  }

  AdminNotificationSettings copyWith({
    bool? emailEnabled,
    bool? whatsappEnabled,
    bool? newProductEnabled,
    bool? promotionsEnabled,
    String? sendMode,
    int? batchWindowMinutes,
    int? maxPerCustomerPerDay,
  }) {
    return AdminNotificationSettings(
      emailEnabled: emailEnabled ?? this.emailEnabled,
      whatsappEnabled: whatsappEnabled ?? this.whatsappEnabled,
      newProductEnabled: newProductEnabled ?? this.newProductEnabled,
      promotionsEnabled: promotionsEnabled ?? this.promotionsEnabled,
      sendMode: sendMode ?? this.sendMode,
      batchWindowMinutes: batchWindowMinutes ?? this.batchWindowMinutes,
      maxPerCustomerPerDay: maxPerCustomerPerDay ?? this.maxPerCustomerPerDay,
    );
  }

  Map<String, dynamic> toJson() => {
    'email_enabled': emailEnabled,
    'whatsapp_enabled': whatsappEnabled,
    'new_product_enabled': newProductEnabled,
    'promotions_enabled': promotionsEnabled,
    'send_mode': sendMode,
    'batch_window_minutes': batchWindowMinutes,
    'max_per_customer_per_day': maxPerCustomerPerDay,
  };
}

class AdminMarketplaceSettings {
  const AdminMarketplaceSettings({
    required this.commissionPercent,
    required this.sellerApprovalRequired,
    required this.productApprovalRequired,
    required this.settlementHoldDays,
    required this.minimumWithdrawal,
  });

  final double commissionPercent;
  final bool sellerApprovalRequired;
  final bool productApprovalRequired;
  final int settlementHoldDays;
  final double minimumWithdrawal;

  factory AdminMarketplaceSettings.fromJson(Map<String, dynamic> json) {
    return AdminMarketplaceSettings(
      commissionPercent: _toDouble(json['commission_percent']),
      sellerApprovalRequired: json['seller_approval_required'] != false,
      productApprovalRequired: json['product_approval_required'] != false,
      settlementHoldDays: _toInt(json['settlement_hold_days']),
      minimumWithdrawal: _toDouble(json['minimum_withdrawal']),
    );
  }
}

class AdminAuditEntry {
  const AdminAuditEntry({
    required this.id,
    required this.action,
    required this.entity,
    this.entityId,
    this.actorEmail,
    this.createdAt,
  });

  final String id;
  final String action;
  final String entity;
  final String? entityId;
  final String? actorEmail;
  final DateTime? createdAt;

  String get prettyAction => action.replaceAll('_', ' ');

  factory AdminAuditEntry.fromJson(Map<String, dynamic> json) {
    return AdminAuditEntry(
      id: '${json['id'] ?? ''}',
      action: '${json['action'] ?? ''}',
      entity: '${json['entity'] ?? ''}',
      entityId: json['entity_id'] as String?,
      actorEmail: json['actor_email'] as String?,
      createdAt: _toDate(json['created_at']),
    );
  }
}

class AdminSetupBundle {
  const AdminSetupBundle({
    required this.notificationSettings,
    required this.marketplaceSettings,
    required this.auditLog,
    required this.categoriesCount,
    required this.publishedProductsCount,
    required this.activeBannersCount,
    required this.activeCouponsCount,
    required this.activeFlashSalesCount,
    required this.pendingSellersCount,
    required this.pendingOrdersCount,
  });

  final AdminNotificationSettings? notificationSettings;
  final AdminMarketplaceSettings? marketplaceSettings;
  final List<AdminAuditEntry> auditLog;
  final int categoriesCount;
  final int publishedProductsCount;
  final int activeBannersCount;
  final int activeCouponsCount;
  final int activeFlashSalesCount;
  final int pendingSellersCount;
  final int pendingOrdersCount;
}
