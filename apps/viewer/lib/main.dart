import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';

const String catalogUrl = String.fromEnvironment(
  'CATALOG_URL',
  defaultValue:
      'https://raw.githubusercontent.com/apexlions16/filmstore/main/catalog/catalog.json',
);

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  MediaKit.ensureInitialized();
  runApp(const FilmstoreApp());
}

class FilmstoreApp extends StatelessWidget {
  const FilmstoreApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Filmstore',
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF080808),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFE50914),
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ),
      home: const CatalogPage(),
    );
  }
}

class CatalogPage extends StatefulWidget {
  const CatalogPage({super.key});

  @override
  State<CatalogPage> createState() => _CatalogPageState();
}

class _CatalogPageState extends State<CatalogPage> {
  late Future<Catalog> _future;

  @override
  void initState() {
    super.initState();
    _future = CatalogService.load();
  }

  void _reload() {
    setState(() => _future = CatalogService.load());
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Catalog>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const _LoadingScreen();
        }
        if (snapshot.hasError) {
          return _ErrorScreen(error: snapshot.error.toString(), onRetry: _reload);
        }
        return HomeScreen(catalog: snapshot.data!);
      },
    );
  }
}

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.catalog});

  final Catalog catalog;

  @override
  Widget build(BuildContext context) {
    final items = catalog.items;
    final featured = items.where((item) => item.featured).firstOrNull ??
        (items.isEmpty ? null : items.first);
    final movies = items.where((item) => item.type == 'movie').toList();
    final series = items.where((item) => item.type == 'series').toList();

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            pinned: true,
            backgroundColor: const Color(0xE6080808),
            title: Text(
              catalog.brand.name,
              style: const TextStyle(
                color: Color(0xFFE50914),
                fontWeight: FontWeight.w900,
                letterSpacing: 1.5,
              ),
            ),
            actions: [
              IconButton(
                tooltip: 'Ara',
                onPressed: () => showSearch(
                  context: context,
                  delegate: CatalogSearchDelegate(items),
                ),
                icon: const Icon(Icons.search_rounded),
              ),
              const Padding(
                padding: EdgeInsets.only(right: 16),
                child: CircleAvatar(
                  radius: 15,
                  backgroundColor: Color(0xFFE50914),
                  child: Icon(Icons.person, size: 18),
                ),
              ),
            ],
          ),
          if (featured != null)
            SliverToBoxAdapter(child: HeroBanner(item: featured)),
          if (items.isEmpty)
            const SliverFillRemaining(
              child: Center(child: Text('Katalog henüz boş.')),
            )
          else ...[
            SliverToBoxAdapter(
              child: MediaRail(title: 'Tüm Yapımlar', items: items),
            ),
            if (series.isNotEmpty)
              SliverToBoxAdapter(
                child: MediaRail(title: 'Diziler', items: series),
              ),
            if (movies.isNotEmpty)
              SliverToBoxAdapter(
                child: MediaRail(title: 'Filmler', items: movies),
              ),
            const SliverToBoxAdapter(child: SizedBox(height: 40)),
          ],
        ],
      ),
    );
  }
}

class HeroBanner extends StatelessWidget {
  const HeroBanner({super.key, required this.item});

  final CatalogItem item;

