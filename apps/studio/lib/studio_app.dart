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

  Future<void> _publishCatalog({bool throwOnError = false}) async {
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
      if (throwOnError) rethrow;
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

  List<CatalogMediaTarget> _mediaTargets() {
    final result = <CatalogMediaTarget>[];
    final items = (catalog['items'] as List?) ?? const [];
    for (final rawItem in items) {
      if (rawItem is! Map) continue;
      final item = rawItem.cast<String, dynamic>();
      final id = item['id']?.toString() ?? '';
      final title = item['title']?.toString() ?? 'Adsız';
      if (id.isEmpty) continue;

      if (item['type']?.toString() == 'movie') {
        result.add(
          CatalogMediaTarget(
            key: 'movie|$id',
            label: '$title • Film',
            type: CatalogTargetType.movie,
            itemId: id,
          ),
        );
        continue;
      }

      final seasons = (item['seasons'] as List?) ?? const [];
      for (final rawSeason in seasons) {
        if (rawSeason is! Map) continue;
        final season = rawSeason.cast<String, dynamic>();
        final seasonNumber = _asInt(season['number']);
        final episodes = (season['episodes'] as List?) ?? const [];
        for (final rawEpisode in episodes) {
          if (rawEpisode is! Map) continue;
          final episode = rawEpisode.cast<String, dynamic>();
          final episodeNumber = _asInt(episode['number']);
          final episodeTitle = episode['title']?.toString() ?? 'Bölüm';
          result.add(
            CatalogMediaTarget(
              key: 'episode|$id|$seasonNumber|$episodeNumber',
              label: '$title • S${seasonNumber.toString().padLeft(2, '0')}'
                  'E${episodeNumber.toString().padLeft(2, '0')} • $episodeTitle',
              type: CatalogTargetType.episode,
              itemId: id,
              seasonNumber: seasonNumber,
              episodeNumber: episodeNumber,
            ),
          );
        }
      }
    }
    return result;
  }

  Future<void> _attachAndPublish(MediaAttachment attachment) async {
    final updated = _cloneMap(catalog);
    final items = (updated['items'] as List?) ?? const [];
    Map<String, dynamic>? item;

    for (final candidate in items) {
      if (candidate is Map && candidate['id'] == attachment.target.itemId) {
        item = candidate.cast<String, dynamic>();
        break;
      }
    }
    if (item == null) {
      throw StateError('Katalog hedefi bulunamadı: ${attachment.target.itemId}');
    }

    Map<String, dynamic> media;
    if (attachment.target.type == CatalogTargetType.movie) {
      media = _mediaMap(item['media']);
      item['media'] = media;
    } else {
      Map<String, dynamic>? episode;
      final seasons = (item['seasons'] as List?) ?? const [];
      for (final rawSeason in seasons) {
        if (rawSeason is! Map) continue;
        final season = rawSeason.cast<String, dynamic>();
        if (_asInt(season['number']) != attachment.target.seasonNumber) continue;
        final episodes = (season['episodes'] as List?) ?? const [];
        for (final rawEpisode in episodes) {
          if (rawEpisode is Map &&
              _asInt(rawEpisode['number']) == attachment.target.episodeNumber) {
            episode = rawEpisode.cast<String, dynamic>();
            break;
          }
        }
      }
      if (episode == null) {
        throw StateError('Seçilen dizi bölümü katalogda bulunamadı.');
      }
      media = _mediaMap(episode['media']);
      episode['media'] = media;
    }

    switch (attachment.kind) {
      case MediaAttachmentKind.video:
        media['container'] = attachment.container;
        media['videoUrl'] = attachment.url;
      case MediaAttachmentKind.audio:
        media['audioTracks'] = _upsertTrack(
          media['audioTracks'],
          attachment,
        );
      case MediaAttachmentKind.subtitle:
        media['subtitleTracks'] = _upsertTrack(
          media['subtitleTracks'],
          attachment,
        );
    }

    updated['updatedAt'] = DateTime.now().toUtc().toIso8601String();
    if (!mounted) return;
    setState(() {
      catalog = updated;
      banner = '${attachment.target.label} medya bağlantısı güncellendi.';
    });
    await _publishCatalog(throwOnError: true);
  }

  Map<String, dynamic> _mediaMap(dynamic value) {
    final media = value is Map
        ? value.cast<String, dynamic>()
        : <String, dynamic>{};
    media.putIfAbsent('container', () => 'other');
    media.putIfAbsent('videoUrl', () => '');
    media.putIfAbsent('audioTracks', () => <dynamic>[]);
    media.putIfAbsent('subtitleTracks', () => <dynamic>[]);
    return media;
  }

  List<dynamic> _upsertTrack(dynamic current, MediaAttachment attachment) {
    final tracks = ((current as List?) ?? const <dynamic>[])
        .map((track) => track is Map ? Map<String, dynamic>.from(track) : track)
        .toList();

    if (attachment.isDefault) {
      for (final track in tracks) {
        if (track is Map<String, dynamic>) track['default'] = false;
      }
    }

    final value = <String, dynamic>{
      'language': attachment.language,
      'label': attachment.label,
      'url': attachment.url,
      'default': attachment.isDefault,
    };
    final index = tracks.indexWhere(
      (track) => track is Map &&
          track['language'] == attachment.language &&
          track['label'] == attachment.label,
    );
    if (index >= 0) {
      tracks[index] = value;
    } else {
      tracks.add(value);
    }
    return tracks;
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

  int _asInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? 0;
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
        onPublish: () => _publishCatalog(),
      ),
      MetadataImportPage(config: config, onAdd: _addImported),
      UploadPlannerPage(
        config: config,
        targets: _mediaTargets(),
        onAttachAndPublish: _attachAndPublish,
      ),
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
            onPressed: () => _publishCatalog(),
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
