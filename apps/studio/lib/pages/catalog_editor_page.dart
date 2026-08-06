import 'dart:convert';

import 'package:flutter/material.dart';

class CatalogEditorPage extends StatefulWidget {
  const CatalogEditorPage({
    super.key,
    required this.catalog,
    required this.onCatalogChanged,
    required this.onLoad,
    required this.onPublish,
  });

  final Map<String, dynamic> catalog;
  final ValueChanged<Map<String, dynamic>> onCatalogChanged;
  final Future<void> Function() onLoad;
  final Future<void> Function() onPublish;

  @override
  State<CatalogEditorPage> createState() => _CatalogEditorPageState();
}

class _CatalogEditorPageState extends State<CatalogEditorPage> {
  late final TextEditingController _controller;
  String status = 'Düzenledikten sonra taslağa uygula.';

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: _format(widget.catalog));
  }

  @override
  void didUpdateWidget(covariant CatalogEditorPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.catalog, widget.catalog)) {
      _controller.text = _format(widget.catalog);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String _format(Map<String, dynamic> value) =>
      const JsonEncoder.withIndent('  ').convert(value);

  void _apply() {
    try {
      final decoded = jsonDecode(_controller.text);
      if (decoded is! Map) {
        throw const FormatException('Kök JSON nesne olmalı.');
      }
      final value = decoded.cast<String, dynamic>();
      if (value['items'] is! List) {
        throw const FormatException('"items" bir dizi olmalı.');
      }
      widget.onCatalogChanged(value);
      setState(() => status = 'JSON geçerli ve taslağa uygulandı.');
    } catch (error) {
      setState(() => status = 'JSON hatası: $error');
    }
  }

  @override
  Widget build(BuildContext context) {
    final items = (widget.catalog['items'] as List?) ?? const [];
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 950;
        final summary = _CatalogSummary(items: items);
        final editor = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              spacing: 10,
              runSpacing: 10,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                const Text(
                  'Katalog JSON',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
                ),
                OutlinedButton.icon(
                  onPressed: () => widget.onLoad(),
                  icon: const Icon(Icons.download_rounded),
                  label: const Text('GitHub’dan Çek'),
                ),
                FilledButton.icon(
                  onPressed: () => widget.onPublish(),
                  icon: const Icon(Icons.publish_rounded),
                  label: const Text('Commit Et'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Expanded(
              child: TextField(
                controller: _controller,
                expands: true,
                minLines: null,
                maxLines: null,
                textAlignVertical: TextAlignVertical.top,
                style: const TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 13,
                  height: 1.35,
                ),
                decoration: const InputDecoration(
                  hintText: 'catalog.json',
                  alignLabelWithHint: true,
                ),
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              runSpacing: 8,
              children: [
                Text(
                  status,
                  style: TextStyle(
                    color: status.startsWith('JSON hatası')
                        ? Colors.redAccent
                        : Colors.white60,
                  ),
                ),
                FilledButton.tonalIcon(
                  onPressed: _apply,
                  icon: const Icon(Icons.check_circle_outline),
                  label: const Text('Taslağa Uygula'),
                ),
              ],
            ),
          ],
        );

        return Padding(
          padding: const EdgeInsets.all(18),
          child: wide
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(width: 300, child: summary),
                    const SizedBox(width: 18),
                    Expanded(child: editor),
                  ],
                )
              : Column(
                  children: [
                    SizedBox(height: 190, child: summary),
                    const SizedBox(height: 14),
                    Expanded(child: editor),
                  ],
                ),
        );
      },
    );
  }
}

class _CatalogSummary extends StatelessWidget {
  const _CatalogSummary({required this.items});

  final List<dynamic> items;

  @override
  Widget build(BuildContext context) {
    final movies =
        items.where((item) => item is Map && item['type'] == 'movie').length;
    final series =
        items.where((item) => item is Map && item['type'] == 'series').length;

    return Card(
      color: const Color(0xFF141414),
      child: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          const Text(
            'Katalog Özeti',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 16),
          _Metric(label: 'Toplam', value: '${items.length}'),
          _Metric(label: 'Film', value: '$movies'),
          _Metric(label: 'Dizi', value: '$series'),
          const Divider(height: 28),
          for (final item in items.take(12))
            if (item is Map)
              ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: Icon(
                  item['type'] == 'series'
                      ? Icons.tv_rounded
                      : Icons.movie_rounded,
                ),
                title: Text(
                  item['title']?.toString() ?? 'Adsız',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
        ],
      ),
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Row(
        children: [
          Expanded(
            child: Text(label, style: const TextStyle(color: Colors.white60)),
          ),
          Text(
            value,
            style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w800),
          ),
        ],
      ),
    );
  }
}
