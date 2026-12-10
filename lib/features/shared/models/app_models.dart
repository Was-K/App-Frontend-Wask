// Modelos del contrato con API-Wask. Los montos Decimal de Prisma llegan como
// string ("12.50"), por eso todos pasan por _asDouble.

class UserRole {
  static const String customer = 'CUSTOMER';
  static const String delivery = 'DELIVERY';
  static const String businessOwner = 'BUSINESS_OWNER';
  static const String admin = 'ADMIN';
}

class AppUser {
  const AppUser({
    required this.id,
    required this.firstName,
    required this.lastName,
    required this.email,
    required this.role,
    this.phone,
    this.status,
  });

  final String id;
  final String firstName;
  final String lastName;
  final String email;
  final String role;
  final String? phone;
  final String? status;

  String get name => [firstName, lastName].where((p) => p.isNotEmpty).join(' ').trim();
  bool get isCustomer => role == UserRole.customer;
  bool get isDelivery => role == UserRole.delivery;

  factory AppUser.fromJson(Map<String, dynamic> json) {
    return AppUser(
      id: _asString(json['id']) ?? '',
      firstName: _asString(json['firstName']) ?? '',
      lastName: _asString(json['lastName']) ?? '',
      email: _asString(json['email']) ?? '',
      role: _asString(json['role']) ?? UserRole.customer,
      phone: _asString(json['phone']),
      status: _asString(json['status']),
    );
  }
}

class AuthTokens {
  const AuthTokens({required this.accessToken, required this.refreshToken});

  final String accessToken;
  final String refreshToken;

  factory AuthTokens.fromJson(Map<String, dynamic> json) {
    return AuthTokens(
      accessToken: _asString(json['accessToken']) ?? '',
      refreshToken: _asString(json['refreshToken']) ?? '',
    );
  }
}

/// Una tienda (Business VERIFIED + ACTIVE del backend).
class Shop {
  const Shop({
    required this.id,
    required this.name,
    this.industry,
    this.logo,
    this.address,
    this.phone,
  });

  final String id;
  final String name;
  final String? industry;
  final String? logo;
  final String? address;
  final String? phone;

  factory Shop.fromJson(Map<String, dynamic> json) {
    return Shop(
      id: _asString(json['id']) ?? '',
      name: _asString(json['companyName']) ?? _asString(json['name']) ?? 'Tienda',
      industry: _asString(json['industry']),
      logo: _nonEmpty(json['logo']),
      address: _asString(json['address']),
      phone: _asString(json['phone']),
    );
  }
}

class Product {
  const Product({
    required this.id,
    required this.name,
    required this.price,
    required this.businessId,
    this.shopName,
    this.category,
    this.brand,
    this.description,
    this.volumeMl,
    this.alcoholPercentage,
    this.images = const <String>[],
  });

  final String id;
  final String name;
  final double price;
  final String businessId;
  final String? shopName;
  final String? category;
  final String? brand;
  final String? description;
  final int? volumeMl;
  final double? alcoholPercentage;
  final List<String> images;

  String? get imageUrl => images.isEmpty ? null : images.first;

  /// "750 ml · 40% vol" — vacío si no hay datos.
  String get specs {
    final parts = <String>[
      if (volumeMl != null && volumeMl! > 0)
        volumeMl! >= 1000 ? '${(volumeMl! / 1000).toStringAsFixed(volumeMl! % 1000 == 0 ? 0 : 1)} L' : '$volumeMl ml',
      if (alcoholPercentage != null && alcoholPercentage! > 0)
        '${alcoholPercentage!.toStringAsFixed(alcoholPercentage! % 1 == 0 ? 0 : 1)}% vol',
    ];
    return parts.join(' · ');
  }

