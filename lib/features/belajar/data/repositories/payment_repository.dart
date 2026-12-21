import 'package:dio/dio.dart';
import 'package:vbat_ponsel/core/network/api_client.dart';

class PaymentPackageModel {
  final int id;
  final String code;
  final String name;
  final String description;
  final int price;
  final String type;
  final int? subscriptionMonths;
  final int? originalPrice;

  /// Harga untuk akun yang login; null bila katalog dibuka tanpa sesi.
  final int? finalPrice;
  final int? accessDays;
  final bool renewalOnly;
  final List<String> courseTypes;

  const PaymentPackageModel({
    required this.id,
    required this.code,
    required this.name,
    required this.description,
    required this.price,
    required this.type,
    this.subscriptionMonths,
    this.originalPrice,
    this.finalPrice,
    this.accessDays,
    this.renewalOnly = false,
    this.courseTypes = const [],
  });

  int get payablePrice => finalPrice ?? price;

  /// Harga coret; null bila tidak lebih mahal dari harga bayar.
  int? get strikePrice {
    final reference = originalPrice ?? price;
    return reference > payablePrice ? reference : null;
  }

  String get summary => [
    if (description.isNotEmpty) description,
    if (accessDays != null) 'Akses $accessDays hari',
    if (renewalOnly) 'Khusus perpanjangan',
  ].join(' · ');

  /// `extra` untuk rute `/checkout`.
  Map<String, dynamic> get checkoutExtra => {
    'packageId': id,
    'title': name,
    'price': PaymentRepository.formatRupiah(payablePrice),
    'summary': summary,
  };

  factory PaymentPackageModel.fromJson(Map<String, dynamic> json) {
    return PaymentPackageModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      code: json['code']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      price: (num.tryParse(json['price']?.toString() ?? '') ?? 0).round(),
      type: json['type']?.toString() ?? 'bundling',
      subscriptionMonths: (json['subscription_months'] as num?)?.toInt(),
      originalPrice: num.tryParse(
        json['original_price']?.toString() ?? '',
      )?.round(),
      finalPrice: num.tryParse(json['final_price']?.toString() ?? '')?.round(),
      accessDays: (json['access_days'] as num?)?.toInt(),
      renewalOnly: json['renewal_only'] == true,
      courseTypes: [
        if (json['course_types'] is List)
          for (final type in json['course_types'] as List) type.toString(),
      ],
    );
  }
}

class CreatedTransactionResult {
  final int transactionId;
  final String orderId;
  final int amount;
  final String paymentMethod;
  final String? snapToken;
  final String? redirectUrl;

  const CreatedTransactionResult({
    required this.transactionId,
    required this.orderId,
    required this.amount,
    required this.paymentMethod,
    this.snapToken,
    this.redirectUrl,
  });

  factory CreatedTransactionResult.fromJson(Map<String, dynamic> json) {
    return CreatedTransactionResult(
      transactionId: (json['transaction_id'] as num?)?.toInt() ?? 0,
      orderId: json['order_id']?.toString() ?? '',
      amount: (num.tryParse(json['amount']?.toString() ?? '') ?? 0).round(),
      paymentMethod: json['payment_method']?.toString() ?? 'all',
      snapToken: json['snap_token']?.toString(),
      redirectUrl: json['redirect_url']?.toString(),
    );
  }
}

class PaymentTransactionModel {
  final int id;
  final String externalReference;
  final int amount;
  final String status;
  final String paymentMethod;
  final String packageName;
  final DateTime? createdAt;
  final DateTime? settledAt;

  /// Halaman bayar Midtrans Snap milik transaksi ini.
  final String? redirectUrl;

  const PaymentTransactionModel({
    required this.id,
    required this.externalReference,
    required this.amount,
    required this.status,
    required this.paymentMethod,
    required this.packageName,
    this.createdAt,
    this.settledAt,
    this.redirectUrl,
  });

  String get paymentMethodLabel => PaymentRepository.methodLabel(paymentMethod);

