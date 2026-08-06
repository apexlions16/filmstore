import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const FilmstoreStudioApp());
}

class FilmstoreStudioApp extends StatelessWidget {
  const FilmstoreStudioApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Filmstore Studio',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF090909),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFE50914),
          brightness: Brightness.dark,
        ),
        inputDecorationTheme: const InputDecorationTheme(
          border: OutlineInputBorder(),
          filled: true,
          fillColor: Color(0xFF171717),
        ),
        useMaterial3: true,
      ),
      home: const StudioShell(),
    );
  }
}

class StudioShell extends StatefulWidget {
  const StudioShell({super.key});

  @override
  State<StudioShell> createState() => _StudioShellState();
}

class _StudioShellState extends State<StudioShell> {
  final settings = StudioSettingsStore();
  StudioConfig config = StudioConfig.defaults();
  Map<String, dynamic> catalog = CatalogDraft.empty();
  int selectedIndex = 0;
  bool booting = true;
  String? banner;

  @override
  void initState() {
    super.initState();
    _boot();
  }

  Future<void> _boot() async {
    config = await settings.read();
    setState(() => booting = false);
    if (config.githubToken.isNotEmpty) {
      await _loadCatalog(silent: true);
    }
  }

  Future<void> _loadCatalog({bool silent = false}) async {
    try {
      final result = await GitHubCatalogApi(config).load();
      setState(() {
        catalog = result.catalog;
        banner = 'GitHub kataloğu yüklendi.';
      });
    } catch (error) {
      if (!silent) setState(() => banner = 'Katalog yüklenemedi: $error');
    }
  }

  Future<void> _publishCatalog() async {
    try {
      final formatted = const JsonEncoder.withIndent('  ').convert(catalog);
      await GitHubCatalogApi(config).publish(formatted);
      setState(() => banner = 'Katalog GitHub’a commit edildi.');
    } catch (error) {
      setState(() => banner = 'Yayınlama hatası: $error');
    }
  }

  void _addImported(Map<String, dynamic> item) {
    final items = (catalog['items'] as List?) ?? <dynamic>[];
    final id = item['id'];
    final index = items.indexWhere(
      (existing) => existing is Map && existing['id'] == id,
    );
    setState(() {
      if (index >= 0) {
        items[index] = item;
      } else {
        items.add(item);
      }
      catalog['items'] = items;
      catalog['updatedAt'] = DateTime.now().toUtc().toIso8601String();
      banner = '${item['title']} taslak kataloğa eklendi.';
      selectedIndex = 0;
    });
  }

  Future<void> _saveConfig(StudioConfig value) async {
    await settings.write(value);
    setState(() {
      config = value;
      banner = 'Ayarlar güvenli depolamaya kaydedildi.';
    });
  }