  factory Product.fromJson(Map<String, dynamic> json) {
    final business = _asMap(json['business']);
    final rawImages = json['images'];
    return Product(
      id: _asString(json['id']) ?? '',
      name: _asString(json['name']) ?? '',
      price: _asDouble(json['price']),
      businessId: _asString(json['businessId']) ?? _asString(business['id']) ?? '',
      shopName: _asString(business['companyName']),
      category: _asString(json['category']),
      brand: _nonEmpty(json['brand']),
      description: _nonEmpty(json['description']),
      volumeMl: _asInt(json['volumeMl']),
      alcoholPercentage: json['alcoholPercentage'] == null ? null : _asDouble(json['alcoholPercentage']),
      images: rawImages is List ? rawImages.whereType<String>().where((u) => u.isNotEmpty).toList() : const <String>[],
    );
  }
}

class DeliveryAddress {
  const DeliveryAddress({
    required this.id,
    required this.label,
    required this.street,
    required this.district,
    this.reference = '',
  });

  final String id;
  final String label;
  final String street;
  final String district;
  final String reference;

  String get formatted {
    final ref = reference.trim().isEmpty ? '' : ' (Ref: ${reference.trim()})';
    return '$street, $district$ref';
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'label': label,
        'street': street,
        'district': district,
        'reference': reference,
      };

  factory DeliveryAddress.fromJson(Map<String, dynamic> json) {
    return DeliveryAddress(
      id: _asString(json['id']) ?? '',
      label: _asString(json['label']) ?? 'Casa',
      street: _asString(json['street']) ?? '',
      district: _asString(json['district']) ?? '',
      reference: _asString(json['reference']) ?? '',
    );
  }
}

class PaymentMethod {
  static const String cash = 'CASH';
  static const String yape = 'YAPE';
  static const String plin = 'PLIN';
  static const String card = 'CARD_ON_DELIVERY';

  static const List<String> all = [cash, yape, plin, card];

  static String label(String? method) {
    switch (method) {
      case yape:
        return 'Yape';
      case plin:
        return 'Plin';
      case card:
        return 'Tarjeta (POS)';
      case cash:
      default:
        return 'Efectivo';
    }
  }
}

class OrderStatus {
  static const String pending = 'PENDING';
  static const String approved = 'APPROVED';
  static const String processing = 'PROCESSING';
  static const String shipped = 'SHIPPED';
  static const String delivered = 'DELIVERED';
  static const String cancelled = 'CANCELLED';

  /// Orden de los pasos visibles para el cliente.
  static const List<String> flow = [pending, approved, processing, shipped, delivered];
}

class OrderPerson {
  const OrderPerson({required this.name, this.phone, this.email});

  final String name;
  final String? phone;
  final String? email;

  static OrderPerson? fromJson(dynamic raw) {
    final json = _asMap(raw);
    if (json.isEmpty) return null;
    final name = [_asString(json['firstName']), _asString(json['lastName'])]
        .whereType<String>()
        .where((p) => p.isNotEmpty)
        .join(' ');
    return OrderPerson(
      name: name.isEmpty ? 'Sin nombre' : name,
      phone: _nonEmpty(json['phone']),
      email: _asString(json['email']),
    );
  }
}

class OrderShop {
  const OrderShop({required this.id, required this.name, this.address, this.phone});

  final String id;
  final String name;
  final String? address;
  final String? phone;

  static OrderShop fromJson(dynamic raw) {
    final json = _asMap(raw);
    return OrderShop(
      id: _asString(json['id']) ?? '',
      name: _asString(json['companyName']) ?? 'Tienda',
      address: _nonEmpty(json['address']),
      phone: _nonEmpty(json['phone']),
    );
  }
}

class OrderLine {
  const OrderLine({required this.name, required this.quantity, this.unitPrice, this.total});

  final String name;
  final int quantity;
  final double? unitPrice;
  final double? total;

  double get lineTotal => total ?? (unitPrice ?? 0) * quantity;

  factory OrderLine.fromJson(Map<String, dynamic> json) {
    final product = _asMap(json['product']);
    return OrderLine(
      name: _asString(product['name']) ?? 'Producto',
      quantity: _asInt(json['quantity']) ?? 1,
      unitPrice: json['unitPrice'] == null ? null : _asDouble(json['unitPrice']),
      total: json['total'] == null ? null : _asDouble(json['total']),
    );
  }
}

class OrderEvent {
  const OrderEvent({required this.status, required this.createdAt, this.message});

  final String status;
  final DateTime createdAt;
  final String? message;

