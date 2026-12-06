import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:file_picker_web/file_picker_web.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/app_colors.dart';
import '../../generation/data/generation_service.dart';
import '../../generation/data/media_upload_service.dart';
import '../../generation/domain/creative_director.dart';
import '../../generation/domain/imagineart_router.dart';
import '../../settings/data/publisher_settings_service.dart';
import '../data/editorial_strategy_service.dart';
import '../domain/art_engine.dart';
import '../domain/creative_brief.dart';
import '../domain/fixed_weekly_grid.dart';
import '../domain/posting_schedule_policy.dart';
import '../domain/social_post.dart';
import 'widgets/didactic_help.dart';

/// Solicitar post no modo “sistema decide → humano valida/ajusta/veta”.
/// Request post in “system decides → human validates/adjusts/vetoes” mode.
class RequestPostPage extends StatefulWidget {
  const RequestPostPage({
    super.key,
    this.initialBrandId,
    this.initialFormatId,
    this.suggestedDay,
    this.lockedTime,
    this.avulso = false,
  });

  /// Marca vinda da grade macro (`?brand=`).
  /// Brand from the macro grid (`?brand=`).
  final String? initialBrandId;

  /// Formato travado pela grade DVI (`?format=`).
  /// Format locked by the DVI grid (`?format=`).
  final String? initialFormatId;

  /// Dia travado `yyyy-MM-dd`.
  /// Locked day `yyyy-MM-dd`.
  final String? suggestedDay;

  /// Horário travado `HH:mm` (Feed 11:30 / Reels 19:00).
  /// Locked time `HH:mm` (Feed 11:30 / Reels 19:00).
  final String? lockedTime;

  /// Post fora da grade semanal (marca/formato livres).
  /// Off-grid one-off post (free brand/format).
  final bool avulso;

  @override
  State<RequestPostPage> createState() => _RequestPostPageState();
}

class _RequestPostPageState extends State<RequestPostPage> {
  static const _director = CreativeDirector();

  late PostBrand _brand;
  PostFormat? _lockedFormat;

  /// Formato escolhido no modo avulso (null = estratégia sugere).
  /// Format chosen in one-off mode (null = strategy suggests).
  PostFormat? _avulsoFormat;
  final _userNote = TextEditingController();
  final _objective = TextEditingController();
  final _scene = TextEditingController();
  final _hook = TextEditingController();
  final _support = TextEditingController();
  final _musicMood = TextEditingController();
  final _narration = TextEditingController();
  final _avoid = TextEditingController();

  CreativeProposal? _proposal;
  bool _showAdjust = false;
  bool _aiMode = true;
  bool _busy = false;
  bool _busyPropose = false;
  String? _error;
  PlatformFile? _picked;
  Uint8List? _pickedPreviewBytes;
  String? _pickedSizeText;

  /// Upload concluído com sucesso (antes de abrir o post).
  /// Upload finished successfully (before opening the post).
  bool _uploadSucceeded = false;
  String? _uploadedPostId;
  String? _uploadedFileName;

  // Overrides opcionais (veto pontual).
  // Optional overrides (point veto).
  PieceKind? _overridePiece;
  bool? _overrideAnjelino;
  bool? _overrideAvatar;
  AudioPlan? _overrideAudio;
  VoiceCast? _overrideVoiceCast;
  PieceAudience? _overrideAudience;
  VideoDurationPreset? _overrideDuration;
  MotionStyle? _overrideMotionStyle;

