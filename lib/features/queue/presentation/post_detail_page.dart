import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/app_colors.dart';
import '../../generation/data/generation_service.dart';
import '../../generation/domain/brand_golden_rule.dart';
import '../../generation/domain/didactic_script_builder.dart';
import '../../generation/domain/reject_reason_category.dart';
import '../data/social_posts_repository.dart';
import '../domain/art_engine.dart';
import '../domain/social_post.dart';
import 'widgets/approve_dialog.dart';
import 'widgets/didactic_help.dart';

/// Detalhe: revisar prompt → gerar arte → aprovar/reprovar / melhoria.
/// Detail: review prompt → generate art → approve/reject / improvement.
class PostDetailPage extends StatefulWidget {
  const PostDetailPage({super.key, required this.postId});

  final String postId;

  @override
  State<PostDetailPage> createState() => _PostDetailPageState();
}

class _PostDetailPageState extends State<PostDetailPage> {
  late final TextEditingController _caption;
  late final TextEditingController _imagePrompt;
  late final TextEditingController _improve;
  late final TextEditingController _reject;
  String? _boundEditorsKey;
  String? _error;
  bool _busy = false;
  ArtEngine? _engineOverride;
  RejectReasonCategory? _rejectCategory;

  @override
  void initState() {
    super.initState();
    _caption = TextEditingController();
    _imagePrompt = TextEditingController();
    _improve = TextEditingController();
    _reject = TextEditingController();
  }

  @override
  void dispose() {
    _caption.dispose();
    _imagePrompt.dispose();
    _improve.dispose();
    _reject.dispose();
    super.dispose();
  }

  void _syncFields(SocialPost post) {
    // Só repovoa editores quando o servidor muda status/conteúdo (não a cada frame).
    // Only repopulates editors when server status/content changes (not every frame).
    final key =
        '${post.id}|${post.status.id}|${post.caption}|${post.imagePrompt}';
    if (_boundEditorsKey == key) return;
    _caption.text = post.caption;
    _imagePrompt.text = post.imagePrompt;
    _boundEditorsKey = key;
  }

  Future<void> _confirmStill(SocialPost post) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await context.read<GenerationService>().confirmStillGeneration(
            post: post,
            caption: _caption.text,
            imagePrompt: _imagePrompt.text,
          );
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _confirmArt(SocialPost post) async {
    final engine = _engineOverride;
    if (engine == null) {
      setState(
        () => _error =
            'Escolha o motor final (ImagineArt ou Cursor).',
      );
      return;
    }
    if (!engine.available) {
      setState(() => _error = '${engine.label} ainda não está ligado.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await context.read<GenerationService>().confirmArtGeneration(
            post: post,
            caption: _caption.text,
            imagePrompt: _imagePrompt.text,
            artEngine: engine,
          );
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _copyCursorHandoff(SocialPost post) async {
    await Clipboard.setData(ClipboardData(text: post.cursorHandoffPt));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Pedido copiado — cole neste chat do Cursor.'),
      ),
    );
  }