  factory OrderEvent.fromJson(Map<String, dynamic> json) {
    return OrderEvent(
      status: _asString(json['status']) ?? OrderStatus.pending,
      createdAt: _asDate(json['createdAt']),
      message: _asString(json['message']),
    );
  }
}

class Order {
  const Order({
    required this.id,
    required this.orderNumber,
    required this.status,
    required this.createdAt,
    required this.shop,
    required this.items,
    required this.subtotal,
    required this.deliveryFee,
    required this.total,
    this.paymentMethod,
    this.deliveryAddress,
    this.notes,
    this.customer,
    this.deliveryUser,
    this.events = const <OrderEvent>[],
  });

  final String id;
  final String orderNumber;
  final String status;
  final DateTime createdAt;
  final OrderShop shop;
  final List<OrderLine> items;
  final double subtotal;
  final double deliveryFee;
  final double total;
  final String? paymentMethod;
  final String? deliveryAddress;
  final String? notes;
  final OrderPerson? customer;
  final OrderPerson? deliveryUser;
  final List<OrderEvent> events;

  bool get isActive => status != OrderStatus.delivered && status != OrderStatus.cancelled;
  bool get hasRider => deliveryUser != null;
  int get itemCount => items.fold(0, (sum, i) => sum + i.quantity);

  /// Primer momento en que el pedido llegó a [target] (según el historial).
  DateTime? reachedAt(String target) {
    for (final event in events) {
      if (event.status == target) return event.createdAt;
    }
    return null;
  }

  /// "2× Pilsen 650 ml, 1× Pisco Quebranta +2 más"
  String itemsSummary({int max = 2}) {
    final shown = items.take(max).map((i) => '${i.quantity}× ${i.name}').join(', ');
    final rest = items.length - max;
    return rest > 0 ? '$shown +$rest más' : shown;
  }

  /// Motivo de la cancelación (mensaje del último evento CANCELLED).
  String? get cancelReason {
    for (final event in events.reversed) {
      if (event.status == OrderStatus.cancelled) return event.message;
    }
    return null;
  }

  /// Cancelado después de salir de la tienda (no se pudo entregar).
  bool get failedInTransit => status == OrderStatus.cancelled && reachedAt(OrderStatus.shipped) != null;

  factory Order.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'];
    final rawEvents = json['events'];
    return Order(
      id: _asString(json['id']) ?? '',
      orderNumber: _asString(json['orderNumber']) ?? '',
      status: _asString(json['status']) ?? OrderStatus.pending,
      createdAt: _asDate(json['createdAt']),
      shop: OrderShop.fromJson(json['business']),
      items: rawItems is List
          ? rawItems.whereType<Map<String, dynamic>>().map(OrderLine.fromJson).toList()
          : const <OrderLine>[],
      subtotal: _asDouble(json['subtotal']),
      deliveryFee: _asDouble(json['deliveryFee']),
      total: _asDouble(json['grandTotal']),
      paymentMethod: _asString(json['paymentMethod']),
      deliveryAddress: _nonEmpty(json['deliveryAddress']),
      notes: _nonEmpty(json['notes']),
      customer: OrderPerson.fromJson(json['customer']),
      deliveryUser: OrderPerson.fromJson(json['deliveryUser']),
      events: rawEvents is List
          ? rawEvents.whereType<Map<String, dynamic>>().map(OrderEvent.fromJson).toList()
          : const <OrderEvent>[],
    );
  }
}

Map<String, dynamic> _asMap(dynamic value) =>
    value is Map<String, dynamic> ? value : <String, dynamic>{};

String? _asString(dynamic value) {
  if (value == null) return null;
  return value is String ? value : value.toString();
}

String? _nonEmpty(dynamic value) {
  final s = _asString(value)?.trim();
  return (s == null || s.isEmpty) ? null : s;
}

double _asDouble(dynamic value) {
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value) ?? 0;
  return 0;
}

int? _asInt(dynamic value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value);
  return null;
}

DateTime _asDate(dynamic value) =>
    DateTime.tryParse(_asString(value) ?? '')?.toLocal() ?? DateTime.now();
