import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

class MenuDatabase {
  // Open the local database and seed the menu when SQLite creates it.
  Future<Database> openMenu() async {
    final folder = await getDatabasesPath();

    return openDatabase(
      join(folder, 'tims_planner.db'),
      version: 2,
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await createOrderPlansTable(db);
        }
      },
      onCreate: (db, version) async {
        await createOrderPlansTable(db);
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
  // Store one order plan per date.
  Future<void> createOrderPlansTable(Database db) async {
    await db.execute('''
      CREATE TABLE order_plans (
        plan_date TEXT PRIMARY KEY NOT NULL,
        budget_cents INTEGER NOT NULL,
        total_cents INTEGER NOT NULL,
        items_text TEXT NOT NULL
      )
    ''');
  }

  // Save the plan and return false if the date is already taken.
  Future<bool> addOrderPlan(
      String date,
      int budgetCents,
      int totalCents,
      String itemsText,
      ) async {
    final db = await openMenu();
    final result = await db.insert(
      'order_plans',
      {
        'plan_date': date,
        'budget_cents': budgetCents,
        'total_cents': totalCents,
        'items_text': itemsText,
      },
      conflictAlgorithm: ConflictAlgorithm.ignore,
    );

    return result > 0;
  }
  // Replace the budget and items for an existing plan.
  Future<bool> updateOrderPlan(
      String date,
      int budgetCents,
      int totalCents,
      String itemsText,
      ) async {
    final db = await openMenu();
    final count = await db.update(
      'order_plans',
      {
        'budget_cents': budgetCents,
        'total_cents': totalCents,
        'items_text': itemsText,
      },
      where: 'plan_date = ?',
      whereArgs: [date],
    );
    return count > 0;
  }

  // Delete the saved plan for the selected date.
  Future<bool> deleteOrderPlan(String date) async {
    final db = await openMenu();
    final count = await db.delete(
      'order_plans',
      where: 'plan_date = ?',
      whereArgs: [date],
    );
    return count > 0;
  }
  // Look up the saved plan for one date.
  Future<List<Map<String, Object?>>> findOrderPlan(String date) async {
    final db = await openMenu();
    return db.query(
      'order_plans',
      where: 'plan_date = ?',
      whereArgs: [date],
    );
  }

  // ISO dates sort in calendar order, so DESC puts the newest first.
  Future<List<Map<String, Object?>>> getSavedPlans() async {
    final db = await openMenu();
    return db.query('order_plans', orderBy: 'plan_date DESC');
  }
}