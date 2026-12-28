import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../../core/app_colors.dart';
import '../../../generation/data/generation_service.dart';
import '../../data/social_posts_repository.dart';
import '../../domain/repost_platforms.dart';
import '../../domain/social_post.dart';

/// Abre a escolha de plataformas e leva ao novo post criado.
/// Opens the platform chooser and navigates to the newly created post.
Future<void> showRepostPlatformsDialog(
  BuildContext context,
  SocialPost post,
) async {
  final repo = context.read<SocialPostsRepository>();
  final generation = context.read<GenerationService>();
  final messenger = ScaffoldMessenger.of(context);
  final router = GoRouter.of(context);

  final result = await showDialog<RepostResult>(
    context: context,
    barrierDismissible: false,
    builder: (_) => RepostPlatformsDialog(
      post: post,
      onSubmit: (channels, immediate) async {
        final latest = await repo.getById(post.id);
        if (latest == null) {
          throw StateError('O post original não foi encontrado.');
        }
        if (immediate &&
            (RepostPlatforms.mediaOf(latest) != RepostPlatforms.mediaOf(post) ||
                RepostPlatforms.captionOf(latest) !=
                    RepostPlatforms.captionOf(post) ||
                latest.format != post.format ||
                (channels.contains(PostChannel.linkedin) &&
                    RepostPlatforms.linkedinMediaOf(latest) !=
                        RepostPlatforms.linkedinMediaOf(post)))) {
          throw StateError(
            'O post original foi alterado. Feche esta janela e abra a repostagem novamente.',
          );
        }
        final ids = <String>[];
        if (RepostPlatforms.splitsLinkedin(latest, channels)) {
          final error = immediate
              ? RepostPlatforms.immediateError(latest, channels)
              : RepostPlatforms.selectionError(latest, channels);
          if (error != null) throw StateError(error);
          ids.add(
            await repo.cloneAsRepost(
              latest,
              channels: const [PostChannel.linkedin],
              publishImmediately: immediate,
            ),
          );
          try {
            ids.add(
              await repo.cloneAsRepost(
                latest,
                channels: [
                  for (final c in channels)
                    if (c != PostChannel.linkedin) c,
                ],
                publishImmediately: immediate,
              ),
            );
          } catch (e) {
            if (immediate) {
              try {
                await generation.runPublishTick();
              } catch (_) {
                // A cópia criada continua na fila de publicação.
                // The created copy remains in the publishing queue.
              }
            }
            return RepostResult(
              id: ids.first,
              message:
                  'Repostagem ${ids.first} criada para o LinkedIn. '
                  'Falha ao criar a cópia para as outras plataformas: $e',
            );
          }
        } else {
          ids.add(
            await repo.cloneAsRepost(
              latest,
              channels: channels,
              publishImmediately: immediate,
            ),
          );
        }
        final id = ids.first;
        if (!immediate) {
          return RepostResult(
            id: id,
            message: ids.length > 1
                ? 'Cópias ${ids.join(' e ')} criadas para revisão.'
                : 'Cópia criada para revisão.',
          );
        }
        if (ids.length > 1) {
          try {
            await generation.runPublishTick();
            final posts = await Future.wait(ids.map(repo.getById));
            final results = <String>[];
            for (var i = 0; i < ids.length; i++) {
              final updated = posts[i];
              final target = i == 0
                  ? 'LinkedIn'
                  : channels
                        .where((c) => c != PostChannel.linkedin)
                        .map((c) => c.label)
                        .join(', ');
              final state = switch (updated?.status) {
                PostStatus.publicado => 'processada; confira o resultado',
                PostStatus.erro =>
                  'falhou: ${updated?.errorMessage ?? 'confira os detalhes'}',
                _ => 'na fila',
              };
              results.add('${ids[i]} ($target): $state');
            }
            return RepostResult(id: id, message: results.join(' · '));
          } catch (e) {
            return RepostResult(
              id: id,
              message:
                  'Repostagens ${ids.join(' e ')} criadas, mas não foi possível '
                  'confirmar a publicação imediata. Confira o status dos posts.',
            );
          }
        }
        final names = channels.map((c) => c.label).join(', ');
        try {
          await generation.runPublishTick();
          final updated = await repo.getById(id);
          if (updated?.status == PostStatus.publicado) {
            return RepostResult(
              id: id,
              message:
                  'Repostagem $id processada para $names. '
                  'Confira o resultado da publicação.',
            );
          }
          if (updated?.status == PostStatus.erro) {
            return RepostResult(
              id: id,
              message:
                  'Falha ao repostar $id em $names: '
                  '${updated?.errorMessage ?? 'confira os detalhes do post.'}',
            );
          }
          return RepostResult(
            id: id,
            message: 'Repostagem $id na fila para $names.',
          );
        } catch (e) {
          return RepostResult(
            id: id,
            message:
                'Repostagem $id criada para $names, mas não foi possível '
                'confirmar a publicação imediata. Confira o status deste post.',
          );
        }
      },
    ),
  );
  if (result == null) return;
  router.go('/post/${result.id}');
  messenger.showSnackBar(
    SnackBar(
      content: Text(result.message),
      duration: const Duration(seconds: 6),
    ),
  );
}

