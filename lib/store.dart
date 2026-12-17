import 'dart:async';

import 'package:flutter/foundation.dart' hide Category;
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import 'models.dart';
import 'seed.dart';

const String kAdminPin = '1234';

const _uuid = Uuid();
/// Generates a UUID v4 for use as a new entity ID.
String newId() => _uuid.v4();

T? _find<T>(Iterable<T> items, bool Function(T) test) {
  for (final i in items) {
    if (test(i)) return i;
  }
  return null;
}

class AppStore extends ChangeNotifier {
  AppStore();

  SupabaseClient get _db => Supabase.instance.client;

  bool loading = true;
  String? loadError;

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

  RealtimeChannel? _ordersChannel;

  /// Executes a fire-and-forget Supabase write. Supabase query builders are
  /// lazy — they only run when awaited or chained. Calling .catchError() here
  /// is what actually triggers the HTTP request.
  void _write(Future<dynamic> future) {
    future.catchError((Object e) => debugPrint('[Supabase write] $e'));
  }

  Future<void> init() async {
    try {
      final existing = await _db.from('restaurants').select('id');
      if (existing.isEmpty) await seedDatabase(_db);
      await _loadAll();
      _subscribeToOrders();
    } catch (e) {
      loadError = e.toString();
    }
    loading = false;
    notifyListeners();
  }

  Future<void> _loadAll() async {
    final results = await Future.wait<dynamic>([
      _db.from('restaurants').select(),
      _db.from('categories').select(),
      _db.from('dishes').select(),
      _db.from('deals').select(),
      _db.from('customers').select(),
      _db.from('riders').select(),
      _db.from('settings').select().single(),
      _db
          .from('orders')
          .select('*, order_lines(*)')
          .order('created_at', ascending: false),
    ]);

    restaurants
      ..clear()
      ..addAll((results[0] as List).map((j) => Restaurant.fromJson(j as Map<String, dynamic>)));
    categories
      ..clear()
      ..addAll((results[1] as List).map((j) => Category.fromJson(j as Map<String, dynamic>)));
    dishes
      ..clear()
      ..addAll((results[2] as List).map((j) => Dish.fromJson(j as Map<String, dynamic>)));
    deals
      ..clear()
      ..addAll((results[3] as List).map((j) => Deal.fromJson(j as Map<String, dynamic>)));
    customers
      ..clear()
      ..addAll((results[4] as List).map((j) => Customer.fromJson(j as Map<String, dynamic>)));
    riders
      ..clear()
      ..addAll((results[5] as List).map((j) => Rider.fromJson(j as Map<String, dynamic>)));
    settings = Settings.fromJson(results[6] as Map<String, dynamic>);
    orders
      ..clear()
      ..addAll(
          (results[7] as List).map((j) => Order.fromSupabase(j as Map<String, dynamic>)));
  }

