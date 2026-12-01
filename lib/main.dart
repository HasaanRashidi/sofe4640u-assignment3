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

  // Run the SQLite query again after a change.
  void refreshMenu() {
    setState(() {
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