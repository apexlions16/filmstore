import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;

import '../studio_models.dart';

class UploadPlannerPage extends StatefulWidget {
  const UploadPlannerPage({
    super.key,
    required this.config,
    required this.targets,
    required this.onAttachAndPublish,
  });

  final StudioConfig config;
  final List<CatalogMediaTarget> targets;
  final Future<void> Function(MediaAttachment attachment) onAttachAndPublish;

  @override
  State<UploadPlannerPage> createState() => _UploadPlannerPageState();
}

class _UploadPlannerPageState extends State<UploadPlannerPage> {
  final TextEditingController _remote = TextEditingController();
  final TextEditingController _language = TextEditingController(text: 'tr');
  final TextEditingController _label = TextEditingController(text: 'Türkçe');
  final List<String> _log = [];

  String? _selectedTargetKey;
  MediaAttachmentKind _kind = MediaAttachmentKind.video;
  String? _localPath;
  String? _selectedRelativeFile;
  List<String> _folderFiles = const [];
  List<String> _androidFiles = const [];
  bool _isDefault = false;
  bool _running = false;

  bool get _desktopUploadSupported => Platform.isWindows;

  @override
  void initState() {
    super.initState();
    if (widget.targets.isNotEmpty) {
      _selectedTargetKey = widget.targets.first.key;
      _remote.text = _suggestRemote(widget.targets.first);
    }
  }

  @override
  void didUpdateWidget(covariant UploadPlannerPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    final currentExists = widget.targets.any(
      (target) => target.key == _selectedTargetKey,
    );
    if (!currentExists) {
      _selectedTargetKey = widget.targets.isEmpty ? null : widget.targets.first.key;
      if (widget.targets.isNotEmpty) {
        _remote.text = _suggestRemote(widget.targets.first);
      }
    }
  }

  @override
  void dispose() {
    _remote.dispose();
    _language.dispose();
    _label.dispose();
    super.dispose();
  }

  CatalogMediaTarget? get _selectedTarget {
    for (final target in widget.targets) {
      if (target.key == _selectedTargetKey) return target;
    }
    return null;
  }

  List<String> get _matchingFiles {
    final allowed = switch (_kind) {
      MediaAttachmentKind.video => const {
          '.mkv',
          '.mp4',
          '.m4v',
          '.m3u8',
          '.mov',
          '.webm',
        },
      MediaAttachmentKind.audio => const {
          '.aac',
          '.m4a',
          '.mp3',
          '.opus',
          '.wav',
          '.flac',
          '.ogg',
        },
      MediaAttachmentKind.subtitle => const {
          '.srt',
          '.vtt',
          '.ass',
          '.ssa',
        },
    };
    return _folderFiles
        .where((file) => allowed.contains(p.extension(file).toLowerCase()))
        .toList();
  }

  Future<void> _pick() async {
    if (_desktopUploadSupported) {
      final path = await FilePicker.platform.getDirectoryPath(
        dialogTitle: 'Yüklenecek medya klasörünü seçin',
      );
      if (path == null) return;

      final root = Directory(path);
      final files = root
          .listSync(recursive: true, followLinks: false)
          .whereType<File>()
          .map((file) => p.relative(file.path, from: root.path))
          .where((relative) {
            final normalized = relative.replaceAll('\\', '/');
            return !normalized.startsWith('.git/') &&
                !normalized.startsWith('.cache/') &&
                !normalized.contains('/.cache/');
          })
          .toList()
        ..sort();

      if (!mounted) return;
      setState(() {
        _localPath = path;
        _folderFiles = files;
        _androidFiles = const [];
        _log.clear();
        _selectedRelativeFile = null;
        _selectFirstMatchingFile();
      });
      return;
    }

    final result = await FilePicker.platform.pickFiles(
      allowMultiple: true,
      type: FileType.custom,
      allowedExtensions: const [
        'mkv',
        'mp4',
        'm4v',
        'm3u8',
        'aac',
        'm4a',
        'mp3',
        'opus',
        'wav',
        'flac',
        'srt',
        'vtt',
        'ass',
        'ssa',
      ],
    );
    if (result != null && mounted) {
      setState(() {
        _androidFiles = result.paths.whereType<String>().toList();
        _localPath = null;
        _folderFiles = const [];
      });
    }
  }

  void _selectFirstMatchingFile() {
    final matches = _matchingFiles;
    if (matches.isEmpty) {
      _selectedRelativeFile = null;
      return;
    }
    if (!matches.contains(_selectedRelativeFile)) {
      _selectedRelativeFile = matches.first;
    }
  }