  @override
  Widget build(BuildContext context) {
    final height = MediaQuery.of(context).size.width < 700 ? 440.0 : 560.0;
    return SizedBox(
      height: height,
      child: Stack(
        fit: StackFit.expand,
        children: [
          NetworkArt(url: item.backdrop, fit: BoxFit.cover),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Colors.transparent, Color(0xFF080808)],
                stops: [0.35, 1],
              ),
            ),
          ),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
                colors: [Color(0xCC080808), Colors.transparent],
                stops: [0, .8],
              ),
            ),
          ),
          Align(
            alignment: Alignment.bottomLeft,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 36),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 640),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title,
                      style: TextStyle(
                        fontSize: MediaQuery.of(context).size.width < 700 ? 34 : 52,
                        height: .95,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      [
                        if (item.year > 0) '${item.year}',
                        if (item.type == 'series') 'Dizi' else 'Film',
                        if (item.genres.isNotEmpty) item.genres.take(2).join(' • '),
                      ].join('   '),
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: Colors.white70,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      item.overview,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 15, height: 1.35),
                    ),
                    const SizedBox(height: 20),
                    Wrap(
                      spacing: 12,
                      runSpacing: 10,
                      children: [
                        FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: Colors.black,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 22,
                              vertical: 15,
                            ),
                          ),
                          onPressed: () => openItem(context, item, playNow: true),
                          icon: const Icon(Icons.play_arrow_rounded),
                          label: const Text(
                            'İzle',
                            style: TextStyle(fontWeight: FontWeight.w800),
                          ),
                        ),
                        FilledButton.tonalIcon(
                          onPressed: () => openItem(context, item),
                          icon: const Icon(Icons.info_outline_rounded),
                          label: const Text('Bilgi'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class MediaRail extends StatelessWidget {
  const MediaRail({super.key, required this.title, required this.items});

  final String title;
  final List<CatalogItem> items;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Text(
              title,
              style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w800),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 260,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              scrollDirection: Axis.horizontal,
              itemCount: items.length,
              separatorBuilder: (_, __) => const SizedBox(width: 12),
              itemBuilder: (context, index) => PosterCard(item: items[index]),
            ),
          ),
        ],
      ),
    );
  }
}

class PosterCard extends StatefulWidget {
  const PosterCard({super.key, required this.item});

  final CatalogItem item;

  @override
  State<PosterCard> createState() => _PosterCardState();
}

class _PosterCardState extends State<PosterCard> {
  bool hover = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => hover = true),
      onExit: (_) => setState(() => hover = false),
      child: AnimatedScale(
        scale: hover ? 1.035 : 1,
        duration: const Duration(milliseconds: 160),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => openItem(context, widget.item),
          child: SizedBox(
            width: 155,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: NetworkArt(url: widget.item.poster, fit: BoxFit.cover),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  widget.item.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                Text(
                  widget.item.year > 0 ? '${widget.item.year}' : 'Filmstore',
                  style: const TextStyle(color: Colors.white54, fontSize: 12),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

Future<void> openItem(
  BuildContext context,
  CatalogItem item, {
  bool playNow = false,
}) async {
  if (playNow) {
    final playable = item.firstPlayable;
    if (playable != null) {
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => PlayerPage(
            title: playable.title,
            media: playable.media,
          ),
        ),
      );
      return;
    }
  }
  await Navigator.of(context).push(
    MaterialPageRoute(builder: (_) => DetailsPage(item: item)),
  );
}

class DetailsPage extends StatefulWidget {
  const DetailsPage({super.key, required this.item});

  final CatalogItem item;

  @override
  State<DetailsPage> createState() => _DetailsPageState();
}

class _DetailsPageState extends State<DetailsPage> {
  int selectedSeasonIndex = 0;

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final seasons = item.seasons;
    final selectedSeason =
        seasons.isEmpty ? null : seasons[selectedSeasonIndex.clamp(0, seasons.length - 1)];

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 390,
            pinned: true,
            backgroundColor: const Color(0xFF080808),
            flexibleSpace: FlexibleSpaceBar(
              background: Stack(
                fit: StackFit.expand,
                children: [
                  NetworkArt(url: item.backdrop, fit: BoxFit.cover),
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Colors.transparent, Color(0xFF080808)],
                        stops: [.25, 1],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                Text(
                  item.title,
                  style: const TextStyle(fontSize: 34, fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 10),
                Text(
                  [
                    if (item.year > 0) '${item.year}',
                    if (item.rating > 0) '★ ${item.rating.toStringAsFixed(1)}',
                    if (item.runtimeMinutes > 0) '${item.runtimeMinutes} dk',
                    ...item.genres.take(3),
                  ].join('  •  '),
                  style: const TextStyle(color: Colors.white70),
                ),
                const SizedBox(height: 16),
                Text(item.overview, style: const TextStyle(height: 1.5)),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: item.firstPlayable == null
                        ? null
                        : () => openItem(context, item, playNow: true),
                    icon: const Icon(Icons.play_arrow_rounded),
                    label: const Padding(
                      padding: EdgeInsets.symmetric(vertical: 13),
                      child: Text('Şimdi İzle'),
                    ),
                  ),
                ),
                if (item.type == 'series' && seasons.isNotEmpty) ...[
                  const SizedBox(height: 34),
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Bölümler',
                          style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
                        ),
                      ),
                      DropdownButton<int>(
                        value: selectedSeasonIndex,
                        items: [
                          for (var i = 0; i < seasons.length; i++)
                            DropdownMenuItem(
                              value: i,
                              child: Text(seasons[i].title),
                            ),
                        ],
                        onChanged: (value) {
                          if (value != null) {
                            setState(() => selectedSeasonIndex = value);
                          }
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  for (final episode in selectedSeason!.episodes)
                    EpisodeTile(episode: episode),
                ],
              ]),
            ),
          ),
        ],
      ),
    );
  }
}

