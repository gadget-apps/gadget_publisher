import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../core/app_colors.dart';
import '../../settings/data/publisher_settings_service.dart';
import '../data/social_posts_repository.dart';
import '../domain/editorial_strategy.dart';
import '../domain/posting_schedule_policy.dart';
import '../domain/social_post.dart';
import 'widgets/didactic_help.dart';

/// Agenda por marca: cotas da semana, déficits, slots e posts agendados.
/// Per-brand agenda: weekly quotas, deficits, slots and scheduled posts.
class AgendaPage extends StatefulWidget {
  const AgendaPage({super.key});

  @override
  State<AgendaPage> createState() => _AgendaPageState();
}

class _AgendaPageState extends State<AgendaPage> {
  PostBrand _brand = PostBrand.angelsCare;

  @override
  Widget build(BuildContext context) {
    final repo = context.read<SocialPostsRepository>();
    final settings = context.watch<PublisherSettingsService>();
    final activeBrands = settings.settings.enabledBrands;
    final brandChoices =
        activeBrands.isEmpty ? PostBrand.values : activeBrands;
    final selectedBrand =
        brandChoices.contains(_brand) ? _brand : brandChoices.first;
    final dateFmt = DateFormat('dd/MM/yyyy HH:mm');
    final now = DateTime.now();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Agenda por marca'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          tooltip: 'Voltar à agenda semanal',
          onPressed: () => context.go('/'),
        ),
      ),
      body: StreamBuilder<List<SocialPost>>(
        stream: repo.watchQueue(),
        builder: (context, snap) {
          if (snap.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'Erro ao carregar agenda: ${snap.error}',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final all = snap.data!;
          final brandPosts =
              all.where((p) => p.brand == selectedBrand).toList();
          final decision = EditorialStrategy.decide(
            brand: selectedBrand,
            recentPosts: all,
            now: now,
          );
          final scheduled = brandPosts
              .where(
                (p) =>
                    p.scheduleAt != null &&
                    (p.status == PostStatus.aprovado ||
                        p.status == PostStatus.pendente),
              )
              .toList()
            ..sort((a, b) => a.scheduleAt!.compareTo(b.scheduleAt!));
          final upcoming = scheduled
              .where((p) => p.scheduleAt!.isAfter(now))
              .toList();
          final pastDue = scheduled
              .where((p) => !p.scheduleAt!.isAfter(now))
              .toList();

          final behind = EditorialStrategy.formatsBehind(
            brand: selectedBrand,
            recentPosts: all,
            now: now,
          );
          final slotRows = <({PostFormat format, ScheduleSuggestion tip})>[];
          for (final format in behind.isEmpty
              ? PostFormat.values
              : behind) {
            final tip = PostingSchedulePolicy.suggestNext(
              brand: selectedBrand,
              format: format,
              channels: PostingSchedulePolicy.defaultChannels,
              recentSameBrand: brandPosts,
              now: now,
            );
            slotRows.add((format: format, tip: tip));
          }

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
            children: [
              const TipBanner(
                text:
                    'Aqui você vê, por marca, o que já está agendado e o que ainda falta '
                    'na meta semanal. Agendar ainda não publica na Meta — só reserva o horário.',
              ),
              const SizedBox(height: 10),
              const DidacticHelp(
                title: 'Como ler esta agenda',
                body:
                    '• Meta semanal — quantos Feed / Reels / Stories a marca deve ter na semana.\n'
                    '• Feito (7 dias) — o que já entrou na fila nesse período.\n'
                    '• Falta — quanto ainda precisa para fechar a meta.\n'
                    '• Agendados — posts com horário reservado (status Aprovado).\n'
                    '• Próximos horários — sugestão automática (pico BRT, máx. 2/dia, gap ≥ 3h).',
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final b in brandChoices)
                    ChoiceChip(
                      label: Text(b.label),
                      selected: selectedBrand == b,
                      onSelected: (_) => setState(() => _brand = b),
                      selectedColor: AppColors.accent,
                    ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                selectedBrand.label,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: AppColors.text,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Mercado Brasil · ${PostingSchedulePolicy.timezoneLabel}',
                style: const TextStyle(fontSize: 13, color: AppColors.text),
              ),
              const SizedBox(height: 14),
              _SectionCard(
                title: 'Meta da semana (últimos 7 dias)',
                child: Column(
                  children: [
                    for (final format in PostFormat.values) ...[
                      _QuotaRow(
                        format: format,
                        have: decision.countsLast7Days[format] ?? 0,
                        target: decision.quota.targetOf(format),
                        deficit: decision.deficits[format] ?? 0,
                      ),
                      if (format != PostFormat.values.last)
                        const SizedBox(height: 8),
                    ],
                    const SizedBox(height: 10),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        decision.reason,
                        style: const TextStyle(
                          fontSize: 12,
                          height: 1.35,
                          color: AppColors.text,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              _SectionCard(
                title: upcoming.isEmpty
                    ? 'Agendados (nenhum na frente)'
                    : 'Agendados (${upcoming.length})',
                child: upcoming.isEmpty && pastDue.isEmpty
                    ? const Text(
                        'Nenhum post com horário reservado nesta marca. '
                        'Ao aprovar com “Agendar”, ele aparece aqui.',
                        style: TextStyle(fontSize: 13, height: 1.4),
                      )
                    : Column(
                        children: [
                          for (final p in upcoming) ...[
                            _ScheduledTile(
                              post: p,
                              dateLabel: dateFmt.format(p.scheduleAt!),
                              overdue: false,
                              onOpen: () => context.push('/post/${p.id}'),
                            ),
                            if (p != upcoming.last) const Divider(height: 16),
                          ],
                          if (pastDue.isNotEmpty) ...[
                            if (upcoming.isNotEmpty) const Divider(height: 20),
                            const Align(
                              alignment: Alignment.centerLeft,
                              child: Text(
                                'Horário já passou (ainda não publicados)',
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            for (final p in pastDue) ...[
                              _ScheduledTile(
                                post: p,
                                dateLabel: dateFmt.format(p.scheduleAt!),
                                overdue: true,
                                onOpen: () => context.push('/post/${p.id}'),
                              ),
                              if (p != pastDue.last) const Divider(height: 16),
                            ],
                          ],
                        ],
                      ),
              ),
              const SizedBox(height: 12),
              _SectionCard(
                title: 'Próximos horários sugeridos',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var i = 0; i < slotRows.length; i++) ...[
                      _SlotTipRow(
                        format: slotRows[i].format,
                        whenLabel: dateFmt.format(slotRows[i].tip.when),
                        reason: slotRows[i].tip.reasonPt,
                      ),
                      if (i != slotRows.length - 1) const SizedBox(height: 10),
                    ],
                    const SizedBox(height: 8),
                    Text(
                      'Esses horários são sugestão ao aprovar; não criam post sozinhos.',
                      style: TextStyle(
                        fontSize: 12,
                        height: 1.35,
                        color: AppColors.text.withValues(alpha: 0.85),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: () => context.push('/solicitar'),
                icon: const Icon(Icons.auto_awesome),
                label: Text('Solicitar post · ${_brand.label}'),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: AppColors.surface,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 15,
                color: AppColors.text,
              ),
            ),
            const SizedBox(height: 12),
            child,
          ],
        ),
      ),
    );
  }
}

class _QuotaRow extends StatelessWidget {
  const _QuotaRow({
    required this.format,
    required this.have,
    required this.target,
    required this.deficit,
  });

  final PostFormat format;
  final int have;
  final int target;
  final int deficit;

  @override
  Widget build(BuildContext context) {
    final done = deficit <= 0;
    final progress = target <= 0 ? 1.0 : (have / target).clamp(0.0, 1.0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                format.label,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
            Text(
              done ? 'ok $have/$target' : '$have/$target · falta $deficit',
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: done ? AppColors.success : AppColors.text,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: progress,
            minHeight: 8,
            backgroundColor: AppColors.muted,
            color: done ? AppColors.success : AppColors.primary,
          ),
        ),
      ],
    );
  }
}

class _ScheduledTile extends StatelessWidget {
  const _ScheduledTile({
    required this.post,
    required this.dateLabel,
    required this.overdue,
    required this.onOpen,
  });

  final SocialPost post;
  final String dateLabel;
  final bool overdue;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final caption = post.caption.trim().isEmpty
        ? '(sem legenda)'
        : post.caption.trim();
    return InkWell(
      onTap: onOpen,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              overdue ? Icons.schedule_send : Icons.event_available,
              color: overdue ? AppColors.exception : AppColors.primary,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    dateLabel,
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: overdue ? AppColors.exception : AppColors.text,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    post.displayCode,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      fontFamily: 'Consolas',
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${post.format.label} · ${post.status.labelPt}',
                    style: const TextStyle(fontSize: 12),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    caption,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 13, height: 1.35),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right),
          ],
        ),
      ),
    );
  }
}

class _SlotTipRow extends StatelessWidget {
  const _SlotTipRow({
    required this.format,
    required this.whenLabel,
    required this.reason,
  });

  final PostFormat format;
  final String whenLabel;
  final String reason;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.pageBg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.border),
      ),
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${format.label} → $whenLabel',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            Text(
              reason,
              style: const TextStyle(fontSize: 12, height: 1.35),
            ),
          ],
        ),
      ),
    );
  }
}
