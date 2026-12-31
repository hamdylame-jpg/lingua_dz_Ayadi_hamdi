import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'knowledge_base.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  runApp(LinguaDZProApp(prefs: prefs));
}

class LinguaDZProApp extends StatefulWidget {
  final SharedPreferences prefs;
  const LinguaDZProApp({super.key, required this.prefs});

  @override
  State<LinguaDZProApp> createState() => _LinguaDZProAppState();
}

class _LinguaDZProAppState extends State<LinguaDZProApp> {
  String uiLang = 'ar';
  bool darkMode = true;

  @override
  void initState() {
    super.initState();
    uiLang = widget.prefs.getString('uiLang') ?? 'ar';
    darkMode = widget.prefs.getBool('darkMode') ?? true;
  }

  void updateSettings(String newLang, bool newDark) {
    setState(() {
      uiLang = newLang;
      darkMode = newDark;
    });
    widget.prefs.setString('uiLang', newLang);
    widget.prefs.setBool('darkMode', newDark);
  }

  @override
  Widget build(BuildContext context) {
    const seed = Color(0xFF6C4DF6);
    final theme = ThemeData(
      useMaterial3: true,
      brightness: darkMode ? Brightness.dark : Brightness.light,
      colorScheme: ColorScheme.fromSeed(
        seedColor: seed,
        brightness: darkMode ? Brightness.dark : Brightness.light,
      ),
      scaffoldBackgroundColor: darkMode ? const Color(0xFF0E111B) : const Color(0xFFF4F6FB),
      appBarTheme: AppBarTheme(
        backgroundColor: darkMode ? const Color(0xFF14192A) : const Color(0xFF6C4DF6),
        foregroundColor: Colors.white,
        elevation: 0,
      ),
    );

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'LinguaDZ Pro - أستاذ عيادي حمدي',
      theme: theme,
      builder: (context, child) {
        final dir = uiLang == 'ar' ? TextDirection.rtl : TextDirection.ltr;
        return Directionality(textDirection: dir, child: child!);
      },
      home: MainShell(
        prefs: widget.prefs,
        uiLang: uiLang,
        darkMode: darkMode,
        onSettingsChanged: updateSettings,
      ),
    );
  }
}

class MainShell extends StatefulWidget {
  final SharedPreferences prefs;
  final String uiLang;
  final bool darkMode;
  final Function(String, bool) onSettingsChanged;

  const MainShell({
    super.key,
    required this.prefs,
    required this.uiLang,
    required this.darkMode,
    required this.onSettingsChanged,
  });

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final pages = [
      TutorTab(prefs: widget.prefs, uiLang: widget.uiLang),
      const LearnTab(),
      const ScenariosTab(),
      SubscriptionTab(prefs: widget.prefs),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Row(
          children: [
            Icon(Icons.school_rounded, color: Colors.amberAccent),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                'أستاذ عيادي حمدي • LinguaDZ Pro',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings_rounded),
            tooltip: 'الإعدادات',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => SettingsPage(
                    prefs: widget.prefs,
                    uiLang: widget.uiLang,
                    darkMode: widget.darkMode,
                    onChanged: widget.onSettingsChanged,
                  ),
                ),
              );
            },
          ),
        ],
      ),
      body: pages[_tab],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.smart_toy_rounded), label: 'المعلم AI'),
          NavigationDestination(icon: Icon(Icons.bolt_rounded), label: 'تعلم ممتع'),
          NavigationDestination(icon: Icon(Icons.theater_comedy_rounded), label: 'مواقف حية'),
          NavigationDestination(icon: Icon(Icons.workspace_premium_rounded), label: 'الاشتراك'),
        ],
      ),
    );
  }
}

class TutorTab extends StatefulWidget {
  final SharedPreferences prefs;
  final String uiLang;
  const TutorTab({super.key, required this.prefs, required this.uiLang});

  @override
  State<TutorTab> createState() => _TutorTabState();
}

class _TutorTabState extends State<TutorTab> with SingleTickerProviderStateMixin {
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scroll = ScrollController();
  final FlutterTts _tts = FlutterTts();
  late AnimationController _pulseCtrl;

  String _proxyUrl = '';
  String _appToken = '';
  String _model = 'gemini-3.8-flash';
  final List<String> _fallbackModels = const [
    'gemini-3.8-flash',
    'gemini-3.6-flash',
    'gemini-2.5-flash',
    'gemini-2.0-flash',
  ];
  String _explainLang = 'الدارجة الجزائرية';
  bool _loading = false;
  bool _speaking = false;
  String _statusMsg = 'جاهز 24/24 • A1 إلى C1 • RAG مفعّل';