  void _changeKind(MediaAttachmentKind kind) {
    setState(() {
      _kind = kind;
      if (kind == MediaAttachmentKind.audio) {
        _label.text = 'Türkçe Dublaj';
      } else if (kind == MediaAttachmentKind.subtitle) {
        _label.text = 'Türkçe';
      }
      _selectFirstMatchingFile();
    });
  }

  void _changeTarget(String? key) {
    if (key == null) return;
    final target = widget.targets.firstWhere((item) => item.key == key);
    setState(() {
      _selectedTargetKey = key;
      _remote.text = _suggestRemote(target);
    });
  }

  String _suggestRemote(CatalogMediaTarget target) {
    if (target.type == CatalogTargetType.movie) {
      return 'media/${target.itemId}';
    }
    final season = (target.seasonNumber ?? 0).toString().padLeft(2, '0');
    final episode = (target.episodeNumber ?? 0).toString().padLeft(2, '0');
    return 'media/${target.itemId}/season-$season/episode-$episode';
  }

  String get _repoId => widget.config.huggingFaceRepoId.isEmpty
      ? 'YOUR_NAME/filmstore-media'
      : widget.config.huggingFaceRepoId;

  String get _remotePath =>
      _remote.text.trim().isEmpty ? 'media/title-id' : _remote.text.trim();

  String get _displayLocal => _localPath ?? './media';

  String get _command => 'python filmstore_uploader.py upload '
      '--repo-id "$_repoId" --local "$_displayLocal" '
      '--remote "$_remotePath"';

  Future<void> _copyCommand() async {
    await Clipboard.setData(ClipboardData(text: _command));
    _append('Komut panoya kopyalandı.');
  }

  Future<void> _runUpload() async {
    final target = _selectedTarget;
    if (!_desktopUploadSupported) {
      _append('Büyük Xet yüklemesi yalnızca Windows Studio’da çalışır.');
      return;
    }
    if (target == null) {
      _append('Önce IMDb bölümünden bir film veya dizi ekleyin.');
      return;
    }
    if (_localPath == null || _localPath!.isEmpty) {
      _append('Önce bir medya klasörü seçin.');
      return;
    }
    if (_selectedRelativeFile == null) {
      _append('Seçilen işlem türüne uygun dosya bulunamadı.');
      return;
    }
    if (widget.config.huggingFaceRepoId.isEmpty ||
        widget.config.huggingFaceToken.isEmpty) {
      _append('Ayarlar bölümünde Hugging Face dataset ID ve write token gerekli.');
      return;
    }
    if (widget.config.githubToken.isEmpty) {
      _append('Otomatik katalog commit’i için GitHub token gerekli.');
      return;
    }

    final script = _findUploader();
    if (script == null) {
      _append(
        'filmstore_uploader.py bulunamadı. Windows artifact ZIP’ini eksiksiz çıkarın.',
      );
      return;
    }

    setState(() {
      _running = true;
      _log.clear();
    });
    _append('Xet yüklemesi başlatılıyor: ${widget.config.huggingFaceRepoId}/$_remotePath');

    final args = [
      script.path,
      'upload',
      '--repo-id',
      widget.config.huggingFaceRepoId,
      '--local',
      _localPath!,
      '--remote',
      _remotePath,
    ];

    try {
      final process = await _startPython(args);
      final stdoutDone = process.stdout
          .transform(utf8.decoder)
          .transform(const LineSplitter())
          .forEach(_append);
      final stderrDone = process.stderr
          .transform(utf8.decoder)
          .transform(const LineSplitter())
          .forEach((line) => _append('HATA: $line'));
      final exitCode = await process.exitCode;
      await Future.wait([stdoutDone, stderrDone]);

      if (exitCode != 0) {
        _append('Yükleyici $exitCode koduyla kapandı. Katalog değiştirilmedi.');
        return;
      }

      final url = _resolveUrl(_selectedRelativeFile!);
      _append('Yükleme tamamlandı: $url');
      _append('Dosya kataloğa bağlanıyor ve GitHub’a commit ediliyor...');

      await widget.onAttachAndPublish(
        MediaAttachment(
          target: target,
          kind: _kind,
          url: url,
          container: _containerFor(_selectedRelativeFile!),
          language: _language.text.trim().isEmpty
              ? 'und'
              : _language.text.trim(),
          label: _label.text.trim().isEmpty ? 'Track' : _label.text.trim(),
          isDefault: _isDefault,
        ),
      );
      _append('Katalog bağlantısı tamamlandı. Üst bildirim alanını kontrol edin.');
    } catch (error) {
      _append('İşlem tamamlanamadı: $error');
      _append('Python, huggingface_hub ve token ayarlarını kontrol edin.');
    } finally {
      if (mounted) setState(() => _running = false);
    }
  }