  @override
  Widget build(BuildContext context) {
    if (booting) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final pages = [
      CatalogEditorPage(
        catalog: catalog,
        onCatalogChanged: (value) => setState(() => catalog = value),
        onLoad: _loadCatalog,
        onPublish: _publishCatalog,
      ),
      MetadataImportPage(config: config, onAdd: _addImported),
      UploadPlannerPage(config: config),
      SettingsPage(config: config, onSave: _saveConfig),
    ];

    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xF2090909),
        title: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'FILMSTORE',
              style: TextStyle(
                color: Color(0xFFE50914),
                fontWeight: FontWeight.w900,
                letterSpacing: 1.2,
              ),
            ),
            SizedBox(width: 8),
            Text('STUDIO', style: TextStyle(fontWeight: FontWeight.w300)),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Katalogu yenile',
            onPressed: _loadCatalog,
            icon: const Icon(Icons.sync_rounded),
          ),
          IconButton(
            tooltip: 'GitHub’a yayınla',
            onPressed: _publishCatalog,
            icon: const Icon(Icons.cloud_upload_rounded),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Column(
        children: [
          if (banner != null)
            MaterialBanner(
              content: Text(banner!),
              actions: [
                TextButton(
                  onPressed: () => setState(() => banner = null),
                  child: const Text('Kapat'),
                ),
              ],
            ),
          Expanded(child: pages[selectedIndex]),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: selectedIndex,
        onDestinationSelected: (value) => setState(() => selectedIndex = value),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.video_library_outlined),
            selectedIcon: Icon(Icons.video_library_rounded),
            label: 'Katalog',
          ),
          NavigationDestination(
            icon: Icon(Icons.auto_awesome_outlined),
            selectedIcon: Icon(Icons.auto_awesome_rounded),
            label: 'IMDb İçe Aktar',
          ),
          NavigationDestination(
            icon: Icon(Icons.upload_file_outlined),
            selectedIcon: Icon(Icons.upload_file_rounded),
            label: 'Yükleme',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings_rounded),
            label: 'Ayarlar',
          ),
        ],
      ),
    );
  }
}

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
  late TextEditingController jsonController;
  String? validation;

  @override
  void initState() {
    super.initState();
    jsonController = TextEditingController(text: _format(widget.catalog));
  }

  @override
  void didUpdateWidget(covariant CatalogEditorPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.catalog, widget.catalog)) {
      jsonController.text = _format(widget.catalog);
    }
  }

  String _format(Map<String, dynamic> value) =>
      const JsonEncoder.withIndent('  ').convert(value);

  void _applyJson() {
    try {
      final value = jsonDecode(jsonController.text);
      if (value is! Map<String, dynamic>) {
        throw const FormatException('Kök JSON nesne olmalı.');
      }
      final items = value['items'];
      if (items is! List) {
        throw const FormatException('"items" bir dizi olmalı.');
      }
      widget.onCatalogChanged(value);
      setState(() => validation = 'JSON geçerli ve taslağa uygulandı.');
    } catch (error) {
      setState(() => validation = 'JSON hatası: $error');
    }
  }

  @override
  Widget build(BuildContext context) {
    final items = (widget.catalog['items'] as List?) ?? const [];
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 950;
        final summary = CatalogSummary(items: items);
        final editor = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Katalog JSON',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: widget.onLoad,
                  icon: const Icon(Icons.download_rounded),
                  label: const Text('GitHub’dan Çek'),
                ),
                const SizedBox(width: 10),
                FilledButton.icon(
                  onPressed: widget.onPublish,
                  icon: const Icon(Icons.publish_rounded),
                  label: const Text('Commit Et'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Expanded(
              child: TextField(
                controller: jsonController,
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
            Row(
              children: [
                Expanded(
                  child: Text(
                    validation ?? 'Düzenledikten sonra taslağa uygula.',
                    style: TextStyle(
                      color: validation?.startsWith('JSON hatası') == true
                          ? Colors.redAccent
                          : Colors.white60,
                    ),
                  ),
                ),
                FilledButton.tonalIcon(
                  onPressed: _applyJson,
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
                    SizedBox(height: 210, child: summary),
                    const SizedBox(height: 14),
                    Expanded(child: editor),
                  ],
                ),
        );
      },
    );
  }
}

class CatalogSummary extends StatelessWidget {
  const CatalogSummary({super.key, required this.items});

  final List<dynamic> items;

  @override
  Widget build(BuildContext context) {
    final movieCount =
        items.where((item) => item is Map && item['type'] == 'movie').length;
    final seriesCount =
        items.where((item) => item is Map && item['type'] == 'series').length;

    return Card(
      color: const Color(0xFF141414),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: ListView(
          children: [
            const Text(
              'Katalog Özeti',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 18),
            _Metric(label: 'Toplam Yapım', value: '${items.length}'),
            _Metric(label: 'Film', value: '$movieCount'),
            _Metric(label: 'Dizi', value: '$seriesCount'),
            const Divider(height: 28),
            for (final item in items.take(12))
              if (item is Map)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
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
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Expanded(
            child: Text(label, style: const TextStyle(color: Colors.white60)),
          ),
          Text(
            value,
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
          ),
        ],
      ),
    );
  }
}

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
  final imdbController = TextEditingController();
  bool loading = false;
  Map<String, dynamic>? preview;
  String? error;

  Future<void> _import() async {
    setState(() {
      loading = true;
      error = null;
      preview = null;
    });
    try {
      final item = await TmdbImporter(widget.config.tmdbReadToken).importImdb(
        imdbController.text,
      );
      setState(() => preview = item);
    } catch (exception) {
      setState(() => error = exception.toString());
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
          'IMDb sayfası kazınmaz. Bağlantıdan tt kimliği çıkarılır ve TMDB üzerinden film/dizi, oyuncu, sezon, bölüm ve görseller alınır.',
          style: TextStyle(color: Colors.white60, height: 1.4),
        ),
        const SizedBox(height: 20),
        TextField(
          controller: imdbController,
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
          MetadataPreview(
            item: preview!,
            onAdd: () => widget.onAdd(preview!),
          ),
        ],
      ],
    );
  }
}

