import 'dart:convert';

import 'package:flutter/material.dart';

import 'pages/catalog_editor_page.dart';
import 'pages/metadata_import_page.dart';
import 'pages/settings_page.dart';
import 'pages/upload_planner_page.dart';
import 'studio_models.dart';
import 'studio_services.dart';

class FilmstoreStudioApp extends StatelessWidget {
  const FilmstoreStudioApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Filmstore Studio',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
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
  final StudioSettingsStore settings = StudioSettingsStore();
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
    try {
      config = await settings.read();
      if (config.githubToken.isNotEmpty) {
        final remote = await GitHubCatalogApi(config).load();
        catalog = remote.catalog;
      }
    } catch (error) {
      banner = 'Başlangıç ayarları yüklenemedi: $error';
    } finally {
      if (mounted) setState(() => booting = false);
    }
  }

  Future<void> _loadCatalog() async {
    try {
      final remote = await GitHubCatalogApi(config).load();
      if (!mounted) return;
      setState(() {
        catalog = remote.catalog;
        banner = 'GitHub kataloğu yüklendi.';
      });
    } catch (error) {
      if (mounted) setState(() => banner = 'Katalog yüklenemedi: $error');
    }
  }

  Future<void> _publishCatalog() async {
    try {
      final updated = _cloneMap(catalog);
      updated['updatedAt'] = DateTime.now().toUtc().toIso8601String();
      final formatted = const JsonEncoder.withIndent('  ').convert(updated);
      await GitHubCatalogApi(config).publish(formatted);
      if (!mounted) return;
      setState(() {
        catalog = updated;
        banner = 'Katalog GitHub’a commit edildi.';
      });
    } catch (error) {
      if (mounted) setState(() => banner = 'Yayınlama hatası: $error');
    }
  }

  void _replaceCatalog(Map<String, dynamic> value) {
    setState(() => catalog = _cloneMap(value));
  }

  void _addImported(Map<String, dynamic> item) {
    final updated = _cloneMap(catalog);
    final items = ((updated['items'] as List?) ?? const <dynamic>[]).toList();
    final imported = _cloneMap(item);
    final id = imported['id'];
    final index = items.indexWhere(
      (existing) => existing is Map && existing['id'] == id,
    );
    if (index >= 0) {
      items[index] = imported;
    } else {
      items.add(imported);
    }
    updated['items'] = items;
    updated['updatedAt'] = DateTime.now().toUtc().toIso8601String();

    setState(() {
      catalog = updated;
      selectedIndex = 0;
      banner = '${imported['title']} taslak kataloğa eklendi.';
    });
  }

  Future<void> _saveConfig(StudioConfig value) async {
    try {
      await settings.write(value);
      if (!mounted) return;
      setState(() {
        config = value;
        banner = 'Ayarlar güvenli depolamaya kaydedildi.';
      });
    } catch (error) {
      if (mounted) setState(() => banner = 'Ayarlar kaydedilemedi: $error');
    }
  }

  Map<String, dynamic> _cloneMap(Map<String, dynamic> value) {
    return (jsonDecode(jsonEncode(value)) as Map).cast<String, dynamic>();
  }

  @override
  Widget build(BuildContext context) {
    if (booting) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final pages = <Widget>[
      CatalogEditorPage(
        catalog: catalog,
        onCatalogChanged: _replaceCatalog,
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
        title: const FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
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
          const SizedBox(width: 4),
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
          Expanded(child: IndexedStack(index: selectedIndex, children: pages)),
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
            label: 'IMDb',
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