  Future<Process> _startPython(List<String> args) async {
    final environment = {
      ...Platform.environment,
      'HF_TOKEN': widget.config.huggingFaceToken,
    };
    try {
      return await Process.start(
        'python',
        args,
        runInShell: true,
        environment: environment,
      );
    } on ProcessException {
      return Process.start(
        'py',
        ['-3', ...args],
        runInShell: true,
        environment: environment,
      );
    }
  }

  File? _findUploader() {
    final candidates = [
      File(p.join(p.dirname(Platform.resolvedExecutable), 'filmstore_uploader.py')),
      File(p.join(Directory.current.path, 'filmstore_uploader.py')),
      File(p.join(Directory.current.path, 'tools', 'filmstore_uploader.py')),
    ];
    for (final candidate in candidates) {
      if (candidate.existsSync()) return candidate;
    }
    return null;
  }

  String _resolveUrl(String relativeFile) {
    final normalizedRemote = _remotePath.replaceAll('\\', '/').replaceAll(
          RegExp(r'^/+|/+$'),
          '',
        );
    final normalizedFile = relativeFile.replaceAll('\\', '/');
    final path = '$normalizedRemote/$normalizedFile'
        .split('/')
        .where((part) => part.isNotEmpty)
        .map(Uri.encodeComponent)
        .join('/');
    return 'https://huggingface.co/datasets/'
        '${widget.config.huggingFaceRepoId}/resolve/main/$path';
  }

  String _containerFor(String file) {
    return switch (p.extension(file).toLowerCase()) {
      '.mkv' => 'mkv',
      '.mp4' || '.m4v' => 'mp4',
      '.m3u8' => 'hls',
      _ => 'other',
    };
  }

  void _append(String line) {
    if (!mounted) return;
    setState(() => _log.add(line));
  }