class MetadataPreview extends StatelessWidget {
  const MetadataPreview({super.key, required this.item, required this.onAdd});

  final Map<String, dynamic> item;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final seasons = (item['seasons'] as List?) ?? const [];
    return Card(
      clipBehavior: Clip.antiAlias,
      color: const Color(0xFF141414),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if ((item['backdrop']?.toString() ?? '').isNotEmpty)
            Image.network(
              item['backdrop'],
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
                    if ((item['year'] as int? ?? 0) > 0) '${item['year']}',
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
}

class UploadPlannerPage extends StatefulWidget {
  const UploadPlannerPage({super.key, required this.config});

  final StudioConfig config;

  @override
  State<UploadPlannerPage> createState() => _UploadPlannerPageState();
}

class _UploadPlannerPageState extends State<UploadPlannerPage> {
  final remoteController = TextEditingController(text: 'media/title-id');
  final List<String> files = [];
  String? message;

  Future<void> _pick() async {
    final result = await FilePicker.platform.pickFiles(
      allowMultiple: true,
      type: FileType.custom,
      allowedExtensions: [
        'mkv',
        'mp4',
        'm4v',
        'm3u8',
        'ts',
        'aac',
        'm4a',
        'mp3',
        'opus',
        'wav',
        'srt',
        'vtt',
        'ass',
        'ssa',
        'jpg',
        'jpeg',
        'png',
        'webp',
      ],
    );
    if (result == null) return;
    setState(() {
      files
        ..clear()
        ..addAll(result.paths.whereType<String>());
      message = null;
    });
  }

  String get _commonRoot {
    if (files.isEmpty) return '';
    if (files.length == 1) return p.dirname(files.first);
    var root = p.dirname(files.first);
    while (root.isNotEmpty &&
        files.any(
          (file) => !p.isWithin(root, file) && p.normalize(file) != root,
        )) {
      final parent = p.dirname(root);
      if (parent == root) break;
      root = parent;
    }
    return root;
  }

  String get _command {
    final repo = widget.config.huggingFaceRepoId.isEmpty
        ? 'YOUR_NAME/filmstore-media'
        : widget.config.huggingFaceRepoId;
    final local = _commonRoot.isEmpty ? './media' : _commonRoot;
    final remote = remoteController.text.trim().isEmpty
        ? 'media/title-id'
        : remoteController.text.trim();
    return 'python filmstore_uploader.py upload '
        '--repo-id "$repo" --local "$local" --remote "$remote"';
  }

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: _command));
    setState(() => message = 'Komut panoya kopyalandı.');
  }

  @override
  Widget build(BuildContext context) {
    final isDesktop = Platform.isWindows || Platform.isLinux || Platform.isMacOS;
    return ListView(
      padding: const EdgeInsets.all(18),
      children: [
        const Text(
          'Hugging Face Yükleme Planı',
          style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900),
        ),
        const SizedBox(height: 8),
        Text(
          isDesktop
              ? 'Büyük medya dosyaları resmi huggingface_hub + Xet yükleyicisiyle aktarılır.'
              : 'Android Studio metadata ve katalog işlemlerini yapar. Büyük filmler için masaüstü Xet yükleyicisini kullanın.',
          style: const TextStyle(color: Colors.white60, height: 1.4),
        ),
        const SizedBox(height: 20),
        TextField(
          controller: remoteController,
          decoration: const InputDecoration(
            labelText: 'Hugging Face hedef klasörü',
            hintText: 'media/film-id',
            prefixIcon: Icon(Icons.folder_copy_outlined),
          ),
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: _pick,
          icon: const Icon(Icons.folder_open_rounded),
          label: const Padding(
            padding: EdgeInsets.symmetric(vertical: 13),
            child: Text('Dosyaları Seç'),
          ),
        ),
        if (files.isNotEmpty) ...[
          const SizedBox(height: 14),
          Card(
            color: const Color(0xFF141414),
            child: Column(
              children: [
                for (final file in files)
                  ListTile(
                    leading: Icon(_iconFor(file)),
                    title: Text(
                      p.basename(file),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    subtitle: Text(p.dirname(file)),
                  ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 18),
        const Text(
          'Üretilecek komut',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),
        SelectableText(
          _command,
          style: const TextStyle(
            fontFamily: 'monospace',
            backgroundColor: Color(0xFF171717),
            height: 1.5,
          ),
        ),
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: _copy,
          icon: const Icon(Icons.copy_rounded),
          label: const Text('Komutu Kopyala'),
        ),
        if (message != null) ...[
          const SizedBox(height: 10),
          Text(message!, style: const TextStyle(color: Colors.greenAccent)),
        ],
        const SizedBox(height: 26),
        const Card(
          color: Color(0xFF181818),
          child: Padding(
            padding: EdgeInsets.all(18),
            child: Text(
              'Önerilen düzen:\n'
              'media/<title-id>/master.mkv\n'
              'media/<title-id>/audio/tr.aac\n'
              'media/<title-id>/subtitles/tr.vtt\n'
              'media/<series-id>/season-01/episode-01.mkv',
              style: TextStyle(fontFamily: 'monospace', height: 1.6),
            ),
          ),
        ),
      ],
    );
  }

  IconData _iconFor(String file) {
    final ext = p.extension(file).toLowerCase();
    if (['.srt', '.vtt', '.ass', '.ssa'].contains(ext)) {
      return Icons.subtitles_rounded;
    }
    if (['.aac', '.m4a', '.mp3', '.opus', '.wav'].contains(ext)) {
      return Icons.audiotrack_rounded;
    }
    if (['.jpg', '.jpeg', '.png', '.webp'].contains(ext)) {
      return Icons.image_rounded;
    }
    return Icons.movie_rounded;
  }
}

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key, required this.config, required this.onSave});

  final StudioConfig config;
  final Future<void> Function(StudioConfig) onSave;

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  late final TextEditingController githubOwner;
  late final TextEditingController githubRepo;
  late final TextEditingController githubBranch;
  late final TextEditingController catalogPath;
  late final TextEditingController githubToken;
  late final TextEditingController tmdbToken;
  late final TextEditingController hfRepo;
  late final TextEditingController hfToken;
  bool saving = false;

  @override
  void initState() {
    super.initState();
    final value = widget.config;
    githubOwner = TextEditingController(text: value.githubOwner);
    githubRepo = TextEditingController(text: value.githubRepo);
    githubBranch = TextEditingController(text: value.githubBranch);
    catalogPath = TextEditingController(text: value.catalogPath);
    githubToken = TextEditingController(text: value.githubToken);
    tmdbToken = TextEditingController(text: value.tmdbReadToken);
    hfRepo = TextEditingController(text: value.huggingFaceRepoId);
    hfToken = TextEditingController(text: value.huggingFaceToken);
  }

  Future<void> _save() async {
    setState(() => saving = true);
    await widget.onSave(
      StudioConfig(
        githubOwner: githubOwner.text.trim(),
        githubRepo: githubRepo.text.trim(),
        githubBranch: githubBranch.text.trim(),
        catalogPath: catalogPath.text.trim(),
        githubToken: githubToken.text.trim(),
        tmdbReadToken: tmdbToken.text.trim(),
        huggingFaceRepoId: hfRepo.text.trim(),
        huggingFaceToken: hfToken.text.trim(),
      ),
    );
    if (mounted) setState(() => saving = false);
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(18),
      children: [
        const Text(
          'Bağlantı Ayarları',
          style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900),
        ),
        const SizedBox(height: 8),
        const Text(
          'Tokenlar GitHub’a yazılmaz; cihazın güvenli depolamasında tutulur.',
          style: TextStyle(color: Colors.white60),
        ),
        const SizedBox(height: 20),
        _field(githubOwner, 'GitHub sahibi', Icons.person_outline),
        _field(githubRepo, 'GitHub repo', Icons.folder_outlined),
        _field(githubBranch, 'GitHub branch', Icons.account_tree_outlined),
        _field(catalogPath, 'Katalog yolu', Icons.data_object_rounded),
        _field(
          githubToken,
          'GitHub fine-grained token',
          Icons.key_rounded,
          secret: true,
        ),
        _field(
          tmdbToken,
          'TMDB Read Access Token',
          Icons.movie_filter_outlined,
          secret: true,
        ),
        _field(hfRepo, 'Hugging Face dataset ID', Icons.cloud_outlined),
        _field(
          hfToken,
          'Hugging Face write token',
          Icons.key_outlined,
          secret: true,
        ),
        const SizedBox(height: 8),
        FilledButton.icon(
          onPressed: saving ? null : _save,
          icon: saving
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.save_rounded),
          label: const Padding(
            padding: EdgeInsets.symmetric(vertical: 14),
            child: Text('Ayarları Kaydet'),
          ),
        ),
      ],
    );
  }

  Widget _field(
    TextEditingController controller,
    String label,
    IconData icon, {
    bool secret = false,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: controller,
        obscureText: secret,
        enableSuggestions: !secret,
        autocorrect: false,
        decoration: InputDecoration(labelText: label, prefixIcon: Icon(icon)),
      ),
    );
  }
}

