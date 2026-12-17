import 'package:flutter/material.dart';

import '../../../../core/app_colors.dart';
import '../../domain/social_post.dart';

/// Id que a Cloud Function espera para cada canal.
/// Id the Cloud Function expects for each channel.
String reprocessNetworkId(PostChannel c) =>
    c == PostChannel.facebookPage ? 'facebook' : c.id;

/// Escolhe os canais a reprocessar (só os que não tiveram sucesso).
/// Picks the channels to reprocess (only the ones that did not succeed).
/// Retorna os ids de rede ou null se cancelar.
/// Returns network ids, or null on cancel.
Future<List<String>?> showReprocessChannelsDialog(
  BuildContext context, {
  required List<ChannelPublishInfo> infos,
}) {
  return showDialog<List<String>>(
    context: context,
    builder: (_) => _ReprocessChannelsDialog(infos: infos),
  );
}

class _ReprocessChannelsDialog extends StatefulWidget {
  const _ReprocessChannelsDialog({required this.infos});

  final List<ChannelPublishInfo> infos;

  @override
  State<_ReprocessChannelsDialog> createState() =>
      _ReprocessChannelsDialogState();
}

class _ReprocessChannelsDialogState extends State<_ReprocessChannelsDialog> {
  late final Set<PostChannel> _selected = {
    for (final i in widget.infos)
      if (i.state == ChannelPublishState.failed) i.channel,
  };

  String _subtitle(ChannelPublishState s) {
    switch (s) {
      case ChannelPublishState.published:
        return 'Publicado — não será enviado de novo.';
      case ChannelPublishState.failed:
        return 'Não teve sucesso — pode reprocessar.';
      case ChannelPublishState.uncertain:
        return 'Envio sem confirmação. Confira na rede; marque só se NÃO estiver no ar.';
      case ChannelPublishState.unknown:
        return 'Sem registro. Marque só se NÃO estiver no ar.';
    }
  }

  Color _color(ChannelPublishState s) {
    switch (s) {
      case ChannelPublishState.published:
        return AppColors.primary;
      case ChannelPublishState.failed:
        return AppColors.exception;
      case ChannelPublishState.uncertain:
      case ChannelPublishState.unknown:
        return AppColors.text.withValues(alpha: 0.75);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Reprocessar canais'),
      content: SizedBox(
        width: 440,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Só os canais marcados serão enviados de novo. '
                'Os demais ficam como estão — sem repostar.',
                style: TextStyle(height: 1.35),
              ),
              const SizedBox(height: 8),
              for (final i in widget.infos)
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  value: i.state == ChannelPublishState.published
                      ? false
                      : _selected.contains(i.channel),
                  onChanged: i.state == ChannelPublishState.published
                      ? null
                      : (v) => setState(() {
                            if (v == true) {
                              _selected.add(i.channel);
                            } else {
                              _selected.remove(i.channel);
                            }
                          }),
                  title: Text(
                    i.channel.label,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    _subtitle(i.state),
                    style: TextStyle(color: _color(i.state), height: 1.3),
                  ),
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: _selected.isEmpty
              ? null
              : () => Navigator.of(context).pop(
                    [for (final c in _selected) reprocessNetworkId(c)],
                  ),
          child: Text('Reprocessar (${_selected.length})'),
        ),
      ],
    );
  }
}