class EpisodeTile extends StatelessWidget {
  const EpisodeTile({super.key, required this.episode});

  final Episode episode;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      color: const Color(0xFF171717),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: episode.media.videoUrl.isEmpty
            ? null
            : () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => PlayerPage(
                      title: episode.title,
                      media: episode.media,
                    ),
                  ),
                ),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              SizedBox(
                width: 130,
                height: 74,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: NetworkArt(url: episode.still, fit: BoxFit.cover),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${episode.number}. ${episode.title}',
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      episode.overview,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Colors.white60, fontSize: 12),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.play_circle_fill_rounded, size: 34),
            ],
          ),
        ),
      ),
    );
  }
}

class PlayerPage extends StatefulWidget {
  const PlayerPage({super.key, required this.title, required this.media});

  final String title;
  final MediaSource media;

  @override
  State<PlayerPage> createState() => _PlayerPageState();
}

class _PlayerPageState extends State<PlayerPage> {
  late final Player player;
  late final VideoController controller;
  String? error;

  @override
  void initState() {
    super.initState();
    player = Player();
    controller = VideoController(player);
    player.stream.error.listen((message) {
      if (mounted) setState(() => error = message);
    });
    _open();
  }

  Future<void> _open() async {
    if (widget.media.videoUrl.isEmpty) {
      setState(() => error = 'Bu içerik için video URL’si henüz ayarlanmadı.');
      return;
    }
    await player.open(Media(widget.media.videoUrl));
    final defaultSubtitle =
        widget.media.subtitleTracks.where((track) => track.isDefault).firstOrNull;
    final defaultAudio =
        widget.media.audioTracks.where((track) => track.isDefault).firstOrNull;
    if (defaultAudio != null && defaultAudio.url.isNotEmpty) {
      await player.setAudioTrack(
        AudioTrack.uri(
          defaultAudio.url,
          title: defaultAudio.label,
          language: defaultAudio.language,
        ),
      );
    }
    if (defaultSubtitle != null && defaultSubtitle.url.isNotEmpty) {
      await player.setSubtitleTrack(
        SubtitleTrack.uri(
          defaultSubtitle.url,
          title: defaultSubtitle.label,
          language: defaultSubtitle.language,
        ),
      );
    }
  }

  @override
  void dispose() {
    player.dispose();
    super.dispose();
  }

  String _trackLabel(dynamic track) {
    final title = track.title?.toString() ?? '';
    final language = track.language?.toString() ?? '';
    final id = track.id?.toString() ?? '';
    return [title, language, id].where((value) => value.isNotEmpty).join(' · ');
  }

