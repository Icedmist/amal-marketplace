import 'dart:typed_data';

import 'package:amal_marketplace/models/admin_models.dart';
import 'package:amal_marketplace/models/order.dart';
import 'package:amal_marketplace/models/product.dart';
import 'package:amal_marketplace/models/review.dart';
import 'package:amal_marketplace/services/admin_service.dart';
import 'package:amal_marketplace/services/catalog_service.dart';
import 'package:amal_marketplace/services/order_api.dart';
import 'package:amal_marketplace/state/auth_state.dart';

Product buildProduct({
  String id = 'p1',
  String name = 'Test phone',
  String slug = 'test-phone',
  String? imageUrl,
  double price = 1000,
  double? salePrice,
  int stock = 5,
  List<String> colors = const [],
  List<String> sizes = const [],
  Map<String, dynamic>? specifications,
  String? categoryId,
  bool isFeatured = false,
  bool isBestSeller = false,
  bool isFlashSale = false,
  DateTime? flashEndsAt,
}) {
  return Product(
    id: id,
    name: name,
    slug: slug,
    imageUrl: imageUrl,
    price: price,
    salePrice: salePrice,
    stock: stock,
    colors: colors,
    sizes: sizes,
    specifications: specifications,
    categoryId: categoryId,
    isFeatured: isFeatured,
    isBestSeller: isBestSeller,
    isFlashSale: isFlashSale,
    flashEndsAt: flashEndsAt,
  );
}

class FakeCatalogService implements CatalogService {
  FakeCatalogService({
    List<Product>? products,
    List<CategoryItem>? categories,
    List<ProductReview>? reviews,
    Map<String, List<String>>? productImages,
    Map<String, PublicSeller>? sellers,
  }) : _products = products ?? [buildProduct()],
       _categories = categories ?? const [],
       _reviews = reviews ?? const [],
       _productImages = productImages ?? const {},
       _sellers = sellers ?? const {};

  final List<Product> _products;
  final List<CategoryItem> _categories;
  final List<ProductReview> _reviews;
  final Map<String, List<String>> _productImages;
  final Map<String, PublicSeller> _sellers;

  @override
  Future<ProductPage> fetchProducts({
    String? query,
    String? categoryId,
    String? brand,
    double? minPrice,
    double? maxPrice,
    double? minRating,
    bool inStock = false,
    String sort = 'recommended',
    int page = 1,
    int limit = 24,
  }) async {
    var items = _products;
    if (query != null && query.trim().isNotEmpty) {
      final q = query.toLowerCase();
      items = items
          .where(
            (product) =>
                product.name.toLowerCase().contains(q) ||
                (product.brand ?? '').toLowerCase().contains(q),
          )
          .toList();
    }
    if (categoryId != null) {
      items = items.where((p) => p.categoryId == categoryId).toList();
    }
    if (inStock) items = items.where((p) => p.inStock).toList();
    final start = (page - 1) * limit;
    if (start >= items.length) {
      return ProductPage(items: const [], count: items.length);
    }
    final end = (start + limit).clamp(0, items.length);
    return ProductPage(items: items.sublist(start, end), count: items.length);
  }

  @override
  Future<List<Product>> fetchHomeFeed({int limit = 120}) async {
    return _products.take(limit).toList();
  }

  @override
  Future<List<CategoryItem>> fetchCategories() async => _categories;

  @override
  Future<Product?> fetchProductBySlug(String slug) async {
    for (final product in _products) {
      if (product.slug == slug) return product;
    }
    return null;
  }

  @override
  Future<List<Product>> fetchRelated({
    String? categoryId,
    String? excludeId,
  }) async {
    return _products
        .where((p) => p.id != excludeId && p.categoryId == categoryId)
        .toList();
  }

  @override
  Future<List<ProductReview>> fetchReviews(
    String productId, {
    int limit = 20,
  }) async {
    return _reviews.where((r) => r.productId == productId).take(limit).toList();
  }

  @override
  Future<List<String>> fetchProductImages(String productId) async {
    return _productImages[productId] ?? const [];
  }

  @override
  Future<PublicSeller?> fetchSellerById(String sellerId) async {
    return _sellers[sellerId];
  }

  @override
  Future<List<Product>> fetchSellerProducts(
    String sellerId, {
    int limit = 48,
  }) async {
    return _products
        .where((p) => p.sellerId == sellerId)
        .take(limit)
        .toList();
  }
}

class FakeAuthController extends AuthController {
  FakeAuthController({
    bool signedIn = false,
    bool isAdmin = false,
    this.isRoleLoaded = true,
    this.sellerIdOverride,
    this.sellerBusinessNameOverride,
    this.sellerStatusOverride,
    String? name,
    String? email,
  }) : _userId = signedIn ? 'user-1' : null,
       _isAdmin = signedIn && isAdmin,
       _name = name ?? (signedIn ? 'Test Buyer' : null),
       _email = email ?? (signedIn ? 'buyer@example.com' : null);

