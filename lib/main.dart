import 'package:material_ui/material_ui.dart';
import 'menu_database.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  final database = MenuDatabase();
  late Future<List<Map<String, Object?>>> menuItems;

  @override
  void initState() {
    super.initState();
    menuItems = database.getFoodItems();
  }

  DateTime planDate = DateTime.now();
  int budgetCents = 0;
  final Map<int, int> selectedItems = {};

  // Each checked item's ID maps to its price in cents.
  int get totalCents {
    int total = 0;
    for (final price in selectedItems.values) {
      total += price;
    }
    return total;
  }

  // Clear the selection if the new budget is below the current total.
  void changeBudget(String input) {
    final text = input.trim();
    final validBudget = RegExp(r'^\d{1,6}(\.\d{1,2})?$');
    final newBudget = validBudget.hasMatch(text)
        ? (double.parse(text) * 100).round()
        : 0;

    setState(() {
      budgetCents = newBudget;
      if (totalCents > budgetCents) {
        selectedItems.clear();
      }
    });
  }

  // Refresh the menu and clear selections after a menu edit.
  void refreshMenu() {
    setState(() {
      selectedItems.clear();
      menuItems = database.getFoodItems();
    });
  }

  // Open a blank form for Add or fill it with the current values for Edit.
  Future<void> showFoodForm(
      BuildContext screenContext, [
        Map<String, Object?>? item,
      ]) async {
    final formKey = GlobalKey<FormState>();
    String name = item == null ? '' : item['name'] as String;
    String price = item == null
        ? ''
        : ((item['price_cents'] as int) / 100).toStringAsFixed(2);

    final saved = await showDialog<bool>(
      context: screenContext,
      builder: (dialogContext) => AlertDialog(
        title: Text(item == null ? 'Add food item' : 'Edit food item'),
        content: SingleChildScrollView(
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  initialValue: name,
                  decoration: const InputDecoration(labelText: 'Name'),
                  onChanged: (value) => name = value,
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Enter a name.';
                    }
                    return null;
                  },
                ),
                TextFormField(
                  initialValue: price,
                  decoration: const InputDecoration(labelText: 'Price (\$)'),
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  onChanged: (value) => price = value,
                  validator: (value) {
                    final text = value?.trim() ?? '';
                    final pricePattern = RegExp(r'^\d{1,6}(\.\d{1,2})?$');
                    if (!pricePattern.hasMatch(text) || double.parse(text) <= 0) {
                      return 'Enter a price like 2.49.';
                    }
                    return null;
                  },
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (formKey.currentState!.validate()) {
                Navigator.pop(dialogContext, true);
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );

    if (saved != true || !mounted) return;

    final priceCents = (double.parse(price.trim()) * 100).round();

    try {
      if (item == null) {
        await database.addFoodItem(name.trim(), priceCents);
      } else {
        final id = item['id'] as int;
        await database.updateFoodItem(id, name.trim(), priceCents);
      }
      if (mounted) refreshMenu();
    } catch (_) {
      if (!screenContext.mounted) return;
      ScaffoldMessenger.of(screenContext).showSnackBar(
        const SnackBar(content: Text('Could not save the food item.')),
      );
    }
  }

  // Confirm before deleting the selected row.
  Future<void> confirmDelete(
      BuildContext screenContext,
      Map<String, Object?> item,
      ) async {
    final confirmed = await showDialog<bool>(
      context: screenContext,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete food item?'),
        content: Text(item['name'] as String),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    try {
      await database.deleteFoodItem(item['id'] as int);
      if (mounted) refreshMenu();
    } catch (_) {
      if (!screenContext.mounted) return;
      ScaffoldMessenger.of(screenContext).showSnackBar(
        const SnackBar(content: Text('Could not delete the food item.')),
      );
    }
  }
  // Save the foods currently checked for the selected date.
  Future<void> savePlan(BuildContext screenContext) async {
    final messenger = ScaffoldMessenger.of(screenContext);

    if (selectedItems.isEmpty) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Select at least one food item.')),
      );
      return;
    }

    final date = planDate.toIso8601String().split('T').first;
    final budget = budgetCents;
    final total = totalCents;
    final selection = Map<int, int>.of(selectedItems);

    try {
      final items = await menuItems;
      final lines = <String>[];

      for (final item in items) {
        final priceCents = selection[item['id']];
        if (priceCents != null) {
          final price = (priceCents / 100).toStringAsFixed(2);
          lines.add('${item['name']} - \$$price');
        }
      }

      final saved = await database.addOrderPlan(
        date,
        budget,
        total,
        lines.join('\n'),
      );

      if (!screenContext.mounted) return;

      if (saved) {
        messenger.showSnackBar(
          SnackBar(content: Text('Plan saved for $date.')),
        );
        return;
      }

      final replace = await showDialog<bool>(
        context: screenContext,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Replace saved plan?'),
          content: Text(
            'A plan already exists for $date. Replace it with your current selection?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Replace'),
            ),
          ],
        ),
      );

      if (replace != true || !screenContext.mounted) return;

      final updated = await database.updateOrderPlan(
        date,
        budget,
        total,
        lines.join('\n'),
      );

      if (!screenContext.mounted) return;
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            updated ? 'Plan updated for $date.' : 'No saved plan for $date.',
          ),
        ),
      );
    } catch (_) {
      if (!screenContext.mounted) return;
      messenger.showSnackBar(
        const SnackBar(content: Text('Could not save the plan.')),
      );
    }
  }
  Future<void> deletePlan(BuildContext screenContext) async {
    final date = planDate.toIso8601String().split('T').first;
    final messenger = ScaffoldMessenger.of(screenContext);

    final confirmed = await showDialog<bool>(
      context: screenContext,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete saved plan?'),
        content: Text('Delete the saved plan for $date?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true || !screenContext.mounted) return;

    try {
      final deleted = await database.deleteOrderPlan(date);
      if (!screenContext.mounted) return;

      messenger.showSnackBar(
        SnackBar(
          content: Text(
            deleted ? 'Plan deleted for $date.' : 'No saved plan for $date.',
          ),
        ),
      );
    } catch (_) {
      if (!screenContext.mounted) return;
      messenger.showSnackBar(
        const SnackBar(content: Text('Could not delete the plan.')),
      );
    }
  }
  // Display the result of a date lookup or show all saved plans.
  Future<void> showPlanResults(
      BuildContext screenContext, {
        required String title,
        required String emptyMessage,
        required Future<List<Map<String, Object?>>> plans,
      }) async {
    await showDialog<void>(
      context: screenContext,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: SizedBox(
          width: 320,
          child: FutureBuilder<List<Map<String, Object?>>>(
            future: plans,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return const Text('Could not load saved plans.');
              }

              if (!snapshot.hasData) {
                return const SizedBox(
                  height: 48,
                  child: Center(child: CircularProgressIndicator()),
                );
              }

              final rows = snapshot.data!;
              if (rows.isEmpty) return Text(emptyMessage);

              return ListView.separated(
                shrinkWrap: true,
                itemCount: rows.length,
                separatorBuilder: (context, index) => const Divider(),
                itemBuilder: (context, index) {
                  final plan = rows[index];
                  final budget = ((plan['budget_cents'] as int) / 100)
                      .toStringAsFixed(2);
                  final total = ((plan['total_cents'] as int) / 100)
                      .toStringAsFixed(2);

                  return ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(plan['plan_date'] as String),
                    subtitle: Text(
                      '${plan['items_text']}\n\n'
                          'Budget: \$$budget\n'
                          'Total: \$$total',
                    ),
                  );
                },
              );
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
  // Set the restaurant theme once so future screens use the same colors.
  @override
  Widget build(BuildContext context) {
    const timsRed = Color(0xFFB5121B);
    const cream = Color(0xFFFFF8ED);

    return MaterialApp(
      title: 'Tim Hortons Order Planner',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: timsRed),
        scaffoldBackgroundColor: cream,
      ),
      home: Scaffold(
        appBar: AppBar(
          backgroundColor: timsRed,
          foregroundColor: Colors.white,
          title: const Text('Order Planner'),
          actions: [
            Builder(
              builder: (screenContext) => IconButton(
                tooltip: 'Add food item',
                icon: const Icon(Icons.add),
                onPressed: () => showFoodForm(screenContext),
              ),
            ),
            Builder(
              builder: (screenContext) => IconButton(
                tooltip: 'Find plan for selected date',
                icon: const Icon(Icons.search),
                onPressed: () {
                  final date = planDate.toIso8601String().split('T').first;
                  showPlanResults(
                    screenContext,
                    title: 'Plan for $date',
                    emptyMessage: 'No saved plan for $date.',
                    plans: database.findOrderPlan(date),
                  );
                },
              ),
            ),
            Builder(
              builder: (screenContext) => IconButton(
                tooltip: 'Saved plans',
                icon: const Icon(Icons.history),
                onPressed: () => showPlanResults(
                  screenContext,
                  title: 'Saved plans',
                  emptyMessage: 'No saved plans yet.',
                  plans: database.getSavedPlans(),
                ),
              ),
            ),
          ],
        ),
        body: Column(
          children: [
            const SizedBox(height: 16),
            const CircleAvatar(
              backgroundColor: timsRed,
              child: Icon(Icons.local_cafe, color: Colors.white),
            ),
            const SizedBox(height: 8),
            const Text(
              'Tim Hortons Menu',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            Builder(
              builder: (screenContext) => TextButton.icon(
                icon: const Icon(Icons.calendar_today),
                label: Text(
                  'Date: ${MaterialLocalizations.of(screenContext).formatMediumDate(planDate)}',
                ),
                onPressed: () async {
                  final picked = await showDatePicker(
                    context: screenContext,
                    initialDate: planDate,
                    firstDate: DateTime(2020),
                    lastDate: DateTime(2100),
                  );

                  if (picked == null || !mounted) return;

                  setState(() {
                    planDate = picked;
                  });
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: TextField(
                decoration: const InputDecoration(
                  labelText: 'Daily budget (\$)',
                  hintText: 'e.g. 10.00',
                ),
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                onChanged: changeBudget,
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(8),
              child: Text(
                'Selected total: \$${(totalCents / 100).toStringAsFixed(2)}',
              ),
            ),
            Builder(
              builder: (screenContext) => FilledButton(
                onPressed: () => savePlan(screenContext),
                child: const Text('Save plan'),
              ),
            ),
            Builder(
              builder: (screenContext) => TextButton(
                onPressed: () => deletePlan(screenContext),
                child: const Text('Delete plan'),
              ),
            ),
            Expanded(
              child: FutureBuilder<List<Map<String, Object?>>>(
                future: menuItems,
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return const Center(child: Text('Could not load the menu.'));
                  }

                  if (!snapshot.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  final items = snapshot.data!;

                  return ListView.builder(
                    itemCount: items.length,
                    itemBuilder: (context, index) {
                      final item = items[index];
                      final priceCents = item['price_cents'] as int;
                      final price = (priceCents / 100).toStringAsFixed(2);

                      return ListTile(
                        leading: Checkbox(
                          value: selectedItems.containsKey(item['id']),
                          onChanged: (checked) {
                            final id = item['id'] as int;

                            if (checked != true) {
                              setState(() {
                                selectedItems.remove(id);
                              });
                              return;
                            }

                            if (budgetCents == 0 ||
                                totalCents + priceCents > budgetCents) {
                              final message = budgetCents == 0
                                  ? 'Enter a daily budget first.'
                                  : 'This item would put you over budget.';
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text(message)),
                              );
                              return;
                            }

                            setState(() {
                              selectedItems[id] = priceCents;
                            });
                          },
                        ),
                        title: Text(item['name'] as String),
                        subtitle: Text('\$$price'),
                        trailing: PopupMenuButton<String>(
                          onSelected: (action) {
                            if (action == 'edit') {
                              showFoodForm(context, item);
                            } else if (action == 'delete') {
                              confirmDelete(context, item);
                            }
                          },
                          itemBuilder: (context) => const [
                            PopupMenuItem(value: 'edit', child: Text('Edit')),
                            PopupMenuItem(value: 'delete', child: Text('Delete')),
                          ],
                        ),
                      );
                      },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}