  Future<void> _showAudioTracks() async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFF171717),
      builder: (context) {
        return SafeArea(
          child: StreamBuilder<Tracks>(
            stream: player.stream.tracks,
            initialData: player.state.tracks,
            builder: (context, snapshot) {
              final embedded = snapshot.data?.audio ?? const <AudioTrack>[];
              return ListView(
                shrinkWrap: true,
                children: [
                  const ListTile(
                    title: Text(
                      'Ses Dili',
                      style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                    ),
                  ),
                  for (final track in embedded)
                    ListTile(
                      leading: const Icon(Icons.audiotrack_rounded),
                      title: Text(_trackLabel(track)),
                      onTap: () async {
                        await player.setAudioTrack(track);
                        if (context.mounted) Navigator.pop(context);
                      },
                    ),
                  for (final track in widget.media.audioTracks)
                    ListTile(
                      leading: const Icon(Icons.link_rounded),
                      title: Text(track.label),
                      subtitle: Text('${track.language} · harici ses'),
                      onTap: () async {
                        await player.setAudioTrack(
                          AudioTrack.uri(
                            track.url,
                            title: track.label,
                            language: track.language,
                          ),
                        );
                        if (context.mounted) Navigator.pop(context);
                      },
                    ),
                ],
              );
            },
          ),
        );
      },
    );
  }

  Future<void> _showSubtitleTracks() async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFF171717),
      builder: (context) {
        return SafeArea(
          child: StreamBuilder<Tracks>(
            stream: player.stream.tracks,
            initialData: player.state.tracks,
            builder: (context, snapshot) {
              final embedded = snapshot.data?.subtitle ?? const <SubtitleTrack>[];
              return ListView(
                shrinkWrap: true,
                children: [
                  const ListTile(
                    title: Text(
                      'Altyazı',
                      style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                    ),
                  ),
                  ListTile(
                    leading: const Icon(Icons.subtitles_off_rounded),
                    title: const Text('Kapalı'),
                    onTap: () async {
                      await player.setSubtitleTrack(SubtitleTrack.no());
                      if (context.mounted) Navigator.pop(context);
                    },
                  ),
                  for (final track in embedded)
                    ListTile(
                      leading: const Icon(Icons.subtitles_rounded),
                      title: Text(_trackLabel(track)),
                      onTap: () async {
                        await player.setSubtitleTrack(track);
                        if (context.mounted) Navigator.pop(context);
                      },
                    ),
                  for (final track in widget.media.subtitleTracks)
                    ListTile(
                      leading: const Icon(Icons.link_rounded),
                      title: Text(track.label),
                      subtitle: Text('${track.language} · harici altyazı'),
                      onTap: () async {
                        await player.setSubtitleTrack(
                          SubtitleTrack.uri(
                            track.url,
                            title: track.label,
                            language: track.language,
                          ),
                        );
                        if (context.mounted) Navigator.pop(context);
                      },
                    ),
                ],
              );
            },
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        title: Text(widget.title, overflow: TextOverflow.ellipsis),
        actions: [
          IconButton(
            tooltip: 'Ses dili',
            onPressed: _showAudioTracks,
            icon: const Icon(Icons.audiotrack_rounded),
          ),
          IconButton(
            tooltip: 'Altyazı',
            onPressed: _showSubtitleTracks,
            icon: const Icon(Icons.subtitles_rounded),
          ),
        ],
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          Center(
            child: AspectRatio(
              aspectRatio: 16 / 9,
              child: Video(
                controller: controller,
                subtitleViewConfiguration: const SubtitleViewConfiguration(
                  style: TextStyle(
                    height: 1.35,
                    fontSize: 23,
                    color: Colors.white,
                    backgroundColor: Color(0x99000000),
                    fontWeight: FontWeight.w600,
                  ),
                  padding: EdgeInsets.fromLTRB(22, 12, 22, 34),
                ),
              ),
            ),
          ),
          if (error != null)
            Center(
              child: Card(
                margin: const EdgeInsets.all(24),
                color: const Color(0xE6222222),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 520),
                    child: Text(
                      error!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.white),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class CatalogSearchDelegate extends SearchDelegate<void> {
  CatalogSearchDelegate(this.items);

  final List<CatalogItem> items;

  @override
  ThemeData appBarTheme(BuildContext context) => Theme.of(context);

  @override
  List<Widget>? buildActions(BuildContext context) => [
        IconButton(onPressed: () => query = '', icon: const Icon(Icons.clear)),
      ];

  @override
  Widget? buildLeading(BuildContext context) => IconButton(
        onPressed: () => close(context, null),
        icon: const Icon(Icons.arrow_back),
      );

  @override
  Widget buildResults(BuildContext context) => _results(context);

  @override
  Widget buildSuggestions(BuildContext context) => _results(context);

  Widget _results(BuildContext context) {
    final normalized = query.toLowerCase().trim();
    final results = items
        .where(
          (item) =>
              normalized.isEmpty ||
              item.title.toLowerCase().contains(normalized) ||
              item.genres.any((genre) => genre.toLowerCase().contains(normalized)),
        )
        .toList();
    return ListView.builder(
      itemCount: results.length,
      itemBuilder: (context, index) {
        final item = results[index];
        return ListTile(
          leading: SizedBox(
            width: 46,
            child: NetworkArt(url: item.poster, fit: BoxFit.cover),
          ),
          title: Text(item.title),
          subtitle: Text(item.type == 'series' ? 'Dizi' : 'Film'),
          onTap: () {
            close(context, null);
            openItem(context, item);
          },
        );
      },
    );
  }
}

class NetworkArt extends StatelessWidget {
  const NetworkArt({super.key, required this.url, required this.fit});

  final String url;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    if (url.isEmpty) {
      return const ColoredBox(
        color: Color(0xFF202020),
        child: Center(child: Icon(Icons.movie_creation_outlined, size: 44)),
      );
    }
    return Image.network(
      url,
      fit: fit,
      errorBuilder: (_, __, ___) => const ColoredBox(
        color: Color(0xFF202020),
        child: Center(child: Icon(Icons.broken_image_outlined, size: 40)),
      ),
      loadingBuilder: (context, child, progress) =>
          progress == null ? child : const ColoredBox(color: Color(0xFF151515)),
    );
  }
}

class _LoadingScreen extends StatelessWidget {
  const _LoadingScreen();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'FILMSTORE',
              style: TextStyle(
                color: Color(0xFFE50914),
                fontWeight: FontWeight.w900,
                fontSize: 32,
                letterSpacing: 2,
              ),
            ),
            SizedBox(height: 22),
            CircularProgressIndicator(),
          ],
        ),
      ),
    );
  }
}

