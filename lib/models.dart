// Plain data classes and small helpers. No screens here.

const String kBrand = 'Madinah Meals';

const Map<String, String> kPlaceTypes = {
  'hotel': 'Hotel room',
  'masjid': 'Near Masjid an-Nabawi',
  'other': 'Other address',
};

const Map<String, String> kPayments = {
  'cash': 'Cash on delivery',
  'card': 'Mada / Apple Pay on delivery',
};

double r2(double v) => (v * 100).roundToDouble() / 100;
String numText(double v) => v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toString();
String money(double v) =>
    'SAR ${v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(2)}';
String qtyText(double q) => q == q.roundToDouble() ? q.toStringAsFixed(0) : q.toStringAsFixed(1);

enum Role { customer, admin, rider }

enum OrderStatus { placed, accepted, preparing, onTheWay, delivered, cancelled }

extension OrderStatusX on OrderStatus {
  String get label {
    switch (this) {
      case OrderStatus.placed:
        return 'Received';
      case OrderStatus.accepted:
        return 'Confirmed';
      case OrderStatus.preparing:
        return 'Being prepared';
      case OrderStatus.onTheWay:
        return 'On the way';
      case OrderStatus.delivered:
        return 'Delivered';
      case OrderStatus.cancelled:
        return 'Cancelled';
    }
  }

  double get progress {
    switch (this) {
      case OrderStatus.placed:
        return 0.1;
      case OrderStatus.accepted:
        return 0.3;
      case OrderStatus.preparing:
        return 0.55;
      case OrderStatus.onTheWay:
        return 0.8;
      case OrderStatus.delivered:
        return 1;
      case OrderStatus.cancelled:
        return 0;
    }
  }

  bool get isOpen => this != OrderStatus.delivered && this != OrderStatus.cancelled;
}

class Restaurant {
  Restaurant({
    required this.id,
    required this.name,
    this.phone = '',
    this.address = '',
    this.active = true,
    this.paid = 0,
  });

  factory Restaurant.fromJson(Map<String, dynamic> j) => Restaurant(
        id: j['id'] as String,
        name: j['name'] as String,
        phone: (j['phone'] as String?) ?? '',
        address: (j['address'] as String?) ?? '',
        active: (j['active'] as bool?) ?? true,
        paid: (j['paid'] as num?)?.toDouble() ?? 0,
      );

  final String id;
  String name;
  String phone;
  String address;
  bool active;
  double paid;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'phone': phone,
        'address': address,
        'active': active,
        'paid': paid,
      };
}

class Category {
  const Category(this.id, this.name);

  factory Category.fromJson(Map<String, dynamic> j) =>
      Category(j['id'] as String, j['name'] as String);

  final String id;
  final String name;

  Map<String, dynamic> toJson() => {'id': id, 'name': name};
}

class Dish {
  Dish({
    required this.id,
    required this.name,
    required this.categoryId,
    required this.restaurantId,
    required this.price,
    required this.cost,
    this.unit = '',
    this.available = true,
    this.imageUrl,
  });

  factory Dish.fromJson(Map<String, dynamic> j) => Dish(
        id: j['id'] as String,
        name: j['name'] as String,
        categoryId: j['category_id'] as String,
        restaurantId: j['restaurant_id'] as String,
        price: (j['price'] as num).toDouble(),
        cost: (j['cost'] as num).toDouble(),
        unit: (j['unit'] as String?) ?? '',
        available: (j['available'] as bool?) ?? true,
        imageUrl: j['image_url'] as String?,
      );

  final String id;
  String name;
  String categoryId;
  String restaurantId;
  double price;
  double cost;
  String unit;
  bool available;
  String? imageUrl;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'category_id': categoryId,
        'restaurant_id': restaurantId,
        'price': price,
        'cost': cost,
        'unit': unit,
        'available': available,
        'image_url': imageUrl,
      };
}

enum DealTarget { dish, category }

class Deal {
  Deal({
    required this.id,
    required this.target,
    required this.targetId,
    required this.percent,
    this.active = true,
  });

  factory Deal.fromJson(Map<String, dynamic> j) => Deal(
        id: j['id'] as String,
        target: j['target'] == 'dish' ? DealTarget.dish : DealTarget.category,
        targetId: j['target_id'] as String,
        percent: (j['percent'] as num).toDouble(),
        active: (j['active'] as bool?) ?? true,
      );

  final String id;
  DealTarget target;
  String targetId;
  double percent;
  bool active;

  Map<String, dynamic> toJson() => {
        'id': id,
        'target': target == DealTarget.dish ? 'dish' : 'category',
        'target_id': targetId,
        'percent': percent,
        'active': active,
      };
}

class Customer {
  Customer({required this.id, required this.name, required this.phone});

  factory Customer.fromJson(Map<String, dynamic> j) => Customer(
        id: j['id'] as String,
        name: j['name'] as String,
        phone: j['phone'] as String,
      );

  final String id;
  String name;
  final String phone;

  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'phone': phone};
}

class Rider {
  Rider({required this.id, required this.name, this.phone = ''});

  factory Rider.fromJson(Map<String, dynamic> j) => Rider(
        id: j['id'] as String,
        name: j['name'] as String,
        phone: (j['phone'] as String?) ?? '',
      );

  final String id;
  String name;
  String phone;

  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'phone': phone};
}

class Settings {
  Settings({
    this.loyaltyEvery = 4,
    this.loyaltyPercent = 20,
    this.loyaltyCap = 30,
    this.deliveryFee = 8,
    this.freeDeliveryOver = 150,
  });

