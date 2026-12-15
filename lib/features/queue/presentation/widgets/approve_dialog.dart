import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../../core/app_colors.dart';
import '../../data/editorial_strategy_service.dart';
import '../../domain/posting_schedule_policy.dart';
import '../../domain/social_post.dart';

/// Diálogo US-005: Publicar agora | Agendar | Só baixar (outros canais).
/// US-005 dialog: Publish now | Schedule | Download only (other channels).
enum ApproveChoice { now, schedule, downloadOnly }

class ApproveDialogResult {
  ApproveDialogResult.now()
      : choice = ApproveChoice.now,
        scheduleAt = null;

  ApproveDialogResult.schedule(this.scheduleAt) : choice = ApproveChoice.schedule;

  ApproveDialogResult.downloadOnly()
      : choice = ApproveChoice.downloadOnly,
        scheduleAt = null;

  final ApproveChoice choice;
  final DateTime? scheduleAt;
}

Future<ApproveDialogResult?> showApproveConfirmDialog(
  BuildContext context, {
  required SocialPost post,
}) {
  return showDialog<ApproveDialogResult>(
    context: context,
    builder: (ctx) => _ApproveDialog(post: post),
  );
}

class _ApproveDialog extends StatefulWidget {
  const _ApproveDialog({required this.post});
  final SocialPost post;

  @override
  State<_ApproveDialog> createState() => _ApproveDialogState();
}

class _ApproveDialogState extends State<_ApproveDialog> {
  DateTime? _when;
  String? _error;
  String? _suggestionReason;
  List<ScheduleSuggestion> _options = const [];
  bool _loading = true;

  bool get _lockedGrid => widget.post.fromWeeklyGrid;

  @override
  void initState() {
    super.initState();
    _loadSuggestions();
  }

