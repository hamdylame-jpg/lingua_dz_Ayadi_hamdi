import 'dart:convert';
import 'package:flutter/services.dart';

class KnowledgeItem {
  final String type;
  final String source;
  final String title;
  final String body;
  final String level;
  KnowledgeItem({
    required this.type,
    required this.source,
    required this.title,
    required this.body,
    required this.level,
  });
}

class KnowledgeBase {
  static final KnowledgeBase _instance = KnowledgeBase._();
  factory KnowledgeBase() => _instance;
  KnowledgeBase._();

  List<Map<String, dynamic>> _vocab = [];
  List<Map<String, dynamic>> _grammar = [];
  List<Map<String, dynamic>> _sentences = [];
  bool _loaded = false;

  Future<void> load() async {
    if (_loaded) return;
    try {
      final raw = await rootBundle.loadString('assets/knowledge_base.json');
      final data = jsonDecode(raw);
      _vocab = List<Map<String, dynamic>>.from(data['vocab'] ?? []);
      _grammar = List<Map<String, dynamic>>.from(data['grammar'] ?? []);
      _sentences = List<Map<String, dynamic>>.from(data['sentences'] ?? []);
      _loaded = true;
    } catch (_) {
      _loaded = true;
    }
  }

  List<KnowledgeItem> search(String query, {int limit = 5}) {
    final q = query.toLowerCase();
    final tokens = q
        .split(RegExp(r'[^a-zA-ZäöüßÄÖÜ0-9]+'))
        .where((t) => t.length >= 2)
        .toList();
    if (tokens.isEmpty) return [];

    final scored = <Map<String, dynamic>>[];

    for (final v in _vocab) {
      final w = (v['w'] ?? '').toString().toLowerCase();
      final en = (v['en'] ?? '').toString().toLowerCase();
      final ex = (v['ex_de'] ?? '').toString().toLowerCase();
      int score = 0;
      if (w.isNotEmpty && q.contains(w)) score += 12;
      for (final t in tokens) {
        if (w.contains(t)) score += 5;
        if (en.contains(t)) score += 2;
        if (ex.contains(t)) score += 1;
      }
      if (score > 0) {
        scored.add({
          'score': score,
          'item': KnowledgeItem(
            type: 'vocab',
            source: 'Goethe 5000',
            title: '${v['a'] ?? ''} ${v['w']}'.trim(),
            body: 'المعنى: ${v['en']} | الجمع: ${v['p'] ?? '-'} | مثال: ${v['ex_de']} (${v['ex_en']})',
            level: v['lvl'] ?? '',
          )
        });
      }
    }

    for (final g in _grammar) {
      final rule = (g['rule_de'] ?? '').toString().toLowerCase();
      final ruleEn = (g['rule_en'] ?? '').toString().toLowerCase();
      final sub = (g['sub'] ?? '').toString().toLowerCase();
      final cat = (g['cat'] ?? '').toString().toLowerCase();
      int score = 0;
      for (final t in tokens) {
        if (rule.contains(t)) score += 3;
        if (ruleEn.contains(t)) score += 2;
        if (sub.contains(t)) score += 4;
        if (cat.contains(t)) score += 2;
      }
      if (score > 0) {
        scored.add({
          'score': score,
          'item': KnowledgeItem(
            type: 'grammar',
            source: 'Grammatik (365)',
            title: '${g['cat']} / ${g['sub']}',
            body: '${g['rule_de']} | ${g['rule_en']} | مثال: ${g['ex_de']} (${g['ex_en']})',
            level: (g['levels'] as List?)?.join(', ') ?? '',
          )
        });
      }
    }

    for (final s in _sentences) {
      final de = (s['de'] ?? '').toString().toLowerCase();
      final en = (s['en'] ?? '').toString().toLowerCase();
      int score = 0;
      for (final t in tokens) {
        if (de.contains(t)) score += 2;
        if (en.contains(t)) score += 1;
      }
      if (score > 0) {
        scored.add({
          'score': score,
          'item': KnowledgeItem(
            type: 'sentence',
            source: 'Tatoeba/CEFR',
            title: 'جملة (${s['lvl'] ?? ''})',
            body: '${s['de']} | ${s['en']}',
            level: s['lvl'] ?? '',
          )
        });
      }
    }

    scored.sort((a, b) => (b['score'] as int).compareTo(a['score'] as int));
    return scored.take(limit).map((e) => e['item'] as KnowledgeItem).toList();
  }

  String buildContext(List<KnowledgeItem> items) {
    if (items.isEmpty) return '';
    final sb = StringBuffer();
    for (final it in items) {
      sb.writeln('[مصدر: ${it.source} | المستوى: ${it.level}]');
      sb.writeln('${it.title}: ${it.body}');
      sb.writeln();
    }
    return sb.toString();
  }
}