  factory Settings.fromJson(Map<String, dynamic> j) => Settings(
        loyaltyEvery: (j['loyalty_every'] as num?)?.toInt() ?? 4,
        loyaltyPercent: (j['loyalty_percent'] as num?)?.toDouble() ?? 20,
        loyaltyCap: (j['loyalty_cap'] as num?)?.toDouble() ?? 30,
        deliveryFee: (j['delivery_fee'] as num?)?.toDouble() ?? 8,
        freeDeliveryOver: (j['free_delivery_over'] as num?)?.toDouble() ?? 150,
      );

  int loyaltyEvery;
  double loyaltyPercent;
  double loyaltyCap;
  double deliveryFee;
  double freeDeliveryOver;

  Map<String, dynamic> toJson() => {
        'loyalty_every': loyaltyEvery,
        'loyalty_percent': loyaltyPercent,
        'loyalty_cap': loyaltyCap,
        'delivery_fee': deliveryFee,
        'free_delivery_over': freeDeliveryOver,
      };
}

class OrderLine {
  const OrderLine({
    required this.dishId,
    required this.dishName,
    required this.restaurantId,
    required this.qty,
    required this.basePrice,
    required this.unitPrice,
    required this.unitCost,
    required this.unit,
  });

  factory OrderLine.fromJson(Map<String, dynamic> j) => OrderLine(
        dishId: j['dish_id'] as String,
        dishName: j['dish_name'] as String,
        restaurantId: j['restaurant_id'] as String,
        qty: (j['qty'] as num).toDouble(),
        basePrice: (j['base_price'] as num).toDouble(),
        unitPrice: (j['unit_price'] as num).toDouble(),
        unitCost: (j['unit_cost'] as num).toDouble(),
        unit: (j['unit'] as String?) ?? '',
      );

  final String dishId;
  final String dishName;
  final String restaurantId;
  final double qty;
  final double basePrice;
  final double unitPrice;
  final double unitCost;
  final String unit;

  double get total => r2(qty * unitPrice);
  double get costTotal => r2(qty * unitCost);

  Map<String, dynamic> toJson({required String orderId}) => {
        'order_id': orderId,
        'dish_id': dishId,
        'dish_name': dishName,
        'restaurant_id': restaurantId,
        'qty': qty,
        'base_price': basePrice,
        'unit_price': unitPrice,
        'unit_cost': unitCost,
        'unit': unit,
      };
}

class Quote {
  const Quote({
    required this.lines,
    required this.subtotal,
    required this.dealSavings,
    required this.loyaltyDiscount,
    required this.deliveryFee,
    required this.loyaltyEligible,
  });

  final List<OrderLine> lines;
  final double subtotal;
  final double dealSavings;
  final double loyaltyDiscount;
  final double deliveryFee;
  final bool loyaltyEligible;

  double get total => r2(subtotal - loyaltyDiscount + deliveryFee);
}

class Order {
  Order({
    required this.id,
    required this.number,
    required this.customerId,
    required this.customerName,
    required this.customerPhone,
    required this.placeType,
    required this.place,
    required this.detail,
    required this.timing,
    required this.payment,
    required this.notes,
    required this.lines,
    required this.subtotal,
    required this.dealSavings,
    required this.loyaltyDiscount,
    required this.deliveryFee,
    required this.createdAt,
  });

  /// Builds an Order from a Supabase row that includes nested order_lines.
  factory Order.fromSupabase(Map<String, dynamic> j) {
    final lines = (j['order_lines'] as List? ?? [])
        .map((l) => OrderLine.fromJson(l as Map<String, dynamic>))
        .toList();
    final o = Order(
      id: j['id'] as String,
      number: (j['number'] as num).toInt(),
      customerId: j['customer_id'] as String,
      customerName: j['customer_name'] as String,
      customerPhone: j['customer_phone'] as String,
      placeType: j['place_type'] as String,
      place: j['place'] as String,
      detail: (j['detail'] as String?) ?? '',
      timing: j['timing'] as String,
      payment: j['payment'] as String,
      notes: (j['notes'] as String?) ?? '',
      lines: lines,
      subtotal: (j['subtotal'] as num).toDouble(),
      dealSavings: (j['deal_savings'] as num?)?.toDouble() ?? 0,
      loyaltyDiscount: (j['loyalty_discount'] as num?)?.toDouble() ?? 0,
      deliveryFee: (j['delivery_fee'] as num).toDouble(),
      createdAt: DateTime.parse(j['created_at'] as String),
    );
    o.status = OrderStatus.values.firstWhere(
      (s) => s.name == j['status'],
      orElse: () => OrderStatus.placed,
    );
    o.riderId = j['rider_id'] as String?;
    return o;
  }

  final String id;
  final int number;
  final String customerId;
  final String customerName;
  final String customerPhone;
  final String placeType;
  final String place;
  final String detail;
  final String timing;
  final String payment;
  final String notes;
  final List<OrderLine> lines;
  final double subtotal;
  final double dealSavings;
  final double loyaltyDiscount;
  final double deliveryFee;
  final DateTime createdAt;

  OrderStatus status = OrderStatus.placed;
  String? riderId;

  double get total => r2(subtotal - loyaltyDiscount + deliveryFee);
  double get costTotal => r2(lines.fold<double>(0, (a, l) => a + l.costTotal));

  Map<String, List<OrderLine>> get byRestaurant {
    final m = <String, List<OrderLine>>{};
    for (final l in lines) {
      m.putIfAbsent(l.restaurantId, () => <OrderLine>[]).add(l);
    }
    return m;
  }
}
