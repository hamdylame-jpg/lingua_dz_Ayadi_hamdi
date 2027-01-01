import 'package:flutter/material.dart';
import '../services/placement_service.dart';

class PlacementScreen extends StatefulWidget {
  const PlacementScreen({super.key});

  @override
  State<PlacementScreen> createState() => _PlacementScreenState();
}

class _PlacementScreenState extends State<PlacementScreen> {
  final _service = PlacementService(
    proxyUrl: 'http://127.0.0.1:8080',
    appToken: 'AYADI##@1',
  );

  final String _lang = 'en';
  bool _loading = true;
  String? _error;
  String? _sessionId;
  List<dynamic> _questions = [];
  final Map<String, int> _answers = {};
  int _index = 0;
  String? _result;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
      _result = null;
      _answers.clear();
      _index = 0;
    });
    try {
      final data = await _service.fetchQuestions(_lang);
      setState(() {
        _sessionId = data['session_id'] as String;
        _questions = data['questions'] as List<dynamic>;
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _error = 'تعذر الاتصال بالخادم. تأكد أنه يعمل.';
        _loading = false;
      });
    }
  }

  Future<void> _submit() async {
    setState(() => _loading = true);
    try {
      final level = await _service.submit(_sessionId!, _answers);
      setState(() {
        _result = level;
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _error = 'تعذر إرسال النتيجة. حاول مرة أخرى.';
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('اختبار المستوى')),
      body: SafeArea(child: _buildBody()),
    );
  }

  Widget _buildBody() {
    if (_loading) return const Center(child: CircularProgressIndicator());

    if (_error != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_error!, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            ElevatedButton(onPressed: _load, child: const Text('إعادة المحاولة')),
          ],
        ),
      );
    }

    if (_result != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('مستواك: $_result',
                style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w700)),
            const SizedBox(height: 24),
            ElevatedButton(onPressed: _load, child: const Text('اختبار جديد')),
          ],
        ),
      );
    }

    final q = _questions[_index] as Map<String, dynamic>;
    final options = (q['options'] as List).cast<String>();
    final isLast = _index == _questions.length - 1;
    final chosen = _answers[q['id']];

    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LinearProgressIndicator(value: (_index + 1) / _questions.length),
          const SizedBox(height: 8),
          Text('السؤال ${_index + 1} من ${_questions.length}'),
          const SizedBox(height: 24),
          Text(q['prompt'] as String,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w600)),
          const SizedBox(height: 24),
          ...List.generate(options.length, (i) {
            final selected = chosen == i;
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: OutlinedButton(
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.all(16),
                  side: BorderSide(
                    color: selected ? Colors.deepPurpleAccent : Colors.grey,
                  ),
                ),
                onPressed: () => setState(() => _answers[q['id'] as String] = i),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(options[i], style: const TextStyle(fontSize: 16)),
                ),
              ),
            );
          }),
          const Spacer(),
          Row(
            children: [
              if (_index > 0)
                TextButton(
                  onPressed: () => setState(() => _index--),
                  child: const Text('السابق'),
                ),
              const Spacer(),
              ElevatedButton(
                onPressed: chosen == null
                    ? null
                    : () => isLast ? _submit() : setState(() => _index++),
                child: Text(isLast ? 'إنهاء' : 'التالي'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
