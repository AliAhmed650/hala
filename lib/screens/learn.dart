import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/strings.dart';
import '../data/content.dart';
import '../main.dart';
import '../widgets/common.dart';

const _categories = {
  'cycle': ('الدورة', 'Cycle'),
  'body': ('الجسم', 'Body'),
  'symptoms': ('الأعراض', 'Symptoms'),
  'problems': ('مشكلات', 'Problems'),
  'conditions': ('حالات صحية', 'Conditions'),
  'care': ('العناية', 'Care'),
  'mind': ('النفسية', 'Mind'),
};

class Article {
  Article(Map<String, dynamic> j)
      : id = j['id'].toString(),
        category = (j['category'] ?? 'care') as String,
        title = ((j['title_ar'] ?? '') as String, (j['title_en'] ?? '') as String),
        body = ((j['body_ar'] ?? '') as String, (j['body_en'] ?? '') as String),
        sources = List<String>.from((j['sources'] ?? const []) as List);
  final String id, category;
  final (String, String) title, body;
  final List<String> sources;
}

/// Bundled articles plus any published from the admin panel.
Future<List<Article>> loadArticles() async {
  final bundled = jsonDecode(
      await rootBundle.loadString('assets/content/articles.json')) as List;
  return [
    for (final a in bundled) Article(a as Map<String, dynamic>),
    for (final a in Content.ofKind('article')) Article(a),
  ];
}

class LearnScreen extends StatefulWidget {
  const LearnScreen({super.key});
  @override
  State<LearnScreen> createState() => _LearnScreenState();
}

class _LearnScreenState extends State<LearnScreen> {
  final articles = loadArticles();
  String query = '';
  String? category;
  bool favoritesOnly = false;

  @override
  Widget build(BuildContext context) {
    final favorites = StoreScope.of(context).profile.favorites;
    return Scaffold(
      appBar: AppBar(title: Text(context.t('الموسوعة', 'Library'))),
      body: FutureBuilder<List<Article>>(
        future: articles,
        builder: (context, snap) {
          final q = query.trim().toLowerCase();
          final list = (snap.data ?? []).where((a) =>
              (category == null || a.category == category) &&
              (!favoritesOnly || favorites.contains(a.id)) &&
              (q.isEmpty ||
                  '${a.title.$1} ${a.title.$2} ${a.body.$1} ${a.body.$2}'
                      .toLowerCase()
                      .contains(q)));
          return ListView(padding: const EdgeInsets.all(16), children: [
            TextField(
              onChanged: (v) => setState(() => query = v),
              decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.search),
                  labelText: context.t('ابحثي', 'Search'),
                  border: const OutlineInputBorder()),
            ),
            const SizedBox(height: 8),
            Wrap(spacing: 8, children: [
              FilterChip(
                label: Text(context.t('المفضلة', 'Favorites')),
                selected: favoritesOnly,
                onSelected: (v) => setState(() => favoritesOnly = v),
              ),
              for (final c in _categories.entries)
                ChoiceChip(
                  label: Text(context.t(c.value.$1, c.value.$2)),
                  selected: category == c.key,
                  onSelected: (v) =>
                      setState(() => category = v ? c.key : null),
                ),
            ]),
            const SizedBox(height: 8),
            for (final a in list)
              Section(
                child: ListTile(
                  title: Text(context.t(a.title.$1, a.title.$2)),
                  trailing: favorites.contains(a.id)
                      ? const Icon(Icons.favorite)
                      : null,
                  onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute<void>(
                          builder: (_) => ArticleScreen(article: a))),
                ),
              ),
          ]);
        },
      ),
    );
  }
}

class ArticleScreen extends StatelessWidget {
  const ArticleScreen({super.key, required this.article});
  final Article article;

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final favorites = store.profile.favorites;
    final liked = favorites.contains(article.id);
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(actions: [
        IconButton(
          icon: Icon(liked ? Icons.favorite : Icons.favorite_border),
          onPressed: () {
            liked ? favorites.remove(article.id) : favorites.add(article.id);
            store.save();
          },
        ),
      ]),
      body: ListView(padding: const EdgeInsets.all(20), children: [
        Text(context.t(article.title.$1, article.title.$2),
            style: text.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
        const SizedBox(height: 12),
        SelectableText(context.t(article.body.$1, article.body.$2),
            style: text.bodyLarge?.copyWith(height: 1.7)),
        const SizedBox(height: 24),
        if (article.sources.isNotEmpty)
          Text(context.t('المصادر', 'Sources'), style: text.titleMedium),
        for (final s in article.sources)
          TextButton(
            onPressed: () => launchUrl(Uri.parse(s),
                mode: LaunchMode.externalApplication),
            child: Text(s, textDirection: TextDirection.ltr),
          ),
        Text(
            context.t('محتوى تثقيفي ولا يغني عن استشارة الطبيبة.',
                'Educational content; not a substitute for medical advice.'),
            style: text.bodySmall),
      ]),
    );
  }
}
