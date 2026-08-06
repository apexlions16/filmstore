import 'package:flutter/material.dart';

import '../studio_models.dart';
import '../studio_services.dart';

class MetadataImportPage extends StatefulWidget {
  const MetadataImportPage({
    super.key,
    required this.config,
    required this.onAdd,
  });

  final StudioConfig config;
  final ValueChanged<Map<String, dynamic>> onAdd;

  @override
  State<MetadataImportPage> createState() => _MetadataImportPageState();
}

class _MetadataImportPageState extends State<MetadataImportPage> {
  final TextEditingController _imdb = TextEditingController();
  bool loading = false;
  Map<String, dynamic>? preview;
  String? error;

  @override
  void dispose() {
    _imdb.dispose();
    super.dispose();
  }

  Future<void> _import() async {
    setState(() {
      loading = true;
      preview = null;
      error = null;
    });
    try {
      final item = await TmdbImporter(widget.config.tmdbReadToken)
          .importImdb(_imdb.text.trim());
      if (mounted) setState(() => preview = item);
    } catch (exception) {
      if (mounted) setState(() => error = '$exception');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(18),
      children: [
        const Text(
          'IMDb Bağlantısından İçe Aktar',
          style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900),
        ),
        const SizedBox(height: 8),
        const Text(
          'Bağlantıdan IMDb tt kimliği çıkarılır; film, dizi, oyuncu, sezon, bölüm ve görseller TMDB üzerinden alınır.',
          style: TextStyle(color: Colors.white60, height: 1.4),
        ),
        const SizedBox(height: 20),
        TextField(
          controller: _imdb,
          decoration: const InputDecoration(
            labelText: 'IMDb linki veya tt kimliği',
            hintText: 'https://www.imdb.com/title/tt1234567/',
            prefixIcon: Icon(Icons.link_rounded),
          ),
          onSubmitted: (_) => _import(),
        ),
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: loading ? null : _import,
          icon: loading
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.auto_awesome_rounded),
          label: const Padding(
            padding: EdgeInsets.symmetric(vertical: 13),
            child: Text('Metadatayı Getir'),
          ),
        ),
        if (error != null) ...[
          const SizedBox(height: 16),
          Card(
            color: const Color(0xFF3A1414),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text(error!),
            ),
          ),
        ],
        if (preview != null) ...[
          const SizedBox(height: 22),
          _MetadataPreview(
            item: preview!,
            onAdd: () => widget.onAdd(preview!),
          ),
        ],
        const SizedBox(height: 22),
        const Text(
          'This product uses the TMDB API but is not endorsed or certified by TMDB.',
          style: TextStyle(color: Colors.white38, fontSize: 11),
        ),
      ],
    );
  }
}

class _MetadataPreview extends StatelessWidget {
  const _MetadataPreview({required this.item, required this.onAdd});

  final Map<String, dynamic> item;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final seasons = (item['seasons'] as List?) ?? const [];
    final backdrop = item['backdrop']?.toString() ?? '';
    return Card(
      clipBehavior: Clip.antiAlias,
      color: const Color(0xFF141414),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (backdrop.isNotEmpty)
            Image.network(
              backdrop,
              height: 260,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => const SizedBox(height: 40),
            ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item['title']?.toString() ?? '',
                  style: const TextStyle(
                    fontSize: 30,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  [
                    item['type'] == 'series' ? 'Dizi' : 'Film',
                    if (_positiveInt(item['year'])) '${item['year']}',
                    if (seasons.isNotEmpty) '${seasons.length} sezon',
                  ].join('  •  '),
                  style: const TextStyle(color: Colors.white60),
                ),
                const SizedBox(height: 14),
                Text(item['overview']?.toString() ?? ''),
                const SizedBox(height: 18),
                FilledButton.icon(
                  onPressed: onAdd,
                  icon: const Icon(Icons.playlist_add_rounded),
                  label: const Text('Taslak Kataloğa Ekle'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static bool _positiveInt(dynamic value) {
    if (value is num) return value > 0;
    return (int.tryParse(value?.toString() ?? '') ?? 0) > 0;
  }
}
