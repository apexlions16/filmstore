import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;

import '../studio_models.dart';

class UploadPlannerPage extends StatefulWidget {
  const UploadPlannerPage({super.key, required this.config});

  final StudioConfig config;

  @override
  State<UploadPlannerPage> createState() => _UploadPlannerPageState();
}

class _UploadPlannerPageState extends State<UploadPlannerPage> {
  final TextEditingController _remote =
      TextEditingController(text: 'media/title-id');
  String? _localPath;
  List<String> _androidFiles = const [];
  final List<String> _log = [];
  bool _running = false;

  bool get _desktopUploadSupported => Platform.isWindows;

  @override
  void dispose() {
    _remote.dispose();
    super.dispose();
  }

  Future<void> _pick() async {
    if (_desktopUploadSupported) {
      final path = await FilePicker.platform.getDirectoryPath(
        dialogTitle: 'Yüklenecek medya klasörünü seçin',
      );
      if (path != null && mounted) {
        setState(() {
          _localPath = path;
          _androidFiles = const [];
          _log.clear();
        });
      }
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
        'ts',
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
        'jpg',
        'jpeg',
        'png',
        'webp',
      ],
    );
    if (result != null && mounted) {
      setState(() {
        _androidFiles = result.paths.whereType<String>().toList();
        _localPath = null;
      });
    }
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
    if (!_desktopUploadSupported) {
      _append('Büyük Xet yüklemesi yalnızca Windows Studio’da çalışır.');
      return;
    }
    if (_localPath == null || _localPath!.isEmpty) {
      _append('Önce bir klasör seçin.');
      return;
    }
    if (widget.config.huggingFaceRepoId.isEmpty ||
        widget.config.huggingFaceToken.isEmpty) {
      _append('Ayarlar bölümünde Hugging Face dataset ID ve write token gerekli.');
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
    _append('Yükleme başlatılıyor: ${widget.config.huggingFaceRepoId}/$_remotePath');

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
      Process process;
      try {
        process = await Process.start(
          'python',
          args,
          runInShell: true,
          environment: {
            ...Platform.environment,
            'HF_TOKEN': widget.config.huggingFaceToken,
          },
        );
      } on ProcessException {
        process = await Process.start(
          'py',
          ['-3', ...args],
          runInShell: true,
          environment: {
            ...Platform.environment,
            'HF_TOKEN': widget.config.huggingFaceToken,
          },
        );
      }

      final subscriptions = <StreamSubscription<String>>[
        process.stdout
            .transform(utf8.decoder)
            .transform(const LineSplitter())
            .listen(_append),
        process.stderr
            .transform(utf8.decoder)
            .transform(const LineSplitter())
            .listen((line) => _append('HATA: $line')),
      ];
      final exitCode = await process.exitCode;
      await Future.wait(subscriptions.map((subscription) => subscription.cancel()));
      _append(
        exitCode == 0
            ? 'Yükleme tamamlandı. Yukarıdaki resolve URL’sini kataloğa ekleyin.'
            : 'Yükleyici $exitCode koduyla kapandı.',
      );
    } catch (error) {
      _append('Yükleme başlatılamadı: $error');
      _append('Python ve huggingface_hub kurulumunu kontrol edin.');
    } finally {
      if (mounted) setState(() => _running = false);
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

  void _append(String line) {
    if (!mounted) return;
    setState(() => _log.add(line));
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(18),
      children: [
        const Text(
          'Hugging Face Medya Yükleme',
          style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900),
        ),
        const SizedBox(height: 8),
        Text(
          _desktopUploadSupported
              ? 'Klasörü seçin; Studio resmi huggingface_hub + Xet yükleyicisini çalıştırır.'
              : 'Android Studio metadata ve katalog yönetimini yapar. Büyük medya yüklemesi Windows Studio üzerinden yürütülür.',
          style: const TextStyle(color: Colors.white60, height: 1.4),
        ),
        const SizedBox(height: 20),
        TextField(
          controller: _remote,
          enabled: !_running,
          decoration: const InputDecoration(
            labelText: 'Hugging Face hedef klasörü',
            hintText: 'media/film-id',
            prefixIcon: Icon(Icons.folder_copy_outlined),
          ),
        ),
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
            subtitle: Text(_localPath!),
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
          'Komut',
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
              onPressed: _running || !_desktopUploadSupported ? null : _runUpload,
              icon: _running
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.cloud_upload_rounded),
              label: Text(_running ? 'Yükleniyor' : 'Şimdi Yükle'),
            ),
          ],
        ),
        if (_log.isNotEmpty) ...[
          const SizedBox(height: 18),
          Container(
            constraints: const BoxConstraints(minHeight: 120, maxHeight: 360),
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
}