  final List<Map<String, String>> _msgs = [
    {
      'role': 'assistant',
      'text': 'أهلاً بيك! أنا أستاذ عيادي حمدي 🇩🇿.\nأنا هنا نعلمك الألمانية من A1 حتى C1 بالدارجة، بطريقة ممتعة وسريعة.\nاضغط على أي زر سريع أو اكتب جملتك، وإذا حبيت تسمع النطق اضغط على أيقونة السماعة 🔉.'
    }
  ];

  @override
  void initState() {
    super.initState();
    _proxyUrl = widget.prefs.getString('proxyUrl') ?? '';
    _appToken = widget.prefs.getString('appToken') ?? '';
    _model = widget.prefs.getString('model') ?? 'gemini-3.8-flash';
    _explainLang = widget.prefs.getString('explainLang') ?? 'الدارجة الجزائرية';
    _pulseCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 1200))..repeat(reverse: true);
    _initTts();
    KnowledgeBase().load();
  }

  Future<void> _initTts() async {
    try {
      await _tts.setLanguage('de-DE');
      await _tts.setSpeechRate(0.45);
      await _tts.setPitch(1.0);
      _tts.setCompletionHandler(() => setState(() => _speaking = false));
    } catch (_) {}
  }

  Future<void> _speak(String text) async {
    try {
      setState(() => _speaking = true);
      await _tts.stop();
      await _tts.speak(text);
    } catch (_) {
      setState(() => _speaking = false);
    }
  }

  bool _isPro() {
    final exp = widget.prefs.getInt('proExpiry') ?? 0;
    return exp > DateTime.now().millisecondsSinceEpoch;
  }

  int _todayCount() {
    final day = DateTime.now().toIso8601String().substring(0, 10);
    if (widget.prefs.getString('countDay') != day) {
      widget.prefs.setString('countDay', day);
      widget.prefs.setInt('msgCount', 0);
      return 0;
    }
    return widget.prefs.getInt('msgCount') ?? 0;
  }

  Future<void> _send([String? preset]) async {
    final text = (preset ?? _controller.text).trim();
    if (text.isEmpty) return;

    if (_proxyUrl.trim().isEmpty) {
      _showApiDialog();
      return;
    }

    if (!_isPro() && _todayCount() >= 5) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('وصلت للحد المجاني (5 رسائل يومياً). فعّل الاشتراك Pro من تبويب الاشتراك.')),
      );
      return;
    }

    widget.prefs.setInt('msgCount', _todayCount() + 1);

    setState(() {
      _msgs.add({'role': 'user', 'text': text});
      _loading = true;
      _statusMsg = 'جاري التحليل والرد بسرعة...';
    });
    if (preset == null) _controller.clear();
    _scrollDown();

    const sysPrompt = '''
أنت "أستاذ عيادي حمدي"، معلم لغة ألمانية جزائري محترف يعتمد على أبحاث تعلم اللغات (المدخل المفهوم، التذكر النشط، التكرار المتباعد).
قواعد صارمة:
1. اشرح بإيجاز شديد وبالدارجة الجزائرية أو لغة الشرح المطلوبة، مع أمثلة ألمانية صحيحة 100%.
2. لا تستخدم رموز Markdown الخام مثل ### أو **. استخدم نصاً نظيفاً وعناوين واضحة.
3. عند التصحيح: اذكر الخطأ، التصحيح، شرح قصير، درجة /100، ومستوى CEFR.
4. اختم بسؤال أو تمرين قصير جداً (سطر واحد).
5. اجعل الرد أقل من 180 كلمة لضمان السرعة.
''';

    try {
      await KnowledgeBase().load();
      final ragItems = KnowledgeBase().search(text, limit: 5);
      final ragContext = KnowledgeBase().buildContext(ragItems);
      final enrichedUserText = ragContext.isEmpty
          ? text
          : '[معلومات مرجعية من قاعدة المعرفة]\n$ragContext\n[سؤال الطالب]\n$text';

      final recent = _msgs.length > 8 ? _msgs.sublist(_msgs.length - 8) : _msgs;
      final contents = <Map<String, dynamic>>[];
      for (int i = 0; i < recent.length; i++) {
        final m = recent[i];
        if (m['text'] == _msgs.first['text']) continue;
        final isLastUser = (i == recent.length - 1 && m['role'] == 'user');
        contents.add({
          'role': m['role'] == 'user' ? 'user' : 'model',
          'parts': [
            {'text': isLastUser ? enrichedUserText : m['text']}
          ]
        });
      }

      String reply = '';
      bool success = false;

      // قائمة النماذج: النموذج المحدد أولاً ثم البدائل
      final modelsToTry = [_model, ..._fallbackModels.where((m) => m != _model)];

      for (final modelName in modelsToTry) {
        for (int attempt = 0; attempt < 3; attempt++) {
          try {
            setState(() => _statusMsg = 'محاولة الاتصال بالنموذج: $modelName (محاولة ${attempt + 1})');
            final url = Uri.parse('$_proxyUrl/v1beta/models/$modelName:generateContent');

            final res = await http.post(
              url,
              headers: {
                'Content-Type': 'application/json',
                if (_appToken.isNotEmpty) 'x-app-token': _appToken,
              },
              body: jsonEncode({
                'system_instruction': {
                  'parts': [
                    {'text': '$sysPrompt\nلغة الشرح المفضلة للطالب: $_explainLang'}
                  ]
                },
                'contents': contents,
                'generationConfig': {
                  'temperature': 0.65,
                  'maxOutputTokens': 600,
                }
              }),
            ).timeout(const Duration(seconds: 25));

            final data = jsonDecode(res.body);

            if (res.statusCode == 200 &&
                data['candidates'] != null &&
                data['candidates'].isNotEmpty) {
              reply = data['candidates'][0]['content']['parts'][0]['text'];
              _model = modelName; // حفظ النموذج الذي نجح
              widget.prefs.setString('model', _model);
              success = true;
              break;
            } else if (res.statusCode == 503 ||
                (data['error'] != null && data['error']['message'].toString().contains('high demand'))) {
              // ازدحام مؤقت: انتظار ثم إعادة المحاولة
              final wait = (2 * pow(2, attempt)).toInt() + Random().nextInt(3);
              setState(() => _statusMsg = 'الخادم مزدحم، إعادة المحاولة بعد $wait ثانية...');
              await Future.delayed(Duration(seconds: wait));
              continue;
            } else if (res.statusCode == 429) {
              // تجاوز الحد: ننتقل للنموذج التالي فوراً
              break;
            } else {
              // خطأ آخر (مفتاح، إذن، إلخ) لا فائدة من إعادة المحاولة
              reply = data['error'] != null
                  ? 'خطأ من الخادم: ${data['error']['message']}'
                  : 'تعذر الحصول على رد.';
              success = true; // نعرض الخطأ للمستخدم
              break;
            }
          } catch (e) {
            // خطأ شبكة أو مهلة: إعادة المحاولة
            if (attempt < 2) {
              final wait = (2 * pow(2, attempt)).toInt() + 1;
              setState(() => _statusMsg = 'تعذر الاتصال، إعادة المحاولة بعد $wait ثانية...');
              await Future.delayed(Duration(seconds: wait));
            } else {
              reply = 'تعذر الاتصال بالشبكة: $e';
              success = true;
            }
          }
        }
        if (success) break;
      }

      if (!success) {
        reply = 'الخوادم مزدحمة حالياً (503) عبر جميع النماذج المتاحة. يرجى المحاولة بعد قليل.';
      }

      setState(() {
        _msgs.add({'role': 'assistant', 'text': reply});
        _loading = false;
        _statusMsg = 'جاهز 24/24 • A1 إلى C1 • RAG مفعّل';
      });
    } catch (e) {
      setState(() {
        _msgs.add({'role': 'assistant', 'text': 'خطأ غير متوقع: $e'});
        _loading = false;
        _statusMsg = 'جاهز 24/24 • A1 إلى C1 • RAG مفعّل';
      });
    }
    _scrollDown();
  }

  void _scrollDown() {
    Future.delayed(const Duration(milliseconds: 150), () {
      if (_scroll.hasClients) {
        _scroll.animateTo(
          _scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _showApiDialog() async {
    final urlCtrl = TextEditingController(text: _proxyUrl);
    final tokenCtrl = TextEditingController(text: _appToken);
    final modelCtrl = TextEditingController(text: _model);
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('إعدادات الخادم الوسيط'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: urlCtrl,
                decoration: const InputDecoration(
                  labelText: 'Proxy URL',
                  hintText: 'https://your-worker.workers.dev',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: tokenCtrl,
                decoration: const InputDecoration(
                  labelText: 'App Token (اختياري)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: modelCtrl,
                decoration: const InputDecoration(
                  labelText: 'Model',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
          ElevatedButton(
            onPressed: () {
              setState(() {
                _proxyUrl = urlCtrl.text.trim();
                _appToken = tokenCtrl.text.trim();
                _model = modelCtrl.text.trim().isEmpty ? 'gemini-3.8-flash' : modelCtrl.text.trim();
              });
              widget.prefs.setString('proxyUrl', _proxyUrl);
              widget.prefs.setString('appToken', _appToken);
              widget.prefs.setString('model', _model);
              Navigator.pop(ctx);
            },
            child: const Text('حفظ'),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    _tts.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Column(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: isDark
                  ? [const Color(0xFF1B2240), const Color(0xFF121626)]
                  : [const Color(0xFF6C4DF6), const Color(0xFF9B7BFF)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: Row(
            children: [
              AnimatedBuilder(
                animation: _pulseCtrl,
                builder: (_, __) {
                  final scale = 1.0 + (_pulseCtrl.value * 0.06);
                  return Transform.scale(
                    scale: _loading || _speaking ? scale : 1.0,
                    child: Container(
                      width: 64,
                      height: 64,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: const LinearGradient(
                          colors: [Color(0xFF00E5FF), Color(0xFF6C4DF6)],
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF00E5FF).withAlpha(128),
                            blurRadius: _loading ? 18 : 10,
                            spreadRadius: 2,
                          )
                        ],
                      ),
                      child: const Icon(Icons.smart_toy_rounded, size: 38, color: Colors.white),
                    ),
                  );
                },
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'أستاذ عيادي حمدي 🤖',
                      style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: Colors.white),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _loading ? _statusMsg : 'جاهز 24/24 • A1 إلى C1 • RAG مفعّل',
                      style: const TextStyle(fontSize: 12, color: Colors.white70),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.key_rounded, color: Colors.amberAccent),
                tooltip: 'إعدادات الخادم',
                onPressed: _showApiDialog,
              ),
            ],
          ),
        ),
        SizedBox(
          height: 46,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            children: [
              _chip('تحديد المستوى', 'أريد اختبار تحديد مستوى الألمانية A1-C1، اسألني 5 أسئلة تدريجية.'),
              _chip('تصحيح كتابة', 'صحح جملتي بالدارجة: Ich habe gestern in die Schule gegangen.'),
              _chip('Dativ سريع', 'اشرح Dativ في 4 أسطر بالدارجة مع مثالين.'),
              _chip('مقابلة عمل', 'لنبدأ تدريب مقابلة عمل بالألمانية لمستوى B1 مع تصحيح.'),
            ],
          ),
        ),
        Expanded(
          child: ListView.builder(
            controller: _scroll,
            padding: const EdgeInsets.all(12),
            itemCount: _msgs.length,
            itemBuilder: (_, i) {
              final m = _msgs[i];
              final isUser = m['role'] == 'user';
              return Align(
                alignment: isUser ? Alignment.centerLeft : Alignment.centerRight,
                child: Container(
                  margin: const EdgeInsets.symmetric(vertical: 5),
                  padding: const EdgeInsets.all(12),
                  constraints: BoxConstraints(
                    maxWidth: MediaQuery.of(context).size.width * 0.84,
                  ),
                  decoration: BoxDecoration(
                    gradient: isUser
                        ? const LinearGradient(colors: [Color(0xFF6C4DF6), Color(0xFF8E6BFF)])
                        : null,
                    color: isUser
                        ? null
                        : (isDark ? const Color(0xFF1B2236) : Colors.white),
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withAlpha(40),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      )
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildFormattedText(m['text']!, isUser),
                      if (!isUser)
                        Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(
                            '📚 مدعوم بـ Goethe 5000 + 365 قاعدة + 2300 جملة',
                            style: TextStyle(
                              fontSize: 10.5,
                              color: isDark ? Colors.white54 : Colors.grey.shade600,
                            ),
                          ),
                        ),
                      if (!isUser)
                        Align(
                          alignment: Alignment.centerLeft,
                          child: IconButton(
                            icon: const Icon(Icons.volume_up_rounded, size: 20, color: Colors.cyanAccent),
                            tooltip: 'سماع النطق',
                            onPressed: () => _speak(m['text']!),
                          ),
                        ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        if (_loading)
          const Padding(
            padding: EdgeInsets.all(6),
            child: LinearProgressIndicator(minHeight: 2),
          ),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(10, 6, 10, 10),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _controller,
                    decoration: InputDecoration(
                      hintText: 'اكتب سؤالك أو جملتك بالألمانية...',
                      filled: true,
                      fillColor: isDark ? const Color(0xFF1A2033) : Colors.white,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide: BorderSide.none,
                      ),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    ),
                    onSubmitted: (_) => _send(),
                  ),
                ),
                const SizedBox(width: 8),
                FloatingActionButton.small(
                  onPressed: _loading ? null : () => _send(),
                  backgroundColor: const Color(0xFF6C4DF6),
                  child: const Icon(Icons.send_rounded, color: Colors.white),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _chip(String title, String prompt) {
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: ActionChip(
        label: Text(title, style: const TextStyle(fontSize: 12)),
        onPressed: _loading ? null : () => _send(prompt),
      ),
    );
  }

  Widget _buildFormattedText(String text, bool isUser) {
    final lines = text.split('\n');
    final children = <Widget>[];
    for (final line in lines) {
      final cleaned = line.replaceAll('###', '').replaceAll('##', '').replaceAll('#', '').trim();
      if (cleaned.isEmpty) {
        children.add(const SizedBox(height: 6));
        continue;
      }
      final isHeader = line.trim().startsWith('#') || cleaned.endsWith(':');
      children.add(
        Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: _parseBold(
            cleaned,
            baseStyle: TextStyle(
              color: isUser ? Colors.white : (Theme.of(context).brightness == Brightness.dark ? Colors.white : Colors.black87),
              fontSize: isHeader ? 15.5 : 14.5,
              fontWeight: isHeader ? FontWeight.bold : FontWeight.normal,
              height: 1.45,
            ),
          ),
        ),
      );
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: children);
  }

  Widget _parseBold(String text, {required TextStyle baseStyle}) {
    final spans = <InlineSpan>[];
    final reg = RegExp(r'\*\*(.*?)\*\*');
    int start = 0;
    for (final match in reg.allMatches(text)) {
      if (match.start > start) {
        spans.add(TextSpan(text: text.substring(start, match.start), style: baseStyle));
      }
      spans.add(TextSpan(
        text: match.group(1),
        style: baseStyle.copyWith(fontWeight: FontWeight.bold, color: Colors.cyanAccent),
      ));
      start = match.end;
    }
    if (start < text.length) {
      spans.add(TextSpan(text: text.substring(start), style: baseStyle));
    }
    return RichText(text: TextSpan(children: spans));
  }
}

class LearnTab extends StatefulWidget {
  const LearnTab({super.key});

  @override
  State<LearnTab> createState() => _LearnTabState();
}

class _LearnTabState extends State<LearnTab> {
  int _current = 0;
  bool _flipped = false;

  final List<Map<String, String>> _cards = const [
    {'de': 'der Bahnhof', 'ar': 'محطة القطار', 'ex': 'Ich gehe zum Bahnhof.'},
    {'de': 'die Ausbildung', 'ar': 'التكوين المهني', 'ex': 'Ich mache eine Ausbildung in Deutschland.'},
    {'de': 'sich bewerben', 'ar': 'يتقدم لوظيفة/تكوين', 'ex': 'Ich bewerbe mich um einen Platz.'},
    {'de': 'der Termin', 'ar': 'الموعد', 'ex': 'Ich habe morgen einen Termin.'},
    {'de': 'pünktlich', 'ar': 'في الوقت المحدد', 'ex': 'Sei bitte pünktlich!'},
    {'de': 'die Unterlagen', 'ar': 'الوثائق/الملفات', 'ex': 'Bringen Sie alle Unterlagen mit.'},
    {'de': 'trotzdem', 'ar': 'رغم ذلك', 'ex': 'Es war schwer, trotzdem hat es geklappt.'},
    {'de': 'deshalb', 'ar': 'لهذا السبب', 'ex': 'Ich lerne jeden Tag, deshalb bin ich schnell besser.'},
  ];

  @override
  Widget build(BuildContext context) {
    final card = _cards[_current];
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [Color(0xFF6C4DF6), Color(0xFF00C6FF)]),
            borderRadius: BorderRadius.circular(18),
          ),
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('⚡ منهج 5 دقائق يومياً (أبحاث الدماغ)', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: Colors.white)),
              SizedBox(height: 6),
              Text(
                'يعتمد على: التذكر النشط + التكرار المتباعد + المدخل المفهوم + المحاكاة الصوتية. اضغط على البطاقة لقلبها وسماع النطق.',
                style: TextStyle(color: Colors.white70, fontSize: 13),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        GestureDetector(
          onTap: () => setState(() => _flipped = !_flipped),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            height: 230,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: _flipped ? const Color(0xFF1B263B) : const Color(0xFF6C4DF6),
              borderRadius: BorderRadius.circular(24),
              boxShadow: [BoxShadow(color: Colors.black38, blurRadius: 12, offset: const Offset(0, 5))],
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  _flipped ? card['ar']! : card['de']!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: Colors.white),
                ),
                const SizedBox(height: 12),
                if (_flipped) ...[
                  Text(
                    'مثال: ${card['ex']!}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 15, color: Colors.cyanAccent),
                  ),
                  const SizedBox(height: 10),
                  const Text('اضغط مرة أخرى للعودة', style: TextStyle(color: Colors.white60, fontSize: 12)),
                ] else
                  const Text('اضغط لقلب البطاقة ورؤية المعنى بالدارجة 👆', style: TextStyle(color: Colors.white70, fontSize: 13)),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => setState(() {
                  _flipped = false;
                  _current = (_current - 1 + _cards.length) % _cards.length;
                }),
                icon: const Icon(Icons.arrow_back),
                label: const Text('السابق'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ElevatedButton.icon(
                onPressed: () => setState(() {
                  _flipped = false;
                  _current = (_current + 1) % _cards.length;
                }),
                icon: const Icon(Icons.arrow_forward),
                label: const Text('التالي'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        const Text('🧠 قواعد ذهبية للتعلم في أيام:', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        const ListTile(
          leading: Icon(Icons.check_circle, color: Colors.greenAccent),
          title: Text('ابدأ بجمل جاهزة للحياة اليومية قبل القواعد المعقدة'),
          dense: true,
        ),
        const ListTile(
          leading: Icon(Icons.check_circle, color: Colors.greenAccent),
          title: Text('كرر الجملة بصوت عالٍ 3 مرات (Shadowing) لبناء العضلات الصوتية'),
          dense: true,
        ),
        const ListTile(
          leading: Icon(Icons.check_circle, color: Colors.greenAccent),
          title: Text('راجع البطاقات بعد 10 دقائق ثم غداً ثم بعد 3 أيام (SRS)'),
          dense: true,
        ),
      ],
    );
  }
}

class ScenariosTab extends StatelessWidget {
  const ScenariosTab({super.key});

  final List<Map<String, dynamic>> _scenarios = const [
    {'title': 'مقابلة السفارة الألمانية', 'level': 'A2-B1', 'icon': Icons.flag_rounded, 'color': Colors.blue},
    {'title': 'مقابلة Ausbildung / عمل', 'level': 'B1-B2', 'icon': Icons.work_rounded, 'color': Colors.orange},
    {'title': 'في المطعم والقهوة', 'level': 'A1-A2', 'icon': Icons.restaurant_rounded, 'color': Colors.teal},
    {'title': 'عند الطبيب (Arzt)', 'level': 'A2-B1', 'icon': Icons.local_hospital_rounded, 'color': Colors.redAccent},
    {'title': 'إيجاد سكن (Wohnung)', 'level': 'B1', 'icon': Icons.home_rounded, 'color': Colors.purpleAccent},
    {'title': 'التسوق والمحطة', 'level': 'A1', 'icon': Icons.shopping_bag_rounded, 'color': Colors.green},
  ];

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      padding: const EdgeInsets.all(14),
      itemCount: _scenarios.length,
      itemBuilder: (ctx, i) {
        final s = _scenarios[i];
        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: ListTile(
            contentPadding: const EdgeInsets.all(14),
            leading: CircleAvatar(
              backgroundColor: (s['color'] as Color).withAlpha(50),
              child: Icon(s['icon'] as IconData, color: s['color'] as Color, size: 28),
            ),
            title: Text(s['title'] as String, style: const TextStyle(fontWeight: FontWeight.bold)),
            subtitle: Text('المستوى: ${s['level']} • محاكاة تفاعلية مع تصحيح فوري'),
            trailing: const Icon(Icons.play_circle_fill_rounded, size: 34, color: Color(0xFF6C4DF6)),
            onTap: () {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('اذهب لتبويب "المعلم AI" واكتب: لنبدأ موقف: ${s['title']}')),
              );
            },
          ),
        );
      },
    );
  }
}