class RepostResult {
  const RepostResult({required this.id, required this.message});
  final String id;
  final String message;
}

class RepostPlatformsDialog extends StatefulWidget {
  const RepostPlatformsDialog({
    super.key,
    required this.post,
    required this.onSubmit,
  });

  final SocialPost post;
  final Future<RepostResult> Function(
    List<PostChannel> channels,
    bool immediate,
  )
  onSubmit;

  @override
  State<RepostPlatformsDialog> createState() => _RepostPlatformsDialogState();
}

class _RepostPlatformsDialogState extends State<RepostPlatformsDialog> {
  final Set<PostChannel> _selected = {};
  List<PostChannel>? _confirming;
  bool _busy = false;
  String? _error;

  SocialPost get _post => widget.post;

  String _originalStatus(PostChannel channel) {
    if (!_post.channels.contains(channel)) {
      return 'Não fazia parte do post original.';
    }
    final info = _post.channelPublishInfos
        .where((i) => i.channel == channel)
        .firstOrNull;
    switch (info?.state) {
      case ChannelPublishState.published:
        return 'Post original publicado nesta plataforma.';
      case ChannelPublishState.failed:
        return 'Post original falhou nesta plataforma.';
      case ChannelPublishState.uncertain:
        return 'Post original com envio sem confirmação.';
      case ChannelPublishState.unknown:
      case null:
        return 'Incluída no post original.';
    }
  }

  void _askConfirmation(Iterable<PostChannel> channels) {
    if (_busy) return;
    final list = RepostPlatforms.ordered(channels);
    final error = RepostPlatforms.immediateError(_post, list);
    setState(() {
      _error = error;
      if (error == null) _confirming = list;
    });
  }

