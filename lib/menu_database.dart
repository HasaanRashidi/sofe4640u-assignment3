import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

class MenuDatabase {
  // Open the local database and seed the menu when SQLite creates it.
  Future<Database> openMenu() async {
    final folder = await getDatabasesPath();

    return openDatabase(
      join(folder, 'tims_planner.db'),
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE food_items (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL,
            price_cents INTEGER NOT NULL CHECK (price_cents > 0)
          )
        ''');

        const menu = <String, int>{
          'Original Blend Coffee': 199,
          'Dark Roast Coffee': 199,
          'Decaf Coffee': 199,
          'Iced Coffee': 249,
          'Iced Capp': 399,
          'French Vanilla': 279,
          'Hot Chocolate': 249,
          'Steeped Tea': 189,
          'Latte': 349,
          'Chocolate Glazed Donut': 169,
          'Boston Cream Donut': 179,
          'Honey Cruller': 169,
          'Apple Fritter': 199,
          'Timbits (10 Pack)': 329,
          'Blueberry Muffin': 229,
          'Chocolate Chip Muffin': 229,
          'Everything Bagel': 219,
          'Plain Bagel with Cream Cheese': 299,
          'Hash Brown': 179,
          'Egg and Cheese Breakfast Sandwich': 429,
        };

        for (final item in menu.entries) {
          await db.insert('food_items', {
            'name': item.key,
            'price_cents': item.value,
          });
        }
      },
    );
  }

  // Read the menu in the same order the items were added.
  Future<List<Map<String, Object?>>> getFoodItems() async {
    final db = await openMenu();
    return db.query('food_items', orderBy: 'id ASC');
  }
  // Add a new food item to the menu.
  Future<void> addFoodItem(String name, int priceCents) async {
    final db = await openMenu();
    await db.insert('food_items', {
      'name': name,
      'price_cents': priceCents,
    });
  }

// Update the row with the selected item's ID.
  Future<void> updateFoodItem(int id, String name, int priceCents) async {
    final db = await openMenu();
    await db.update(
      'food_items',
      {'name': name, 'price_cents': priceCents},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

// Remove the row with the selected item's ID.
  Future<void> deleteFoodItem(int id) async {
    final db = await openMenu();
    await db.delete('food_items', where: 'id = ?', whereArgs: [id]);
  }
}