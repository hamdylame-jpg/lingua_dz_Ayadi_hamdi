import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

void main() {
  runApp(const ProfAyadiHamdiApp());
}

class ProfAyadiHamdiApp extends StatelessWidget {
  const ProfAyadiHamdiApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'LinguaDZ - أستاذ عيادي حمدي',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF0B5ED7)),
        useMaterial3: true,
      ),
      builder: (context, child) => Directionality(
        textDirection: TextDirection.rtl,
        child: child!,
      ),
      home: const ChatScreen(),
    );
  }
}

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _msgController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  String _apiKey = "";
  bool _isLoading = false;

  final List<Map<String, String>> _messages = [
    {
      "role": "assistant",
      "text": "أهلاً بك! أنا أستاذ عيادي حمدي 🇩🇿، معلمك الخاص للألمانية من A1 إلى C1.\n\nاضغط على أيقونة المفتاح 🔑 بالأعلى وأدخل مفتاح Gemini API المجاني لتبدأ، ثم اسألني عن أي قاعدة أو جملة ألمانية!"
    }
  ];

  Future<void> _openApiKeyDialog() async {
    final controller = TextEditingController(text: _apiKey);
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('مفتاح Gemini API'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(
            hintText: 'الصق المفتاح الذي يبدأ بـ AIza...',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('إلغاء'),
          ),
          ElevatedButton(
            onPressed: () {
              setState(() => _apiKey = controller.text.trim());
              Navigator.pop(ctx);
            },
            child: const Text('حفظ'),
          ),
        ],
      ),
    );
  }

  Future<void> _sendMessage([String? preset]) async {
    final text = (preset ?? _msgController.text).trim();
    if (text.isEmpty) return;

    if (_apiKey.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('الرجاء إدخال مفتاح Gemini API أولاً من أيقونة المفتاح 🔑')),
      );
      _openApiKeyDialog();
      return;
    }

    setState(() {
      _messages.add({"role": "user", "text": text});
      _isLoading = true;
    });
    if (preset == null) _msgController.clear();
    _scrollToBottom();

    const systemPrompt = """
أنت "أستاذ عيادي حمدي"، معلم لغة ألمانية خبير متخصص في تدريس الطلاب الجزائريين من المستوى A1 إلى C1.
قواعدك:
1. اشرح بالدارجة الجزائرية المبسطة والعربية الواضحة، واكتب أمثلة الألمانية بدقة إملائية ونحوية 100%.
2. عند تصحيح كتابة أو نطق الطالب، اذكر: الخطأ، التصحيح، الشرح بالدارجة، ودرجة من 100 ومستوى CEFR.
3. كن مشجعاً ومختصراً، واقترح تمريناً قصيراً في نهاية كل رد.
""";

    try {
      final url = Uri.parse(
        'https://generativelanguage.googleapis.com/v1beta/models/gemini-2.0-flash:generateContent?key=$_apiKey',
      );

      final contents = _messages
          .where((m) => m["role"] != "assistant" || m["text"] != _messages.first["text"])
          .map((m) => {
                "role": m["role"] == "user" ? "user" : "model",
                "parts": [
                  {"text": m["text"]}
                ]
              })
          .toList();

      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          "system_instruction": {
            "parts": [
              {"text": systemPrompt}
            ]
          },
          "contents": contents,
        }),
      );

      final data = jsonDecode(response.body);
      String reply = "عذراً، حدث خطأ. تأكد من صحة المفتاح والاتصال بالإنترنت.";
      if (response.statusCode == 200 &&
          data['candidates'] != null &&
          data['candidates'].isNotEmpty) {
        reply = data['candidates'][0]['content']['parts'][0]['text'];
      } else if (data['error'] != null) {
        reply = "خطأ من الخادم: ${data['error']['message']}";
      }

      setState(() {
        _messages.add({"role": "assistant", "text": reply});
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _messages.add({"role": "assistant", "text": "تعذر الاتصال: $e"});
        _isLoading = false;
      });
    }
    _scrollToBottom();
  }

  void _scrollToBottom() {
    Future.delayed(const Duration(milliseconds: 200), () {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF0B5ED7),
        foregroundColor: Colors.white,
        title: const Text('أستاذ عيادي حمدي - LinguaDZ 🇩🇿'),
        actions: [
          IconButton(
            icon: const Icon(Icons.key),
            tooltip: 'إدخال مفتاح API',
            onPressed: _openApiKeyDialog,
          ),
        ],
      ),
      body: Column(
        children: [
          SizedBox(
            height: 48,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              children: [
                _quickChip('اختبار تحديد المستوى', 'أريد اختبار تحديد مستوى اللغة الألمانية من A1 إلى C1، اسألني 5 أسئلة تدريجية.'),
                _quickChip('صحح كتابتي', 'صحح لي هذه الجملة الألمانية واشرح الخطأ بالدارجة: Ich habe gestern in die Schule gegangen.'),
                _quickChip('قاعدة Dativ', 'اشرح لي قاعدة Dativ في الألمانية بالدارجة مع أمثلة سهلة A2.'),
                _quickChip('محادثة B1', 'لنبدأ محادثة ألمانية لمستوى B1 حول العمل في ألمانيا.'),
              ],
            ),
          ),
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.all(12),
              itemCount: _messages.length,
              itemBuilder: (ctx, i) {
                final m = _messages[i];
                final isUser = m["role"] == "user";
                return Align(
                  alignment: isUser ? Alignment.centerLeft : Alignment.centerRight,
                  child: Container(
                    margin: const EdgeInsets.symmetric(vertical: 5),
                    padding: const EdgeInsets.all(12),
                    constraints: BoxConstraints(
                      maxWidth: MediaQuery.of(context).size.width * 0.82,
                    ),
                    decoration: BoxDecoration(
                      color: isUser ? const Color(0xFF0B5ED7) : Colors.grey.shade200,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(
                      m["text"]!,
                      style: TextStyle(
                        color: isUser ? Colors.white : Colors.black87,
                        fontSize: 15,
                        height: 1.4,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          if (_isLoading)
            const Padding(
              padding: EdgeInsets.all(8.0),
              child: Text('أستاذ عيادي حمدي يكتب الرد...'),
            ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(8.0),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _msgController,
                      decoration: InputDecoration(
                        hintText: 'اكتب سؤالك أو جملتك بالألمانية...',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                        ),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                      ),
                      onSubmitted: (_) => _sendMessage(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  CircleAvatar(
                    radius: 24,
                    backgroundColor: const Color(0xFF0B5ED7),
                    child: IconButton(
                      icon: const Icon(Icons.send, color: Colors.white),
                      onPressed: _isLoading ? null : () => _sendMessage(),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _quickChip(String label, String prompt) {
    return Padding(
      padding: const EdgeInsets.only(left: 6),
      child: ActionChip(
        label: Text(label),
        onPressed: _isLoading ? null : () => _sendMessage(prompt),
      ),
    );
  }
}