  @override
  void initState() {
    super.initState();
    _brand = widget.initialBrandId != null
        ? PostBrand.fromId(widget.initialBrandId!)
        : PostBrand.gadgetApps;
    // Slot da grade trava formato; avulso deixa livre.
    // Grid slot locks format; one-off stays free.
    if (!widget.avulso && (widget.initialFormatId ?? '').trim().isNotEmpty) {
      _lockedFormat = PostFormat.fromId(widget.initialFormatId!);
    }
    if (widget.avulso && (widget.initialFormatId ?? '').trim().isNotEmpty) {
      _avulsoFormat = PostFormat.fromId(widget.initialFormatId!);
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // Avulso: se a marca padrão estiver pausada, cai na primeira ativa.
      // One-off: if default brand is paused, fall back to first enabled.
      if (widget.avulso && mounted) {
        final settings = context.read<PublisherSettingsService>();
        final active = settings.settings.enabledBrands;
        if (active.isNotEmpty && !settings.isBrandEnabled(_brand)) {
          setState(() => _brand = active.first);
        }
      }
      _rebuildProposal();
    });
  }

  bool get _isAvulso => widget.avulso || _lockedFormat == null;

  /// Slot da grade com dia/horário já passado.
  /// Grid slot whose day/time is already in the past.
  bool get _isPastGridSlot {
    if (_isAvulso) return false;
    return FixedWeeklyGrid.isPastGridDayAndTime(
      dayKey: widget.suggestedDay,
      timeLabel: widget.lockedTime,
    );
  }

  @override
  void dispose() {
    _userNote.dispose();
    _objective.dispose();
    _scene.dispose();
    _hook.dispose();
    _support.dispose();
    _musicMood.dispose();
    _narration.dispose();
    _avoid.dispose();
    super.dispose();
  }

  void _applyProposalToFields(CreativeProposal p) {
    _objective.text = p.brief.objective;
    _scene.text = p.brief.scene;
    _hook.text = p.brief.hookOnArt;
    _support.text = p.brief.supportOnArt;
    _musicMood.text = p.brief.musicMood;
    _narration.text = p.brief.narrationScript;
    _avoid.text = p.brief.avoidNotes;
    _overridePiece = null;
    _overrideAnjelino = null;
    _overrideAvatar = null;
    _overrideAudio = null;
    _overrideVoiceCast = null;
    _overrideAudience = null;
    _overrideDuration = null;
    _overrideMotionStyle = null;
  }

  Future<void> _rebuildProposal() async {
    setState(() {
      _busyPropose = true;
      _error = null;
    });
    try {
      // Grade trava formato; avulso usa escolha manual ou sugestão da estratégia.
      // Grid locks format; one-off uses manual choice or strategy suggestion.
      PostFormat format = _lockedFormat ?? _avulsoFormat ?? PostFormat.feed;
      if (_lockedFormat == null && _avulsoFormat == null) {
        try {
          final strategy = context.read<EditorialStrategyService>();
          format = (await strategy.decideFor(_brand)).format;
        } catch (_) {
          format = PostFormat.feed;
        }
      }
      if (!mounted) return;
      final gridDay = FixedWeeklyGrid.tryParseDayKey(widget.suggestedDay);
      final channels = _isAvulso
          ? PostingSchedulePolicy.defaultChannels
          : FixedWeeklyGrid.channelsForGridSlot(
              brand: _brand,
              format: format,
              day: gridDay,
            );
      final proposal = _director.propose(
        brand: _brand,
        format: format,
        userNote: _userNote.text,
        channels: channels,
        // Grade: mix uniforme de avatar/áudio/narrativa na semana.
        // Grid: uniform avatar/audio/narration mix across the week.
        gridDay: gridDay,
        gridTime: widget.lockedTime,
      );
      setState(() {
        _proposal = proposal;
        _applyProposalToFields(proposal);
      });
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _busyPropose = false);
    }
  }

  CreativeBrief _briefFromFields(CreativeProposal base) {
    final b = base.brief;
    final audio = _overrideAudio ?? b.audioPlan;
    final talking = _overrideAvatar ?? b.useTalkingAvatar;
    final mascot = _overrideAnjelino ?? b.useAnjelino;
    final duration = _overrideDuration ?? b.videoDuration;
    // Narração exigida + campo vazio → usa padrão da marca (some o bloqueio).
    // Narration required + empty field → brand default (clears the blocker).
    var narration = _narration.text.trim();
    final needsNarration =
        audio.needsNarration || (talking && !audio.needsNarration);
    if (needsNarration && narration.length < 20) {
      narration = ImagineArtRouter.defaultNarrationScript(_brand);
    }
    final resolvedAudio = talking && !audio.needsNarration
        ? (audio.needsMusic
            ? AudioPlan.musicAndNarration
            : AudioPlan.narrationOnly)
        : audio;
    // Auto: sugerir quem fala; override manual só se o operador escolheu.
    // Auto: suggest who speaks; manual override only if the operator chose.
    final voiceCast = _overrideVoiceCast ??
        VoiceCast.suggest(
          brand: _brand,
          officialMascotOn: mascot,
          audioPlan: resolvedAudio,
          duration: duration,
        );
    // Reels da grade = sempre motion; Feed/Stories = proposta do diretor (ou override).
    // Grid Reels = always motion; Feed/Stories = director proposal (or override).
    final pieceKind = _overridePiece ??
        ( (!_isAvulso && base.format == PostFormat.reels)
            ? PieceKind.motionVideo
            : b.pieceKind);
    return CreativeBrief(
      pieceKind: pieceKind,
      useAnjelino: mascot,
      useTalkingAvatar: talking,
      audioPlan: resolvedAudio,
      voiceCast: voiceCast,
      audience: _overrideAudience ?? b.audience,
      objective: _objective.text,
      scene: _scene.text,
      hookOnArt: _hook.text,
      supportOnArt: _support.text,
      musicMood: _musicMood.text,
      narrationScript: narration,
      avoidNotes: _avoid.text,
      videoDuration: duration,
      motionStyle: _overrideMotionStyle ?? b.motionStyle,
    ).normalizedFor(_brand);
  }

  Future<void> _pasteCursorProposal() async {
    try {
      final data = await Clipboard.getData(Clipboard.kTextPlain);
      final raw = data?.text?.trim() ?? '';
      if (raw.isEmpty) {
        throw StateError('Clipboard vazio. Copie o JSON da proposta do Cursor.');
      }
      final map = jsonDecode(raw);
      if (map is! Map) {
        throw StateError('JSON inválido.');
      }
      final proposal = CreativeProposal.fromCursorJson(
        Map<String, dynamic>.from(map),
      );
      setState(() {
        _brand = proposal.brand;
        _proposal = proposal;
        _aiMode = true;
        _applyProposalToFields(proposal);
        _showAdjust = true;
        _error = null;
      });
    } catch (e) {
      setState(() => _error = e.toString());
    }
  }

  Future<void> _submit() async {
    final proposal = _proposal;
    if (proposal == null) {
      setState(() => _error = 'Aguarde a proposta automática.');
      return;
    }
    if (_isPastGridSlot) {
      setState(() {
        _error =
            'Horário passado: não é permitido gerar material para este slot da grade. '
            'Volte à agenda e escolha um horário ainda futuro.';
      });
      return;
    }
    setState(() {
      _error = null;
      _busy = true;
    });
    try {
      final brief = _briefFromFields(proposal);
      final gen = context.read<GenerationService>();
      late final String id;

      final gridAt = _isAvulso
          ? null
          : FixedWeeklyGrid.tryParseGridScheduleAt(
              dayKey: widget.suggestedDay,
              timeLabel: widget.lockedTime,
            );
      if (_aiMode) {
        final note = _userNote.text.trim();
        final briefing = note.isEmpty
            ? '${_isAvulso ? 'Post avulso' : 'Proposta automática'} '
                'Cursor/Publisher · ${proposal.format.label}'
            : '${_isAvulso ? '[avulso] ' : ''}$note';
        id = await gen.requestAiGeneration(
          brand: proposal.brand,
          format: proposal.format,
          channels: proposal.channels,
          briefing: briefing,
          creativeBrief: brief,
          // Motor escolhido só no detalhe (seletor único).
          // Art engine is chosen only on the detail page (single selector).
          artEngine: ArtEngine.imagineArt,
          fromWeeklyGrid: !_isAvulso,
          gridScheduleAt: gridAt,
        );
      } else {
        if (_picked == null) {
          throw ArgumentError('Selecione um arquivo de arte para upload.');
        }
        final bytes = await _picked!.readAsBytes();
        if (!mounted) return;
        String mediaUrl;
        try {
          final upload = context.read<MediaUploadService>();
          mediaUrl = await upload.uploadBytes(
            bytes: bytes,
            fileName: _picked!.name,
            contentType: _picked!.extension == 'png'
                ? 'image/png'
                : _picked!.extension == 'jpg' || _picked!.extension == 'jpeg'
                    ? 'image/jpeg'
                    : 'application/octet-stream',
          );
        } catch (_) {
          final mime = _picked!.extension == 'png'
              ? 'image/png'
              : _picked!.extension == 'jpg' || _picked!.extension == 'jpeg'
                  ? 'image/jpeg'
                  : 'application/octet-stream';
          if (bytes.lengthInBytes > 1_500_000) {
            throw StateError(
              'Firebase Storage ainda não está ativo. Use imagem menor ou modo IA.',
            );
          }
          mediaUrl = 'data:$mime;base64,${base64Encode(bytes)}';
        }
        id = await gen.requestUploadWithSuggestedCaption(
          brand: proposal.brand,
          format: proposal.format,
          channels: proposal.channels,
          briefing: _userNote.text,
          creativeBrief: brief,
          mediaUrl: mediaUrl,
          fromWeeklyGrid: !_isAvulso,
          gridScheduleAt: gridAt,
        );
        if (!mounted) return;
        // Para no formulário com confirmação visual clara do upload.
        // Stop on the form with a clear visual upload confirmation.
        setState(() {
          _uploadSucceeded = true;
          _uploadedPostId = id;
          _uploadedFileName = _picked?.name;
          _busy = false;
        });
        return;
      }
      if (!mounted) return;
      context.go('/post/$id');
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted && !_uploadSucceeded) setState(() => _busy = false);
    }
  }

  Future<void> _pickFile() async {
    setState(() => _error = null);
    // 1) Sem FileType.custom+extensions (no Windows some só .png / cancela).
    // 2) cancelUploadOnWindowBlur:false — senão o diálogo cancela no blur.
    // 1) No FileType.custom+extensions (Windows shows only .png / cancels).
    // 2) cancelUploadOnWindowBlur:false — otherwise the dialog cancels on blur.
    final files = await FilePicker.pickFiles(
      type: FileType.media,
      webOptions: const FilePickerWebOptions(
        cancelUploadOnWindowBlur: false,
      ),
    );
    if (files.isEmpty) {
      if (!mounted) return;
      setState(() {
        _error =
            'Nenhum arquivo ficou selecionado. Abra de novo, escolha a mídia '
            'e confirme com Abrir.';
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Seleção cancelada ou vazia — tente Escolher arquivo de novo.'),
        ),
      );
      return;
    }
    final file = files.first;
    final ext = (file.extension ?? '').toLowerCase();
    const ok = {'png', 'jpg', 'jpeg', 'webp', 'mp4', 'mov', 'webm'};
    if (ext.isNotEmpty && !ok.contains(ext)) {
      if (!mounted) return;
      setState(() {
        _error =
            'Formato .$ext não suportado. Use png, jpg, webp, mp4 ou mov.';
        _picked = null;
        _pickedPreviewBytes = null;
        _pickedSizeText = null;
      });
      return;
    }

    Uint8List? preview;
    var sizeLabel = '';
    try {
      final len = file.lengthSync() ?? await file.length();
      if (len != null) {
        if (len < 1024) {
          sizeLabel = '$len B';
        } else if (len < 1024 * 1024) {
          sizeLabel = '${(len / 1024).toStringAsFixed(0)} KB';
        } else {
          sizeLabel = '${(len / (1024 * 1024)).toStringAsFixed(1)} MB';
        }
      }
      if (ext == 'png' ||
          ext == 'jpg' ||
          ext == 'jpeg' ||
          ext == 'webp' ||
          ext.isEmpty) {
        preview = await file.readAsBytes();
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = 'Não foi possível ler o arquivo: $e');
      return;
    }
    if (!mounted) return;
    setState(() {
      _picked = file;
      _pickedPreviewBytes = preview;
      _pickedSizeText = sizeLabel.isEmpty ? null : sizeLabel;
      _error = null;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Arquivo pronto: ${file.name}. Agora clique em Enviar upload.'),
      ),
    );
  }

  Widget _brandHeader(PostBrand brand) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.primary, width: 2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'MARCA EM TRABALHO',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.6,
              color: AppColors.text.withValues(alpha: 0.7),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            brand.label,
            style: const TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w900,
              height: 1.1,
              color: AppColors.text,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final proposal = _proposal;
    final liveBrief =
        proposal == null ? null : _briefFromFields(proposal);
    final livePlan = proposal == null || liveBrief == null
        ? null
        : _director.router.decide(
            brand: _brand,
            format: proposal.format,
            creativeBrief: liveBrief,
          );

    return Scaffold(
      appBar: AppBar(
        title: Text(_isAvulso ? 'Post avulso' : 'Solicitar post (grade)'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.go('/'),
        ),
        actions: [
          TextButton(
            onPressed: _busy || _busyPropose ? null : _pasteCursorProposal,
            child: const Text('Colar proposta Cursor'),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              _brandHeader(_brand),
              const SizedBox(height: 12),
              TipBanner(
                text: _isPastGridSlot
                    ? 'Horário passado: geração bloqueada neste slot. '
                        'Volte à agenda e use um horário ainda futuro.'
                    : _isAvulso
                        ? 'Post avulso: fora da grade semanal. Marca e formato livres; '
                            'agendamento você define na aprovação. '
                            'Regra de ouro: não misturar identidade AC/GAT/DS.'
                        : 'Slot da grade: marca/formato/horário travados. '
                            'Regra de ouro: identidade da marca em toda geração.',
              ),
              const SizedBox(height: 10),
              DidacticHelp(
                initiallyExpanded: true,
                title: _isAvulso ? 'Post avulso — seu papel' : 'Seu papel nesta tela',
                body: _isAvulso
                    ? '1) Escolha marca e formato (Feed / Reels / Stories).\n'
                        '2) Opcional: recado do que comunicar.\n'
                        '3) Valide a proposta (mascote, áudio, pipeline).\n'
                        '4) “Montar legenda e prompt” — sem gastar crédito de arte ainda.\n'
                        '5) No detalhe: still → arte final → aprovar/agendar quando quiser.'
                    : '1) Marca/formato já vêm do slot da grade.\n'
                        '2) Opcional: um recado curto do que quer comunicar.\n'
                        '3) Leia a proposta e ajuste se precisar.\n'
                        '4) “Montar legenda e prompt” — ainda sem gastar crédito de arte.',
              ),
              const SizedBox(height: 12),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        _isAvulso ? '1) Marca e formato' : '1) Marca',
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Builder(
                        builder: (context) {
                          final active = context
                              .watch<PublisherSettingsService>()
                              .settings
                              .enabledBrands;
                          final brandChoices = _lockedFormat != null
                              ? PostBrand.values
                              : (active.isEmpty ? PostBrand.values : active);
                          final value = brandChoices.contains(_brand)
                              ? _brand
                              : brandChoices.first;
                          return DropdownButtonFormField<PostBrand>(
                            // ignore: deprecated_member_use
                            value: value,
                            decoration: InputDecoration(
                              labelText: _lockedFormat != null
                                  ? 'Marca (travada pela grade)'
                                  : 'Marca',
                            ),
                            items: [
                              for (final b in brandChoices)
                                DropdownMenuItem(
                                  value: b,
                                  child: Text(b.label),
                                ),
                            ],
                            // Slot da grade: marca fica engessada junto com o formato.
                            // Grid slot: brand stays locked with the format.
                            onChanged: _lockedFormat != null
                                ? null
                                : (v) {
                                    if (v == null) return;
                                    setState(() {
                                      _brand = v;
                                      _avulsoFormat = null;
                                    });
                                    _rebuildProposal();
                                  },
                          );
                        },
                      ),
                      if (_isAvulso) ...[
                        const SizedBox(height: 12),
                        DropdownButtonFormField<PostFormat>(
                          // ignore: deprecated_member_use
                          value: _avulsoFormat ??
                              _proposal?.format ??
                              PostFormat.feed,
                          decoration: const InputDecoration(
                            labelText: 'Formato (avulso)',
                          ),
                          items: [
                            for (final f in PostFormat.values)
                              DropdownMenuItem(
                                value: f,
                                child: Text(f.label),
                              ),
                          ],
                          onChanged: (v) {
                            if (v == null) return;
                            setState(() => _avulsoFormat = v);
                            _rebuildProposal();
                          },
                        ),
                        const SizedBox(height: 10),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppColors.pageBg,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: const Text(
                            'Avulso: não ocupa slot da grade engessada. '
                            'Use para campanha, urgente ou conteúdo fora do calendário.',
                            style: TextStyle(
                              fontSize: 13,
                              height: 1.35,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                      if (_lockedFormat != null) ...[
                        const SizedBox(height: 10),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppColors.pageBg,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Text(
                            'Geração do slot DVI: ${_lockedFormat!.label}'
                            '${(widget.suggestedDay ?? '').isNotEmpty ? ' · ${widget.suggestedDay}' : ''}'
                            '${(widget.lockedTime ?? '').isNotEmpty ? ' · ${widget.lockedTime}' : ''}. '
                            'Marca/formato/horário travados — só completar o brief e gerar.',
                            style: const TextStyle(
                              fontSize: 13,
                              height: 1.35,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 16),
                      Text(
                        _isAvulso
                            ? '2) Recado opcional'
                            : '2) Recado opcional (o sistema completa o resto)',
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: _userNote,
                        maxLines: 2,
                        decoration: InputDecoration(
                          labelText: 'O que esta peça precisa comunicar?',
                          hintText: _isAvulso
                              ? 'Ex.: campanha pontual / urgência / fora do calendário'
                              : 'Ex.: reforçar lançamento sem falar de preço',
                          alignLabelWithHint: true,
                        ),
                        onChanged: (_) {},
                      ),
                      const SizedBox(height: 8),
                      OutlinedButton.icon(
                        onPressed:
                            _busyPropose || _busy ? null : _rebuildProposal,
                        icon: _busyPropose
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child:
                                    CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.refresh),
                        label: const Text('Gerar / atualizar proposta'),
                      ),
                      if (proposal != null) ...[
                        const SizedBox(height: 20),
                        const Text(
                          '3) Proposta do sistema (valide)',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppColors.muted.withValues(alpha: 0.45),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${proposal.brand.label} · ${proposal.format.label} · '
                                '${proposal.channels.map((c) => c.label).join(', ')}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Peça: ${liveBrief?.pieceKind.label ?? proposal.brief.pieceKind.label}\n'
                                '${CreativeBrief.officialMascotLabelPt(_brand)}: ${(liveBrief?.useAnjelino ?? proposal.brief.useAnjelino) ? 'sim' : 'não'}\n'
                                'Avatar falante: ${(liveBrief?.useTalkingAvatar ?? false) ? 'sim — ele fala o roteiro' : 'não'}\n'
                                'Áudio: ${(liveBrief ?? proposal.brief).audioSummaryPt}\n'
                                'Quem fala: ${(liveBrief ?? proposal.brief).whoSpeaksSummaryPt}\n'
                                'Público: ${liveBrief?.audience.label ?? proposal.brief.audience.label}',
                                style: const TextStyle(height: 1.4),
                              ),
                              if (livePlan != null) ...[
                                const SizedBox(height: 8),
                                Text(
                                  'ImagineArt (${livePlan.confidence.labelPt}): ${livePlan.summaryPt}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                    height: 1.35,
                                  ),
                                ),
                                Text(
                                  livePlan.toolsLine,
                                  style: const TextStyle(height: 1.35),
                                ),
                                if (livePlan.blockersPt.isNotEmpty)
                                  Text(
                                    'Bloqueios:\n${livePlan.blockersPt.map((e) => '• $e').join('\n')}',
                                    style: const TextStyle(
                                      color: AppColors.exception,
                                      fontWeight: FontWeight.w600,
                                      height: 1.35,
                                    ),
                                  ),
                              ],
                              const SizedBox(height: 8),
                              for (final n in proposal.decisionNotesPt)
                                Text('· $n',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      height: 1.35,
                                    )),
                            ],
                          ),
                        ),
                        const SizedBox(height: 8),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Ajustar / vetar detalhes'),
                          subtitle: const Text(
                            'Abra só se quiser mudar a proposta. Senão, valide e siga.',
                          ),
                          value: _showAdjust,
                          onChanged: (v) => setState(() => _showAdjust = v),
                        ),
                        if (_showAdjust) ...[
                          const SizedBox(height: 8),
                          if (_isAvulso)
                            DropdownButtonFormField<PieceKind>(
                              // ignore: deprecated_member_use
                              value: liveBrief?.pieceKind,
                              decoration: const InputDecoration(
                                labelText: 'Tipo de peça',
                              ),
                              items: [
                                for (final k in PieceKind.values)
                                  DropdownMenuItem(
                                    value: k,
                                    child: Text(k.label),
                                  ),
                              ],
                              onChanged: (v) =>
                                  setState(() => _overridePiece = v),
                            )
                          else
                            InputDecorator(
                              decoration: const InputDecoration(
                                labelText: 'Tipo de peça (grade)',
                              ),
                              child: Text(
                                '${(liveBrief?.pieceKind ?? proposal.brief.pieceKind).label}'
                                ' — Feed/Stories=STILL · Reels/YouTube=MOTION',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          if ((liveBrief?.pieceKind ??
                                  PieceKind.staticImage) ==
                              PieceKind.motionVideo) ...[
                            const SizedBox(height: 8),
                            DropdownButtonFormField<VideoDurationPreset>(
                              // ignore: deprecated_member_use
                              value: liveBrief?.videoDuration ??
                                  VideoDurationPreset.s5,
                              decoration: const InputDecoration(
                                labelText: 'Duração do vídeo',
                              ),
                              items: [
                                for (final d in VideoDurationPreset.values)
                                  DropdownMenuItem(
                                    value: d,
                                    child: Text(d.label),
                                  ),
                              ],
                              onChanged: (v) =>
                                  setState(() => _overrideDuration = v),
                            ),
                            const SizedBox(height: 8),
                            DropdownButtonFormField<MotionStyle>(
                              // ignore: deprecated_member_use
                              value:
                                  liveBrief?.motionStyle ?? MotionStyle.fullScene,
                              decoration: const InputDecoration(
                                labelText: 'Estilo de motion',
                              ),
                              items: [
                                for (final m in MotionStyle.values)
                                  DropdownMenuItem(
                                    value: m,
                                    child: Text(m.label),
                                  ),
                              ],
                              onChanged: (v) =>
                                  setState(() => _overrideMotionStyle = v),
                            ),
                          ],
                          const SizedBox(height: 8),
                          DropdownButtonFormField<PieceAudience>(
                            // ignore: deprecated_member_use
                            value: liveBrief?.audience,
                            decoration:
                                const InputDecoration(labelText: 'Público'),
                            items: [
                              for (final a in PieceAudience.forBrand(_brand))
                                DropdownMenuItem(
                                  value: a,
                                  child: Text(a.label),
                                ),
                            ],
                            onChanged: (v) =>
                                setState(() => _overrideAudience = v),
                          ),
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(
                              CreativeBrief.officialMascotLabelPt(_brand),
                            ),
                            subtitle: CreativeBrief.officialMascotAllowed(
                                    _brand)
                                ? Text(
                                    _brand == PostBrand.angelsCare
                                        ? 'Mascote oficial AC (Lino)'
                                        : 'Mascote oficial Gadget Apps',
                                  )
                                : const Text('Indisponível nesta marca'),
                            value: liveBrief?.useAnjelino ?? false,
                            onChanged:
                                CreativeBrief.officialMascotAllowed(_brand)
                                    ? (v) => setState(() {
                                          _overrideAnjelino = v;
                                          // Sem veto manual: auto recalcula quem fala.
                                          // Without manual veto: auto recalculates who speaks.
                                          if (_overrideVoiceCast == null) {
                                            return;
                                          }
                                          if (!v &&
                                              _overrideVoiceCast!
                                                  .usesMascotVoice) {
                                            _overrideVoiceCast =
                                                VoiceCast.narratorOnly;
                                          }
                                        })
                                    : null,
                          ),
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: const Text('Avatar falante'),
                            subtitle: const Text(
                              'Só se quiser voz falada. Reels padrão = só música.',
                            ),
                            value: liveBrief?.useTalkingAvatar ?? false,
                            onChanged: (v) {
                              setState(() {
                                _overrideAvatar = v;
                                if (v) {
                                  // Liga narração e preenche roteiro se estiver vazio.
                                  // Turns narration on and fills script if empty.
                                  _overrideAudio =
                                      (_overrideAudio ??
                                              liveBrief?.audioPlan ??
                                              AudioPlan.musicOnly)
                                          .needsMusic
                                      ? AudioPlan.musicAndNarration
                                      : AudioPlan.narrationOnly;
                                  if (_narration.text.trim().length < 20) {
                                    _narration.text =
                                        ImagineArtRouter.defaultNarrationScript(
                                      _brand,
                                    );
                                  }
                                }
                              });
                            },
                          ),
                          DropdownButtonFormField<AudioPlan>(
                            // ignore: deprecated_member_use
                            value: liveBrief?.audioPlan,
                            decoration:
                                const InputDecoration(labelText: 'Áudio'),
                            items: [
                              for (final a in AudioPlan.values)
                                DropdownMenuItem(
                                  value: a,
                                  child: Text(a.label),
                                ),
                            ],
                            onChanged: (v) {
                              if (v == null) return;
                              setState(() {
                                _overrideAudio = v;
                                if (v.needsNarration &&
                                    _narration.text.trim().length < 20) {
                                  _narration.text =
                                      ImagineArtRouter.defaultNarrationScript(
                                    _brand,
                                  );
                                }
                                if (!v.needsNarration) {
                                  _overrideAvatar = false;
                                  _overrideVoiceCast = null;
                                }
                              });
                            },
                          ),
                          if ((liveBrief?.audioPlan.needsNarration) ??
                              false) ...[
                            const SizedBox(height: 8),
                            // Avatar ON: cast “narrador” é só estilo de voz — não listar como falante separado.
                            // Avatar ON: “narrator” cast is voice style only — do not list as a separate speaker.
                            if ((liveBrief?.useTalkingAvatar ?? false) &&
                                !(liveBrief?.useAnjelino ?? false))
                              const InputDecorator(
                                decoration: InputDecoration(
                                  labelText: 'Quem fala',
                                  border: OutlineInputBorder(),
                                ),
                                child: Text(
                                  'Avatar fala o roteiro (sem narrador separado)',
                                  style: TextStyle(height: 1.35),
                                ),
                              )
                            else
                              DropdownButtonFormField<VoiceCast>(
                                // ignore: deprecated_member_use
                                value: liveBrief?.voiceCast,
                                decoration: const InputDecoration(
                                  labelText: 'Quem fala',
                                  helperText:
                                      'Auto por padrão; narrador sempre masculino',
                                ),
                                items: [
                                  for (final v in VoiceCast.values)
                                    if (!v.usesMascotVoice ||
                                        ((liveBrief?.useAnjelino ?? false) &&
                                            CreativeBrief.officialMascotAllowed(
                                              _brand,
                                            )))
                                      DropdownMenuItem(
                                        value: v,
                                        child: Text(v.label),
                                      ),
                                ],
                                onChanged: (v) {
                                  if (v == null) return;
                                  setState(() => _overrideVoiceCast = v);
                                },
                              ),
                          ],
                          const SizedBox(height: 8),
                          TextField(
                            controller: _objective,
                            maxLines: 2,
                            decoration: const InputDecoration(
                              labelText: 'Objetivo',
                              alignLabelWithHint: true,
                            ),
                          ),
                          const SizedBox(height: 8),
                          TextField(
                            controller: _scene,
                            maxLines: 4,
                            decoration: const InputDecoration(
                              labelText: 'Cena',
                              alignLabelWithHint: true,
                            ),
                          ),
                          const SizedBox(height: 8),
                          TextField(
                            controller: _hook,
                            decoration:
                                const InputDecoration(labelText: 'Gancho'),
                          ),
                          const SizedBox(height: 8),
                          TextField(
                            controller: _support,
                            maxLines: 2,
                            decoration: const InputDecoration(
                              labelText: 'Apoio na arte',
                              alignLabelWithHint: true,
                            ),
                          ),
                          if ((liveBrief?.audioPlan.needsMusic) ?? false) ...[
                            const SizedBox(height: 8),
                            TextField(
                              controller: _musicMood,
                              decoration: const InputDecoration(
                                labelText: 'Clima da trilha',
                              ),
                            ),
                          ],
                          if ((liveBrief?.audioPlan.needsNarration) ??
                              false) ...[
                            const SizedBox(height: 8),
                            TextField(
                              controller: _narration,
                              maxLines: 3,
                              decoration: const InputDecoration(
                                labelText: 'Roteiro de narração',
                                alignLabelWithHint: true,
                              ),
                            ),
                          ],
                          const SizedBox(height: 8),
                          TextField(
                            controller: _avoid,
                            maxLines: 2,
                            decoration: const InputDecoration(
                              labelText: 'Evitar',
                              alignLabelWithHint: true,
                            ),
                          ),
                        ],
                      ],
                      const SizedBox(height: 20),
                      const Text(
                        '4) Como obter a arte?',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 8),
                      SegmentedButton<bool>(
                        segments: const [
                          ButtonSegment(
                            value: true,
                            label: Text('Proposta + motor'),
                            icon: Icon(Icons.auto_awesome),
                          ),
                          ButtonSegment(
                            value: false,
                            label: Text('Upload pronto'),
                            icon: Icon(Icons.upload_file),
                          ),
                        ],
                        selected: {_aiMode},
                        onSelectionChanged: (s) =>
                            setState(() => _aiMode = s.first),
                      ),
                      if (_aiMode) ...[
                        const SizedBox(height: 8),
                        const Text(
                          'Fluxo: revisar texto → gerar still (Cursor, sem crédito ImagineArt) → '
                          'revisar still → aí você escolhe o motor final: ImagineArt ou Cursor.',
                          style: TextStyle(fontSize: 12, height: 1.4),
                        ),
                      ],
                      if (_uploadSucceeded) ...[
                        const SizedBox(height: 12),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: const Color(0xFFE8F5E9),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: AppColors.primary,
                              width: 2,
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              const Row(
                                children: [
                                  Icon(
                                    Icons.check_circle,
                                    color: AppColors.primary,
                                    size: 28,
                                  ),
                                  SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      'Upload concluído com sucesso',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w900,
                                        fontSize: 16,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              if (_pickedPreviewBytes != null)
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(8),
                                  child: Image.memory(
                                    _pickedPreviewBytes!,
                                    height: 160,
                                    fit: BoxFit.cover,
                                  ),
                                ),
                              const SizedBox(height: 10),
                              Text(
                                _uploadedFileName ?? 'Arquivo enviado',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  height: 1.3,
                                ),
                              ),
                              const Text(
                                'O arquivo subiu corretamente e o post já está na fila.',
                                style: TextStyle(fontSize: 13, height: 1.35),
                              ),
                              const SizedBox(height: 14),
                              FilledButton.icon(
                                onPressed: _uploadedPostId == null
                                    ? null
                                    : () => context.go(
                                          '/post/${_uploadedPostId!}?uploaded=1',
                                        ),
                                icon: const Icon(Icons.open_in_new),
                                label: const Text('Abrir post com a arte'),
                              ),
                            ],
                          ),
                        ),
                      ] else ...[
                        if (!_aiMode) ...[
                          const SizedBox(height: 12),
                          OutlinedButton.icon(
                            onPressed: _busy ? null : _pickFile,
                            icon: Icon(
                              _picked == null
                                  ? Icons.attach_file
                                  : Icons.check_circle_outline,
                            ),
                            label: Text(
                              _picked == null
                                  ? 'Escolher arquivo'
                                  : 'Trocar arquivo',
                            ),
                          ),
                          if (_picked != null) ...[
                            const SizedBox(height: 10),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: const Color(0xFFE8F5E9),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: AppColors.primary,
                                  width: 1.4,
                                ),
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  if (_pickedPreviewBytes != null)
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(6),
                                      child: Image.memory(
                                        _pickedPreviewBytes!,
                                        width: 64,
                                        height: 64,
                                        fit: BoxFit.cover,
                                      ),
                                    )
                                  else
                                    const Icon(
                                      Icons.insert_drive_file,
                                      size: 40,
                                    ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        const Text(
                                          'Arquivo selecionado (ainda não enviado)',
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          _picked!.name,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w800,
                                            height: 1.25,
                                          ),
                                        ),
                                        if (_pickedSizeText != null)
                                          Text(
                                            _pickedSizeText!,
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: AppColors.text
                                                  .withValues(alpha: 0.7),
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ] else
                            const Padding(
                              padding: EdgeInsets.only(top: 8),
                              child: Text(
                                'Ainda sem arquivo. No diálogo do Windows, '
                                'selecione a imagem e clique em Abrir.',
                                style: TextStyle(fontSize: 12, height: 1.35),
                              ),
                            ),
                        ],
                        if (_error != null) ...[
                          const SizedBox(height: 12),
                          Text(
                            _error!,
                            style: const TextStyle(color: AppColors.exception),
                          ),
                        ],
                        const SizedBox(height: 20),
                        FilledButton(
                          onPressed: _busy ||
                                  _busyPropose ||
                                  proposal == null ||
                                  _isPastGridSlot ||
                                  (!_aiMode && _picked == null) ||
                                  (livePlan != null &&
                                      livePlan.blockersPt.isNotEmpty)
                              ? null
                              : _submit,
                          child: _busy
                              ? Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const SizedBox(
                                      height: 18,
                                      width: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Text(
                                      _aiMode
                                          ? 'Montando…'
                                          : 'Enviando upload…',
                                    ),
                                  ],
                                )
                              : Text(
                                  _aiMode
                                      ? 'Validar e montar prompt'
                                      : 'Enviar upload',
                                ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _aiMode
                              ? 'No detalhe: valide o prompt, escolha ImagineArt ou Cursor e gere a arte final.'
                              : '1) Escolher arquivo → 2) Enviar upload → '
                                  '3) Painel “Upload concluído com sucesso”.',
                          style: const TextStyle(fontSize: 12, height: 1.4),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
