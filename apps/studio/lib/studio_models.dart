class StudioConfig {
  const StudioConfig({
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

  factory StudioConfig.defaults() => const StudioConfig(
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

  factory StudioConfig.fromMap(Map<String, String> values) {
    final defaults = StudioConfig.defaults();
    return StudioConfig(
      githubOwner: values['githubOwner'] ?? defaults.githubOwner,
      githubRepo: values['githubRepo'] ?? defaults.githubRepo,
      githubBranch: values['githubBranch'] ?? defaults.githubBranch,
      catalogPath: values['catalogPath'] ?? defaults.catalogPath,
      githubToken: values['githubToken'] ?? '',
      tmdbReadToken: values['tmdbReadToken'] ?? '',
      huggingFaceRepoId: values['huggingFaceRepoId'] ?? '',
      huggingFaceToken: values['huggingFaceToken'] ?? '',
    );
  }
}

class CatalogRemote {
  const CatalogRemote({required this.catalog, required this.sha});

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

enum CatalogTargetType { movie, episode }

enum MediaAttachmentKind { video, audio, subtitle }

class CatalogMediaTarget {
  const CatalogMediaTarget({
    required this.key,
    required this.label,
    required this.type,
    required this.itemId,
    this.seasonNumber,
    this.episodeNumber,
  });

  final String key;
  final String label;
  final CatalogTargetType type;
  final String itemId;
  final int? seasonNumber;
  final int? episodeNumber;
}

class MediaAttachment {
  const MediaAttachment({
    required this.target,
    required this.kind,
    required this.url,
    required this.container,
    required this.language,
    required this.label,
    required this.isDefault,
  });

  final CatalogMediaTarget target;
  final MediaAttachmentKind kind;
  final String url;
  final String container;
  final String language;
  final String label;
  final bool isDefault;
}
