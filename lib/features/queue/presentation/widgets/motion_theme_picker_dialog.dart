import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:file_picker_web/file_picker_web.dart';
import 'package:flutter/material.dart';

import '../../../../core/app_colors.dart';
import '../../../generation/domain/posts_theme_catalog.dart';
import '../../domain/social_post.dart';

/// Diálogo: lista de temas + upload WAV antes de mixar no MP4.
/// Dialog: theme list + WAV upload before muxing onto the MP4.
///
/// Vem pré-selecionado o tema da marca do post (AGC = tema do Angel's Care).
/// Comes pre-selected with the post brand's theme (AGC = Angel's Care theme).
Future<MotionThemeChoice?> showMotionThemePickerDialog(
  BuildContext context, {
  required PostBrand brand,
  bool forAttachedVideo = false,
}) {
  return showDialog<MotionThemeChoice>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => _MotionThemePickerDialog(
      brand: brand,
      forAttachedVideo: forAttachedVideo,
    ),
  );
}

/// Escolha antes de postar: uma trilha, ou seguir sem trilha.
/// Choice before posting: a theme, or continue without one.
class MotionAudioDecision {
  const MotionAudioDecision.theme(this.theme) : keepSilent = false;

  const MotionAudioDecision.silent()
      : theme = null,
        keepSilent = true;

  final MotionThemeChoice? theme;
  final bool keepSilent;
}

/// Sempre antes de programar, publicar ou baixar um MP4 ainda sem trilha.
/// Always before scheduling, publishing, or downloading an MP4 that has no theme yet.
Future<MotionAudioDecision?> showMotionAudioBeforePostDialog(
  BuildContext context, {
  required PostBrand brand,
}) {
  return showDialog<MotionAudioDecision>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => _MotionThemePickerDialog(
      brand: brand,
      forAttachedVideo: true,
      allowKeepSilent: true,
    ),
  );
}

class _MotionThemePickerDialog extends StatefulWidget {
  const _MotionThemePickerDialog({
    required this.brand,
    this.forAttachedVideo = false,
    this.allowKeepSilent = false,
  });

  final PostBrand brand;

  /// True: o MP4 já está no post; o diálogo só escolhe a trilha.
  /// True: the MP4 is already on the post; the dialog only picks the theme.
  final bool forAttachedVideo;

  /// True: mostra “Continuar sem trilha” antes de postar.
  /// True: shows “Continue without theme” before posting.
  final bool allowKeepSilent;

  @override
  State<_MotionThemePickerDialog> createState() =>
      _MotionThemePickerDialogState();
}

class _MotionThemePickerDialogState extends State<_MotionThemePickerDialog> {
  late String _selectedId = PostsThemeCatalog.forBrand(widget.brand).id;
  Uint8List? _customBytes;
  String? _customName;
  String? _error;

  bool get _usingUpload => _customBytes != null && _customBytes!.isNotEmpty;

  Future<void> _pickWav() async {
    setState(() => _error = null);
    final files = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['wav'],
      webOptions: const FilePickerWebOptions(
        cancelUploadOnWindowBlur: false,
      ),
    );
    if (files.isEmpty) return;
    final file = files.first;
    late final Uint8List raw;
    try {
      raw = await file.readAsBytes();
    } catch (e) {
      setState(() => _error = 'Não foi possível ler o WAV: $e');
      return;
    }
    if (raw.isEmpty) {
      setState(() => _error = 'Arquivo WAV vazio.');
      return;
    }
    final name = file.name.trim().isEmpty ? 'tema.wav' : file.name.trim();
    if (!name.toLowerCase().endsWith('.wav')) {
      setState(() => _error = 'Envie um arquivo .wav.');
      return;
    }
    setState(() {
      _customBytes = raw;
      _customName = name;
      _error = null;
    });
  }

  void _clearUpload() {
    setState(() {
      _customBytes = null;
      _customName = null;
      _error = null;
    });
  }

  MotionThemeChoice _choice() {
    if (_usingUpload) {
      return MotionThemeChoice.custom(
        bytes: _customBytes!,
        fileName: _customName ?? 'tema.wav',
      );
    }
    return MotionThemeChoice.builtin(PostsThemeCatalog.byId(_selectedId));
  }

  void _confirm() {
    final choice = _choice();
    if (widget.allowKeepSilent) {
      Navigator.of(context).pop(MotionAudioDecision.theme(choice));
      return;
    }
    Navigator.of(context).pop(choice);
  }

  void _keepSilent() {
    Navigator.of(context).pop(const MotionAudioDecision.silent());
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Tema musical do motion'),
      content: SizedBox(
        width: 420,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              widget.allowKeepSilent
                  ? 'Antes de postar, escolha uma trilha ou continue sem trilha. '
                      'A trilha é colada no vídeo que já está neste post.'
                  : widget.forAttachedVideo
                      ? 'Escolha o tema da lista ou envie um WAV. '
                          'O Publisher cola o áudio no vídeo que já está neste post.'
                      : 'Escolha o tema da lista ou envie um WAV. '
                          'Depois você sobe o MP4 mudo e o Publisher cola o áudio.',
              style: const TextStyle(height: 1.35),
            ),
            const SizedBox(height: 12),
            ...PostsThemeCatalog.builtins.map((o) {
              final selected = !_usingUpload && _selectedId == o.id;
              return ListTile(
                dense: true,
                enabled: !_usingUpload,
                selected: selected,
                selectedTileColor: AppColors.primary.withValues(alpha: 0.12),
                leading: Icon(
                  selected
                      ? Icons.radio_button_checked
                      : Icons.radio_button_off,
                  color: selected ? AppColors.primary : null,
                ),
                title: Text(o.labelPt),
                onTap: _usingUpload
                    ? null
                    : () => setState(() {
                          _selectedId = o.id;
                          _error = null;
                        }),
              );
            }),
            const Divider(height: 24),
            if (_usingUpload) ...[
              ListTile(
                dense: true,
                leading: const Icon(Icons.audio_file, color: AppColors.primary),
                title: Text(
                  _customName ?? 'WAV enviado',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                subtitle: Text(
                  '${(_customBytes!.length / 1024).toStringAsFixed(0)} KB — '
                  'este WAV será mixado no MP4',
                ),
                trailing: IconButton(
                  tooltip: 'Remover WAV',
                  onPressed: _clearUpload,
                  icon: const Icon(Icons.close),
                ),
              ),
            ] else
              OutlinedButton.icon(
                onPressed: _pickWav,
                icon: const Icon(Icons.upload_file),
                label: const Text('Enviar WAV…'),
              ),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(
                _error!,
                style: const TextStyle(color: Color(0xFFC62828)),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        if (widget.allowKeepSilent)
          TextButton(
            onPressed: _keepSilent,
            child: const Text('Continuar sem trilha'),
          ),
        FilledButton(
          onPressed: _confirm,
          child: Text(
            _usingUpload ? 'Usar WAV enviado' : 'Usar tema da lista',
          ),
        ),
      ],
    );
  }
}
