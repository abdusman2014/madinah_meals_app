import 'package:flutter/foundation.dart' hide Category;

import 'models.dart';
import 'seed.dart';

/// PIN for the admin panel in this demo build.
/// Replace with real sign-in (for example Firebase Auth) before going live.
const String kAdminPin = '1234';

T? _find<T>(Iterable<T> items, bool Function(T) test) {
  for (final i in items) {
    if (test(i)) return i;
  }
  return null;
}

/// All app data and rules live here. Screens only read from it and call it.
///
/// In this first version everything is kept in memory (it resets when the app
/// restarts) and customer, admin and rider screens share one device. Moving
/// this class onto a real backend (Firebase) is the next step: the screens
/// would not need to change much.
class AppStore extends ChangeNotifier {
  AppStore();

  factory AppStore.seeded() {
    final s = AppStore();
    seedStore(s);
    return s;
  }

  final List<Restaurant> restaurants = [];
  final List<Category> categories = [];
  final List<Dish> dishes = [];
  final List<Deal> deals = [];
  final List<Customer> customers = [];
  final List<Rider> riders = [];
  final List<Order> orders = [];
  Settings settings = Settings();

  /// dish id -> quantity
  final Map<String, double> cart = {};

  Role? role;
  Customer? customer;
  Rider? rider;

  int _seq = 100;
  int _orderNo = 1000;

  String newId(String prefix) => '$prefix${_seq++}';

  // ---------- lookups ----------

  Restaurant? restaurantById(String id) => _find(restaurants, (r) => r.id == id);
  Category? categoryById(String id) => _find(categories, (c) => c.id == id);
  Dish? dishById(String id) => _find(dishes, (d) => d.id == id);
  Rider? riderById(String id) => _find(riders, (r) => r.id == id);
  Order? orderById(String id) => _find(orders, (o) => o.id == id);

  String restaurantName(String id) => restaurantById(id)?.name ?? 'Unassigned';

  String restaurantNamesFor(Order o) => o.byRestaurant.keys.map(restaurantName).join(', ');

  int dishCountOf(String restaurantId) => dishes.where((d) => d.restaurantId == restaurantId).length;

  /// A dish can be ordered when it is switched on AND its restaurant is open.
  bool isOrderable(Dish d) {
    final r = restaurantById(d.restaurantId);
    return d.available && r != null && r.active;
  }

  // ---------- sign in / out ----------

  void loginCustomer(String name, String phone) {
    final p = phone.replaceAll(RegExp(r'[^0-9+]'), '');
    Customer? c = _find(customers, (x) => x.phone == p);
    if (c == null) {
      c = Customer(id: newId('c'), name: name.trim(), phone: p);
      customers.add(c);
    }
    customer = c;
    role = Role.customer;
    cart.clear();
    notifyListeners();
  }

  bool loginAdmin(String pin) {
    if (pin != kAdminPin) return false;
    role = Role.admin;
    notifyListeners();
    return true;
  }

  void loginRider(Rider r) {
    rider = r;
    role = Role.rider;
    notifyListeners();
  }

  void logout() {
    role = null;
    customer = null;
    rider = null;
    cart.clear();
    notifyListeners();
  }

  // ---------- pricing ----------

  /// Best active deal percent for a dish (deals do not stack).
  double dealPercent(Dish d) {
    double best = 0;
    for (final deal in deals) {
      if (!deal.active) continue;
      final hit = deal.target == DealTarget.dish
          ? deal.targetId == d.id
          : deal.targetId == d.categoryId;
      if (hit && deal.percent > best) best = deal.percent;
    }
    return best;
  }

  double effectivePrice(Dish d) => r2(d.price * (1 - dealPercent(d) / 100));

  String targetName(Deal d) => d.target == DealTarget.dish
      ? (dishById(d.targetId)?.name ?? 'removed dish')
      : (categoryById(d.targetId)?.name ?? 'removed category');

  String dealLabel(Deal d) => '${qtyText(d.percent)}% off ${targetName(d)}';

  /// Orders that count towards loyalty (cancelled ones do not).
  int ordersCount(String customerId) =>
      orders.where((o) => o.customerId == customerId && o.status != OrderStatus.cancelled).length;

  double spent(String customerId) => r2(orders
      .where((o) => o.customerId == customerId && o.status == OrderStatus.delivered)
      .fold<double>(0, (a, o) => a + o.total));

  /// How many more orders before the rewarded one. 0 means the NEXT order is rewarded.
  int ordersBeforeReward() {
    final every = settings.loyaltyEvery;
    final c = customer;
    if (every <= 0 || c == null) return 0;
    return every - 1 - (ordersCount(c.id) % every);
  }