  Future<void> _loadSuggestions() async {
    try {
      // Grade: horário já veio do slot — sem lista de alternativas.
      // Grid: time already came from the slot — no alternative list.
      if (_lockedGrid) {
        final now = DateTime.now();
        DateTime? when = widget.post.gridScheduleAt;
        var reason =
            'Slot da grade (engessado) · ${widget.post.format.label} · '
            '${PostingSchedulePolicy.timezoneLabel}.';
        final needNext = when == null || !when.isAfter(now);
        if (needNext) {
          // Sem slot gravado ou já passou → único próximo da grade (sem lista).
          // No saved slot or already past → single next grid slot (no list).
          final recent =
              await context.read<EditorialStrategyService>().loadRecent();
          final sameBrand =
              recent.where((p) => p.brand == widget.post.brand).toList();
          final options = PostingSchedulePolicy.suggestOptions(
            brand: widget.post.brand,
            format: widget.post.format,
            channels: widget.post.channels,
            recentSameBrand: sameBrand,
            count: 1,
          );
          if (options.isNotEmpty) {
            when = options.first.when;
            reason = when == widget.post.gridScheduleAt
                ? reason
                : (widget.post.gridScheduleAt == null
                    ? 'Slot da grade · ${options.first.reasonPt}'
                    : 'Slot original já passou — próximo: ${options.first.reasonPt}');
          }
        }
        if (!mounted) return;
        setState(() {
          _when = when;
          _suggestionReason = reason;
          _options = const [];
          _loading = false;
        });
        return;
      }

      final recent =
          await context.read<EditorialStrategyService>().loadRecent();
      final sameBrand =
          recent.where((p) => p.brand == widget.post.brand).toList();
      final options = PostingSchedulePolicy.suggestOptions(
        brand: widget.post.brand,
        format: widget.post.format,
        channels: widget.post.channels,
        recentSameBrand: sameBrand,
        count: 3,
      );
      if (!mounted) return;
      setState(() {
        _options = options;
        if (options.isNotEmpty) {
          _when = options.first.when;
          _suggestionReason = options.first.reasonPt;
        }
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  Future<void> _pickWhen() async {
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      firstDate: now,
      lastDate: now.add(const Duration(days: 365)),
      initialDate: _when ?? now.add(const Duration(hours: 1)),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(
        _when ?? now.add(const Duration(hours: 1)),
      ),
    );
    if (time == null || !mounted) return;
    setState(() {
      _when = DateTime(date.year, date.month, date.day, time.hour, time.minute);
      _suggestionReason = 'Horário manual (fora da sugestão automática).';
      _error = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final fmt = DateFormat('dd/MM/yyyy HH:mm');
    final channels = PostingSchedulePolicy.normalizeChannels(
      widget.post.channels,
      format: widget.post.format,
    );
    return AlertDialog(
      title: const Text('Confirmar aprovação'),
      content: SizedBox(
        width: 420,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Mercado: Brasil · ${PostingSchedulePolicy.timezoneLabel}\n'
              'Canais: ${channels.map((c) => c.label).join(' + ')}\n'
              'Formato: ${widget.post.format.label}',
              style: const TextStyle(height: 1.35),
            ),
            const SizedBox(height: 12),
            if (_loading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_lockedGrid) ...[
              const Text(
                'Horário da grade (automático)',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              if (_when != null)
                Text(
                  '${fmt.format(_when!)}\n'
                  '${_suggestionReason ?? ''}',
                  style: const TextStyle(height: 1.35),
                )
              else
                const Text(
                  'Slot da grade ausente — use post avulso ou regenere pelo panorama.',
                  style: TextStyle(color: AppColors.exception),
                ),
            ] else ...[
              const Text(
                'Horários da grade DVI (engessado)',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              for (final s in _options)
                RadioListTile<DateTime>(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: Text(fmt.format(s.when)),
                  subtitle:
                      Text(s.reasonPt, style: const TextStyle(fontSize: 12)),
                  value: s.when,
                  groupValue: _when,
                  onChanged: (v) => setState(() {
                    _when = v;
                    _suggestionReason = s.reasonPt;
                    _error = null;
                  }),
                ),
              TextButton(
                onPressed: _pickWhen,
                child: const Text('Escolher outro horário…'),
              ),
              if (_when != null) ...[
                const SizedBox(height: 8),
                Text(
                  'Selecionado: ${fmt.format(_when!)}'
                  '${_suggestionReason != null ? '\n$_suggestionReason' : ''}',
                  style: const TextStyle(height: 1.35),
                ),
              ],
            ],
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(_error!, style: const TextStyle(color: AppColors.exception)),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        TextButton(
          onPressed: () =>
              Navigator.pop(context, ApproveDialogResult.downloadOnly()),
          child: Text(
            widget.post.isMotionPiece
                ? 'Só baixar motion'
                : 'Só baixar (outros canais)',
          ),
        ),
        if (_lockedGrid) ...[
          TextButton(
            onPressed: () => Navigator.pop(context, ApproveDialogResult.now()),
            child: const Text('Publicar agora'),
          ),
          FilledButton(
            onPressed: () {
              final scheduled = _when;
              if (scheduled == null) {
                setState(() => _error = 'Slot da grade indisponível.');
                return;
              }
              if (!scheduled.isAfter(DateTime.now())) {
                setState(() => _error = 'Informe data/hora futura.');
                return;
              }
              Navigator.pop(context, ApproveDialogResult.schedule(scheduled));
            },
            child: const Text('Agendar no slot da grade'),
          ),
        ] else ...[
          OutlinedButton(
            onPressed: () {
              final scheduled = _when;
              if (scheduled == null) {
                setState(
                  () => _error =
                      'Selecione um horário sugerido ou manual.',
                );
                return;
              }
              if (!scheduled.isAfter(DateTime.now())) {
                setState(() => _error = 'Informe data/hora futura.');
                return;
              }
              Navigator.pop(context, ApproveDialogResult.schedule(scheduled));
            },
            child: const Text('Agendar (recomendado)'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, ApproveDialogResult.now()),
            child: const Text('Publicar agora'),
          ),
        ],
      ],
    );
  }
}
