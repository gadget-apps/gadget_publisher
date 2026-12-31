import 'dart:convert';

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
import '../../generation/domain/hook_rotation.dart';
import '../../generation/domain/imagineart_router.dart';
import '../../settings/data/publisher_settings_service.dart';
import '../data/editorial_strategy_service.dart';
import '../domain/art_engine.dart';
import '../domain/calendar_focus.dart';
import '../domain/creative_brief.dart';
import '../domain/fixed_weekly_grid.dart';
import '../domain/post_flow_step.dart';
import '../domain/posting_schedule_policy.dart';
import '../domain/social_post.dart';
import 'widgets/didactic_help.dart';
import 'widgets/post_step_bar.dart';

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
  final _objective = TextEditingController();
  final _scene = TextEditingController();
  final _hook = TextEditingController();
  final _support = TextEditingController();
  final _musicMood = TextEditingController();
  final _narration = TextEditingController();
  final _avoid = TextEditingController();

  CreativeProposal? _proposal;

  /// Ganchos já exibidos nesta sessão para avançar o contexto a cada "Gerar proposta".
  /// Hooks already shown in this session so every "Generate proposal" advances context.
  final _sessionSeenHooks = <String>[];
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
    _overrideAudio = null;
    _overrideVoiceCast = null;
    _overrideAudience = null;
    _overrideDuration = null;
    _overrideMotionStyle = null;
  }

  Future<void> _rebuildProposal() async {
    final previousHook = _proposal?.brief.hookOnArt.trim() ?? '';
    if (previousHook.isNotEmpty) {
      _sessionSeenHooks.removeWhere(
        (h) => HookRotation.normalize(h) == HookRotation.normalize(previousHook),
      );
      _sessionSeenHooks.insert(0, previousHook);
    }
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
          ? PostingSchedulePolicy.withLinkedin(
              format,
              PostingSchedulePolicy.normalizeChannels(
                PostingSchedulePolicy.defaultChannels,
                format: format,
              ),
            )
          : FixedWeeklyGrid.channelsForGridSlot(
              brand: _brand,
              format: format,
              day: gridDay,
            );
      // Ganchos dos posts recentes da marca (mais novo primeiro): o novo não repete.
      // Prioriza posts da mesma semana da grade + cliques de "Gerar proposta" nesta tela.
      // Prioritizes posts in the same target grid week + "Generate proposal" clicks on screen.
      var recentHooks = List<String>.of(_sessionSeenHooks);
      try {
        final recent = await context
            .read<EditorialStrategyService>()
            .loadRecent(limit: 100);
        recentHooks = HookRotation.orderedRecentHooksForSlot(
          posts: recent,
          brand: _brand,
          gridDay: gridDay,
          sessionHooksNewestFirst: _sessionSeenHooks,
        );
      } catch (_) {
        // Sem histórico: segue com a memória da sessão + sorteio rotativo.
        // No history: falls back to session memory + rotating pick.
      }
      if (!mounted) return;
      final proposal = _director.propose(
        brand: _brand,
        format: format,
        recentHooks: recentHooks,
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
    // Still não tem trilha: o plano de áudio fica desligado.
    // Still has no soundtrack: the audio plan stays off.
    final pieceKindForAudio =
        _overridePiece ??
        ((!_isAvulso && base.format == PostFormat.reels)
            ? PieceKind.motionVideo
            : b.pieceKind);
    final audio = pieceKindForAudio == PieceKind.staticImage
        ? AudioPlan.none
        : (_overrideAudio ?? b.audioPlan);
    // Avatar falante desligado (anti lip-sync); narração fica em off.
    // Talking avatar off (anti lip-sync); narration stays off-camera.
    const talking = false;
    final mascot = _overrideAnjelino ?? b.useAnjelino;
    final duration = _overrideDuration ?? b.videoDuration;
    // Narração exigida + campo vazio → usa padrão da marca (some o bloqueio).
    // Narration required + empty field → brand default (clears the blocker).
    var narration = _narration.text.trim();
    if (audio.needsNarration && narration.length < 20) {
      narration = ImagineArtRouter.defaultNarrationScript(_brand);
    }
    final resolvedAudio = audio;
    // Auto: sugerir quem fala; override manual só se o operador escolheu.
    // Auto: suggest who speaks; manual override only if the operator chose.
    final voiceCast =
        _overrideVoiceCast ??
        VoiceCast.suggest(
          brand: _brand,
          officialMascotOn: mascot,
          audioPlan: resolvedAudio,
          duration: duration,
        );
    // Reels da grade = sempre motion; Feed/Stories = proposta do diretor (ou override).
    // Grid Reels = always motion; Feed/Stories = director proposal (or override).
    final pieceKind =
        _overridePiece ??
        ((!_isAvulso && base.format == PostFormat.reels)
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
      musicMood: pieceKind == PieceKind.staticImage ? '' : _musicMood.text,
      narrationScript:
          pieceKind == PieceKind.staticImage ? '' : narration,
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
        throw StateError(
          'Clipboard vazio. Copie o JSON da proposta do Cursor.',
        );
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

      // Grade: código/pasta = dia do slot (ex. 15/12 → AGC-20261215-NNN).
      // Grid: code/folder = slot day (e.g. 15/12 → AGC-20261215-NNN).
      final DateTime? gridAt;
      if (_isAvulso) {
        gridAt = null;
      } else {
        gridAt = FixedWeeklyGrid.resolveScheduleForPostCode(
          dayKey: widget.suggestedDay,
          timeLabel: widget.lockedTime,
        );
        if (gridAt == null) {
          throw StateError(
            'Slot da grade sem data de agendamento. '
            'Volte ao panorama e clique no post-it do dia '
            '(ex.: Feed 15/12) — a pasta usa essa data, não a de hoje.',
          );
        }
        // Fluxo desta semana em andamento: ao finalizar, o calendário fica nela.
        // This week's flow is in progress: when finished, the calendar stays on it.
        CalendarFocus.beginFlow(gridAt);
      }
      if (_aiMode) {
        final briefing =
            '${_isAvulso ? 'Post avulso' : 'Proposta automática'} '
            'Cursor/Publisher · ${proposal.format.label}';
        id = await gen.requestAiGeneration(
          brand: proposal.brand,
          format: proposal.format,
          channels: proposal.channels,
          briefing: briefing,
          creativeBrief: brief,
          // Arte sempre gerada fora do app (IA externa) e anexada depois.
          // Art is always generated outside the app (external AI) and attached later.
          artEngine: ArtEngine.cursor,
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
          briefing: '',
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
      webOptions: const FilePickerWebOptions(cancelUploadOnWindowBlur: false),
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
          content: Text(
            'Seleção cancelada ou vazia — tente Escolher arquivo de novo.',
          ),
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
        _error = 'Formato .$ext não suportado. Use png, jpg, webp, mp4 ou mov.';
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
        content: Text(
          'Arquivo pronto: ${file.name}. Agora clique em Enviar upload.',
        ),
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

  /// Bullets: no Pedido só avança se já existir post gerado nesta tela.
  /// Bullets: on Request, only advance if a post was already created here.
  void _onWizardStepTap(PostFlowStep target) {
    if (target == PostFlowStep.pedido) return;
    final id = (_uploadedPostId ?? '').trim();
    if (id.isNotEmpty) {
      context.go('/post/$id');
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Conclua o pedido e gere a proposta antes de avançar.'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final proposal = _proposal;
    final liveBrief = proposal == null ? null : _briefFromFields(proposal);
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
              PostStepBar(
                current: PostFlowStep.pedido,
                onStepTap: _onWizardStepTap,
              ),
              const SizedBox(height: 16),
              _brandHeader(_brand),
              const SizedBox(height: 12),
              if (_isPastGridSlot)
                TipBanner(
                  text:
                      'Horário passado: volte à agenda e use um horário futuro.',
                ),
              if (_isPastGridSlot) const SizedBox(height: 12),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        _isAvulso ? 'Marca e formato' : 'Marca',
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
                                      _proposal = null;
                                      _sessionSeenHooks.clear();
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
                          value:
                              _avulsoFormat ??
                              _proposal?.format ??
                              PostFormat.feed,
                          decoration: const InputDecoration(
                            labelText: 'Formato (avulso)',
                          ),
                          items: [
                            for (final f in PostFormat.values)
                              DropdownMenuItem(value: f, child: Text(f.label)),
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
                      OutlinedButton.icon(
                        onPressed: _busyPropose || _busy
                            ? null
                            : _rebuildProposal,
                        icon: _busyPropose
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.refresh),
                        label: const Text('Gerar proposta'),
                      ),
                      if (proposal != null) ...[
                        const SizedBox(height: 20),
                        const Text(
                          'Proposta',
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
                                'Contexto: ${CreativeDirector.contextLabelPt(proposal.brand, (liveBrief ?? proposal.brief).hookOnArt)}\n'
                                'Peça: ${liveBrief?.pieceKind.label ?? proposal.brief.pieceKind.label}\n'
                                '${CreativeBrief.officialMascotLabelPt(_brand)}: ${(liveBrief?.useAnjelino ?? proposal.brief.useAnjelino) ? 'sim' : 'não'}\n'
                                '${(liveBrief?.pieceKind ?? proposal.brief.pieceKind) == PieceKind.motionVideo ? 'Avatar falante: ${(liveBrief?.useTalkingAvatar ?? false) ? 'sim — ele fala o roteiro' : 'não'}\nÁudio: ${(liveBrief ?? proposal.brief).audioSummaryPt}\n' : ''}'
                                // Só mostra "Quem fala" quando há narração.
                                // Only shows "Who speaks" when there is narration.
                                '${(liveBrief ?? proposal.brief).audioPlan.needsNarration ? 'Quem fala: ${(liveBrief ?? proposal.brief).whoSpeaksSummaryPt}\n' : ''}'
                                'Público: ${liveBrief?.audience.label ?? proposal.brief.audience.label}',
                                style: const TextStyle(height: 1.4),
                              ),
                              if (livePlan != null) ...[
                                const SizedBox(height: 8),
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
                                Text(
                                  '· $n',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    height: 1.35,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 8),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Avançado — ajustar proposta'),
                          subtitle: const Text(
                            'Só se precisar mudar mascote, áudio ou estilo.',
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
                          if ((liveBrief?.pieceKind ?? PieceKind.staticImage) ==
                              PieceKind.motionVideo) ...[
                            const SizedBox(height: 8),
                            DropdownButtonFormField<VideoDurationPreset>(
                              // ignore: deprecated_member_use
                              value:
                                  liveBrief?.videoDuration ??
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
                                  liveBrief?.motionStyle ??
                                  MotionStyle.fullScene,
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
                            decoration: const InputDecoration(
                              labelText: 'Público',
                            ),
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
                            subtitle:
                                CreativeBrief.officialMascotAllowed(_brand)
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
                                        _overrideVoiceCast!.usesMascotVoice) {
                                      _overrideVoiceCast =
                                          VoiceCast.narratorOnly;
                                    }
                                  })
                                : null,
                          ),
                          if ((liveBrief?.pieceKind ?? PieceKind.staticImage) ==
                              PieceKind.motionVideo) ...[
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: const Text('Avatar falante'),
                            subtitle: const Text(
                              'Desativado (lip-sync frágil). Use narração em off '
                              'ou só música.',
                            ),
                            value: false,
                            onChanged: null,
                          ),
                          DropdownButtonFormField<AudioPlan>(
                            // ignore: deprecated_member_use
                            value: liveBrief?.audioPlan,
                            decoration: const InputDecoration(
                              labelText: 'Áudio',
                            ),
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
                            decoration: const InputDecoration(
                              labelText: 'Gancho',
                            ),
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
                          if ((liveBrief?.pieceKind ?? PieceKind.staticImage) ==
                                  PieceKind.motionVideo &&
                              ((liveBrief?.audioPlan.needsMusic) ?? false)) ...[
                            const SizedBox(height: 8),
                            TextField(
                              controller: _musicMood,
                              decoration: const InputDecoration(
                                labelText: 'Clima da trilha',
                              ),
                            ),
                          ],
                          if ((liveBrief?.pieceKind ?? PieceKind.staticImage) ==
                                  PieceKind.motionVideo &&
                              ((liveBrief?.audioPlan.needsNarration) ??
                                  false)) ...[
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
                        'Como começar?',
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
                            label: Text('Gerar proposta'),
                            icon: Icon(Icons.auto_awesome),
                          ),
                          ButtonSegment(
                            value: false,
                            label: Text('Já tenho a arte'),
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
                          'Depois: aprovar texto → anexar still → publicar. '
                          'O vídeo (se for motion) gera sozinho.',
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
                                              color: AppColors.text.withValues(
                                                alpha: 0.7,
                                              ),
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
                          onPressed:
                              _busy ||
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
                              : Text(_aiMode ? 'Continuar' : 'Enviar upload'),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _aiMode
                              ? 'Abre o post na etapa Texto (2 de 4).'
                              : 'Escolha o arquivo e envie. Depois abra o post.',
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