  Quote quote() {
    final lines = <OrderLine>[];
    double subtotal = 0;
    double dealSavings = 0;
    for (final e in cart.entries) {
      final d = dishById(e.key);
      if (d == null || !isOrderable(d)) continue;
      final unitPrice = effectivePrice(d);
      lines.add(OrderLine(
        dishId: d.id,
        dishName: d.name,
        restaurantId: d.restaurantId,
        qty: e.value,
        basePrice: d.price,
        unitPrice: unitPrice,
        unitCost: d.cost,
        unit: d.unit,
      ));
      subtotal += e.value * unitPrice;
      dealSavings += e.value * (d.price - unitPrice);
    }
    subtotal = r2(subtotal);

    final c = customer;
    final every = settings.loyaltyEvery;
    final done = c == null ? 0 : ordersCount(c.id);
    final eligible = every > 0 && c != null && lines.isNotEmpty && (done + 1) % every == 0;

    double loyalty = 0;
    if (eligible) {
      loyalty = subtotal * settings.loyaltyPercent / 100;
      if (settings.loyaltyCap > 0 && loyalty > settings.loyaltyCap) {
        loyalty = settings.loyaltyCap;
      }
      loyalty = r2(loyalty);
    }

    final after = subtotal - loyalty;
    double fee = settings.deliveryFee;
    if (lines.isEmpty || (settings.freeDeliveryOver > 0 && after >= settings.freeDeliveryOver)) {
      fee = 0;
    }

    return Quote(
      lines: lines,
      subtotal: subtotal,
      dealSavings: r2(dealSavings),
      loyaltyDiscount: loyalty,
      deliveryFee: fee,
      loyaltyEligible: eligible,
    );
  }

  // ---------- cart ----------

  double qtyOf(String dishId) => cart[dishId] ?? 0;

  double stepFor(Dish d) => d.unit == 'kg' ? 0.5 : 1;

  void setQty(Dish d, double q) {
    if (q <= 0) {
      cart.remove(d.id);
    } else {
      cart[d.id] = q;
    }
    notifyListeners();
  }

  /// Puts the dishes of an old order back in the cart. Returns how many were added.
  int reorder(Order o) {
    int added = 0;
    for (final l in o.lines) {
      final d = dishById(l.dishId);
      if (d != null && isOrderable(d)) {
        cart[d.id] = l.qty;
        added++;
      }
    }
    notifyListeners();
    return added;
  }

  // ---------- orders ----------

  Order? placeOrder({
    required String placeType,
    required String place,
    required String detail,
    required String timing,
    required String payment,
    required String notes,
  }) {
    final c = customer;
    if (c == null || cart.isEmpty) return null;
    final q = quote();
    if (q.lines.isEmpty) return null;
    final o = Order(
      id: newId('o'),
      number: ++_orderNo,
      customerId: c.id,
      customerName: c.name,
      customerPhone: c.phone,
      placeType: placeType,
      place: place,
      detail: detail,
      timing: timing,
      payment: payment,
      notes: notes,
      lines: q.lines,
      subtotal: q.subtotal,
      dealSavings: q.dealSavings,
      loyaltyDiscount: q.loyaltyDiscount,
      deliveryFee: q.deliveryFee,
      createdAt: DateTime.now(),
    );
    orders.insert(0, o);
    cart.clear();
    notifyListeners();
    return o;
  }

  void setStatus(Order o, OrderStatus s) {
    o.status = s;
    notifyListeners();
  }

  void assignRider(Order o, String? riderId) {
    o.riderId = riderId;
    notifyListeners();
  }

  // ---------- admin: menu ----------

  void upsertDish(Dish d) {
    final i = dishes.indexWhere((x) => x.id == d.id);
    if (i >= 0) {
      dishes[i] = d;
    } else {
      dishes.add(d);
    }
    notifyListeners();
  }

  void deleteDish(Dish d) {
    dishes.removeWhere((x) => x.id == d.id);
    cart.remove(d.id);
    notifyListeners();
  }

  void setAvailable(Dish d, bool v) {
    d.available = v;
    notifyListeners();
  }

  // ---------- admin: deals ----------

  void upsertDeal(Deal d) {
    final i = deals.indexWhere((x) => x.id == d.id);
    if (i >= 0) {
      deals[i] = d;
    } else {
      deals.add(d);
    }
    notifyListeners();
  }

  void deleteDeal(Deal d) {
    deals.removeWhere((x) => x.id == d.id);
    notifyListeners();
  }

  void setDealActive(Deal d, bool v) {
    d.active = v;
    notifyListeners();
  }

  // ---------- admin: restaurants ----------

  void addRestaurant(String name, String phone, String address) {
    restaurants.add(Restaurant(id: newId('r'), name: name, phone: phone, address: address));
    notifyListeners();
  }

  void editRestaurant(Restaurant r, String name, String phone, String address) {
    r.name = name;
    r.phone = phone;
    r.address = address;
    notifyListeners();
  }

  void setRestaurantActive(Restaurant r, bool v) {
    r.active = v;
    notifyListeners();
  }

  /// Cost of everything this restaurant cooked for delivered orders.
  double deliveredCost(String restaurantId) {
    double t = 0;
    for (final o in orders) {
      if (o.status != OrderStatus.delivered) continue;
      for (final l in o.lines) {
        if (l.restaurantId == restaurantId) t += l.costTotal;
      }
    }
    return r2(t);
  }

  double owed(Restaurant r) => r2(deliveredCost(r.id) - r.paid);

  void payRestaurant(Restaurant r) {
    r.paid = deliveredCost(r.id);
    notifyListeners();
  }

  // ---------- admin: riders and settings ----------

  void addRider(String name, String phone) {
    riders.add(Rider(id: newId('rd'), name: name, phone: phone));
    notifyListeners();
  }

  void updateSettings(Settings s) {
    settings = s;
    notifyListeners();
  }
}
