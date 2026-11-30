import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../../core/app_colors.dart';
import '../../data/editorial_strategy_service.dart';
import '../../domain/posting_schedule_policy.dart';
import '../../domain/social_post.dart';

/// Diálogo US-005: Publicar agora | Agendar (com sugestões de melhor prática).
/// US-005 dialog: Publish now | Schedule (with best-practice suggestions).
enum ApproveChoice { now, schedule }

class ApproveDialogResult {
  ApproveDialogResult.now()
      : choice = ApproveChoice.now,
        scheduleAt = null;

  ApproveDialogResult.schedule(this.scheduleAt) : choice = ApproveChoice.schedule;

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

  @override
  void initState() {
    super.initState();
    _loadSuggestions();
  }

  Future<void> _loadSuggestions() async {
    try {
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
            else ...[
              const Text(
                'Horários sugeridos (melhor prática)',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              for (final s in _options)
                RadioListTile<DateTime>(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: Text(fmt.format(s.when)),
                  subtitle: Text(s.reasonPt, style: const TextStyle(fontSize: 12)),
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
            ],
            if (_when != null) ...[
              const SizedBox(height: 8),
              Text(
                'Selecionado: ${fmt.format(_when!)}'
                '${_suggestionReason != null ? '\n$_suggestionReason' : ''}',
                style: const TextStyle(height: 1.35),
              ),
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
        OutlinedButton(
          onPressed: () {
            final scheduled = _when;
            if (scheduled == null) {
              setState(() => _error = 'Selecione um horário sugerido ou manual.');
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
    );
  }
}