  Future<void> _copyCursorStillHandoff(SocialPost post) async {
    await Clipboard.setData(ClipboardData(text: post.cursorStillHandoffPt));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Pedido do still copiado — cole neste chat do Cursor.'),
      ),
    );
  }

  Future<void> _copyHandoffObjects(SocialPost post) async {
    await Clipboard.setData(ClipboardData(text: post.handoffObjectsBlockPt));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Caminhos de Posts Redes Sociais copiados — anexe no Gemini/outra IA.',
        ),
      ),
    );
  }

  Future<void> _approve(SocialPost post) async {
    if (!post.canApprove) return;
    final result = await showApproveConfirmDialog(context, post: post);
    if (result == null || !mounted) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final repo = context.read<SocialPostsRepository>();
      final edited = _caption.text.trim() != post.captionSuggested.trim();
      await repo.saveCaption(post.id, _caption.text, edited: edited);
      if (result.choice == ApproveChoice.now) {
        await repo.approveNow(post.id);
      } else {
        await repo.approveSchedule(post.id, result.scheduleAt!);
      }
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _doReject(SocialPost post) async {
    final cat = _rejectCategory;
    if (cat == null) {
      setState(() => _error = 'Escolha o tipo de problema na reprovação.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await context.read<GenerationService>().rejectAndRotateTextEngine(
            post: post,
            reason: cat.toFeedback(_reject.text),
          );
      _reject.clear();
      _rejectCategory = null;
      _boundEditorsKey = null;
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _doImprove(SocialPost post) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await context.read<GenerationService>().requestImprovement(
            post: post,
            instructions: _improve.text,
          );
      _improve.clear();
      _boundEditorsKey = null;
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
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
    final repo = context.read<SocialPostsRepository>();
    return StreamBuilder<SocialPost?>(
      stream: repo.watchById(widget.postId),
      builder: (context, snap) {
        final postTitle = snap.data?.brand.label;
        return Scaffold(
          appBar: AppBar(
            title: Text(
              postTitle ?? 'Detalhe do post',
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
            leading: IconButton(
              icon: const Icon(Icons.arrow_back),
              onPressed: () => context.go('/'),
            ),
          ),
          body: Builder(
            builder: (context) {
              if (snap.hasError) {
                return Center(child: Text('${snap.error}'));
              }
              if (!snap.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              final post = snap.data;
              if (post == null) {
                return const Center(child: Text('Post não encontrado.'));
              }
              _syncFields(post);

              final reviewingPrompt = post.status == PostStatus.revisaoPrompt;
              final reviewingStill = post.status == PostStatus.revisaoStill;
              final waitingStill =
                  post.status == PostStatus.aguardandoStillCursor;
              final waitingCursor =
                  post.status == PostStatus.aguardandoArteCursor;
              final captionEditable = reviewingPrompt ||
                  reviewingStill ||
                  waitingStill ||
                  waitingCursor ||
                  post.status == PostStatus.pendente ||
                  post.status == PostStatus.rascunho;

              return Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 720),
                  child: ListView(
                    padding: const EdgeInsets.all(20),
                    children: [
                      _brandHeader(post.brand),
                      const SizedBox(height: 12),
                      const TipBanner(text: BrandGoldenRule.uiBannerPt),
                  const SizedBox(height: 8),
                  TipBanner(
                    text: reviewingPrompt
                        ? 'Aprove o texto → liberar still fora do app (Cursor). ImagineArt só no final.'
                        : waitingStill
                            ? 'Still fora do app: copie o pedido, gere no Cursor e passe o caminho do arquivo neste chat — o agente anexa.'
                            : reviewingStill
                                ? 'Revise o still. No final escolha ImagineArt (crédito) ou Cursor (chat).'
                                : post.status == PostStatus.aguardandoArteCursor
                                    ? 'Proposta liberada para o Cursor. Copie o pedido, cole neste chat '
                                        'e peça para gerar a arte do post.'
                                    : 'Valide a arte/legenda, ajuste se precisar, aprove ou reprove (veto). '
                                        'Aprovar abre “Publicar agora” ou “Agendar”.',
                  ),
                  const SizedBox(height: 10),
                  DidacticHelp(
                    title: reviewingPrompt
                        ? 'Passo 1 — texto (sem crédito ImagineArt)'
                        : waitingStill
                            ? 'Passo 2 — still fora do app'
                            : reviewingStill
                                ? 'Passo 3 — still → motor final'
                                : post.status == PostStatus.aguardandoArteCursor
                                    ? 'Aguardando arte no chat Cursor'
                                    : 'Guia rápido desta tela',
                    body: reviewingPrompt
                        ? '1) Valide/ajuste legenda e prompt.\n'
                            '2) Aprovar texto → liberar still (fora do app).\n'
                            '3) ImagineArt ainda NÃO roda neste passo.'
                        : waitingStill
                            ? '1) Copiar pedido do still (texto).\n'
                                '2) Copiar caminhos (Posts Redes Sociais\\Marcas) e anexar um a um no Gemini/outra IA.\n'
                                '3) Gerar, gravar o still e passar o path do resultado neste chat.\n'
                                '4) Sem upload manual no Publisher.'
                            : reviewingStill
                                ? '1) Confira o still anexado.\n'
                                    '2) Escolha o motor final: ImagineArt ou Cursor.\n'
                                    '3) ImagineArt usa o still como frame travado (crédito só agora).'
                                : post.status == PostStatus.aguardandoArteCursor
                                    ? '1) Copiar pedido (texto).\n'
                                        '2) Copiar caminhos dos arquivos do kit e anexar um a um na IA.\n'
                                        '3) Gerar/entregar a arte.\n'
                                        '4) Ou volte a ajustar a proposta se quiser.'
                                    : '• Legenda = o texto que acompanha a arte nas redes.\n'
                                        '• “Restaurar sugestão IA” volta o texto que a IA propôs.\n'
                                        '• Melhoria = novo prompt + legenda (você confirma de novo antes da arte).\n'
                                    '• Reprovar = devolver para rascunho com um motivo (obrigatório).\n\n'
                                    'Lembrete: aprovar não é o mesmo que “já postei no Instagram à mão”. '
                                    'É liberar este sistema a enviar (agora ou no horário agendado).',
                  ),
                  const SizedBox(height: 12),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${post.brand.label} · ${post.format.label} · ${post.status.labelPt}',
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          Text(
                            'IA texto: ${post.textEngine.label} · arte: ${post.artEngine.label}',
                          ),
                          Text(
                            'Canais: ${post.channels.map((c) => c.label).join(', ')}',
                          ),
                          Text(
                            'Origem: ${post.origin.id} · melhorias ${post.improvementCount}/${SocialPost.maxImprovements}',
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Brief criativo: ${post.creativeBrief.summaryPt}',
                            style: const TextStyle(height: 1.35),
                          ),
                          if (post.creativeBrief.objective.trim().isNotEmpty)
                            Text(
                              'Objetivo: ${post.creativeBrief.objective}',
                              style: const TextStyle(height: 1.35),
                            ),
                          if (post.creativeBrief.hookOnArt.trim().isNotEmpty)
                            Text(
                              'Gancho na arte: ${post.creativeBrief.hookOnArt}',
                              style: const TextStyle(height: 1.35),
                            ),
                          if (post.imagineArtPlan.steps.isNotEmpty) ...[
                            const SizedBox(height: 10),
                            Text(
                              'ImagineArt (${post.imagineArtPlan.confidence.labelPt}): '
                              '${post.imagineArtPlan.summaryPt}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                height: 1.35,
                              ),
                            ),
                            Text(
                              post.imagineArtPlan.toolsLine,
                              style: const TextStyle(height: 1.35),
                            ),
                            Text(
                              post.imagineArtPlan.creditWarningPt,
                              style: const TextStyle(
                                fontSize: 12,
                                height: 1.35,
                              ),
                            ),
                            for (final r in post.imagineArtPlan.rationalePt)
                              Text(
                                '· $r',
                                style: const TextStyle(
                                  fontSize: 12,
                                  height: 1.35,
                                ),
                              ),
                            for (var i = 0;
                                i < post.imagineArtPlan.steps.length;
                                i++)
                              Text(
                                '${i + 1}. ${post.imagineArtPlan.steps[i].capability.productName} — '
                                '${post.imagineArtPlan.steps[i].reasonPt}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  height: 1.35,
                                ),
                              ),
                            if (post.imagineArtPlan.blockersPt.isNotEmpty)
                              Text(
                                'Bloqueios:\n${post.imagineArtPlan.blockersPt.map((e) => '• $e').join('\n')}',
                                style: const TextStyle(
                                  color: AppColors.exception,
                                  fontWeight: FontWeight.w600,
                                  height: 1.35,
                                ),
                              ),
                          ],
                          if (post.errorMessage != null)
                            Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: Text(
                                post.errorMessage!,
                                style: const TextStyle(color: AppColors.exception),
                              ),
                            ),
                          if (post.rejectReason != null)
                            Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: Text('Reprovado: ${post.rejectReason}'),
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (post.status == PostStatus.gerando) ...[
                    Card(
                      child: ListTile(
                        leading: const CircularProgressIndicator(),
                        title: Text(
                          post.imagePrompt.trim().isEmpty
                              ? 'IA montando legenda e prompt…'
                              : '${post.artEngine.label} gerando a arte final…',
                        ),
                      ),
                    ),
                    if (post.imagePrompt.trim().isNotEmpty) ...[
                      const SizedBox(height: 8),
                      const TipBanner(
                        text:
                            'Aguarde a arte. Nesta build ainda é placeholder local — '
                            'quando ImagineArt estiver ligado, este passo consome crédito.',
                      ),
                    ],
                  ],
                  if (reviewingPrompt) ...[
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF3E0),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: const Color(0xFFFF9800)),
                      ),
                      child: Text(
                        waitingStill
                            ? 'Still ainda não anexado.\n\n'
                                'Gere no Cursor e passe o caminho do arquivo '
                                'neste chat — o agente anexa no post.'
                            : 'Nenhum still ainda.\n\n'
                                'Revise o prompt. Aprovar texto libera o still '
                                'fora do app (Cursor) — sem crédito ImagineArt.',
                        style: const TextStyle(
                          fontSize: 14,
                          height: 1.4,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFFE65100),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  if ((post.stillUrl ?? '').trim().isNotEmpty) ...[
                    Text(
                      'Still${post.stillEngine != null ? ' (${post.stillEngine})' : ''}',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.network(
                        post.stillUrl!,
                        fit: BoxFit.contain,
                        errorBuilder: (_, __, ___) => const Text(
                          'Não foi possível carregar o still.',
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                  if (post.status == PostStatus.gerandoStill) ...[
                    const LinearProgressIndicator(),
                    const SizedBox(height: 8),
                    const Text('Gerando still…'),
                    const SizedBox(height: 16),
                  ],
                  if (post.isStubMedia) ...[
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF3E0),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: const Color(0xFFFF9800)),
                      ),
                      child: const Text(
                        'Isto NÃO é a arte final de marketing.\n\n'
                        'É só um retângulo temporário de teste (placeholder), '
                        'para validar a fila gerar → revisar → aprovar.\n\n'
                        'A geração real com ImagineArt (imagem de verdade) '
                        'ainda não está ligada nesta build.',
                        style: TextStyle(
                          fontSize: 14,
                          height: 1.4,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFFE65100),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],
                  if (post.mediaUrl != null) ...[
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: AspectRatio(
                        aspectRatio:
                            post.format == PostFormat.feed ? 1 : 9 / 16,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            Image.network(
                              post.mediaUrl!,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => Container(
                                color: AppColors.muted,
                                alignment: Alignment.center,
                                child: const Text('Prévia indisponível'),
                              ),
                            ),
                            if (post.isStubMedia)
                              Align(
                                alignment: Alignment.bottomCenter,
                                child: Container(
                                  width: double.infinity,
                                  color: Colors.black54,
                                  padding: const EdgeInsets.all(10),
                                  child: const Text(
                                    'PLACEHOLDER DE TESTE — não publicar como arte final',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  TextField(
                    controller: _caption,
                    maxLines: 6,
                    decoration: InputDecoration(
                      labelText: 'Legenda',
                      helperText: post.captionSuggested.isEmpty
                          ? null
                          : 'Sugestão IA disponível — edite ou mantenha.',
                    ),
                    enabled: captionEditable,
                  ),
                  if (post.captionSuggested.isNotEmpty && captionEditable) ...[
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: [
                        OutlinedButton(
                          onPressed: () => setState(
                            () => _caption.text = post.captionSuggested,
                          ),
                          child: const Text('Restaurar sugestão IA'),
                        ),
                        OutlinedButton(
                          onPressed: () => setState(() => _caption.clear()),
                          child: const Text('Não utilizar sugestão'),
                        ),
                      ],
                    ),
                  ],
                  if (reviewingPrompt || post.imagePrompt.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    Text(
                      'Roteiro didático',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Leia isto para validar a cena. Não é o prompt técnico.',
                      style: TextStyle(fontSize: 12, height: 1.35),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.muted.withValues(alpha: 0.45),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: SelectableText(
                        const DidacticScriptBuilder().build(
                          brand: post.brand,
                          format: post.format,
                          brief: post.creativeBrief,
                          stillEngine: post.stillEngine ?? '',
                        ),
                        style: const TextStyle(
                          fontSize: 13,
                          height: 1.45,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _imagePrompt,
                      maxLines: 8,
                      decoration: const InputDecoration(
                        labelText: 'Prompt técnico (ImagineArt · inglês)',
                        alignLabelWithHint: true,
                        helperText:
                            'Este sim vai para a API. Citações de texto na arte/narração ficam em PT-BR. Edite só se souber o que está mudando.',
                      ),
                      enabled: reviewingPrompt ||
                          waitingCursor ||
                          post.status == PostStatus.erroGeracao,
                    ),
                  ],
                  if (_error != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      _error!,
                      style: const TextStyle(color: AppColors.exception),
                    ),
                  ],
                  const SizedBox(height: 16),
                  if (post.canConfirmStill) ...[
                    FilledButton.icon(
                      onPressed: _busy || _imagePrompt.text.trim().length < 80
                          ? null
                          : () => _confirmStill(post),
                      icon: const Icon(Icons.image_outlined),
                      label: const Text(
                        'Aprovar texto → liberar still (fora do app)',
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                  if (post.canAttachCursorStill) ...[
                    Card(
                      color: const Color(0xFFE8F5E9),
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const Text(
                              'Still fora do app (Cursor)',
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 16,
                              ),
                            ),
                            const SizedBox(height: 6),
                            const Text(
                              '1) Copiar pedido (texto).\n'
                              '2) Copiar caminhos dos arquivos e anexar um a um '
                              'no Gemini (ou outra IA).\n'
                              '3) Gerar, gravar o still e passar o path do resultado '
                              'neste chat. Sem crédito ImagineArt.',
                              style: TextStyle(fontSize: 13, height: 1.35),
                            ),
                            const SizedBox(height: 12),
                            FilledButton.icon(
                              onPressed: _busy
                                  ? null
                                  : () => _copyCursorStillHandoff(post),
                              icon: const Icon(Icons.copy),
                              label: const Text('Copiar pedido do still'),
                            ),
                            const SizedBox(height: 8),
                            FilledButton.tonalIcon(
                              onPressed:
                                  _busy ? null : () => _copyHandoffObjects(post),
                              icon: const Icon(Icons.folder_open),
                              label: const Text(
                                'Copiar caminhos (Posts Redes Sociais)',
                              ),
                            ),
                            const SizedBox(height: 10),
                            SelectableText(
                              post.handoffKitPathsOnly,
                              style: const TextStyle(
                                fontSize: 11,
                                height: 1.45,
                                fontFamily: 'Consolas',
                              ),
                            ),
                            const SizedBox(height: 8),
                            OutlinedButton(
                              onPressed: _busy
                                  ? null
                                  : () async {
                                      setState(() {
                                        _busy = true;
                                        _error = null;
                                      });
                                      try {
                                        await context
                                            .read<GenerationService>()
                                            .reopenPromptReview(post);
                                        _boundEditorsKey = null;
                                      } catch (e) {
                                        setState(() => _error = e.toString());
                                      } finally {
                                        if (mounted) {
                                          setState(() => _busy = false);
                                        }
                                      }
                                    },
                              child: const Text('Voltar a ajustar a proposta'),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                  if (post.canConfirmArt) ...[
                    Builder(
                      builder: (context) {
                        final engine = _engineOverride;
                        final plan = post.imagineArtPlan;
                        final promptOk = _imagePrompt.text.trim().length >= 80;
                        final engineChosen = engine != null;
                        final engineOk = engineChosen && engine.available;
                        final imagineOk = engine != ArtEngine.imagineArt ||
                            plan.canSpendCredits;
                        final ready = engineOk && promptOk && imagineOk;
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Card(
                              color: AppColors.muted.withValues(alpha: 0.5),
                              child: Padding(
                                padding: const EdgeInsets.all(14),
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    const Text(
                                      'Motor final (obrigatório)',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 16,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    const Text(
                                      'ImagineArt = API com still travado (crédito). '
                                      'Cursor = este chat gera a arte final.',
                                      style:
                                          TextStyle(fontSize: 13, height: 1.35),
                                    ),
                                    const SizedBox(height: 12),
                                    SegmentedButton<ArtEngine>(
                                      emptySelectionAllowed: true,
                                      showSelectedIcon: false,
                                      segments: [
                                        for (final e in ArtEngine.values)
                                          ButtonSegment(
                                            value: e,
                                            enabled: e.available,
                                            label: Text(e.label),
                                            icon: Icon(
                                              e == ArtEngine.imagineArt
                                                  ? Icons.brush_outlined
                                                  : Icons.terminal,
                                            ),
                                          ),
                                      ],
                                      selected: {
                                        if (engine != null) engine,
                                      },
                                      onSelectionChanged: (s) => setState(
                                        () => _engineOverride =
                                            s.isEmpty ? null : s.first,
                                      ),
                                    ),
                                    if (engine != null) ...[
                                      const SizedBox(height: 10),
                                      Text(
                                        engine.helpPt,
                                        style: const TextStyle(
                                          fontSize: 12,
                                          height: 1.4,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: ready
                                    ? const Color(0xFFE8F5E9)
                                    : const Color(0xFFFFEBEE),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: ready
                                      ? AppColors.success
                                      : AppColors.exception,
                                ),
                              ),
                              child: Text(
                                ready
                                    ? (engine == ArtEngine.imagineArt
                                        ? 'Still OK. Confirmar → ImagineArt fecha a arte (crédito).'
                                        : 'Still OK. Confirmar → liberar pedido para o Cursor neste chat.')
                                    : [
                                        if (!engineChosen)
                                          '• Escolha o motor final.',
                                        if (engine == ArtEngine.imagineArt &&
                                            plan.blockersPt.isNotEmpty)
                                          'Bloqueios:\n${plan.blockersPt.map((e) => '• $e').join('\n')}',
                                        if (engine == ArtEngine.imagineArt &&
                                            !plan.canSpendCredits &&
                                            plan.blockersPt.isEmpty)
                                          '• Confiança baixa demais para gastar crédito ImagineArt.',
                                        if (engineChosen && !promptOk)
                                          '• Prompt curto demais.',
                                      ].where((e) => e.isNotEmpty).join('\n'),
                                style: TextStyle(
                                  height: 1.4,
                                  fontWeight: FontWeight.w600,
                                  color: ready
                                      ? const Color(0xFF1B5E20)
                                      : AppColors.exception,
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                            FilledButton.icon(
                              onPressed: _busy || !ready
                                  ? null
                                  : () => _confirmArt(post),
                              icon: Icon(
                                engine == ArtEngine.cursor
                                    ? Icons.terminal
                                    : Icons.brush_outlined,
                              ),
                              label: Text(
                                engine == null
                                    ? 'Escolha o motor final'
                                    : engine == ArtEngine.imagineArt
                                        ? 'Gerar arte final com ImagineArt'
                                        : 'Confirmar → Cursor gera a arte',
                              ),
                            ),
                            const SizedBox(height: 16),
                          ],
                        );
                      },
                    ),
                  ],
                  if (post.status == PostStatus.aguardandoArteCursor) ...[
                    Card(
                      color: const Color(0xFFE8F5E9),
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const Text(
                              'Próximo passo: neste chat do Cursor',
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 16,
                              ),
                            ),
                            const SizedBox(height: 6),
                            const Text(
                              '1) Copiar pedido (texto).\n'
                              '2) Copiar caminhos dos arquivos e anexar um a um '
                              'no Gemini (ou outra IA).\n'
                              '3) Gerar/entregar a arte. Sem crédito ImagineArt.',
                              style: TextStyle(fontSize: 13, height: 1.35),
                            ),
                            const SizedBox(height: 12),
                            FilledButton.icon(
                              onPressed:
                                  _busy ? null : () => _copyCursorHandoff(post),
                              icon: const Icon(Icons.copy),
                              label: const Text('Copiar pedido para o Cursor'),
                            ),
                            const SizedBox(height: 8),
                            FilledButton.tonalIcon(
                              onPressed:
                                  _busy ? null : () => _copyHandoffObjects(post),
                              icon: const Icon(Icons.folder_open),
                              label: const Text(
                                'Copiar caminhos (Posts Redes Sociais)',
                              ),
                            ),
                            const SizedBox(height: 10),
                            SelectableText(
                              post.handoffKitPathsOnly,
                              style: const TextStyle(
                                fontSize: 11,
                                height: 1.45,
                                fontFamily: 'Consolas',
                              ),
                            ),
                            const SizedBox(height: 8),
                            OutlinedButton(
                              onPressed: _busy
                                  ? null
                                  : () async {
                                      setState(() {
                                        _busy = true;
                                        _error = null;
                                      });
                                      try {
                                        await context
                                            .read<GenerationService>()
                                            .reopenPromptReview(post);
                                        _boundEditorsKey = null;
                                        setState(
                                          () =>
                                              _engineOverride = ArtEngine.cursor,
                                        );
                                      } catch (e) {
                                        setState(() => _error = e.toString());
                                      } finally {
                                        if (mounted) {
                                          setState(() => _busy = false);
                                        }
                                      }
                                    },
                              child: const Text('Voltar a ajustar a proposta'),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                  if (post.canApprove) ...[
                    FilledButton.icon(
                      onPressed: _busy ? null : () => _approve(post),
                      icon: const Icon(Icons.check_circle_outline),
                      label: const Text('Aprovar…'),
                    ),
                    const SizedBox(height: 8),
                  ],
                  if (post.status == PostStatus.pendente) ...[
                    Text(
                      'Tipo do problema (obrigatório)',
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final c in RejectReasonCategory.values)
                          ChoiceChip(
                            label: Text(c.labelPt),
                            selected: _rejectCategory == c,
                            onSelected: _busy
                                ? null
                                : (v) => setState(
                                      () => _rejectCategory = v ? c : null,
                                    ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _reject,
                      decoration: const InputDecoration(
                        labelText: 'Detalhe (opcional)',
                        helperText:
                            'Vai para a próxima IA de texto — quanto mais claro, melhor.',
                      ),
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton(
                      onPressed: _busy ? null : () => _doReject(post),
                      child: const Text('Reprovar'),
                    ),
                    const SizedBox(height: 16),
                  ],
                  if (post.canImprove) ...[
                    TextField(
                      controller: _improve,
                      maxLines: 2,
                      decoration: const InputDecoration(
                        labelText: 'Pedido de melhoria à IA',
                        alignLabelWithHint: true,
                        helperText:
                            'Gera novo prompt/legenda para você revisar antes da arte.',
                      ),
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      onPressed: _busy ? null : () => _doImprove(post),
                      icon: const Icon(Icons.tune),
                      label: const Text('Solicitar melhoria'),
                    ),
                  ] else if (post.improvementCount >= SocialPost.maxImprovements)
                    Text(
                      'Teto de ${SocialPost.maxImprovements} melhorias atingido. Edite a legenda, faça novo upload ou nova solicitação.',
                    ),
                      if (post.status == PostStatus.erroGeracao) ...[
                        const SizedBox(height: 12),
                        if (post.imagePrompt.trim().isNotEmpty) ...[
                          FilledButton.icon(
                            onPressed: _busy ? null : () => _confirmArt(post),
                            icon: const Icon(Icons.brush_outlined),
                            label: const Text('Tentar gerar arte de novo'),
                          ),
                          const SizedBox(height: 8),
                        ],
                        OutlinedButton(
                          onPressed: _busy
                              ? null
                              : () {
                                  _boundEditorsKey = null;
                                  context
                                      .read<GenerationService>()
                                      .retryGeneration(post);
                                },
                          child: const Text('Remontar prompt / legenda'),
                        ),
                      ],
                    ],
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }
}
