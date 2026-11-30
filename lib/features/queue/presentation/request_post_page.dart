import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/app_colors.dart';
import '../../generation/data/generation_service.dart';
import '../../generation/data/media_upload_service.dart';
import '../../generation/domain/creative_director.dart';
import '../data/editorial_strategy_service.dart';
import '../domain/art_engine.dart';
import '../domain/creative_brief.dart';
import '../domain/social_post.dart';
import 'widgets/didactic_help.dart';

/// Solicitar post no modo “sistema decide → humano valida/ajusta/veta”.
/// Request post in “system decides → human validates/adjusts/vetoes” mode.
class RequestPostPage extends StatefulWidget {
  const RequestPostPage({super.key});

  @override
  State<RequestPostPage> createState() => _RequestPostPageState();
}

class _RequestPostPageState extends State<RequestPostPage> {
  static const _director = CreativeDirector();

  PostBrand _brand = PostBrand.gadgetApps;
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

  // Overrides opcionais (veto pontual).
  // Optional overrides (point veto).
  PieceKind? _overridePiece;
  bool? _overrideAnjelino;
  bool? _overrideAvatar;
  AudioPlan? _overrideAudio;
  PieceAudience? _overrideAudience;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _rebuildProposal());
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
    _overrideAudience = null;
  }

  Future<void> _rebuildProposal() async {
    setState(() {
      _busyPropose = true;
      _error = null;
    });
    try {
      PostFormat format = PostFormat.feed;
      try {
        final strategy = context.read<EditorialStrategyService>();
        format = (await strategy.decideFor(_brand)).format;
      } catch (_) {
        format = PostFormat.feed;
      }
      if (!mounted) return;
      final proposal = _director.propose(
        brand: _brand,
        format: format,
        userNote: _userNote.text,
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
    return CreativeBrief(
      pieceKind: _overridePiece ?? b.pieceKind,
      useAnjelino: _overrideAnjelino ?? b.useAnjelino,
      useTalkingAvatar: _overrideAvatar ?? b.useTalkingAvatar,
      audioPlan: _overrideAudio ?? b.audioPlan,
      audience: _overrideAudience ?? b.audience,
      objective: _objective.text,
      scene: _scene.text,
      hookOnArt: _hook.text,
      supportOnArt: _support.text,
      musicMood: _musicMood.text,
      narrationScript: _narration.text,
      avoidNotes: _avoid.text,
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
    setState(() {
      _error = null;
      _busy = true;
    });
    try {
      final brief = _briefFromFields(proposal);
      final gen = context.read<GenerationService>();
      late final String id;

      if (_aiMode) {
        id = await gen.requestAiGeneration(
          brand: proposal.brand,
          format: proposal.format,
          channels: proposal.channels,
          briefing: _userNote.text.isEmpty
              ? 'Proposta automática Cursor/Publisher · ${proposal.format.label}'
              : _userNote.text,
          creativeBrief: brief,
          // Motor escolhido só no detalhe (seletor único).
          // Art engine is chosen only on the detail page (single selector).
          artEngine: ArtEngine.imagineArt,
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
        );
      }
      if (!mounted) return;
      context.go('/post/$id');
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _pickFile() async {
    final files = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['png', 'jpg', 'jpeg', 'webp', 'mp4', 'mov'],
    );
    if (files.isEmpty) return;
    setState(() => _picked = files.first);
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
        title: const Text('Solicitar post'),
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
              const TipBanner(
                text:
                    'Regra de ouro: identidade e contexto da marca em todo post e toda geração (sem misturar AC/GAT/DS). '
                    'Você valida, ajusta ou veta. Seletor de motor fica no detalhe, em Revisar prompt.',
              ),
              const SizedBox(height: 10),
              const DidacticHelp(
                initiallyExpanded: true,
                title: 'Seu papel nesta tela',
                body:
                    '1) Escolha a marca (ou cole uma proposta JSON do Cursor).\n'
                    '2) Opcional: um recado curto do que quer comunicar.\n'
                    '3) Leia a proposta (formato, mascote oficial, áudio, pipeline).\n'
                    '4) Ajuste o que quiser ou vete (volte à fila / não confirme).\n'
                    '5) “Montar legenda e prompt” — ainda sem gastar crédito de arte.',
              ),
              const SizedBox(height: 12),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        '1) Marca',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 10),
                      DropdownButtonFormField<PostBrand>(
                        // ignore: deprecated_member_use
                        value: _brand,
                        decoration: const InputDecoration(labelText: 'Marca'),
                        items: [
                          for (final b in PostBrand.values)
                            DropdownMenuItem(value: b, child: Text(b.label)),
                        ],
                        onChanged: (v) {
                          if (v == null) return;
                          setState(() => _brand = v);
                          _rebuildProposal();
                        },
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        '2) Recado opcional (o sistema completa o resto)',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: _userNote,
                        maxLines: 2,
                        decoration: const InputDecoration(
                          labelText: 'O que esta peça precisa comunicar?',
                          hintText:
                              'Ex.: reforçar lançamento sem falar de preço',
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
                                'Avatar falante: ${(liveBrief?.useTalkingAvatar ?? false) ? 'sim' : 'não'}\n'
                                'Áudio: ${liveBrief?.audioPlan.label ?? proposal.brief.audioPlan.label}\n'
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
                          DropdownButtonFormField<PieceKind>(
                            // ignore: deprecated_member_use
                            value: liveBrief?.pieceKind,
                            decoration:
                                const InputDecoration(labelText: 'Tipo de peça'),
                            items: [
                              for (final k in PieceKind.values)
                                DropdownMenuItem(
                                  value: k,
                                  child: Text(k.label),
                                ),
                            ],
                            onChanged: (v) =>
                                setState(() => _overridePiece = v),
                          ),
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
                                    ? (v) => setState(
                                          () => _overrideAnjelino = v,
                                        )
                                    : null,
                          ),
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: const Text('Avatar falante'),
                            value: liveBrief?.useTalkingAvatar ?? false,
                            onChanged: (v) =>
                                setState(() => _overrideAvatar = v),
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
                            onChanged: (v) =>
                                setState(() => _overrideAudio = v),
                          ),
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
                      if (!_aiMode) ...[
                        const SizedBox(height: 12),
                        OutlinedButton.icon(
                          onPressed: _busy ? null : _pickFile,
                          icon: const Icon(Icons.attach_file),
                          label: Text(
                            _picked == null
                                ? 'Escolher arquivo'
                                : 'Arquivo: ${_picked!.name}',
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
                                (livePlan != null &&
                                    livePlan.blockersPt.isNotEmpty)
                            ? null
                            : _submit,
                        child: _busy
                            ? const SizedBox(
                                height: 18,
                                width: 18,
                                child:
                                    CircularProgressIndicator(strokeWidth: 2),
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
                            : 'Upload entra direto na fila com legenda sugerida.',
                        style: const TextStyle(fontSize: 12, height: 1.4),
                      ),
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