  String? _userId;
  bool _isAdmin;
  @override
  final bool isRoleLoaded;
  final String? sellerIdOverride;
  final String? sellerBusinessNameOverride;
  final String? sellerStatusOverride;
  String? _name;
  String? _email;

  @override
  String? get userId => _userId;

  @override
  String? get email => _email;

  @override
  String? get displayName => _name;

  @override
  String? get phone => _userId == null ? null : '08012345678';

  @override
  bool get isAdmin => _isAdmin;

  @override
  String? get sellerId => _userId == null ? null : sellerIdOverride;

  @override
  String? get sellerBusinessName =>
      _userId == null ? null : sellerBusinessNameOverride;

  @override
  String? get sellerStatus => _userId == null ? null : sellerStatusOverride;

  @override
  Future<void> signIn({required String email, required String password}) async {
    _userId = 'user-1';
    _email = email;
    notifyListeners();
  }

  @override
  Future<void> signUp({
    required String email,
    required String password,
    required String fullName,
    required String phone,
  }) async {
    _userId = 'user-1';
    _email = email;
    _name = fullName;
    notifyListeners();
  }

  @override
  Future<void> resetPassword(String email) async {}

  @override
  Future<void> updateProfile({
    required String fullName,
    required String phone,
  }) async {
    _name = fullName;
    notifyListeners();
  }

  @override
  Future<void> signOut() async {
    _userId = null;
    _isAdmin = false;
    notifyListeners();
  }
}

class FakeAdminService implements AdminService {
  FakeAdminService();

  final List<AdminOrder> orders = [
    AdminOrder(
      id: 'ord-1',
      reference: 'AMAL-1001',
      customerName: 'Amina Bello',
      customerPhone: '08012345678',
      customerEmail: 'amina@example.com',
      deliveryAddress: '12 Market Road',
      deliveryCity: 'Jimeta',
      deliveryState: 'Adamawa',
      deliveryMethod: 'standard',
      paymentMethod: 'paystack',
      paymentStatus: 'pending',
      status: 'pending',
      subtotal: 25000,
      discount: 0,
      deliveryFee: 0,
      total: 25000,
      createdAt: DateTime(2026, 11, 20),
      items: const [
        OrderLine(productName: 'Smart Watch', quantity: 1, unitPrice: 25000),
      ],
    ),
  ];

  final List<Product> products = [
    buildProduct(id: 'p1', name: 'Smart Watch', price: 25000, stock: 3),
  ];

  final List<AdminCategory> categories = [
    const AdminCategory(
      id: 'c1',
      name: 'Electronics',
      slug: 'electronics',
      icon: 'Tv',
      sortOrder: 1,
      isActive: true,
      productCount: 1,
    ),
  ];

  final List<AdminCoupon> coupons = [
    const AdminCoupon(
      id: 'cp1',
      code: 'AMAL10',
      percentOff: 10,
      minOrder: 5000,
      usedCount: 2,
      isActive: true,
    ),
  ];

  final List<AdminBanner> banners = [
    const AdminBanner(
      id: 'b1',
      title: 'Welcome Sale',
      subtitle: 'Free delivery in Jimeta',
      sortOrder: 0,
      isActive: true,
    ),
  ];

  final List<AdminFlashSale> flashSales = [
    AdminFlashSale(
      id: 'fs1',
      title: 'Weekend Deals',
      startsAt: DateTime.now().subtract(const Duration(hours: 1)),
      endsAt: DateTime.now().add(const Duration(hours: 10)),
      isActive: true,
    ),
  ];

  final List<AdminSeller> sellers = [
    AdminSeller(
      id: 's1',
      businessName: 'Jimeta Gadgets',
      fullName: 'Musa Adamu',
      email: 'musa@gadgets.ng',
      phone: '08099998888',
      city: 'Jimeta',
      state: 'Adamawa',
      country: 'Nigeria',
      status: 'pending',
      productCount: 1,
    ),
  ];

  final List<AdminSellerProduct> sellerProducts = [
    const AdminSellerProduct(
      id: 'sp1',
      sellerId: 's1',
      sellerName: 'Jimeta Gadgets',
      name: 'Wireless Earbuds',
      slug: 'wireless-earbuds',
      price: 15000,
      reviewStatus: 'pending_review',
    ),
  ];

  AdminNotificationSettings notificationSettings =
      const AdminNotificationSettings(
        emailEnabled: true,
        whatsappEnabled: true,
        newProductEnabled: true,
        promotionsEnabled: false,
        sendMode: 'immediate',
        batchWindowMinutes: 30,
        maxPerCustomerPerDay: 3,
      );