class _ErrorScreen extends StatelessWidget {
  const _ErrorScreen({required this.error, required this.onRetry});

  final String error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 620),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.cloud_off_rounded, size: 56),
                const SizedBox(height: 16),
                const Text(
                  'Katalog yüklenemedi',
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 10),
                Text(error, textAlign: TextAlign.center),
                const SizedBox(height: 18),
                FilledButton.icon(
                  onPressed: onRetry,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Tekrar Dene'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class CatalogService {
  static Future<Catalog> load() async {
    final response = await http
        .get(Uri.parse(catalogUrl))
        .timeout(const Duration(seconds: 20));
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('HTTP ${response.statusCode}: $catalogUrl');
    }
    return Catalog.fromJson(jsonDecode(utf8.decode(response.bodyBytes)));
  }
}

class Catalog {
  Catalog({required this.brand, required this.items});

  final Brand brand;
  final List<CatalogItem> items;

  factory Catalog.fromJson(Map<String, dynamic> json) => Catalog(
        brand: Brand.fromJson((json['brand'] as Map?)?.cast<String, dynamic>() ?? {}),
        items: ((json['items'] as List?) ?? const [])
            .whereType<Map>()
            .map((item) => CatalogItem.fromJson(item.cast<String, dynamic>()))
            .toList(),
      );
}

class Brand {
  Brand({required this.name, required this.tagline});

  final String name;
  final String tagline;

  factory Brand.fromJson(Map<String, dynamic> json) => Brand(
        name: json['name']?.toString() ?? 'FILMSTORE',
        tagline: json['tagline']?.toString() ?? '',
      );
}

class CatalogItem {
  CatalogItem({
    required this.id,
    required this.type,
    required this.title,
    required this.overview,
    required this.year,
    required this.runtimeMinutes,
    required this.rating,
    required this.genres,
    required this.featured,
    required this.poster,
    required this.backdrop,
    required this.media,
    required this.seasons,
  });

  final String id;
  final String type;
  final String title;
  final String overview;
  final int year;
  final int runtimeMinutes;
  final double rating;
  final List<String> genres;
  final bool featured;
  final String poster;
  final String backdrop;
  final MediaSource? media;
  final List<Season> seasons;

  PlayableMedia? get firstPlayable {
    if (type == 'movie' && media != null && media!.videoUrl.isNotEmpty) {
      return PlayableMedia(title: title, media: media!);
    }
    for (final season in seasons) {
      for (final episode in season.episodes) {
        if (episode.media.videoUrl.isNotEmpty) {
          return PlayableMedia(title: episode.title, media: episode.media);
        }
      }
    }
    return null;
  }