class TmdbImporter {
  TmdbImporter(this.token);

  final String token;

  Map<String, String> get headers => {
        'Authorization': 'Bearer $token',
        'Accept': 'application/json',
      };

  Future<Map<String, dynamic>> importImdb(String input) async {
    if (token.isEmpty) {
      throw Exception('Önce Ayarlar bölümüne TMDB Read Access Token girin.');
    }
    final match = RegExp(r'tt\d+').firstMatch(input);
    if (match == null) {
      throw const FormatException('IMDb tt kimliği bulunamadı.');
    }
    final imdbId = match.group(0)!;
    final find = await _get(
      '/find/$imdbId',
      query: {'external_source': 'imdb_id', 'language': 'tr-TR'},
    );
    final movieResults = (find['movie_results'] as List?) ?? const [];
    final tvResults = (find['tv_results'] as List?) ?? const [];
    if (movieResults.isNotEmpty) {
      final id = movieResults.first['id'];
      return _movie(id, imdbId);
    }
    if (tvResults.isNotEmpty) {
      final id = tvResults.first['id'];
      return _series(id, imdbId);
    }
    throw Exception('TMDB bu IMDb kimliği için film veya dizi bulamadı.');
  }

  Future<Map<String, dynamic>> _movie(dynamic id, String imdbId) async {
    final details = await _get(
      '/movie/$id',
      query: {
        'language': 'tr-TR',
        'append_to_response': 'credits,images,external_ids',
        'include_image_language': 'tr,en,null',
      },
    );
    return {
      'id': 'imdb-$imdbId',
      'type': 'movie',
      'title': details['title'] ?? details['original_title'] ?? imdbId,
      'originalTitle': details['original_title'] ?? '',
      'overview': details['overview'] ?? '',
      'year': _year(details['release_date']),
      'runtimeMinutes': details['runtime'] ?? 0,
      'rating': details['vote_average'] ?? 0,
      'genres': _genres(details['genres']),
      'featured': false,
      'poster': _image(details['poster_path'], 'w780'),
      'backdrop': _image(details['backdrop_path'], 'original'),
      'imdbUrl': 'https://www.imdb.com/title/$imdbId/',
      'cast': _cast(details),
      'media': {
        'container': 'mkv',
        'videoUrl': '',
        'audioTracks': <dynamic>[],
        'subtitleTracks': <dynamic>[],
      },
    };
  }