class SubscriptionTab extends StatefulWidget {
  final SharedPreferences prefs;
  const SubscriptionTab({super.key, required this.prefs});

  @override
  State<SubscriptionTab> createState() => _SubscriptionTabState();
}

class _SubscriptionTabState extends State<SubscriptionTab> {
  final TextEditingController _codeCtrl = TextEditingController();

  bool _isPro() => (widget.prefs.getInt('proExpiry') ?? 0) > DateTime.now().millisecondsSinceEpoch;

  void _activate() {
    final code = _codeCtrl.text.trim().toUpperCase();
    DateTime? expiry;
    if (code == 'HAMDI-M-2000') {
      expiry = DateTime.now().add(const Duration(days: 30));
    } else if (code == 'HAMDI-Y-24000') {
      expiry = DateTime.now().add(const Duration(days: 365));
    }

    if (expiry != null) {
      widget.prefs.setInt('proExpiry', expiry.millisecondsSinceEpoch);
      setState(() {});
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('🎉 تم تفعيل الاشتراك Pro بنجاح حتى ${expiry!.toIso8601String().substring(0, 10)}')),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('كود غير صحيح. تواصل مع الإدارة عبر BaridiMob/CCP.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final pro = _isPro();
    final exp = widget.prefs.getInt('proExpiry') ?? 0;
    final expStr = exp > 0 ? DateTime.fromMillisecondsSinceEpoch(exp).toIso8601String().substring(0, 10) : '-';

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: pro ? [Colors.green.shade700, Colors.teal] : [const Color(0xFF6C4DF6), const Color(0xFF3B82F6)],
            ),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            children: [
              Icon(pro ? Icons.verified_rounded : Icons.workspace_premium_rounded, size: 48, color: Colors.amberAccent),
              const SizedBox(height: 8),
              Text(
                pro ? '✅ حسابك Pro نشط' : 'النسخة المجانية (5 رسائل يومياً)',
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white),
              ),
              if (pro) Text('صالح حتى: $expStr', style: const TextStyle(color: Colors.white70)),
            ],
          ),
        ),
        const SizedBox(height: 18),
        _planCard(
          title: 'الخطة الشهرية Pro',
          price: '2000 دج / شهر',
          features: [
            'محادثات ذكاء اصطناعي غير محدودة مع أستاذ عيادي حمدي',
            'كل المستويات A1 → C1 + تصحيح الكتابة والنطق',
            'جميع المواقف الحية ومحاكي الامتحانات',
            'استجابة سريعة وأولوية',
          ],
          badge: 'الأكثر طلباً',
        ),
        const SizedBox(height: 12),
        _planCard(
          title: 'الخطة السنوية Pro',
          price: '24000 دج / سنة كاملة',
          features: [
            'كل مزايا الشهرية لمدة 365 يوماً',
            'توفير شهرين مجاناً',
            'تحديثات ومحتوى جديد مجاناً',
            'دعم مباشر عبر واتساب',
          ],
          badge: 'أفضل قيمة',
        ),
        const SizedBox(height: 20),
        const Text('🔑 تفعيل الاشتراك (بعد الدفع عبر BaridiMob / CCP):', style: TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        TextField(
          controller: _codeCtrl,
          decoration: const InputDecoration(
            labelText: 'أدخل كود التفعيل (مثال: HAMDI-M-2000)',
            border: OutlineInputBorder(),
            prefixIcon: Icon(Icons.key_rounded),
          ),
        ),
        const SizedBox(height: 10),
        ElevatedButton.icon(
          onPressed: _activate,
          icon: const Icon(Icons.lock_open_rounded),
          label: const Text('تفعيل الآن'),
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF6C4DF6),
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 14),
          ),
        ),
        const SizedBox(height: 14),
        const Text(
          '📌 للتجربة الآن: كود الشهر = HAMDI-M-2000 | كود السنة = HAMDI-Y-24000',
          style: TextStyle(fontSize: 12, color: Colors.grey),
        )
      ],
    );
  }

  Widget _planCard({required String title, required String price, required List<String> features, required String badge}) {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                Chip(label: Text(badge), backgroundColor: Colors.amberAccent.withAlpha(60)),
              ],
            ),
            const SizedBox(height: 6),
            Text(price, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Color(0xFF6C4DF6))),
            const Divider(height: 20),
            ...features.map((f) => Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    children: [
                      const Icon(Icons.check_rounded, color: Colors.greenAccent, size: 20),
                      const SizedBox(width: 8),
                      Expanded(child: Text(f, style: const TextStyle(fontSize: 13.5))),
                    ],
                  ),
                )),
          ],
        ),
      ),
    );
  }
}

