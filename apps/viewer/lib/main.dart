import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';

const catalogUrl = String.fromEnvironment(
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
      title: 'Filmstore',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF080808),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFE50914),
          brightness: Brightness.dark,
        ),
      ),
      home: const CatalogScreen(),
    );
  }
}

class CatalogScreen extends StatefulWidget {
  const CatalogScreen({super.key});

  @override
  State<CatalogScreen> createState() => _CatalogScreenState();
}

class _CatalogScreenState extends State<CatalogScreen> {
  late Future<Catalog> future;

  @override
  void initState() {
    super.initState();
    future = CatalogService.load();
  }

  void reload() {
    setState(() => future = CatalogService.load());
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Catalog>(
      future: future,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const SplashScreen();
        }
        if (snapshot.hasError) {
          return ErrorScreen(message: '${snapshot.error}', onRetry: reload);
        }
        return HomeScreen(catalog: snapshot.requireData);
      },
    );
  }
}

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.catalog});

  final Catalog catalog;

  @override
  Widget build(BuildContext context) {
    final all = catalog.items;
    final movies = all.where((item) => item.type == ContentType.movie).toList();
    final series = all.where((item) => item.type == ContentType.series).toList();
    final featured = all.firstWhereOrNull((item) => item.featured) ??
        (all.isEmpty ? null : all.first);

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            pinned: true,
            backgroundColor: const Color(0xF2080808),
            title: Text(
              catalog.brandName,
              style: const TextStyle(
                color: Color(0xFFE50914),
                fontWeight: FontWeight.w900,
                letterSpacing: 1.5,
              ),
            ),
            actions: [
              IconButton(
                tooltip: 'Ara',
                icon: const Icon(Icons.search_rounded),
                onPressed: () => showSearch<void>(
                  context: context,
                  delegate: ContentSearch(all),
                ),
              ),
              const Padding(
                padding: EdgeInsets.only(right: 16),
                child: CircleAvatar(
                  radius: 15,
                  backgroundColor: Color(0xFFE50914),
                  child: Icon(Icons.person_rounded, size: 18),
                ),
              ),
            ],
          ),
          if (featured != null) SliverToBoxAdapter(child: Hero(item: featured)),
          if (all.isEmpty)
            const SliverFillRemaining(
              child: Center(child: Text('Katalog henüz boş.')),
            )
          else ...[
            SliverToBoxAdapter(child: ContentRail(title: 'Tüm Yapımlar', items: all)),
            if (series.isNotEmpty)
              SliverToBoxAdapter(child: ContentRail(title: 'Diziler', items: series)),
            if (movies.isNotEmpty)
              SliverToBoxAdapter(child: ContentRail(title: 'Filmler', items: movies)),
            const SliverToBoxAdapter(child: SizedBox(height: 42)),
          ],
        ],
      ),
    );
  }
}

class Hero extends StatelessWidget {
  const Hero({super.key, required this.item});

  final CatalogItem item;

