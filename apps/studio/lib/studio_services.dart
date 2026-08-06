import 'dart:convert';
import 'dart:io';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

import 'studio_models.dart';

class StudioSettingsStore {
  static const FlutterSecureStorage _storage = FlutterSecureStorage();

  Future<StudioConfig> read() async {
    final values = await _storage.readAll();
    return StudioConfig.fromMap(values);
  }

  Future<void> write(StudioConfig config) async {
    for (final entry in config.toMap().entries) {
      await _storage.write(key: entry.key, value: entry.value);
    }
  }
}

class GitHubCatalogApi {
  GitHubCatalogApi(this.config);

  final StudioConfig config;

  Map<String, String> get _headers => {
        'Authorization': 'Bearer ${config.githubToken}',
        'Accept': 'application/vnd.github+json',
        'X-GitHub-Api-Version': '2022-11-28',
      };

  Uri get _readUri => Uri.https(
        'api.github.com',
        '/repos/${config.githubOwner}/${config.githubRepo}/contents/${config.catalogPath}',
        {'ref': config.githubBranch},
      );

  Uri get _writeUri => Uri.https(
        'api.github.com',
        '/repos/${config.githubOwner}/${config.githubRepo}/contents/${config.catalogPath}',
      );

  Future<CatalogRemote> load() async {
    _validate();
    final response = await http
        .get(_readUri, headers: _headers)
        .timeout(const Duration(seconds: 30));
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw HttpException(
        'GitHub HTTP ${response.statusCode}: ${utf8.decode(response.bodyBytes)}',
      );
    }

    final payload = jsonDecode(utf8.decode(response.bodyBytes));
    if (payload is! Map) {
      throw const FormatException('GitHub beklenmeyen bir yanıt döndürdü.');
    }
    final json = payload.cast<String, dynamic>();
    final encoded = (json['content']?.toString() ?? '').replaceAll('\n', '');
    final decoded = utf8.decode(base64Decode(encoded));
    final catalogPayload = jsonDecode(decoded);
    if (catalogPayload is! Map) {
      throw const FormatException('Katalog kökü bir JSON nesnesi olmalı.');
    }

    return CatalogRemote(
      catalog: catalogPayload.cast<String, dynamic>(),
      sha: json['sha']?.toString() ?? '',
    );
  }

  Future<void> publish(String catalogJson) async {
    _validate();
    final sha = await _currentSha();
    final body = <String, dynamic>{
      'message': 'Update Filmstore catalog',
      'content': base64Encode(utf8.encode(catalogJson)),
      'branch': config.githubBranch,
      if (sha != null && sha.isNotEmpty) 'sha': sha,
    };

    final response = await http
        .put(
          _writeUri,
          headers: {..._headers, 'Content-Type': 'application/json'},
          body: jsonEncode(body),
        )
        .timeout(const Duration(seconds: 30));
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw HttpException(
        'GitHub HTTP ${response.statusCode}: ${utf8.decode(response.bodyBytes)}',
      );
    }
  }

  Future<String?> _currentSha() async {
    final response = await http
        .get(_readUri, headers: _headers)
        .timeout(const Duration(seconds: 30));
    if (response.statusCode == 404) return null;
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw HttpException(
        'GitHub HTTP ${response.statusCode}: ${utf8.decode(response.bodyBytes)}',
      );
    }
    final payload = jsonDecode(utf8.decode(response.bodyBytes));
    if (payload is! Map) return null;
    return payload['sha']?.toString();
  }

  void _validate() {
    if (config.githubOwner.isEmpty ||
        config.githubRepo.isEmpty ||
        config.githubBranch.isEmpty ||
        config.catalogPath.isEmpty ||
        config.githubToken.isEmpty) {
      throw Exception('GitHub sahibi, repo, branch, katalog yolu ve token zorunlu.');
    }
  }
}

class TmdbImporter {
  TmdbImporter(this.token);

  final String token;

  Map<String, String> get _headers => {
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
    final movies = (find['movie_results'] as List?) ?? const [];
    final series = (find['tv_results'] as List?) ?? const [];
    if (movies.isNotEmpty) {
      return _movie((movies.first as Map)['id'], imdbId);
    }
    if (series.isNotEmpty) {
      return _series((series.first as Map)['id'], imdbId);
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
      'media': _emptyMedia(),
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

    final summaries = ((details['seasons'] as List?) ?? const [])
        .whereType<Map>()
        .where((season) => _asInt(season['season_number']) > 0)
        .toList();
    final seasons = <Map<String, dynamic>>[];

    for (final summary in summaries) {
      final seasonNumber = _asInt(summary['season_number']);
      final season = await _get(
        '/tv/$id/season/$seasonNumber',
        query: {'language': 'tr-TR'},
      );
      final episodes = ((season['episodes'] as List?) ?? const [])
          .whereType<Map>()
          .map(
            (episode) => <String, dynamic>{
              'number': _asInt(episode['episode_number']),
              'title': episode['name'] ?? 'Bölüm',
              'overview': episode['overview'] ?? '',
              'still': _image(episode['still_path'], 'w780'),
              'runtimeMinutes': _asInt(episode['runtime']),
              'media': _emptyMedia(),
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
    final response = await http
        .get(uri, headers: _headers)
        .timeout(const Duration(seconds: 30));
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw HttpException(
        'TMDB HTTP ${response.statusCode}: ${utf8.decode(response.bodyBytes)}',
      );
    }
    final payload = jsonDecode(utf8.decode(response.bodyBytes));
    if (payload is! Map) {
      throw const FormatException('TMDB beklenmeyen bir yanıt döndürdü.');
    }
    return payload.cast<String, dynamic>();
  }

  Map<String, dynamic> _emptyMedia() => {
        'container': 'mkv',
        'videoUrl': '',
        'audioTracks': <dynamic>[],
        'subtitleTracks': <dynamic>[],
      };

  List<String> _genres(dynamic value) => ((value as List?) ?? const [])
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
          (person) => <String, dynamic>{
            'name': person['name'] ?? '',
            'character': person['character'] ?? '',
            'profile': _image(person['profile_path'], 'w500'),
          },
        )
        .toList();
  }

  int _year(dynamic date) {
    final value = date?.toString() ?? '';
    return value.length >= 4 ? int.tryParse(value.substring(0, 4)) ?? 0 : 0;
  }

  String _image(dynamic path, String size) {
    final value = path?.toString() ?? '';
    return value.isEmpty ? '' : 'https://image.tmdb.org/t/p/$size$value';
  }

  int _asInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }
}
