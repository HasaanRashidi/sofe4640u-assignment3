import 'package:material_ui/material_ui.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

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
        ),
        body: const Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircleAvatar(
                radius: 42,
                backgroundColor: timsRed,
                child: Icon(Icons.local_cafe, size: 44, color: Colors.white),
              ),
              SizedBox(height: 16),
              Text(
                'Tim Hortons',
                style: TextStyle(
                  fontSize: 34,
                  fontWeight: FontWeight.bold,
                  color: timsRed,
                ),
              ),
              SizedBox(height: 6),
              Text('Daily Order Planner', style: TextStyle(fontSize: 18)),
            ],
          ),
        ),
      ),
    );
  }
}