  factory CatalogItem.fromJson(Map<String, dynamic> json) => CatalogItem(
        id: json['id']?.toString() ?? '',
        type: json['type']?.toString() ?? 'movie',
        title: json['title']?.toString() ?? 'Adsız',
        overview: json['overview']?.toString() ?? '',
        year: _toInt(json['year']),
        runtimeMinutes: _toInt(json['runtimeMinutes']),
        rating: _toDouble(json['rating']),
        genres: ((json['genres'] as List?) ?? const [])
            .map((value) => value.toString())
            .toList(),
        featured: json['featured'] == true,
        poster: json['poster']?.toString() ?? '',
        backdrop: json['backdrop']?.toString() ?? '',
        media: json['media'] is Map
            ? MediaSource.fromJson((json['media'] as Map).cast<String, dynamic>())
            : null,
        seasons: ((json['seasons'] as List?) ?? const [])
            .whereType<Map>()
            .map((value) => Season.fromJson(value.cast<String, dynamic>()))
            .toList(),
      );
}

class Season {
  Season({required this.number, required this.title, required this.episodes});

  final int number;
  final String title;
  final List<Episode> episodes;

  factory Season.fromJson(Map<String, dynamic> json) => Season(
        number: _toInt(json['number']),
        title: json['title']?.toString() ?? 'Sezon',
        episodes: ((json['episodes'] as List?) ?? const [])
            .whereType<Map>()
            .map((value) => Episode.fromJson(value.cast<String, dynamic>()))
            .toList(),
      );
}

class Episode {
  Episode({
    required this.number,
    required this.title,
    required this.overview,
    required this.still,
    required this.runtimeMinutes,
    required this.media,
  });

  final int number;
  final String title;
  final String overview;
  final String still;
  final int runtimeMinutes;
  final MediaSource media;

  factory Episode.fromJson(Map<String, dynamic> json) => Episode(
        number: _toInt(json['number']),
        title: json['title']?.toString() ?? 'Bölüm',
        overview: json['overview']?.toString() ?? '',
        still: json['still']?.toString() ?? '',
        runtimeMinutes: _toInt(json['runtimeMinutes']),
        media: MediaSource.fromJson(
          (json['media'] as Map?)?.cast<String, dynamic>() ?? {},
        ),
      );
}

class PlayableMedia {
  PlayableMedia({required this.title, required this.media});

  final String title;
  final MediaSource media;
}

class MediaSource {
  MediaSource({
    required this.container,
    required this.videoUrl,
    required this.audioTracks,
    required this.subtitleTracks,
  });

  final String container;
  final String videoUrl;
  final List<ExternalTrack> audioTracks;
  final List<ExternalTrack> subtitleTracks;

  factory MediaSource.fromJson(Map<String, dynamic> json) => MediaSource(
        container: json['container']?.toString() ?? 'other',
        videoUrl: json['videoUrl']?.toString() ?? '',
        audioTracks: ((json['audioTracks'] as List?) ?? const [])
            .whereType<Map>()
            .map((value) => ExternalTrack.fromJson(value.cast<String, dynamic>()))
            .toList(),
        subtitleTracks: ((json['subtitleTracks'] as List?) ?? const [])
            .whereType<Map>()
            .map((value) => ExternalTrack.fromJson(value.cast<String, dynamic>()))
            .toList(),
      );
}

class ExternalTrack {
  ExternalTrack({
    required this.language,
    required this.label,
    required this.url,
    required this.isDefault,
  });

  final String language;
  final String label;
  final String url;
  final bool isDefault;

  factory ExternalTrack.fromJson(Map<String, dynamic> json) => ExternalTrack(
        language: json['language']?.toString() ?? 'und',
        label: json['label']?.toString() ?? 'Track',
        url: json['url']?.toString() ?? '',
        isDefault: json['default'] == true,
      );
}

int _toInt(dynamic value) {
  if (value is int) return value;
  return int.tryParse(value?.toString() ?? '') ?? 0;
}

double _toDouble(dynamic value) {
  if (value is num) return value.toDouble();
  return double.tryParse(value?.toString() ?? '') ?? 0;
}

extension FirstOrNull<T> on Iterable<T> {
  T? get firstOrNull => isEmpty ? null : first;
}
