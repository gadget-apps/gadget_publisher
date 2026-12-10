import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../core/app_colors.dart';
import '../../auth/data/auth_service.dart';
import '../data/social_posts_repository.dart';
import '../domain/social_post.dart';
import 'widgets/didactic_help.dart';

/// Fila / histórico: cards, filtros e exclusão (fora do home).
/// Queue / history: cards, filters and delete (off the home screen).
class QueuePage extends StatefulWidget {
  const QueuePage({super.key});

  @override
  State<QueuePage> createState() => _QueuePageState();
}

class _QueuePageState extends State<QueuePage> {
  PostStatus? _status;
  PostBrand? _brand;
  PostFormat? _format;
  final _selected = <String>{};
  bool _selectMode = false;
  bool _busyDelete = false;

  void _clearSelection() {
    setState(() {
      _selected.clear();
      _selectMode = false;
    });
  }

  /// Abre o diagnóstico de publicação só a partir do card da fila.
  /// Opens publish diagnostics only from the queue card.
  Future<void> _showPublishErrorDetails(SocialPost p) async {
    final detail = p.publishDiagnosticsDetailText;
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Detalhes · ${p.displayCode}'),
        content: SingleChildScrollView(
          child: SelectableText(
            detail,
            style: const TextStyle(height: 1.4, fontSize: 14),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Fechar'),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmAndDelete(List<SocialPost> visible) async {
    final deletable = visible
        .where((p) => _selected.contains(p.id) && p.canDeletePermanently)
        .toList();
    final blockedInSelection = _selected.length - deletable.length;
    if (deletable.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Nenhum item selecionado pode ser excluído. '
            'Bloqueado se já foi publicado ou se tem arte ImagineArt real.',
          ),
        ),
      );
      return;
    }

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Excluir definitivamente?'),
        content: Text(
          'Vai apagar ${deletable.length} item(ns) da fila.\n\n'
          'Apaga da fila de verdade. Placeholder/stub local pode sair; '
          'publicado e arte ImagineArt real ficam bloqueados.\n'
          '${blockedInSelection > 0 ? '\n$blockedInSelection selecionado(s) ignorados (publicado ou arte real).' : ''}'
          '\n\nNão dá para desfazer.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(backgroundColor: AppColors.exception),
            child: const Text('Excluir'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;

    setState(() => _busyDelete = true);
    try {
      final repo = context.read<SocialPostsRepository>();
      final result = await repo.deleteManyPermanently(deletable.map((p) => p.id));
      if (!mounted) return;
      _clearSelection();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            result.blockedIds.isEmpty
                ? '${result.deleted} excluído(s).'
                : '${result.deleted} excluído(s); ${result.blockedIds.length} bloqueado(s).',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Falha ao excluir: $e')),
      );
    } finally {
      if (mounted) setState(() => _busyDelete = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthService>();
    final repo = context.read<SocialPostsRepository>();
    final dateFmt = DateFormat('dd/MM HH:mm');

    return Scaffold(
      appBar: AppBar(
        title: Text(
          _selectMode
              ? '${_selected.length} selecionado(s)'
              : 'Fila / histórico',
        ),
        leading: _selectMode
            ? IconButton(
                icon: const Icon(Icons.close),
                onPressed: _busyDelete ? null : _clearSelection,
              )
            : IconButton(
                icon: const Icon(Icons.arrow_back),
                tooltip: 'Voltar à agenda',
                onPressed: () => context.go('/'),
              ),
        actions: [
          if (!_selectMode) ...[
            IconButton(
              tooltip: 'Selecionar para excluir',
              onPressed: () => setState(() => _selectMode = true),
              icon: const Icon(Icons.checklist),
            ),
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: Center(
                child: Text(
                  auth.displayLabel,
                  style: const TextStyle(fontSize: 12),
                ),
              ),
            ),
          ],
        ],
      ),
      body: Column(
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 16, 16, 0),
            child: TipBanner(
              text:
                  'Histórico e itens em andamento. Cada card mostra o código '
                  'MARCA-AAAAMMDD-NNN (ex.: GAT-20261210-001) — o mesmo da pasta Envio_IA. '
                  'A agenda fica no início (☰). Toque para revisar; nada aqui é público ainda.',
            ),
          ),
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 10, 16, 0),
            child: DidacticHelp(
              title: 'O que significam os status?',
              body:
                  '• Revisar prompt — ajuste texto e gere o still (sem ImagineArt).\n'
                  '• Gerando still / Revisar still — confira o still; depois escolha ImagineArt ou Cursor.\n'
                  '• Gerando — o motor final produz a arte.\n'
                  '• Pendente — arte pronta; espera aprovação (agora ou agendar).\n'
                  '• Aprovado / Publicado — Meta (agora ou agendado).\n'
                  '• Baixado / outros canais — arte validada só para download (sem Meta).\n'
                  '• Erro / Rascunho — demais estados.\n\n'
                  'ImagineArt só no final (crédito). Upload pronto pula a proposta.\n'
                  'Exclusão bloqueada para publicados e para arte ImagineArt real.',
            ),
          ),
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 4, 16, 0),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Motor final (ImagineArt | Cursor): no detalhe, status “Revisar still”.',
                style: TextStyle(fontSize: 12, height: 1.35),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                _FilterChipWrap<PostStatus?>(
                  label: 'Status',
                  value: _status,
                  items: [
                    const MapEntry(null, 'Todos'),
                    ...PostStatus.values.map((s) => MapEntry(s, s.labelPt)),
                  ],
                  onChanged: (v) => setState(() => _status = v),
                ),
                _FilterChipWrap<PostBrand?>(
                  label: 'Marca',
                  value: _brand,
                  items: [
                    const MapEntry(null, 'Todas'),
                    ...PostBrand.values.map((b) => MapEntry(b, b.label)),
                  ],
                  onChanged: (v) => setState(() => _brand = v),
                ),
                _FilterChipWrap<PostFormat?>(
                  label: 'Formato',
                  value: _format,
                  items: [
                    const MapEntry(null, 'Todos'),
                    ...PostFormat.values.map((f) => MapEntry(f, f.label)),
                  ],
                  onChanged: (v) => setState(() => _format = v),
                ),
              ],
            ),
          ),
          Expanded(
            child: StreamBuilder<List<SocialPost>>(
              stream: repo.watchQueue(
                status: _status,
                brand: _brand,
                format: _format,
              ),
              builder: (context, snap) {
                if (snap.hasError) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        'Erro ao carregar fila: ${snap.error}',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  );
                }
                if (!snap.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final items = snap.data!;
                if (items.isEmpty) {
                  return const Center(
                    child: Text('Nenhum post neste filtro.'),
                  );
                }

                final deletableVisible =
                    items.where((p) => p.canDeletePermanently).toList();

                return Column(
                  children: [
                    if (_selectMode)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                        child: Row(
                          children: [
                            TextButton(
                              onPressed: _busyDelete
                                  ? null
                                  : () => setState(() {
                                        _selected
                                          ..clear()
                                          ..addAll(
                                            deletableVisible.map((p) => p.id),
                                          );
                                      }),
                              child: Text(
                                'Selecionar excluíveis (${deletableVisible.length})',
                              ),
                            ),
                            const Spacer(),
                            FilledButton.icon(
                              onPressed: _busyDelete || _selected.isEmpty
                                  ? null
                                  : () => _confirmAndDelete(items),
                              style: FilledButton.styleFrom(
                                backgroundColor: AppColors.exception,
                              ),
                              icon: const Icon(Icons.delete_forever),
                              label: Text('Excluir (${_selected.length})'),
                            ),
                          ],
                        ),
                      ),
                    Expanded(
                      child: ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 88),
                        itemCount: items.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 10),
                        itemBuilder: (context, i) {
                          final p = items[i];
                          final selected = _selected.contains(p.id);
                          final canDelete = p.canDeletePermanently;
                          final summary = p.publishCardSummary;
                          final err = (p.errorMessage ?? '').trim();
                          final foot = StringBuffer(p.status.labelPt);
                          if (p.scheduleAt != null) {
                            foot.write(
                              ' · agendado ${dateFmt.format(p.scheduleAt!)}',
                            );
                          } else if (p.createdAt != null) {
                            foot.write(' · ${dateFmt.format(p.createdAt!)}');
                          }
                          if (!canDelete && _selectMode) {
                            foot.write(
                              p.status == PostStatus.publicado ||
                                      p.publishedAt != null
                                  ? ' · bloqueado (já publicado)'
                                  : ' · bloqueado (arte ImagineArt real)',
                            );
                          }
                          if (summary != null && summary.isNotEmpty) {
                            foot.write(' · $summary');
                          } else if (err.isNotEmpty) {
                            foot.write(' · $err');
                          }
                          final highlightFoot = p.status == PostStatus.erro ||
                              p.status == PostStatus.erroGeracao ||
                              p.hasPublishDiagnostics;

                          return Card(
                            child: ListTile(
                              contentPadding: const EdgeInsets.all(14),
                              leading: _selectMode
                                  ? Checkbox(
                                      value: selected,
                                      onChanged: !canDelete || _busyDelete
                                          ? null
                                          : (v) {
                                              setState(() {
                                                if (v == true) {
                                                  _selected.add(p.id);
                                                } else {
                                                  _selected.remove(p.id);
                                                }
                                              });
                                            },
                                    )
                                  : _StatusDot(status: p.status),
                              title: Text(
                                p.displayCode,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontFamily: 'Consolas',
                                  fontSize: 15,
                                ),
                              ),
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const SizedBox(height: 4),
                                  Text(
                                    '${p.brand.label} · ${p.format.label}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 13,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    p.caption.isEmpty
                                        ? '(sem legenda ainda)'
                                        : p.caption,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    foot.toString(),
                                    maxLines: 3,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: highlightFoot
                                          ? AppColors.exception
                                          : AppColors.text
                                              .withValues(alpha: 0.7),
                                    ),
                                  ),
                                  if (p.hasPublishDiagnostics) ...[
                                    const SizedBox(height: 2),
                                    TextButton(
                                      style: TextButton.styleFrom(
                                        padding: EdgeInsets.zero,
                                        minimumSize: const Size(0, 28),
                                        tapTargetSize:
                                            MaterialTapTargetSize.shrinkWrap,
                                        foregroundColor: AppColors.exception,
                                      ),
                                      onPressed: () =>
                                          _showPublishErrorDetails(p),
                                      child: const Text(
                                        'Ver detalhes do erro',
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                              onLongPress: _busyDelete
                                  ? null
                                  : () {
                                      if (!canDelete) {
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(
                                          const SnackBar(
                                            content: Text(
                                              p.status == PostStatus.publicado ||
                                                      p.publishedAt != null
                                                  ? 'Este item já foi publicado e fica no histórico.'
                                                  : 'Este item tem arte ImagineArt real e não pode ser excluído por aqui.',
                                            ),
                                          ),
                                        );
                                        return;
                                      }
                                      setState(() {
                                        _selectMode = true;
                                        _selected.add(p.id);
                                      });
                                    },
                              onTap: () {
                                if (_selectMode) {
                                  if (!canDelete) return;
                                  setState(() {
                                    if (selected) {
                                      _selected.remove(p.id);
                                    } else {
                                      _selected.add(p.id);
                                    }
                                  });
                                  return;
                                }
                                context.push('/post/${p.id}');
                              },
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusDot extends StatelessWidget {
  const _StatusDot({required this.status});
  final PostStatus status;

  @override
  Widget build(BuildContext context) {
    final color = switch (status) {
      PostStatus.publicado => AppColors.success,
      PostStatus.pendente => AppColors.primary,
      PostStatus.revisaoPrompt => const Color(0xFFF57C00),
      PostStatus.gerandoStill => AppColors.accent,
      PostStatus.aguardandoStillCursor => const Color(0xFF6A1B9A),
      PostStatus.revisaoStill => const Color(0xFF00897B),
      PostStatus.aguardandoArteCursor => const Color(0xFF6A1B9A),
      PostStatus.gerando => AppColors.accent,
      PostStatus.aprovado => AppColors.primaryHover,
      PostStatus.usoExterno => const Color(0xFF1565C0),
      PostStatus.erro || PostStatus.erroGeracao => AppColors.exception,
      PostStatus.rascunho => Colors.grey,
    };
    return CircleAvatar(
      backgroundColor: color.withValues(alpha: 0.2),
      child: Icon(Icons.circle, size: 14, color: color),
    );
  }
}

class _FilterChipWrap<T> extends StatelessWidget {
  const _FilterChipWrap({
    required this.label,
    required this.value,
    required this.items,
    required this.onChanged,
  });

  final String label;
  final T value;
  final List<MapEntry<T, String>> items;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    // Largura + isExpanded evitam label “em pé” / overflow no Flutter Web.
    // Width + isExpanded avoid sideways/overflow labels on Flutter Web.
    return SizedBox(
      width: 260,
      child: DropdownButtonFormField<T>(
        // ignore: deprecated_member_use
        value: value,
        isExpanded: true,
        decoration: InputDecoration(
          labelText: label,
          floatingLabelBehavior: FloatingLabelBehavior.always,
          isDense: true,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
        ),
        items: [
          for (final e in items)
            DropdownMenuItem(
              value: e.key,
              child: Text(
                e.value,
                overflow: TextOverflow.ellipsis,
              ),
            ),
        ],
        onChanged: (v) {
          if (v != null || items.any((e) => e.key == null)) {
            onChanged(v as T);
          }
        },
      ),
    );
  }
}