  String get statusLabel => switch (status) {
    'settlement' => 'Berhasil',
    'pending' => 'Menunggu pembayaran',
    'refund' => 'Dana dikembalikan',
    'expired' => 'Kedaluwarsa',
    'cancelled' => 'Dibatalkan',
    _ => 'Gagal',
  };

  /// Closed without a payment, so the buyer can start again.
  bool get canStartAgain => status == 'expired' || status == 'cancelled';

  factory PaymentTransactionModel.fromJson(Map<String, dynamic> json) {
    final pkg = json['package'] is Map
        ? Map<String, dynamic>.from(json['package'] as Map)
        : const <String, dynamic>{};
    final snap = json['midtrans_response'];
    return PaymentTransactionModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      externalReference: json['external_reference']?.toString() ?? '',
      amount: (num.tryParse(json['amount']?.toString() ?? '') ?? 0).round(),
      status: json['status']?.toString() ?? 'pending',
      paymentMethod: json['payment_method']?.toString() ?? 'all',
      packageName: pkg['name']?.toString() ?? 'Paket Belajar VBAT',
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? ''),
      settledAt: DateTime.tryParse(json['settled_at']?.toString() ?? ''),
      redirectUrl: snap is Map ? snap['redirect_url']?.toString() : null,
    );
  }
}

class PaymentRepository {
  final ApiClient api;

  PaymentRepository({ApiClient? api}) : api = api ?? ApiClient(dio: Dio());

  Future<List<PaymentPackageModel>> fetchPackages() async {
    final res = await api.get('/payment/packages');
    final body = res.data is Map ? res.data as Map : const {};
    final list = body['data'] is List ? body['data'] as List : const [];
    return list
        .whereType<Map>()
        .map((e) => PaymentPackageModel.fromJson(Map<String, dynamic>.from(e)))
        .toList(growable: false);
  }

  /// Create a Midtrans Snap transaction (price is ALWAYS computed server-side).
  /// The server returns the open order for the package when there is one, unless
  /// [replacePending] asks it to cancel that order first.
  Future<CreatedTransactionResult> createTransaction({
    required int packageId,
    required String paymentMethod,
    bool replacePending = false,
  }) async {
    final res = await api.post(
      '/payment/transactions',
      data: {
        'package_id': packageId,
        'payment_method': paymentMethod,
        if (replacePending) 'replace_pending': true,
      },
    );
    final body = Map<String, dynamic>.from(res.data as Map);
    return CreatedTransactionResult.fromJson(
      Map<String, dynamic>.from(body['data'] as Map),
    );
  }

  Future<({List<PaymentTransactionModel> items, bool hasMore})>
  fetchTransactions({int page = 1}) async {
    final res = await api.get(
      '/payment/transactions',
      queryParameters: {'page': page},
    );
    final body = res.data is Map ? res.data as Map : const {};
    final list = body['data'] is List ? body['data'] as List : const [];
    final lastPage = body['last_page'];
    return (
      items: list
          .whereType<Map>()
          .map(
            (e) =>
                PaymentTransactionModel.fromJson(Map<String, dynamic>.from(e)),
          )
          .toList(growable: false),
      hasMore: lastPage is int && page < lastPage,
    );
  }

  Future<PaymentTransactionModel> fetchTransactionDetail(int id) async {
    final res = await api.get('/payment/transactions/$id');
    final body = Map<String, dynamic>.from(res.data as Map);
    return PaymentTransactionModel.fromJson(
      Map<String, dynamic>.from(body['data'] as Map),
    );
  }

  static String methodLabel(String method) => switch (method) {
    'qris' || 'gopay' || 'shopeepay' => 'QRIS / e-wallet',
    _ => 'Virtual Account',
  };

  static String formatRupiah(int amount) {
    final digits = amount.toString();
    final buffer = StringBuffer();
    for (int i = 0; i < digits.length; i++) {
      final remaining = digits.length - i;
      buffer.write(digits[i]);
      if (remaining > 1 && remaining % 3 == 1) {
        buffer.write('.');
      }
    }
    return 'Rp$buffer';
  }
}