  @override
  Widget build(BuildContext context) {
    final matches = _matchingFiles;
    return ListView(
      padding: const EdgeInsets.all(18),
      children: [
        const Text(
          'Yükle, Bağla ve Yayınla',
          style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900),
        ),
        const SizedBox(height: 8),
        Text(
          _desktopUploadSupported
              ? 'Hedef yapımı ve medya türünü seçin. Studio klasörü Xet ile yükler, URL’yi kataloğa bağlar ve GitHub’a commit eder.'
              : 'Android Studio metadata ve katalog yönetimini yapar. Büyük medya yükleme ve otomatik bağlama Windows Studio üzerinden yürütülür.',
          style: const TextStyle(color: Colors.white60, height: 1.4),
        ),
        const SizedBox(height: 20),
        if (widget.targets.isEmpty)
          const Card(
            color: Color(0xFF3A2B14),
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'Katalogda bağlanabilecek yapım yok. Önce IMDb bölümünden film veya dizi ekleyin.',
              ),
            ),
          )
        else ...[
          _TargetDropdown(
            value: _selectedTargetKey,
            targets: widget.targets,
            onChanged: _running ? null : _changeTarget,
          ),
          const SizedBox(height: 12),
          _KindDropdown(
            value: _kind,
            onChanged: _running ? null : _changeKind,
          ),
          if (_kind != MediaAttachmentKind.video) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _language,
                    enabled: !_running,
                    decoration: const InputDecoration(
                      labelText: 'Dil kodu',
                      hintText: 'tr',
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 2,
                  child: TextField(
                    controller: _label,
                    enabled: !_running,
                    decoration: const InputDecoration(
                      labelText: 'Görünen ad',
                      hintText: 'Türkçe Dublaj',
                    ),
                  ),
                ),
              ],
            ),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Varsayılan parça'),
              value: _isDefault,
              onChanged: _running
                  ? null
                  : (value) => setState(() => _isDefault = value ?? false),
            ),
          ],
          const SizedBox(height: 12),
          TextField(
            controller: _remote,
            enabled: !_running,
            decoration: const InputDecoration(
              labelText: 'Hugging Face hedef klasörü',
              prefixIcon: Icon(Icons.folder_copy_outlined),
            ),
          ),
        ],
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: _running ? null : _pick,
          icon: const Icon(Icons.folder_open_rounded),
          label: Padding(
            padding: const EdgeInsets.symmetric(vertical: 13),
            child: Text(
              _desktopUploadSupported ? 'Medya Klasörünü Seç' : 'Dosyaları Görüntüle',
            ),
          ),
        ),
        if (_localPath != null) ...[
          const SizedBox(height: 12),
          ListTile(
            tileColor: const Color(0xFF151515),
            leading: const Icon(Icons.folder_rounded),
            title: Text(p.basename(_localPath!)),
            subtitle: Text('Toplam ${_folderFiles.length} dosya'),
          ),
          const SizedBox(height: 12),
          _FileDropdown(
            value: matches.contains(_selectedRelativeFile)
                ? _selectedRelativeFile
                : null,
            files: matches,
            onChanged: _running
                ? null
                : (value) => setState(() => _selectedRelativeFile = value),
          ),
        ],
        if (_androidFiles.isNotEmpty) ...[
          const SizedBox(height: 12),
          Card(
            color: const Color(0xFF151515),
            child: Column(
              children: [
                for (final file in _androidFiles.take(20))
                  ListTile(
                    dense: true,
                    leading: const Icon(Icons.insert_drive_file_outlined),
                    title: Text(
                      p.basename(file),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 18),
        const Text(
          'Xet komutu',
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
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            OutlinedButton.icon(
              onPressed: _copyCommand,
              icon: const Icon(Icons.copy_rounded),
              label: const Text('Komutu Kopyala'),
            ),
            FilledButton.icon(
              onPressed: _running ||
                      !_desktopUploadSupported ||
                      widget.targets.isEmpty
                  ? null
                  : _runUpload,
              icon: _running
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.cloud_done_rounded),
              label: Text(
                _running ? 'İşleniyor' : 'Yükle, Bağla ve Commit Et',
              ),
            ),
          ],
        ),
        if (_log.isNotEmpty) ...[
          const SizedBox(height: 18),
          Container(
            constraints: const BoxConstraints(minHeight: 120, maxHeight: 380),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFF101010),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.white12),
            ),
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: _log.length,
              itemBuilder: (_, index) => SelectableText(
                _log[index],
                style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _TargetDropdown extends StatelessWidget {
  const _TargetDropdown({
    required this.value,
    required this.targets,
    required this.onChanged,
  });

  final String? value;
  final List<CatalogMediaTarget> targets;
  final ValueChanged<String?>? onChanged;

  @override
  Widget build(BuildContext context) {
    return InputDecorator(
      decoration: const InputDecoration(
        labelText: 'Katalog hedefi',
        prefixIcon: Icon(Icons.video_library_outlined),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value,
          isExpanded: true,
          items: [
            for (final target in targets)
              DropdownMenuItem(value: target.key, child: Text(target.label)),
          ],
          onChanged: onChanged,
        ),
      ),
    );
  }
}

class _KindDropdown extends StatelessWidget {
  const _KindDropdown({required this.value, required this.onChanged});

  final MediaAttachmentKind value;
  final ValueChanged<MediaAttachmentKind>? onChanged;

  @override
  Widget build(BuildContext context) {
    return InputDecorator(
      decoration: const InputDecoration(
        labelText: 'Bağlanacak medya',
        prefixIcon: Icon(Icons.layers_outlined),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<MediaAttachmentKind>(
          value: value,
          isExpanded: true,
          items: const [
            DropdownMenuItem(
              value: MediaAttachmentKind.video,
              child: Text('Ana video / MKV / MP4 / HLS'),
            ),
            DropdownMenuItem(
              value: MediaAttachmentKind.audio,
              child: Text('Harici ses / dublaj'),
            ),
            DropdownMenuItem(
              value: MediaAttachmentKind.subtitle,
              child: Text('Harici altyazı'),
            ),
          ],
          onChanged: onChanged == null
              ? null
              : (value) {
                  if (value != null) onChanged!(value);
                },
        ),
      ),
    );
  }
}

class _FileDropdown extends StatelessWidget {
  const _FileDropdown({
    required this.value,
    required this.files,
    required this.onChanged,
  });

  final String? value;
  final List<String> files;
  final ValueChanged<String?>? onChanged;

  @override
  Widget build(BuildContext context) {
    return InputDecorator(
      decoration: InputDecoration(
        labelText: files.isEmpty
            ? 'Uygun dosya bulunamadı'
            : 'Kataloğa bağlanacak dosya',
        prefixIcon: const Icon(Icons.insert_drive_file_outlined),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value,
          isExpanded: true,
          hint: const Text('Dosya seçin'),
          items: [
            for (final file in files)
              DropdownMenuItem(
                value: file,
                child: Text(file, overflow: TextOverflow.ellipsis),
              ),
          ],
          onChanged: files.isEmpty ? null : onChanged,
        ),
      ),
    );
  }
}