  String? lastUpdatedOrderStatus;
  bool markedOrderPaid = false;

  @override
  Future<AdminOverviewStats> fetchOverview() async => AdminOverviewStats(
    productCount: products.length,
    activeProducts: products.where((p) => p.status == 'published').length,
    lowStock: products.where((p) => p.stock > 0 && p.stock <= 5).length,
    outOfStock: products.where((p) => p.stock <= 0).length,
    orderCount: orders.length,
    paidOrders: orders.where((o) => o.paymentStatus == 'paid').length,
    pendingPayments: orders.where((o) => o.paymentStatus == 'pending').length,
    customersCount: 12,
    unitsSold: 42,
    thisMonthRevenue: 150000,
    prevMonthRevenue: 100000,
    bestSellers: products,
    needsAttention: products,
    recentOrders: orders
        .map(
          (o) => OrderSummary(
            reference: o.reference,
            customerName: o.customerName,
            total: o.total,
            status: o.status,
            paymentStatus: o.paymentStatus,
            paymentMethod: o.paymentMethod,
            createdAt: o.createdAt,
          ),
        )
        .toList(),
    recentPayments: const [],
  );

  @override
  Future<List<AdminOrder>> fetchOrders() async => List.of(orders);

  @override
  Future<void> updateOrderStatus(String orderId, String status) async {
    lastUpdatedOrderStatus = status;
  }

  @override
  Future<void> markOrderPaid(String orderId) async {
    markedOrderPaid = true;
  }

  @override
  Future<List<Product>> fetchAdminProducts() async => List.of(products);

  @override
  Future<void> saveProduct(AdminProductDraft draft) async {
    products.add(
      buildProduct(
        id: draft.id ?? 'p-new',
        name: draft.name,
        price: draft.price,
        stock: draft.stock,
      ),
    );
  }

  @override
  Future<String> uploadProductImage({
    required Uint8List bytes,
    required String fileName,
  }) async {
    return 'https://example.com/product-images/$fileName';
  }

  @override
  Future<void> updateProductStock(String productId, int stock) async {}

  @override
  Future<void> updateProductStatus(String productId, String status) async {}

  @override
  Future<void> deleteProduct(String productId) async {
    products.removeWhere((p) => p.id == productId);
  }

  @override
  Future<List<AdminCategory>> fetchCategories() async => List.of(categories);

  @override
  Future<void> createCategory({
    required String name,
    String? icon,
    int? sortOrder,
  }) async {
    categories.add(
      AdminCategory(
        id: 'c-${categories.length + 1}',
        name: name,
        slug: slugifyText(name),
        icon: icon,
        sortOrder: sortOrder ?? 1,
        isActive: true,
      ),
    );
  }

  @override
  Future<void> updateCategory({
    required String id,
    required String name,
    String? icon,
    bool? isActive,
    int? sortOrder,
  }) async {}

  @override
  Future<void> deleteCategory(String id) async {
    categories.removeWhere((c) => c.id == id);
  }