class SettingsPage extends StatefulWidget {
  final SharedPreferences prefs;
  final String uiLang;
  final bool darkMode;
  final Function(String, bool) onChanged;

  const SettingsPage({
    super.key,
    required this.prefs,
    required this.uiLang,
    required this.darkMode,
    required this.onChanged,
  });

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  late String _lang;
  late bool _dark;
  late String _explain;
  late TextEditingController _proxyCtrl;
  late TextEditingController _tokenCtrl;
  late TextEditingController _modelCtrl;

  @override
  void initState() {
    super.initState();
    _lang = widget.uiLang;
    _dark = widget.darkMode;
    _explain = widget.prefs.getString('explainLang') ?? 'الدارجة الجزائرية';
    _proxyCtrl = TextEditingController(text: widget.prefs.getString('proxyUrl') ?? '');
    _tokenCtrl = TextEditingController(text: widget.prefs.getString('appToken') ?? '');
    _modelCtrl = TextEditingController(text: widget.prefs.getString('model') ?? 'gemini-3.8-flash');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('الإعدادات ⚙️')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text('🌍 لغة واجهة التطبيق (4 لغات):', style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(
            value: _lang,
            decoration: const InputDecoration(border: OutlineInputBorder()),
            items: const [
              DropdownMenuItem(value: 'ar', child: Text('العربية')),
              DropdownMenuItem(value: 'fr', child: Text('Français')),
              DropdownMenuItem(value: 'en', child: Text('English')),
              DropdownMenuItem(value: 'de', child: Text('Deutsch')),
            ],
            onChanged: (v) {
              if (v != null) {
                setState(() => _lang = v);
                widget.onChanged(_lang, _dark);
              }
            },
          ),
          const SizedBox(height: 16),
          const Text('🗣️ لغة شرح المعلم:', style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(
            value: _explain,
            decoration: const InputDecoration(border: OutlineInputBorder()),
            items: const [
              DropdownMenuItem(value: 'الدارجة الجزائرية', child: Text('الدارجة الجزائرية 🇩🇿')),
              DropdownMenuItem(value: 'العربية الفصحى', child: Text('العربية الفصحى')),
              DropdownMenuItem(value: 'Français', child: Text('Français')),
              DropdownMenuItem(value: 'English', child: Text('English')),
              DropdownMenuItem(value: 'Deutsch', child: Text('Deutsch')),
            ],
            onChanged: (v) {
              if (v != null) {
                setState(() => _explain = v);
                widget.prefs.setString('explainLang', v);
              }
            },
          ),
          const SizedBox(height: 16),
          const Text('🌐 عنوان الخادم الوسيط (Proxy URL):', style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          TextField(
            controller: _proxyCtrl,
            decoration: const InputDecoration(
              hintText: 'https://your-worker.workers.dev',
              border: OutlineInputBorder(),
            ),
            onChanged: (v) => widget.prefs.setString('proxyUrl', v.trim()),
          ),
          const SizedBox(height: 16),
          const Text('🛡️ رمز التطبيق (App Token) - اختياري:', style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          TextField(
            controller: _tokenCtrl,
            decoration: const InputDecoration(
              hintText: 'اتركه فارغاً إذا لم تستخدمه',
              border: OutlineInputBorder(),
            ),
            onChanged: (v) => widget.prefs.setString('appToken', v.trim()),
          ),
          const SizedBox(height: 16),
          const Text('🤖 اسم النموذج الأساسي (Model):', style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          TextField(
            controller: _modelCtrl,
            decoration: const InputDecoration(
              hintText: 'gemini-3.8-flash',
              border: OutlineInputBorder(),
            ),
            onChanged: (v) => widget.prefs.setString('model', v.trim()),
          ),
          const SizedBox(height: 16),
          SwitchListTile(
            title: const Text('الوضع الليلي (Dark Mode) 🌙'),
            value: _dark,
            onChanged: (v) {
              setState(() => _dark = v);
              widget.onChanged(_lang, _dark);
            },
          ),
          const SizedBox(height: 20),
          ElevatedButton.icon(
            onPressed: () {
              widget.prefs.setString('proxyUrl', _proxyCtrl.text.trim());
              widget.prefs.setString('appToken', _tokenCtrl.text.trim());
              widget.prefs.setString('model', _modelCtrl.text.trim());
              widget.prefs.setString('explainLang', _explain);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('✅ تم حفظ الإعدادات بنجاح')),
              );
            },
            icon: const Icon(Icons.save_rounded),
            label: const Text('حفظ الإعدادات'),
          )
        ],
      ),
    );
  }
}
