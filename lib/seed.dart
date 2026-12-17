import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import 'models.dart';

const _uuid = Uuid();

/// Inserts the starting menu, riders and one demo deal into Supabase.
/// Called only once when the restaurants table is empty.
Future<void> seedDatabase(SupabaseClient db) async {
  await db.from('restaurants').insert([
    {
      'id': 'r1',
      'name': 'Diwan Al Medinah Restaurant',
      'phone': '966556412369',
      'address': 'Tareek Qurban, near Bilal Masjid, Madinah',
    },
    {'id': 'r2', 'name': 'Partner Kitchen 2 (example)', 'phone': '', 'address': ''},
  ]);

  await db.from('categories').insert([
    {'id': 'karahi', 'name': 'Karahi & Handi'},
    {'id': 'bbq', 'name': 'Bar B Que'},
    {'id': 'arabic', 'name': 'Arabic Food'},
    {'id': 'rice', 'name': 'Rice & Biryani'},
    {'id': 'breakfast', 'name': 'Breakfast'},
    {'id': 'curries', 'name': 'Curries'},
    {'id': 'sweets', 'name': 'Salad & Sweets'},
    {'id': 'drinks', 'name': 'Drinks'},
  ]);

  final dishes = <Map<String, dynamic>>[];
  void add(String cat, String name, double price, {String unit = ''}) {
    dishes.add({
      'id': _uuid.v4(),
      'name': name,
      'category_id': cat,
      'restaurant_id': 'r1',
      'price': price,
      'cost': r2(price * 0.8),
      'unit': unit,
    });
  }

  // Karahi & Handi (per kg)
  add('karahi', 'Mutton Karahi', 120, unit: 'kg');
  add('karahi', 'Mutton White Karahi', 120, unit: 'kg');
  add('karahi', 'Mutton Achari Karahi', 120, unit: 'kg');
  add('karahi', 'Mutton Shanwari', 120, unit: 'kg');
  add('karahi', 'Chicken Karahi', 80, unit: 'kg');
  add('karahi', 'Chicken White Karahi', 80, unit: 'kg');
  add('karahi', 'Chicken Achari Karahi', 80, unit: 'kg');
  add('karahi', 'Chicken Shanwari', 80, unit: 'kg');
  add('karahi', 'Chicken Ginger Masala', 80, unit: 'kg');
  add('karahi', 'Chicken Handi', 90, unit: 'kg');
  add('karahi', 'Chicken White Handi', 90, unit: 'kg');
  add('karahi', 'Chicken Achari Handi', 90, unit: 'kg');
  add('karahi', 'Chicken Tikka Masala', 90, unit: 'kg');
  add('karahi', 'Kabab Masala', 90, unit: 'kg');

  // Bar B Que
  add('bbq', 'Chicken Boti', 25);
  add('bbq', 'Chicken Malai Boti', 30);
  add('bbq', 'Chicken Cheese Tikka', 35);
  add('bbq', 'Chicken Reshmi Kabab', 30);
  add('bbq', 'Chicken Piece', 15);
  add('bbq', 'Chicken Pakora', 60);
  add('bbq', 'Beef Kabab', 30);
  add('bbq', 'Beef Afghani Kabab', 30);
  add('bbq', 'Beef Tikka', 30);
  add('bbq', 'Fish Tikka (8 pcs)', 40);
  add('bbq', 'Fish Fillet', 80, unit: 'kg');
  add('bbq', 'BBQ Platter - 2 persons', 60);
  add('bbq', 'BBQ Platter - 4 persons', 120);
  add('bbq', 'BBQ Platter - 8 persons', 220);

  // Arabic Food
  add('arabic', 'Bokhari Rice', 7);
  add('arabic', 'Chicken Faham Rice', 50);
  add('arabic', 'Chicken Shawaya Rice', 50);

  // Rice & Biryani
  add('rice', 'Chicken Biryani', 20);
  add('rice', 'Mutton Biryani', 25);
  add('rice', 'Chicken Tikka Biryani', 22);
  add('rice', 'Mutton Yakhni Pulao', 25);
  add('rice', 'Kabli Pulao', 25);
  add('rice', 'Vegetable Pulao', 10);
  add('rice', 'Pulao with Shami', 15);
  add('rice', 'Plain Rice', 5);

  // Breakfast
  add('breakfast', 'Nihari', 15);
  add('breakfast', 'Mutton Paya', 12);
  add('breakfast', 'Chicken Channa', 12);
  add('breakfast', 'Egg Channa', 10);
  add('breakfast', 'Channa', 8);
  add('breakfast', 'Omelette', 5);
  add('breakfast', 'Egg Half Fry', 5);
  add('breakfast', 'Egg Full Fry', 5);
  add('breakfast', 'Paratha Aloo', 3);
  add('breakfast', 'Paratha', 2);

  // Curries
  add('curries', 'Chicken Qorma', 18);
  add('curries', 'Chicken White Qorma', 20);
  add('curries', 'Mutton Deghi Qorma', 20);
  add('curries', 'Beef Qorma', 20);
  add('curries', 'Chicken Jalfarezi', 20);
  add('curries', 'Chicken Haleem', 15);
  add('curries', 'Green Peas Qeema', 17);
  add('curries', 'Egg Kofta', 15);
  add('curries', 'Seasonal Vegetable', 10);
  add('curries', 'Mix Vegetable', 10);
  add('curries', 'Daal Chana', 10);
  add('curries', 'Daal Maash', 10);
  add('curries', 'Kari Pakora', 10);
  add('curries', 'Egg-Plant Potato', 10);

  // Salad & Sweets
  add('sweets', 'Fresh Salad', 3);
  add('sweets', 'Cream Salad', 5);
  add('sweets', 'Mint Raita', 2);
  add('sweets', 'Zeera Raita', 2);
  add('sweets', 'Kheer / Firni', 5);
  add('sweets', 'Sawaiyaan', 5);
  add('sweets', 'Custard', 5);
  add('sweets', 'Lab e Sheeren', 5);
  add('sweets', 'Gajar Halwa', 10);

  // Drinks
  add('drinks', 'Tea', 3);
  add('drinks', 'Cold Drink', 3);
  add('drinks', 'Water', 1);

  await db.from('dishes').insert(dishes);

  await db.from('deals').insert([
    {'id': 'deal1', 'target': 'category', 'target_id': 'breakfast', 'percent': 10},
  ]);

  await db.from('riders').insert([
    {'id': 'rd1', 'name': 'Rider 1', 'phone': ''},
    {'id': 'rd2', 'name': 'Rider 2', 'phone': ''},
  ]);
}