  Future<Map<String, dynamic>> _series(dynamic id, String imdbId) async {
    final details = await _get(
      '/tv/$id',
      query: {
        'language': 'tr-TR',
        'append_to_response': 'credits,images,external_ids',
        'include_image_language': 'tr,en,null',
      },
    );
    final seasonSummaries = ((details['seasons'] as List?) ?? const [])
        .whereType<Map>()
        .where((season) => (season['season_number'] as num? ?? 0) > 0)
        .toList();
    final seasons = <Map<String, dynamic>>[];
    for (final summary in seasonSummaries) {
      final seasonNumber = summary['season_number'];
      final season = await _get(
        '/tv/$id/season/$seasonNumber',
        query: {'language': 'tr-TR'},
      );
      final episodes = ((season['episodes'] as List?) ?? const [])
          .whereType<Map>()
          .map(
            (episode) => {
              'number': episode['episode_number'] ?? 0,
              'title': episode['name'] ?? 'Bölüm',
              'overview': episode['overview'] ?? '',
              'still': _image(episode['still_path'], 'w780'),
              'runtimeMinutes': episode['runtime'] ?? 0,
              'media': {
                'container': 'mkv',
                'videoUrl': '',
                'audioTracks': <dynamic>[],
                'subtitleTracks': <dynamic>[],
              },
            },
          )
          .toList();
      seasons.add({
        'number': seasonNumber,
        'title': season['name'] ?? '$seasonNumber. Sezon',
        'poster': _image(season['poster_path'], 'w780'),
        'episodes': episodes,
      });
    }
    return {
      'id': 'imdb-$imdbId',
      'type': 'series',
      'title': details['name'] ?? details['original_name'] ?? imdbId,
      'originalTitle': details['original_name'] ?? '',
      'overview': details['overview'] ?? '',
      'year': _year(details['first_air_date']),
      'runtimeMinutes': 0,
      'rating': details['vote_average'] ?? 0,
      'genres': _genres(details['genres']),
      'featured': false,
      'poster': _image(details['poster_path'], 'w780'),
      'backdrop': _image(details['backdrop_path'], 'original'),
      'imdbUrl': 'https://www.imdb.com/title/$imdbId/',
      'cast': _cast(details),
      'seasons': seasons,
    };
  }

