import 'package:flutter/material.dart';

import '../studio_models.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({
    super.key,
    required this.config,
    required this.onSave,
  });

  final StudioConfig config;
  final Future<void> Function(StudioConfig value) onSave;

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  late final TextEditingController _githubOwner;
  late final TextEditingController _githubRepo;
  late final TextEditingController _githubBranch;
  late final TextEditingController _catalogPath;
  late final TextEditingController _githubToken;
  late final TextEditingController _tmdbToken;
  late final TextEditingController _hfRepo;
  late final TextEditingController _hfToken;
  bool saving = false;
  bool showSecrets = false;

  @override
  void initState() {
    super.initState();
    final value = widget.config;
    _githubOwner = TextEditingController(text: value.githubOwner);
    _githubRepo = TextEditingController(text: value.githubRepo);
    _githubBranch = TextEditingController(text: value.githubBranch);
    _catalogPath = TextEditingController(text: value.catalogPath);
    _githubToken = TextEditingController(text: value.githubToken);
    _tmdbToken = TextEditingController(text: value.tmdbReadToken);
    _hfRepo = TextEditingController(text: value.huggingFaceRepoId);
    _hfToken = TextEditingController(text: value.huggingFaceToken);
  }

  @override
  void dispose() {
    _githubOwner.dispose();
    _githubRepo.dispose();
    _githubBranch.dispose();
    _catalogPath.dispose();
    _githubToken.dispose();
    _tmdbToken.dispose();
    _hfRepo.dispose();
    _hfToken.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => saving = true);
    try {
      await widget.onSave(
        StudioConfig(
          githubOwner: _githubOwner.text.trim(),
          githubRepo: _githubRepo.text.trim(),
          githubBranch: _githubBranch.text.trim(),
          catalogPath: _catalogPath.text.trim(),
          githubToken: _githubToken.text.trim(),
          tmdbReadToken: _tmdbToken.text.trim(),
          huggingFaceRepoId: _hfRepo.text.trim(),
          huggingFaceToken: _hfToken.text.trim(),
        ),
      );
    } finally {
      if (mounted) setState(() => saving = false);
    }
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
          'Tokenlar kataloğa veya GitHub kaynak koduna yazılmaz; cihazın güvenli depolamasında tutulur.',
          style: TextStyle(color: Colors.white60, height: 1.4),
        ),
        const SizedBox(height: 18),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Tokenları göster'),
          value: showSecrets,
          onChanged: (value) => setState(() => showSecrets = value),
        ),
        _field(_githubOwner, 'GitHub sahibi', Icons.person_outline),
        _field(_githubRepo, 'GitHub repo', Icons.folder_outlined),
        _field(_githubBranch, 'GitHub branch', Icons.account_tree_outlined),
        _field(_catalogPath, 'Katalog yolu', Icons.data_object_rounded),
        _field(
          _githubToken,
          'GitHub fine-grained token',
          Icons.key_rounded,
          secret: true,
        ),
        _field(
          _tmdbToken,
          'TMDB Read Access Token',
          Icons.movie_filter_outlined,
          secret: true,
        ),
        _field(_hfRepo, 'Hugging Face dataset ID', Icons.cloud_outlined),
        _field(
          _hfToken,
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
        obscureText: secret && !showSecrets,
        enableSuggestions: !secret,
        autocorrect: false,
        decoration: InputDecoration(labelText: label, prefixIcon: Icon(icon)),
      ),
    );
  }
}