  @override
  Widget build(BuildContext context) {
    final mobile = MediaQuery.sizeOf(context).width < 700;
    return SizedBox(
      height: mobile ? 440 : 560,
      child: Stack(
        fit: StackFit.expand,
        children: [
          NetworkArtwork(url: item.backdrop, fit: BoxFit.cover),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Colors.transparent, Color(0xFF080808)],
                stops: [.3, 1],
              ),
            ),
          ),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
                colors: [Color(0xDD080808), Colors.transparent],
                stops: [0, .82],
              ),
            ),
          ),
          Align(
            alignment: Alignment.bottomLeft,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 38),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 650),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title,
                      style: TextStyle(
                        fontSize: mobile ? 36 : 54,
                        height: .96,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      item.metaLine,
                      style: const TextStyle(
                        color: Colors.white70,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      item.overview,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(height: 1.4),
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
                              horizontal: 24,
                              vertical: 15,
                            ),
                          ),
                          onPressed: item.firstPlayable == null
                              ? null
                              : () => _openPlayer(context, item.firstPlayable!),
                          icon: const Icon(Icons.play_arrow_rounded),
                          label: const Text(
                            'İzle',
                            style: TextStyle(fontWeight: FontWeight.w800),
                          ),
                        ),
                        FilledButton.tonalIcon(
                          onPressed: () => _openDetails(context, item),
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

class ContentRail extends StatelessWidget {
  const ContentRail({super.key, required this.title, required this.items});

  final String title;
  final List<CatalogItem> items;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Text(
              title,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 262,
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
  bool hovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => hovered = true),
      onExit: (_) => setState(() => hovered = false),
      child: AnimatedScale(
        scale: hovered ? 1.035 : 1,
        duration: const Duration(milliseconds: 160),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => _openDetails(context, widget.item),
          child: SizedBox(
            width: 156,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: NetworkArtwork(url: widget.item.poster, fit: BoxFit.cover),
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
                  widget.item.year == 0 ? 'Filmstore' : '${widget.item.year}',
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

class DetailsScreen extends StatefulWidget {
  const DetailsScreen({super.key, required this.item});

  final CatalogItem item;

  @override
  State<DetailsScreen> createState() => _DetailsScreenState();
}

class _DetailsScreenState extends State<DetailsScreen> {
  int selectedSeason = 0;

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final seasons = item.seasons;
    final safeSeason = seasons.isEmpty
        ? null
        : seasons[selectedSeason < seasons.length ? selectedSeason : 0];

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            pinned: true,
            expandedHeight: 390,
            backgroundColor: const Color(0xFF080808),
            flexibleSpace: FlexibleSpaceBar(
              background: Stack(
                fit: StackFit.expand,
                children: [
                  NetworkArtwork(url: item.backdrop, fit: BoxFit.cover),
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Colors.transparent, Color(0xFF080808)],
                        stops: [.3, 1],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 40),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                Text(
                  item.title,
                  style: const TextStyle(fontSize: 36, fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 10),
                Text(item.metaLine, style: const TextStyle(color: Colors.white70)),
                const SizedBox(height: 16),
                Text(item.overview, style: const TextStyle(height: 1.5)),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: item.firstPlayable == null
                        ? null
                        : () => _openPlayer(context, item.firstPlayable!),
                    icon: const Icon(Icons.play_arrow_rounded),
                    label: const Padding(
                      padding: EdgeInsets.symmetric(vertical: 13),
                      child: Text('Şimdi İzle'),
                    ),
                  ),
                ),
                if (safeSeason != null) ...[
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
                        value: selectedSeason,
                        items: [
                          for (var index = 0; index < seasons.length; index++)
                            DropdownMenuItem<int>(
                              value: index,
                              child: Text(seasons[index].title),
                            ),
                        ],
                        onChanged: (value) {
                          if (value != null) setState(() => selectedSeason = value);
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  for (final episode in safeSeason.episodes)
                    EpisodeCard(episode: episode),
                ],
              ]),
            ),
          ),
        ],
      ),
    );
  }
}

class EpisodeCard extends StatelessWidget {
  const EpisodeCard({super.key, required this.episode});

  final Episode episode;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: const Color(0xFF171717),
      clipBehavior: Clip.antiAlias,
      margin: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        onTap: episode.media.videoUrl.isEmpty
            ? null
            : () => _openPlayer(
                  context,
                  Playable(title: episode.title, media: episode.media),
                ),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              SizedBox(
                width: 132,
                height: 76,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: NetworkArtwork(url: episode.still, fit: BoxFit.cover),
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
              const Icon(Icons.play_circle_fill_rounded, size: 36),
            ],
          ),
        ),
      ),
    );
  }
}

class PlayerScreen extends StatefulWidget {
  const PlayerScreen({super.key, required this.playable});

  final Playable playable;

  @override
  State<PlayerScreen> createState() => _PlayerScreenState();
}

class _PlayerScreenState extends State<PlayerScreen> {
  late final Player player;
  late final VideoController controller;
  String? playbackError;

  @override
  void initState() {
    super.initState();
    player = Player();
    controller = VideoController(player);
    player.stream.error.listen((message) {
      if (mounted) setState(() => playbackError = message);
    });
    _open();
  }

  Future<void> _open() async {
    final media = widget.playable.media;
    if (media.videoUrl.isEmpty) {
      setState(() => playbackError = 'Bu içerik için video URL’si ayarlanmadı.');
      return;
    }
    await player.open(Media(media.videoUrl));

    final audio = media.audioTracks.firstWhereOrNull((track) => track.isDefault);
    if (audio != null && audio.url.isNotEmpty) {
      await player.setAudioTrack(
        AudioTrack.uri(audio.url, title: audio.label, language: audio.language),
      );
    }

    final subtitle =
        media.subtitleTracks.firstWhereOrNull((track) => track.isDefault);
    if (subtitle != null && subtitle.url.isNotEmpty) {
      await player.setSubtitleTrack(
        SubtitleTrack.uri(
          subtitle.url,
          title: subtitle.label,
          language: subtitle.language,
        ),
      );
    }
  }

  @override
  void dispose() {
    player.dispose();
    super.dispose();
  }

  String audioLabel(AudioTrack track) {
    return [track.title, track.language, track.id]
        .whereType<String>()
        .where((value) => value.isNotEmpty)
        .join(' · ');
  }

  String subtitleLabel(SubtitleTrack track) {
    return [track.title, track.language, track.id]
        .whereType<String>()
        .where((value) => value.isNotEmpty)
        .join(' · ');
  }