  Future<Map<String, dynamic>> _get(
    String path, {
    Map<String, String>? query,
  }) async {
    final uri = Uri.https('api.themoviedb.org', '/3$path', query);
    final response =
        await http.get(uri, headers: headers).timeout(const Duration(seconds: 30));
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw HttpException(
        'TMDB HTTP ${response.statusCode}: ${utf8.decode(response.bodyBytes)}',
      );
    }
    return (jsonDecode(utf8.decode(response.bodyBytes)) as Map)
        .cast<String, dynamic>();
  }

  List<String> _genres(dynamic source) => ((source as List?) ?? const [])
      .whereType<Map>()
      .map((genre) => genre['name']?.toString() ?? '')
      .where((name) => name.isNotEmpty)
      .toList();

  List<Map<String, dynamic>> _cast(Map<String, dynamic> details) {
    final credits = details['credits'] as Map?;
    return ((credits?['cast'] as List?) ?? const [])
        .whereType<Map>()
        .take(16)
        .map(
          (person) => {
            'name': person['name'] ?? '',
            'character': person['character'] ?? '',
            'profile': _image(person['profile_path'], 'w500'),
          },
        )
        .toList();
  }

  int _year(dynamic date) {
    final text = date?.toString() ?? '';
    return text.length >= 4 ? int.tryParse(text.substring(0, 4)) ?? 0 : 0;
  }

  String _image(dynamic path, String size) {
    final value = path?.toString() ?? '';
    return value.isEmpty ? '' : 'https://image.tmdb.org/t/p/$size$value';
  }
}

class GitHubCatalogApi {
  GitHubCatalogApi(this.config);

  final StudioConfig config;

  Map<String, String> get headers => {
        'Authorization': 'Bearer ${config.githubToken}',
        'Accept': 'application/vnd.github+json',
        'X-GitHub-Api-Version': '2022-11-28',
      };

  Uri get uri => Uri.https(
        'api.github.com',
        '/repos/${config.githubOwner}/${config.githubRepo}/contents/${config.catalogPath}',
        {'ref': config.githubBranch},
      );

