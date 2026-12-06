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

/// Round to 2 decimals.
double r2(double v) => (v * 100).roundToDouble() / 100;

/// Number as text for input boxes: 20 -> "20", 12.5 -> "12.5".
String numText(double v) => v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toString();

/// "SAR 20" or "SAR 12.50".
String money(double v) =>
    'SAR ${v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(2)}';

/// Quantity text: 2 -> "2", 1.5 -> "1.5".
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

  final String id;
  String name;
  String phone;
  String address;
  bool active;

  /// How much we have already paid this restaurant.
  double paid;
}

class Category {
  const Category(this.id, this.name);
  final String id;
  final String name;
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
  });

  final String id;
  String name;
  String categoryId;

  /// SECRET link: which partner restaurant cooks this dish.
  /// Never show this on customer screens.
  String restaurantId;

  /// What the customer pays.
  double price;

  /// What we pay the restaurant.
  double cost;

  /// '' for normal dishes, 'kg' for dishes sold per kilo.
  String unit;
  bool available;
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

  final String id;
  DealTarget target;
  String targetId;
  double percent;
  bool active;
}

class Customer {
  Customer({required this.id, required this.name, required this.phone});
  final String id;
  String name;
  final String phone;
}

class Rider {
  Rider({required this.id, required this.name, this.phone = ''});
  final String id;
  String name;
  String phone;
}

class Settings {
  Settings({
    this.loyaltyEvery = 4,
    this.loyaltyPercent = 20,
    this.loyaltyCap = 30,
    this.deliveryFee = 8,
    this.freeDeliveryOver = 150,
  });

  /// Every Nth order gets the loyalty discount. 0 turns loyalty off.
  int loyaltyEvery;
  double loyaltyPercent;

  /// Maximum loyalty discount in SAR per order. 0 = no limit.
  double loyaltyCap;
  double deliveryFee;

  /// Free delivery when the food total is at least this. 0 = never free.
  double freeDeliveryOver;
}

/// One line of an order. Prices are copied at the time of ordering,
/// so later menu changes never change old orders.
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
}

/// A price calculation for the current cart.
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

  /// Lines grouped by the restaurant that cooks them.
  Map<String, List<OrderLine>> get byRestaurant {
    final m = <String, List<OrderLine>>{};
    for (final l in lines) {
      m.putIfAbsent(l.restaurantId, () => <OrderLine>[]).add(l);
    }
    return m;
  }
}