  Future<void> _submit(Iterable<PostChannel> channels, bool immediate) async {
    if (_busy) return;
    final list = RepostPlatforms.ordered(channels);
    final error = immediate
        ? RepostPlatforms.immediateError(_post, list)
        : RepostPlatforms.selectionError(_post, list);
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final result = await widget.onSubmit(list, immediate);
      if (!mounted) return;
      Navigator.of(context).pop(result);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _confirming = null;
        _error = 'Falha ao repostar: $e';
      });
    }
  }

  Widget _platformRow(PostChannel channel) {
    final unavailable = RepostPlatforms.unavailableReason(_post, channel);
    final enabled = !_busy && unavailable == null;
    final canPublish =
        enabled && RepostPlatforms.contentError(_post, [channel]) == null;
    final selected = _selected.contains(channel);
    final linkedinImage =
        channel == PostChannel.linkedin &&
        RepostPlatforms.usesSeparateLinkedinImage(_post);

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.fromLTRB(4, 6, 10, 6),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: selected
              ? AppColors.primary
              : AppColors.muted.withValues(alpha: 0.9),
        ),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final details = Row(
            children: [
              Checkbox(
                key: ValueKey('repost-select-${channel.id}'),
                value: selected,
                semanticLabel: 'Selecionar ${channel.label}',
                onChanged: enabled
                    ? (v) => setState(() {
                        if (v == true) {
                          _selected.add(channel);
                        } else {
                          _selected.remove(channel);
                        }
                        _error = null;
                      })
                    : null,
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      channel.label,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    Text(
                      unavailable ??
                          (linkedinImage
                              ? 'O LinkedIn receberá a imagem salva deste Feed.'
                              : _originalStatus(channel)),
                      style: const TextStyle(fontSize: 12, height: 1.3),
                    ),
                  ],
                ),
              ),
            ],
          );
          final action = OutlinedButton.icon(
            key: ValueKey('repost-now-${channel.id}'),
            onPressed: canPublish ? () => _askConfirmation([channel]) : null,
            icon: const Icon(Icons.replay, size: 18),
            label: const Text('Repostar agora'),
          );
          if (constraints.maxWidth < 400) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                details,
                Align(alignment: Alignment.centerRight, child: action),
              ],
            );
          }
          return Row(
            children: [
              Expanded(child: details),
              const SizedBox(width: 8),
              action,
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final confirming = _confirming;
    final subject = RepostPlatforms.subjectOf(_post);
    final targets = confirming ?? RepostPlatforms.ordered(_selected);
    final contentError = RepostPlatforms.contentError(
      _post,
      targets.isEmpty ? null : targets,
    );

    return PopScope(
      canPop: !_busy,
      child: AlertDialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 24),
        title: Text(
          confirming == null
              ? 'Repostar ${_post.displayCode}'
              : 'Confirmar repostagem',
        ),
        content: SizedBox(
          width: 560,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  '${_post.brand.label} · ${_post.format.label}',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                if (subject.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text('Assunto: $subject'),
                ],
                const SizedBox(height: 12),
                if (confirming == null) ...[
                  Text(
                    'Reposte agora em uma plataforma ou marque várias. '
                    'Será criado um novo post com a mesma mídia e legenda; '
                    'o post original permanece como está.'
                    '${RepostPlatforms.usesSeparateLinkedinImage(_post) ? ' O LinkedIn receberá a imagem salva deste Feed.' : ''}',
                    style: TextStyle(height: 1.35),
                  ),
                  const SizedBox(height: 12),
                  if (contentError != null) ...[
                    Text(
                      contentError,
                      style: const TextStyle(color: AppColors.exception),
                    ),
                    const SizedBox(height: 12),
                  ],
                  for (final c in PostChannel.values) _platformRow(c),
                ] else ...[
                  Text(
                    'Publicar agora em: '
                    '${confirming.map((c) => c.label).join(', ')}',
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    RepostPlatforms.captionOf(_post),
                    maxLines: 6,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
                if (RepostPlatforms.usesFeedImageForLinkedin(_post, targets) &&
                    RepostPlatforms.usesSeparateLinkedinImage(_post)) ...[
                  const SizedBox(height: 8),
                  Text(
                    RepostPlatforms.splitsLinkedin(_post, targets)
                        ? 'Serão criados dois posts: um com a imagem salva para o '
                              'LinkedIn e outro com a mídia original para as demais plataformas.'
                        : 'O LinkedIn receberá a imagem salva deste Feed.',
                    style: const TextStyle(height: 1.35),
                  ),
                ],
                if (RepostPlatforms.convertsStoryToFeed(_post, targets)) ...[
                  const SizedBox(height: 8),
                  const Text(
                    'Este Story será repostado como Feed nas plataformas '
                    'escolhidas, pois o formato Stories só é publicado no Instagram.',
                    style: TextStyle(height: 1.35),
                  ),
                ],
                if (_busy) ...[
                  const SizedBox(height: 12),
                  const LinearProgressIndicator(),
                  const SizedBox(height: 8),
                  Text(
                    confirming == null
                        ? 'Criando cópia…'
                        : 'Enviando repostagem…',
                  ),
                ],
                if (_error != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    _error!,
                    style: const TextStyle(color: AppColors.exception),
                  ),
                ],
              ],
            ),
          ),
        ),
        actions: confirming == null
            ? [
                TextButton(
                  onPressed: _busy ? null : () => Navigator.of(context).pop(),
                  child: const Text('Cancelar'),
                ),
                TextButton(
                  key: const ValueKey('repost-draft'),
                  onPressed: _busy || _selected.isEmpty
                      ? null
                      : () => _submit(_selected, false),
                  child: const Text('Criar cópia para revisar'),
                ),
                FilledButton(
                  key: const ValueKey('repost-selected'),
                  onPressed: _busy || _selected.isEmpty || contentError != null
                      ? null
                      : () => _askConfirmation(_selected),
                  child: Text(
                    'Repostar selecionadas agora (${_selected.length})',
                  ),
                ),
              ]
            : [
                TextButton(
                  onPressed: _busy
                      ? null
                      : () => setState(() {
                          _confirming = null;
                          _error = null;
                        }),
                  child: const Text('Voltar'),
                ),
                FilledButton(
                  key: const ValueKey('repost-confirm'),
                  onPressed: _busy ? null : () => _submit(confirming, true),
                  child: const Text('Confirmar e repostar agora'),
                ),
              ],
      ),
    );
  }
}