  Future<CatalogRemote> load() async {
    _validate();
    final response =
        await http.get(uri, headers: headers).timeout(const Duration(seconds: 30));
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw HttpException('GitHub HTTP ${response.statusCode}: ${response.body}');
    }
    final json = jsonDecode(response.body) as Map<String, dynamic>;
    final content = (json['content']?.toString() ?? '').replaceAll('\n', '');
    final decoded = utf8.decode(base64Decode(content));
    return CatalogRemote(
      catalog: (jsonDecode(decoded) as Map).cast<String, dynamic>(),
      sha: json['sha']?.toString() ?? '',
    );
  }

  Future<void> publish(String catalogJson) async {
    _validate();
    String? sha;
    try {
      sha = (await load()).sha;
    } catch (_) {
      sha = null;
    }
    final body = <String, dynamic>{
      'message': 'Update Filmstore catalog',
      'content': base64Encode(utf8.encode(catalogJson)),
      'branch': config.githubBranch,
      if (sha != null && sha.isNotEmpty) 'sha': sha,
    };
    final response = await http
        .put(
          uri.replace(queryParameters: null),
          headers: {...headers, 'Content-Type': 'application/json'},
          body: jsonEncode(body),
        )
        .timeout(const Duration(seconds: 30));
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw HttpException('GitHub HTTP ${response.statusCode}: ${response.body}');
    }
  }

  void _validate() {
    if (config.githubOwner.isEmpty ||
        config.githubRepo.isEmpty ||
        config.githubToken.isEmpty) {
      throw Exception('GitHub sahibi, repo ve token ayarlarını tamamlayın.');
    }
  }
}

class CatalogRemote {
  CatalogRemote({required this.catalog, required this.sha});

  final Map<String, dynamic> catalog;
  final String sha;
}

class CatalogDraft {
  static Map<String, dynamic> empty() => {
        r'$schema': './schema/catalog.schema.json',
        'version': 1,
        'updatedAt': DateTime.now().toUtc().toIso8601String(),
        'brand': {
          'name': 'FILMSTORE',
          'tagline': 'Original stories. Every language.',
          'accent': '#E50914',
        },
        'items': <dynamic>[],
      };
}

class StudioConfig {
  StudioConfig({
    required this.githubOwner,
    required this.githubRepo,
    required this.githubBranch,
    required this.catalogPath,
    required this.githubToken,
    required this.tmdbReadToken,
    required this.huggingFaceRepoId,
    required this.huggingFaceToken,
  });

  final String githubOwner;
  final String githubRepo;
  final String githubBranch;
  final String catalogPath;
  final String githubToken;
  final String tmdbReadToken;
  final String huggingFaceRepoId;
  final String huggingFaceToken;

  factory StudioConfig.defaults() => StudioConfig(
        githubOwner: 'apexlions16',
        githubRepo: 'filmstore',
        githubBranch: 'main',
        catalogPath: 'catalog/catalog.json',
        githubToken: '',
        tmdbReadToken: '',
        huggingFaceRepoId: '',
        huggingFaceToken: '',
      );

  Map<String, String> toMap() => {
        'githubOwner': githubOwner,
        'githubRepo': githubRepo,
        'githubBranch': githubBranch,
        'catalogPath': catalogPath,
        'githubToken': githubToken,
        'tmdbReadToken': tmdbReadToken,
        'huggingFaceRepoId': huggingFaceRepoId,
        'huggingFaceToken': huggingFaceToken,
      };

  factory StudioConfig.fromMap(Map<String, String> value) {
    final defaults = StudioConfig.defaults();
    return StudioConfig(
      githubOwner: value['githubOwner'] ?? defaults.githubOwner,
      githubRepo: value['githubRepo'] ?? defaults.githubRepo,
      githubBranch: value['githubBranch'] ?? defaults.githubBranch,
      catalogPath: value['catalogPath'] ?? defaults.catalogPath,
      githubToken: value['githubToken'] ?? '',
      tmdbReadToken: value['tmdbReadToken'] ?? '',
      huggingFaceRepoId: value['huggingFaceRepoId'] ?? '',
      huggingFaceToken: value['huggingFaceToken'] ?? '',
    );
  }
}

class StudioSettingsStore {
  static const storage = FlutterSecureStorage();

  Future<StudioConfig> read() async {
    final all = await storage.readAll();
    return StudioConfig.fromMap(all);
  }

  Future<void> write(StudioConfig config) async {
    for (final entry in config.toMap().entries) {
      await storage.write(key: entry.key, value: entry.value);
    }
  }
}