  Future<void> showAudioPicker() async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFF171717),
      builder: (context) => SafeArea(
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
                    title: Text(audioLabel(track)),
                    onTap: () async {
                      await player.setAudioTrack(track);
                      if (context.mounted) Navigator.pop(context);
                    },
                  ),
                for (final track in widget.playable.media.audioTracks)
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
      ),
    );
  }

  Future<void> showSubtitlePicker() async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFF171717),
      builder: (context) => SafeArea(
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
                    title: Text(subtitleLabel(track)),
                    onTap: () async {
                      await player.setSubtitleTrack(track);
                      if (context.mounted) Navigator.pop(context);
                    },
                  ),
                for (final track in widget.playable.media.subtitleTracks)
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
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        title: Text(widget.playable.title, overflow: TextOverflow.ellipsis),
        actions: [
          IconButton(
            tooltip: 'Ses dili',
            onPressed: showAudioPicker,
            icon: const Icon(Icons.audiotrack_rounded),
          ),
          IconButton(
            tooltip: 'Altyazı',
            onPressed: showSubtitlePicker,
            icon: const Icon(Icons.subtitles_rounded),
          ),
        ],
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          Center(
            child: Video(
              controller: controller,
              aspectRatio: 16 / 9,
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
          if (playbackError != null)
            Center(
              child: Card(
                margin: const EdgeInsets.all(24),
                color: const Color(0xE6222222),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 540),
                    child: Text(playbackError!, textAlign: TextAlign.center),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class ContentSearch extends SearchDelegate<void> {
  ContentSearch(this.items);

  final List<CatalogItem> items;

  @override
  List<Widget>? buildActions(BuildContext context) => [
        IconButton(icon: const Icon(Icons.clear), onPressed: () => query = ''),
      ];

  @override
  Widget? buildLeading(BuildContext context) => IconButton(
        icon: const Icon(Icons.arrow_back),
        onPressed: () => close(context, null),
      );

  @override
  Widget buildResults(BuildContext context) => results(context);

  @override
  Widget buildSuggestions(BuildContext context) => results(context);

  Widget results(BuildContext context) {
    final term = query.trim().toLowerCase();
    final matches = items.where((item) {
      return term.isEmpty ||
          item.title.toLowerCase().contains(term) ||
          item.genres.any((genre) => genre.toLowerCase().contains(term));
    }).toList();

    return ListView.builder(
      itemCount: matches.length,
      itemBuilder: (context, index) {
        final item = matches[index];
        return ListTile(
          leading: SizedBox(
            width: 48,
            child: NetworkArtwork(url: item.poster, fit: BoxFit.cover),
          ),
          title: Text(item.title),
          subtitle: Text(item.type == ContentType.series ? 'Dizi' : 'Film'),
          onTap: () {
            close(context, null);
            _openDetails(context, item);
          },
        );
      },
    );
  }
}

class NetworkArtwork extends StatelessWidget {
  const NetworkArtwork({super.key, required this.url, required this.fit});

  final String url;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    if (url.isEmpty) return const ArtworkFallback();
    return Image.network(
      url,
      fit: fit,
      errorBuilder: (_, __, ___) => const ArtworkFallback(),
      loadingBuilder: (context, child, progress) {
        return progress == null
            ? child
            : const ColoredBox(color: Color(0xFF151515));
      },
    );
  }
}

class ArtworkFallback extends StatelessWidget {
  const ArtworkFallback({super.key});

  @override
  Widget build(BuildContext context) {
    return const ColoredBox(
      color: Color(0xFF202020),
      child: Center(child: Icon(Icons.movie_creation_outlined, size: 44)),
    );
  }
}

class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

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
                fontSize: 34,
                fontWeight: FontWeight.w900,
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

class ErrorScreen extends StatelessWidget {
  const ErrorScreen({
    super.key,
    required this.message,
    required this.onRetry,
  });

  final String message;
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
                const Icon(Icons.cloud_off_rounded, size: 58),
                const SizedBox(height: 16),
                const Text(
                  'Katalog yüklenemedi',
                  style: TextStyle(fontSize: 25, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 10),
                Text(message, textAlign: TextAlign.center),
                const SizedBox(height: 18),
                FilledButton.icon(
                  onPressed: onRetry,
                  icon: const Icon(Icons.refresh_rounded),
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

Future<void> _openDetails(BuildContext context, CatalogItem item) async {
  await Navigator.of(context).push(
    MaterialPageRoute<void>(builder: (_) => DetailsScreen(item: item)),
  );
}

Future<void> _openPlayer(BuildContext context, Playable playable) async {
  await Navigator.of(context).push(
    MaterialPageRoute<void>(builder: (_) => PlayerScreen(playable: playable)),
  );
}

class CatalogService {
  static Future<Catalog> load() async {
    final response = await http
        .get(Uri.parse(catalogUrl))
        .timeout(const Duration(seconds: 20));
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('HTTP ${response.statusCode}: $catalogUrl');
    }
    final decoded = jsonDecode(utf8.decode(response.bodyBytes));
    return Catalog.fromJson((decoded as Map).cast<String, dynamic>());
  }
}

class Catalog {
  Catalog({required this.brandName, required this.items});

  final String brandName;
  final List<CatalogItem> items;

  factory Catalog.fromJson(Map<String, dynamic> json) {
    final brand = (json['brand'] as Map?)?.cast<String, dynamic>() ?? const {};
    final rawItems = (json['items'] as List?) ?? const [];
    return Catalog(
      brandName: brand['name']?.toString() ?? 'FILMSTORE',
      items: rawItems
          .whereType<Map>()
          .map((item) => CatalogItem.fromJson(item.cast<String, dynamic>()))
          .toList(),
    );
  }
}

enum ContentType { movie, series }

class CatalogItem {
  CatalogItem({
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

  final ContentType type;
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

  String get metaLine => [
        if (year > 0) '$year',
        type == ContentType.series ? 'Dizi' : 'Film',
        if (rating > 0) '★ ${rating.toStringAsFixed(1)}',
        if (runtimeMinutes > 0) '$runtimeMinutes dk',
        ...genres.take(2),
      ].join('  •  ');

  Playable? get firstPlayable {
    if (type == ContentType.movie && media?.videoUrl.isNotEmpty == true) {
      return Playable(title: title, media: media!);
    }
    for (final season in seasons) {
      for (final episode in season.episodes) {
        if (episode.media.videoUrl.isNotEmpty) {
          return Playable(title: episode.title, media: episode.media);
        }
      }
    }
    return null;
  }

  factory CatalogItem.fromJson(Map<String, dynamic> json) {
    return CatalogItem(
      type: json['type']?.toString() == 'series'
          ? ContentType.series
          : ContentType.movie,
      title: json['title']?.toString() ?? 'Adsız',
      overview: json['overview']?.toString() ?? '',
      year: _asInt(json['year']),
      runtimeMinutes: _asInt(json['runtimeMinutes']),
      rating: _asDouble(json['rating']),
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
}

class Season {
  Season({required this.title, required this.episodes});

  final String title;
  final List<Episode> episodes;

  factory Season.fromJson(Map<String, dynamic> json) {
    return Season(
      title: json['title']?.toString() ?? 'Sezon',
      episodes: ((json['episodes'] as List?) ?? const [])
          .whereType<Map>()
          .map((value) => Episode.fromJson(value.cast<String, dynamic>()))
          .toList(),
    );
  }
}

class Episode {
  Episode({
    required this.number,
    required this.title,
    required this.overview,
    required this.still,
    required this.media,
  });

  final int number;
  final String title;
  final String overview;
  final String still;
  final MediaSource media;

  factory Episode.fromJson(Map<String, dynamic> json) {
    return Episode(
      number: _asInt(json['number']),
      title: json['title']?.toString() ?? 'Bölüm',
      overview: json['overview']?.toString() ?? '',
      still: json['still']?.toString() ?? '',
      media: MediaSource.fromJson(
        (json['media'] as Map?)?.cast<String, dynamic>() ?? const {},
      ),
    );
  }
}

class Playable {
  Playable({required this.title, required this.media});

  final String title;
  final MediaSource media;
}

class MediaSource {
  MediaSource({
    required this.videoUrl,
    required this.audioTracks,
    required this.subtitleTracks,
  });

  final String videoUrl;
  final List<ExternalTrack> audioTracks;
  final List<ExternalTrack> subtitleTracks;

  factory MediaSource.fromJson(Map<String, dynamic> json) {
    return MediaSource(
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

  factory ExternalTrack.fromJson(Map<String, dynamic> json) {
    return ExternalTrack(
      language: json['language']?.toString() ?? 'und',
      label: json['label']?.toString() ?? 'Track',
      url: json['url']?.toString() ?? '',
      isDefault: json['default'] == true,
    );
  }
}

int _asInt(dynamic value) {
  if (value is int) return value;
  return int.tryParse(value?.toString() ?? '') ?? 0;
}

double _asDouble(dynamic value) {
  if (value is num) return value.toDouble();
  return double.tryParse(value?.toString() ?? '') ?? 0;
}

extension IterableLookup<T> on Iterable<T> {
  T? firstWhereOrNull(bool Function(T value) test) {
    for (final value in this) {
      if (test(value)) return value;
    }
    return null;
  }
}