  void _subscribeToOrders() {
    _ordersChannel = _db
        .channel('public:orders')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'orders',
          callback: (_) => _reloadOrders(),
        )
        .subscribe();
  }

  Future<void> _reloadOrders() async {
    try {
      final data = await _db
          .from('orders')
          .select('*, order_lines(*)')
          .order('created_at', ascending: false);
      orders
        ..clear()
        ..addAll(
            (data as List).map((j) => Order.fromSupabase(j as Map<String, dynamic>)));
      notifyListeners();
    } catch (_) {}
  }

  // ---------- lookups ----------

  Restaurant? restaurantById(String id) => _find(restaurants, (r) => r.id == id);
  Category? categoryById(String id) => _find(categories, (c) => c.id == id);
  Dish? dishById(String id) => _find(dishes, (d) => d.id == id);
  Rider? riderById(String id) => _find(riders, (r) => r.id == id);
  Order? orderById(String id) => _find(orders, (o) => o.id == id);

  String restaurantName(String id) => restaurantById(id)?.name ?? 'Unassigned';
  String restaurantNamesFor(Order o) => o.byRestaurant.keys.map(restaurantName).join(', ');
  int dishCountOf(String restaurantId) =>
      dishes.where((d) => d.restaurantId == restaurantId).length;

  bool isOrderable(Dish d) {
    final r = restaurantById(d.restaurantId);
    return d.available && r != null && r.active;
  }

  // ---------- sign in / out ----------

  void loginCustomer(String name, String phone) {
    final p = phone.replaceAll(RegExp(r'[^0-9+]'), '');
    Customer? c = _find(customers, (x) => x.phone == p);
    if (c == null) {
      c = Customer(id: newId(), name: name.trim(), phone: p);
      customers.add(c);
      _write(_db.from('customers').upsert(c.toJson()));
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

  int ordersCount(String customerId) =>
      orders.where((o) => o.customerId == customerId && o.status != OrderStatus.cancelled).length;

  double spent(String customerId) => r2(orders
      .where((o) => o.customerId == customerId && o.status == OrderStatus.delivered)
      .fold<double>(0, (a, o) => a + o.total));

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

  /// Places an order. Returns the saved Order with its DB-assigned number, or
  /// null if the cart is empty / no customer is logged in.
  Future<Order?> placeOrder({
    required String placeType,
    required String place,
    required String detail,
    required String timing,
    required String payment,
    required String notes,
  }) async {
    final c = customer;
    if (c == null || cart.isEmpty) return null;
    final q = quote();
    if (q.lines.isEmpty) return null;

    final orderId = newId();

    // Insert order row (number is auto-assigned by Postgres)
    final inserted = await _db
        .from('orders')
        .insert({
          'id': orderId,
          'customer_id': c.id,
          'customer_name': c.name,
          'customer_phone': c.phone,
          'place_type': placeType,
          'place': place,
          'detail': detail,
          'timing': timing,
          'payment': payment,
          'notes': notes,
          'subtotal': q.subtotal,
          'deal_savings': q.dealSavings,
          'loyalty_discount': q.loyaltyDiscount,
          'delivery_fee': q.deliveryFee,
          'status': 'placed',
        })
        .select()
        .single();

    // Insert all order lines
    await _db.from('order_lines').insert([
      for (final l in q.lines) l.toJson(orderId: orderId),
    ]);

    final o = Order(
      id: orderId,
      number: (inserted['number'] as num).toInt(),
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
      createdAt: DateTime.parse(inserted['created_at'] as String),
    );

    orders.insert(0, o);
    cart.clear();
    notifyListeners();
    return o;
  }

  void setStatus(Order o, OrderStatus s) {
    o.status = s;
    notifyListeners();
    _write(_db.from('orders').update({'status': s.name}).eq('id', o.id));
  }

  void assignRider(Order o, String? riderId) {
    o.riderId = riderId;
    notifyListeners();
    _write(_db.from('orders').update({'rider_id': riderId}).eq('id', o.id));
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
    _write(_db.from('dishes').upsert(d.toJson()));
  }

  void deleteDish(Dish d) {
    dishes.removeWhere((x) => x.id == d.id);
    cart.remove(d.id);
    notifyListeners();
    _write(_db.from('dishes').delete().eq('id', d.id));
  }

  void setAvailable(Dish d, bool v) {
    d.available = v;
    notifyListeners();
    _write(_db.from('dishes').update({'available': v}).eq('id', d.id));
  }

  /// Uploads image bytes to Supabase Storage and returns the public URL.
  Future<String> uploadDishImage(String dishId, List<int> bytes) async {
    final path = '$dishId.jpg';
    await _db.storage.from('dish-images').uploadBinary(
      path,
      Uint8List.fromList(bytes),
      fileOptions: const FileOptions(upsert: true, contentType: 'image/jpeg'),
    );
    return _db.storage.from('dish-images').getPublicUrl(path);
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
    _write(_db.from('deals').upsert(d.toJson()));
  }

  void deleteDeal(Deal d) {
    deals.removeWhere((x) => x.id == d.id);
    notifyListeners();
    _write(_db.from('deals').delete().eq('id', d.id));
  }

  void setDealActive(Deal d, bool v) {
    d.active = v;
    notifyListeners();
    _write(_db.from('deals').update({'active': v}).eq('id', d.id));
  }

  // ---------- admin: restaurants ----------

  void addRestaurant(String name, String phone, String address) {
    final r = Restaurant(id: newId(), name: name, phone: phone, address: address);
    restaurants.add(r);
    notifyListeners();
    _write(_db.from('restaurants').insert(r.toJson()));
  }

  void editRestaurant(Restaurant r, String name, String phone, String address) {
    r.name = name;
    r.phone = phone;
    r.address = address;
    notifyListeners();
    _write(_db.from('restaurants').update({'name': name, 'phone': phone, 'address': address}).eq('id', r.id));
  }

  void setRestaurantActive(Restaurant r, bool v) {
    r.active = v;
    notifyListeners();
    _write(_db.from('restaurants').update({'active': v}).eq('id', r.id));
  }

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
    _write(_db.from('restaurants').update({'paid': r.paid}).eq('id', r.id));
  }

  // ---------- admin: riders and settings ----------

  void addRider(String name, String phone) {
    final r = Rider(id: newId(), name: name, phone: phone);
    riders.add(r);
    notifyListeners();
    _write(_db.from('riders').insert(r.toJson()));
  }

  void updateSettings(Settings s) {
    settings = s;
    notifyListeners();
    _write(_db.from('settings').update(s.toJson()).eq('id', 1));
  }

  @override
  void dispose() {
    _ordersChannel?.unsubscribe();
    super.dispose();
  }
}
