import 'package:flutter/material.dart';
import 'placement_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Lingua DZ')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text('ماذا تريد أن تتعلم اليوم؟',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700)),
          const SizedBox(height: 24),
          Card(
            child: ListTile(
              contentPadding: const EdgeInsets.all(20),
              leading: const Icon(Icons.quiz_outlined, size: 32),
              title: const Text('اختبر مستواك',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
              subtitle: const Text('10 أسئلة تحدد مستواك من A1 إلى C1'),
              trailing: const Icon(Icons.chevron_left),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const PlacementScreen()),
              ),
            ),
          ),
          const SizedBox(height: 16),
          const Card(
            child: ListTile(
              contentPadding: EdgeInsets.all(20),
              leading: Icon(Icons.bolt_outlined, size: 32),
              title: Text('جملة اليوم',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
              subtitle: Text('تدريب قصير يعتمد على مستواك'),
            ),
          ),
        ],
      ),
    );
  }
}