  @override
  Future<List<AdminCoupon>> fetchCoupons() async => List.of(coupons);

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
    coupons.add(
      AdminCoupon(
        id: 'cp-${coupons.length + 1}',
        code: code,
        percentOff: percentOff,
        amountOff: amountOff,
        minOrder: minOrder,
        usageLimit: usageLimit,
        usedCount: 0,
        expiresAt: expiresAt,
        isActive: isActive,
      ),
    );
  }

  @override
  Future<void> toggleCoupon(String id, bool isActive) async {}

  @override
  Future<void> deleteCoupon(String id) async {
    coupons.removeWhere((c) => c.id == id);
  }

  @override
  Future<List<AdminBanner>> fetchBanners() async => List.of(banners);

  @override
  Future<void> createBanner({
    required String title,
    String? subtitle,
    String? imageUrl,
    String? linkUrl,
    int sortOrder = 0,
    bool isActive = true,
  }) async {}

  @override
  Future<void> toggleBanner(String id, bool isActive) async {}

  @override
  Future<void> deleteBanner(String id) async {}

  @override
  Future<List<AdminFlashSale>> fetchFlashSales() async => List.of(flashSales);

  @override
  Future<void> createFlashSale({
    required String title,
    required DateTime startsAt,
    required DateTime endsAt,
    bool isActive = true,
  }) async {}

  @override
  Future<void> toggleFlashSale(String id, bool isActive) async {}

  @override
  Future<void> deleteFlashSale(String id) async {}

  @override
  Future<({List<AdminSeller> sellers, List<AdminSellerProduct> products})>
  fetchSellersAndProducts() async =>
      (sellers: List.of(sellers), products: List.of(sellerProducts));

  @override
  Future<void> updateSellerStatus(
    String sellerId,
    String status, {
    String? reason,
  }) async {}

  @override
  Future<void> updateSellerProductReview(
    String productId,
    String reviewStatus, {
    String? note,
  }) async {}

  @override
  Future<List<AdminCustomer>> fetchCustomers() async => [
    AdminCustomer(
      id: 'u1',
      fullName: 'Amina Bello',
      email: 'amina@example.com',
      phone: '08012345678',
      createdAt: DateTime(2026, 10, 1),
      ordersCount: 2,
      paidOrdersCount: 1,
      totalSpend: 25000,
    ),
  ];

  @override
  Future<List<AdminReview>> fetchReviews() async => [
    AdminReview(
      id: 'r1',
      productId: 'p1',
      productName: 'Smart Watch',
      rating: 5,
      comment: 'Fast delivery to Jimeta!',
      authorName: 'Amina Bello',
      isVerified: true,
      createdAt: DateTime(2026, 11, 10),
    ),
  ];

  @override
  Future<void> deleteReview(String reviewId) async {}

  @override
  Future<AdminFinanceReport> fetchFinanceReport() async =>
      const AdminFinanceReport(
        payments: [
          AdminPayment(
            id: 'pay1',
            orderId: 'ord-1',
            orderReference: 'AMAL-1001',
            customerName: 'Amina Bello',
            provider: 'paystack',
            txRef: 'TX-AMAL-1',
            amount: 25000,
            status: 'paid',
          ),
        ],
        monthlyRevenue: [
          MonthlyRevenueBucket(
            key: '2026-11',
            label: 'November 2026',
            revenue: 150000,
            paidOrders: 6,
          ),
        ],
        settlements: [],
        totalPaidRevenue: 150000,
        totalPaidOrders: 6,
        totalCommission: 3000,
        totalSellerEarnings: 147000,
      );

  @override
  Future<AdminSetupBundle> fetchSetupBundle() async => AdminSetupBundle(
    notificationSettings: notificationSettings,
    marketplaceSettings: const AdminMarketplaceSettings(
      commissionPercent: 2.0,
      sellerApprovalRequired: true,
      productApprovalRequired: false,
      settlementHoldDays: 7,
      minimumWithdrawal: 5000,
    ),
    auditLog: [
      AdminAuditEntry(
        id: 'a1',
        action: 'seller_approved',
        entity: 'seller',
        actorEmail: 'imamahmadumar9@gmail.com',
        createdAt: DateTime(2026, 11, 25),
      ),
    ],
    categoriesCount: categories.length,
    publishedProductsCount: products.length,
    activeBannersCount: banners.length,
    activeCouponsCount: coupons.length,
    activeFlashSalesCount: flashSales.length,
    pendingSellersCount: 1,
    pendingOrdersCount: 1,
  );

  @override
  Future<void> saveNotificationSettings(
    AdminNotificationSettings settings,
  ) async {
    notificationSettings = settings;
  }
}

class FakeOrderApi implements OrderApi {
  FakeOrderApi({this.paymentStatus = 'pending'});

  final String paymentStatus;
  PlaceOrderRequest? lastRequest;

  @override
  Future<PlacedOrder> placeOrder(PlaceOrderRequest request) async {
    lastRequest = request;
    const subtotal = 0.0;
    return PlacedOrder(
      reference: 'AMAL-TEST-1',
      subtotal: subtotal,
      discount: 0,
      deliveryFee: 0,
      total: subtotal,
      lines: request.items
          .map(
            (item) => PlacedOrderLine(
              name: item.productId,
              quantity: item.quantity,
              unitPrice: 0,
            ),
          )
          .toList(),
    );
  }

  @override
  Future<List<OrderSummary>> listOrders() async => const [];

  @override
  Future<OrderDetail> fetchOrder(String reference) async {
    return OrderDetail(
      id: 'order-1',
      reference: reference,
      customerName: 'Test Buyer',
      customerPhone: '08012345678',
      customerEmail: 'buyer@example.com',
      deliveryAddress: '1 Test Street',
      deliveryCity: 'Jimeta',
      deliveryState: 'Adamawa',
      deliveryMethod: 'standard',
      deliveryFee: 0,
      deliveryNote: null,
      estimatedDelivery: '2 - 5 business days',
      subtotal: 1000,
      discount: 0,
      couponCode: null,
      total: 1000,
      status: 'pending',
      paymentMethod: 'cash_on_delivery',
      paymentStatus: paymentStatus,
      createdAt: DateTime(2026, 1, 1),
      items: const [
        OrderLine(productName: 'Test phone', quantity: 1, unitPrice: 1000),
      ],
    );
  }

  @override
  Future<String?> startPaystack(String reference) async => null;

  @override
  Future<String> confirmPaystack(String reference) async => paymentStatus;
}
