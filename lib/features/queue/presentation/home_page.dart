import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../core/app_colors.dart';
import '../../auth/data/auth_service.dart';
import '../../settings/data/publisher_settings_service.dart';
import '../data/social_posts_repository.dart';
import '../domain/editorial_strategy.dart';
import '../domain/fixed_weekly_grid.dart';
import '../domain/post_code.dart';
import '../domain/posting_schedule_policy.dart';
import '../domain/social_post.dart';
import 'widgets/didactic_help.dart';

/// Home: calendário macro (todas as marcas × dias da semana).
/// Home: macro calendar (all brands × weekdays).
class HomePage extends StatefulWidget {
  const HomePage({super.key, this.focusDay});

  /// Dia a focar no panorama (`yyyy-MM-dd`) — ex.: após agendar.
  /// Day to focus on the panorama (`yyyy-MM-dd`) — e.g. after scheduling.
  final String? focusDay;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  /// Segunda-feira da semana visível (BRT local do browser).
  /// Monday of the visible week (browser-local BRT).
  late DateTime _weekStart;

  static const _weekdayPt = [
    'Seg',
    'Ter',
    'Qua',
    'Qui',
    'Sex',
    'Sáb',
    'Dom',
  ];

  @override
  void initState() {
    super.initState();
    final focus = FixedWeeklyGrid.tryParseDayKey(widget.focusDay);
    _weekStart = _mondayOf(focus ?? DateTime.now());
  }

  DateTime _mondayOf(DateTime d) {
    final day = DateTime(d.year, d.month, d.day);
    return day.subtract(Duration(days: day.weekday - DateTime.monday));
  }

  bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  String _dayKey(DateTime day) =>
      '${day.year.toString().padLeft(4, '0')}-'
      '${day.month.toString().padLeft(2, '0')}-'
      '${day.day.toString().padLeft(2, '0')}';

  /// FAB / menu: Automatizado (grade), Avulso ou Repostagem.
  /// FAB / menu: Automated (grid), one-off, or repost clone.
  Future<void> _openNewPostMenu(BuildContext context) async {
    final choice = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8, 0, 8, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const ListTile(
                  title: Text(
                    'Novo post',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                  subtitle: Text('Escolha só uma opção'),
                ),
                ListTile(
                  leading: Icon(Icons.calendar_month, color: _brandColor(PostBrand.angelsCare)),
                  title: const Text('Automatizado'),
                  subtitle: const Text(
                    'Próximo horário da grade · texto → still → publicar',
                  ),
                  onTap: () => Navigator.pop(ctx, 'auto'),
                ),
                ListTile(
                  leading: const Icon(Icons.flash_on, color: AppColors.primary),
                  title: const Text('Avulso'),
                  subtitle: const Text(
                    'Fora da grade · marca e formato livres',
                  ),
                  onTap: () => Navigator.pop(ctx, 'avulso'),
                ),
                ListTile(
                  leading: const Icon(Icons.replay, color: AppColors.primary),
                  title: const Text('Repostagem'),
                  subtitle: const Text(
                    'Reutilizar still e legenda · novo ID',
                  ),
                  onTap: () => Navigator.pop(ctx, 'repost'),
                ),
              ],
            ),
          ),
        );
      },
    );
    if (!context.mounted || choice == null) return;
    if (choice == 'avulso') {
      context.push('/solicitar?mode=avulso');
      return;
    }
    if (choice == 'repost') {
      context.push('/repost');
      return;
    }
    await _pickAutomatedSlot(context);
  }

  /// Aplica a grade: abre o próximo slot livre a partir de agora, sem escolha.
  /// Applies the grid: opens the next free slot from now, no picker.
  Future<void> _pickAutomatedSlot(BuildContext context) async {
    final repo = context.read<SocialPostsRepository>();
    final settings = context.read<PublisherSettingsService>();
    final all = await repo.watchQueue().first;
    if (!context.mounted) return;
    final now = DateTime.now();
    final options = <({FixedEditorialSlot slot, DateTime day, DateTime when})>[];
    final activeBrands = settings.settings.enabledBrands;

    // Sempre a partir da segunda da semana civil atual — não do foco do panorama.
    // Always from this civil week's Monday — not the panorama focus.
    final fromMonday = _mondayOf(now);
    for (var weekOffset = 0; weekOffset < 4; weekOffset++) {
      final weekMonday = fromMonday.add(Duration(days: weekOffset * 7));
      for (var i = 0; i < 7; i++) {
        final dayDate = DateTime(
          weekMonday.year,
          weekMonday.month,
          weekMonday.day,
        ).add(Duration(days: i));
        for (final brand in activeBrands) {
          final dayPosts = all.where(
            (p) =>
                p.brand == brand &&
                p.calendarAt != null &&
                _sameDay(p.calendarAt!, dayDate) &&
                (p.status == PostStatus.aprovado ||
                    p.status == PostStatus.pendente ||
                    p.status == PostStatus.publicado ||
                    p.status == PostStatus.usoExterno),
          );
          final covered = dayPosts.map((p) => p.format).toSet();
          for (final slot in FixedWeeklyGrid.slotsFor(
            brand: brand,
            day: dayDate,
          )) {
            if (slot.isChannelMirror) continue;
            if (covered.contains(slot.format)) continue;
            final when = DateTime(
              dayDate.year,
              dayDate.month,
              dayDate.day,
              slot.hour,
              slot.minute,
            );
            // Só slots com data/hora ainda à frente de agora.
            // Only slots whose date/time is still ahead of now.
            if (!when.isAfter(now)) continue;
            options.add((slot: slot, day: dayDate, when: when));
          }
        }
      }
    }

    options.sort((a, b) => a.when.compareTo(b.when));

    if (!context.mounted) return;
    if (activeBrands.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Nenhuma marca ativa. Ligue ao menos uma em Configurações.',
          ),
        ),
      );
      return;
    }
    if (options.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Nenhum slot livre a partir de agora nas próximas semanas. '
            'Use Post avulso.',
          ),
        ),
      );
      return;
    }

    final next = options.first;
    // Uri.queryParameters codifica `:` do horário — evita perder time na URL.
    // Uri.queryParameters encodes time `:` — avoids dropping time from the URL.
    final q = Uri(
      path: '/solicitar',
      queryParameters: {
        'brand': next.slot.brand.id,
        'format': next.slot.format.id,
        'day': _dayKey(next.day),
        'time': next.slot.timeLabel,
      },
    );
    context.push(q.toString());
  }

  Color _brandColor(PostBrand brand) {
    switch (brand) {
      case PostBrand.angelsCare:
        return const Color(0xFFE65100);
      case PostBrand.gadgetApps:
        return const Color(0xFF1565C0);
      case PostBrand.diariaSegura:
        return const Color(0xFF1B6CA8);
    }
  }

  /// Grade macro: só resultado publicado/baixado/erro de publish.
  /// Macro grid: only published/downloaded/publish-error outcomes.
  ///
  /// Pendente/aprovado NÃO preenchem o spot (ficam na Fila) — evita parecer
  /// “já pronto” antes do Meta. Occupancy ao clicar Gerar ainda abre o post.
  /// Pending/approved do NOT fill the spot (stay in Queue) — avoids looking
  /// “already ready” before Meta. Clicking Gerar still opens the occupying post.
  List<SocialPost> _scheduledInWeek(List<SocialPost> all) {
    final end = _weekStart.add(const Duration(days: 7));
    return all.where((p) {
      final at = p.calendarAt;
      if (at == null) return false;
      switch (p.status) {
        case PostStatus.publicado:
        case PostStatus.usoExterno:
        case PostStatus.erro:
          break;
        default:
          return false;
      }
      return !at.isBefore(_weekStart) && at.isBefore(end);
    }).toList()
      ..sort((a, b) => a.calendarAt!.compareTo(b.calendarAt!));
  }

  /// Post que já ocupa o slot (produção) mas ainda não aparece na grade.
  /// Post that already occupies the slot (in production) but is not on the grid yet.
  SocialPost? _occupyingSlotPost({
    required List<SocialPost> all,
    required PostBrand brand,
    required PostFormat format,
    required DateTime day,
  }) {
    SocialPost? best;
    for (final p in all) {
      if (p.brand != brand || p.format != format) continue;
      if (!PostCode.statusCountsTowardSequence(p.status)) continue;
      // Já na grade (publicado/baixado/erro): o post-it cuida do clique.
      // Already on the grid (published/downloaded/error): the post-it handles tap.
      if (p.status == PostStatus.publicado ||
          p.status == PostStatus.usoExterno ||
          p.status == PostStatus.erro) {
        continue;
      }
      final at = p.calendarAt;
      if (at == null || !_sameDay(at, day)) continue;
      best = p;
    }
    return best;
  }

  /// Formato “real” do slot (YouTube→Reels, Threads→Feed).
  /// Real format for the slot (YouTube→Reels, Threads→Feed).
  PostFormat _productionFormatForSlot(FixedEditorialSlot slot) {
    if (slot.youtubeMirror) return PostFormat.reels;
    if (slot.threadsMirror) return PostFormat.feed;
    return slot.format;
  }

  /// Em produção neste post-it (inclui espelhos YT/Threads).
  /// In production on this post-it (includes YT/Threads mirrors).
  SocialPost? _occupyingForGridSlot({
    required List<SocialPost> all,
    required FixedEditorialSlot slot,
    required DateTime day,
  }) {
    return _occupyingSlotPost(
      all: all,
      brand: slot.brand,
      format: _productionFormatForSlot(slot),
      day: day,
    );
  }

  bool _needsOperatorAction(SocialPost p) {
    return p.status == PostStatus.revisaoPrompt ||
        p.status == PostStatus.aguardandoStillCursor ||
        p.status == PostStatus.revisaoStill ||
        p.status == PostStatus.aguardandoArteCursor ||
        p.status == PostStatus.pendente ||
        p.status == PostStatus.erroGeracao ||
        p.status == PostStatus.erro ||
        p.status == PostStatus.gerando ||
        p.status == PostStatus.gerandoStill;
  }

  List<SocialPost> _actionNeededPosts(List<SocialPost> all) {
    final epoch = DateTime.fromMillisecondsSinceEpoch(0);
    return all.where(_needsOperatorAction).toList()
      ..sort((a, b) {
        final aAt = a.calendarAt ?? a.createdAt ?? epoch;
        final bAt = b.calendarAt ?? b.createdAt ?? epoch;
        return bAt.compareTo(aAt);
      });
  }

  int _actionNeededCount(List<SocialPost> all) =>
      _actionNeededPosts(all).length;

  /// Aviso superior / spot em andamento: abre a edição (1 item) ou a fila.
  /// Top banner / in-progress spot: opens edit (1 item) or the queue.
  void _openActionNeededOrQueue(List<SocialPost> all) {
    final items = _actionNeededPosts(all);
    if (items.length == 1) {
      context.push('/post/${items.first.id}');
      return;
    }
    context.push('/fila');
  }

  int _publishFailureCount(List<SocialPost> all) =>
      all.where((p) => p.isPublishFailure).length;

  int _publishQueuedCount(List<SocialPost> all) => all
      .where(
        (p) =>
            p.status == PostStatus.aprovado &&
            (p.statusPublishQueued ||
                (p.scheduleAt != null &&
                    !p.scheduleAt!.isAfter(DateTime.now()))),
      )
      .length;

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthService>();
    final repo = context.read<SocialPostsRepository>();
    final timeFmt = DateFormat('HH:mm');
    final rangeFmt = DateFormat('dd/MM');
    final weekEnd = _weekStart.add(const Duration(days: 6));
    final today = DateTime.now();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Gadget Publisher · Agenda macro'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Center(
              child: Text(
                auth.displayLabel,
                style: const TextStyle(fontSize: 12),
              ),
            ),
          ),
        ],
      ),
      drawer: Drawer(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            const DrawerHeader(
              decoration: BoxDecoration(color: AppColors.primary),
              child: Align(
                alignment: Alignment.bottomLeft,
                child: Text(
                  'Menus',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.calendar_view_week),
              title: const Text('Agenda macro (início)'),
              selected: true,
              onTap: () => Navigator.pop(context),
            ),
            ListTile(
              leading: const Icon(Icons.view_list_outlined),
              title: const Text('Fila / histórico'),
              subtitle: const Text('Cards, filtros e exclusão'),
              onTap: () {
                Navigator.pop(context);
                context.push('/fila');
              },
            ),
            ListTile(
              leading: const Icon(Icons.insights_outlined),
              title: const Text('Metas por marca'),
              subtitle: const Text('Cotas, déficits e slots'),
              onTap: () {
                Navigator.pop(context);
                context.push('/agenda');
              },
            ),
            ListTile(
              leading: const Icon(Icons.add_circle_outline),
              title: const Text('Novo post'),
              subtitle: const Text('Automatizado, avulso ou repostagem'),
              onTap: () {
                Navigator.pop(context);
                _openNewPostMenu(context);
              },
            ),
            ListTile(
              leading: const Icon(Icons.settings_outlined),
              title: const Text('Configurações'),
              subtitle: const Text('Ativar / pausar marcas'),
              onTap: () {
                Navigator.pop(context);
                context.push('/configuracoes');
              },
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openNewPostMenu(context),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Novo post'),
      ),
      body: Consumer<PublisherSettingsService>(
        builder: (context, settingsSvc, _) {
          final activeBrands = settingsSvc.settings.enabledBrands;
          return StreamBuilder<List<SocialPost>>(
        stream: repo.watchQueue(),
        builder: (context, snap) {
          if (snap.hasError) {
            return Center(child: Text('Erro: ${snap.error}'));
          }
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final all = snap.data!;
          final weekPosts = _scheduledInWeek(all);
          final actionCount = _actionNeededCount(all);
          final publishFails = _publishFailureCount(all);
          final publishQueued = _publishQueuedCount(all);

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
            children: [
              const TipBanner(
                text:
                    'Grade: spot só preenche depois de publicado/baixado. '
                    'Antes disso o post fica na Fila (clique Gerar abre o que já existe). '
                    'Threads = espelho do Feed; YouTube = espelho do Reels.',
              ),
              const SizedBox(height: 10),
              if (publishFails > 0)
                Card(
                  color: const Color(0xFFFFEBEE),
                  child: ListTile(
                    leading: const Icon(
                      Icons.error_outline,
                      color: AppColors.exception,
                    ),
                    title: Text(
                      '$publishFails falha(s) na publicação Meta',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: const Text(
                      'Abra o post na fila → “Tentar publicar de novo”.',
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => context.push('/fila'),
                  ),
                ),
              if (publishQueued > 0) ...[
                const SizedBox(height: 8),
                Card(
                  color: const Color(0xFFE3F2FD),
                  child: ListTile(
                    leading: const Icon(Icons.schedule_send),
                    title: Text(
                      '$publishQueued na fila / horário vencido',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: const Text(
                      'O worker publica em até ~5 min (ou no detalhe do post).',
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => context.push('/fila'),
                  ),
                ),
              ],
              if (actionCount > 0) ...[
                const SizedBox(height: 8),
                Card(
                  color: const Color(0xFFFFF3E0),
                  child: ListTile(
                    leading: const Icon(
                      Icons.priority_high,
                      color: Color(0xFFE65100),
                    ),
                    title: Text(
                      '$actionCount item(ns) pedem ação na fila',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      actionCount == 1
                          ? 'Toque para abrir a edição deste post.'
                          : 'Revisão, still, pendente ou erro — abra a fila.',
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => _openActionNeededOrQueue(all),
                  ),
                ),
              ],
              const SizedBox(height: 12),
              Row(
                children: [
                  IconButton(
                    tooltip: 'Semana anterior',
                    onPressed: () => setState(
                      () => _weekStart =
                          _weekStart.subtract(const Duration(days: 7)),
                    ),
                    icon: const Icon(Icons.chevron_left),
                  ),
                  Expanded(
                    child: Column(
                      children: [
                        Text(
                          'Semana ${rangeFmt.format(_weekStart)} – ${rangeFmt.format(weekEnd)}',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 16,
                          ),
                        ),
                        Text(
                          'Todas as marcas · ${PostingSchedulePolicy.timezoneLabel}',
                          style: const TextStyle(fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Próxima semana',
                    onPressed: () => setState(
                      () =>
                          _weekStart = _weekStart.add(const Duration(days: 7)),
                    ),
                    icon: const Icon(Icons.chevron_right),
                  ),
                  TextButton(
                    onPressed: () => setState(
                      () => _weekStart = _mondayOf(DateTime.now()),
                    ),
                    child: const Text('Hoje'),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if (activeBrands.isEmpty)
                const Card(
                  color: Color(0xFFFFF3E0),
                  child: ListTile(
                    leading: Icon(Icons.pause_circle_outline),
                    title: Text(
                      'Todas as marcas pausadas',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      'Ative pelo menos uma em Configurações para usar a grade.',
                    ),
                  ),
                )
              else
                Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  children: [
                    for (final brand in activeBrands)
                      _BrandQuotaChip(
                        brand: brand,
                        color: _brandColor(brand),
                        decision: EditorialStrategy.decide(
                          brand: brand,
                          recentPosts: all,
                          now: today,
                        ),
                      ),
                  ],
                ),
              const SizedBox(height: 10),
              const DidacticHelp(
                title: 'Como ler o panorama',
                body:
                    'Clique no Feed/Reels do dia = gera aquele slot (ou abre se já estiver em produção).\n'
                    'Post-it sólido na grade = só depois de publicado / baixado (ou erro Meta).\n'
                    'Spot “Gerar” com post em andamento = abre a edição (igual ao aviso laranja).\n'
                    'Pendente/aprovado ficam na Fila visualmente — o spot só “fecha” ao publicar.\n'
                    'FAB Novo post = Automatizado, Avulso ou Repostagem.\n'
                    'Reels/YouTube=MOTION · Feed/Threads=STILL. Threads espelha Feed; YouTube espelha Reels.\n'
                    'Cores: laranja AC · azul GAT · verde DS. Marcas pausadas somem (Configurações).',
              ),
              const SizedBox(height: 12),
              _MacroWeekGrid(
                weekStart: _weekStart,
                weekdayLabels: _weekdayPt,
                today: today,
                posts: weekPosts,
                brands: activeBrands,
                timeFmt: timeFmt,
                brandColor: _brandColor,
                sameDay: _sameDay,
                onOpen: (id) => context.push('/post/$id'),
                onOpenSlot: (slot, day) {
                  // Em andamento neste slot (Reels/Feed ou espelho YT/Threads) → edição.
                  // In progress on this slot (Reels/Feed or YT/Threads mirror) → edit.
                  final occupying = _occupyingForGridSlot(
                    all: all,
                    slot: slot,
                    day: day,
                  );
                  if (occupying != null) {
                    context.push('/post/${occupying.id}');
                    return;
                  }
                  // Dia ou horário do slot já passou → sem geração nova.
                  // Slot day or time already passed → no new generation.
                  if (FixedWeeklyGrid.isPastGridScheduleAt(
                    day: day,
                    hour: slot.hour,
                    minute: slot.minute,
                    now: today,
                  )) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Horário passado: não dá para gerar material neste slot. '
                          'Use um horário ainda futuro da grade.',
                        ),
                      ),
                    );
                    return;
                  }
                  // YouTube/Threads vazios: só avisam se ainda não há peça-fonte.
                  // Empty YouTube/Threads: only warn when the source piece is missing.
                  if (slot.youtubeMirror) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'YouTube reusa o vídeo do Reels. '
                          'Gere o post-it Reels deste horário primeiro.',
                        ),
                      ),
                    );
                    return;
                  }
                  if (slot.threadsMirror) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Threads reusa a still do Feed. '
                          'Gere o post-it Feed deste horário primeiro.',
                        ),
                      ),
                    );
                    return;
                  }
                  final dayKey =
                      '${day.year.toString().padLeft(4, '0')}-'
                      '${day.month.toString().padLeft(2, '0')}-'
                      '${day.day.toString().padLeft(2, '0')}';
                  // Sempre o dia do post-it (ex. 15/12 → day=2026-12-15).
                  // Always the post-it day (e.g. 15/12 → day=2026-12-15).
                  final q = Uri(
                    path: '/solicitar',
                    queryParameters: {
                      'brand': slot.brand.id,
                      'format': slot.format.id,
                      'day': dayKey,
                      'time': slot.timeLabel,
                    },
                  );
                  context.push(q.toString());
                },
              ),
            ],
          );
        },
          );
        },
      ),
    );
  }
}

class _BrandQuotaChip extends StatelessWidget {
  const _BrandQuotaChip({
    required this.brand,
    required this.color,
    required this.decision,
  });

  final PostBrand brand;
  final Color color;
  final FormatDecision decision;

  @override
  Widget build(BuildContext context) {
    final f = decision.countsLast7Days[PostFormat.feed] ?? 0;
    final r = decision.countsLast7Days[PostFormat.reels] ?? 0;
    final s = decision.countsLast7Days[PostFormat.stories] ?? 0;
    final q = decision.quota;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.45)),
      ),
      child: Text(
        '${brand.label}: ${f + r + s}/3 · '
        'Feed $f/${q.feed} · Reels $r/${q.reels}'
        '${q.stories > 0 ? ' · Stories $s/${q.stories}' : ''}',
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}

class _MacroWeekGrid extends StatelessWidget {
  const _MacroWeekGrid({
    required this.weekStart,
    required this.weekdayLabels,
    required this.today,
    required this.posts,
    required this.brands,
    required this.timeFmt,
    required this.brandColor,
    required this.sameDay,
    required this.onOpen,
    required this.onOpenSlot,
  });

  final DateTime weekStart;
  final List<String> weekdayLabels;
  final DateTime today;
  final List<SocialPost> posts;
  /// Só marcas ativas nas Configurações.
  /// Only brands enabled in Settings.
  final List<PostBrand> brands;
  final DateFormat timeFmt;
  final Color Function(PostBrand) brandColor;
  final bool Function(DateTime, DateTime) sameDay;
  final void Function(String id) onOpen;
  final void Function(FixedEditorialSlot slot, DateTime day) onOpenSlot;

  static const _brandColWidth = 118.0;
  static const _dayColWidth = 132.0;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Table(
        defaultVerticalAlignment: TableCellVerticalAlignment.top,
        columnWidths: {
          0: const FixedColumnWidth(_brandColWidth),
          for (var i = 0; i < 7; i++)
            i + 1: const FixedColumnWidth(_dayColWidth),
        },
        border: TableBorder.all(color: AppColors.border, width: 1),
        children: [
          TableRow(
            decoration: const BoxDecoration(color: AppColors.muted),
            children: [
              const _HeadCell('Marca'),
              for (var i = 0; i < 7; i++)
                _HeadCell(
                  '${weekdayLabels[i]}\n${DateFormat('dd/MM').format(weekStart.add(Duration(days: i)))}',
                  highlight: sameDay(
                    weekStart.add(Duration(days: i)),
                    today,
                  ),
                ),
            ],
          ),
          for (final brand in brands)
            TableRow(
              children: [
                _BrandLabelCell(
                  brand: brand,
                  color: brandColor(brand),
                ),
                for (var i = 0; i < 7; i++)
                  () {
                    final day = weekStart.add(Duration(days: i));
                    final dayKey = DateTime(day.year, day.month, day.day);
                    final dayPosts = posts
                        .where(
                          (p) =>
                              p.brand == brand &&
                              p.calendarAt != null &&
                              sameDay(p.calendarAt!, day),
                        )
                        .toList();
                    final daySlots = FixedWeeklyGrid.slotsFor(
                      brand: brand,
                      day: dayKey,
                    );
                    return _DayBrandCell(
                      dayPosts: dayPosts,
                      daySlots: daySlots,
                      color: brandColor(brand),
                      timeFmt: timeFmt,
                      isToday: sameDay(day, today),
                      now: today,
                      day: dayKey,
                      onOpen: onOpen,
                      onOpenSlot: (slot) => onOpenSlot(slot, dayKey),
                    );
                  }(),
              ],
            ),
        ],
      ),
    );
  }
}

class _HeadCell extends StatelessWidget {
  const _HeadCell(this.text, {this.highlight = false});

  final String text;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: highlight ? AppColors.accent.withValues(alpha: 0.35) : null,
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: const TextStyle(
          fontWeight: FontWeight.w800,
          fontSize: 12,
          height: 1.25,
        ),
      ),
    );
  }
}

class _BrandLabelCell extends StatelessWidget {
  const _BrandLabelCell({required this.brand, required this.color});

  final PostBrand brand;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: color.withValues(alpha: 0.08),
      padding: const EdgeInsets.all(10),
      constraints: const BoxConstraints(minHeight: 88),
      alignment: Alignment.centerLeft,
      child: Text(
        brand.label,
        style: TextStyle(
          fontWeight: FontWeight.w800,
          fontSize: 13,
          color: color,
        ),
      ),
    );
  }
}

class _DayBrandCell extends StatelessWidget {
  const _DayBrandCell({
    required this.dayPosts,
    required this.daySlots,
    required this.color,
    required this.timeFmt,
    required this.isToday,
    required this.now,
    required this.day,
    required this.onOpen,
    required this.onOpenSlot,
  });

  final List<SocialPost> dayPosts;
  final List<FixedEditorialSlot> daySlots;
  final Color color;
  final DateFormat timeFmt;
  final bool isToday;
  final DateTime now;
  final DateTime day;
  final void Function(String id) onOpen;
  final void Function(FixedEditorialSlot slot) onOpenSlot;

  bool _slotPast(FixedEditorialSlot slot) => FixedWeeklyGrid.isPastGridScheduleAt(
        day: day,
        hour: slot.hour,
        minute: slot.minute,
        now: now,
      );

  GridSpotKind _kind({
    required bool slotPast,
    required bool hasPost,
    bool publishFailed = false,
  }) =>
      FixedWeeklyGrid.spotKind(
        slotPast: slotPast,
        hasPost: hasPost,
        publishFailed: publishFailed,
      );

  String _postFooter(SocialPost post) =>
      '${post.displayCode} · ${post.queueStatusLabelPt}';

  SocialPost? _metaPostFor(FixedEditorialSlot slot) {
    for (final p in dayPosts) {
      if (p.format == slot.format) return p;
    }
    return null;
  }

  /// YouTube espelha o Reels do mesmo dia (mesmo post/vídeo).
  /// YouTube mirrors that day's Reels (same post/video).
  SocialPost? _reelsMirrorPost() {
    for (final p in dayPosts) {
      if (p.format == PostFormat.reels) return p;
    }
    return null;
  }

  /// Threads espelha o Feed do mesmo dia (mesma still).
  /// Threads mirrors that day's Feed (same still).
  SocialPost? _feedMirrorPost() {
    for (final p in dayPosts) {
      if (p.format == PostFormat.feed) return p;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    if (daySlots.isEmpty && dayPosts.isEmpty) {
      return Container(
        color: isToday ? AppColors.muted.withValues(alpha: 0.35) : Colors.white,
        padding: const EdgeInsets.all(6),
        constraints: const BoxConstraints(minHeight: 88),
        child: Center(
          child: Text(
            '·',
            style: TextStyle(
              color: AppColors.text.withValues(alpha: 0.25),
            ),
          ),
        ),
      );
    }

    final cards = <Widget>[];
    for (final slot in daySlots) {
      final past = _slotPast(slot);
      if (slot.youtubeMirror) {
        final reels = _reelsMirrorPost();
        final kind = _kind(
          slotPast: past,
          hasPost: reels != null,
          publishFailed: reels?.gridPublishFailed == true,
        );
        if (reels != null) {
          // Passado+post: verde/erro; futuro: marca → detalhe.
          // Past+post: green/error; future: brand → detail.
          cards.add(
            _PostItCard(
              color: color,
              kind: kind,
              filled: true,
              title: 'YouTube',
              subtitle: timeFmt.format(reels.calendarAt!),
              footer: reels.gridPublishFailed
                  ? _postFooter(reels)
                  : reels.youtubeGridFooter,
              onTap: () => onOpen(reels.id),
            ),
          );
        } else {
          cards.add(
            _PostItCard(
              color: color,
              kind: kind,
              filled: false,
              title: 'YouTube',
              subtitle: slot.timeLabel,
              footer: kind == GridSpotKind.brandActive ? 'segue Reels' : '',
              onTap: () => onOpenSlot(slot),
            ),
          );
        }
      } else if (slot.threadsMirror) {
        final feed = _feedMirrorPost();
        final kind = _kind(
          slotPast: past,
          hasPost: feed != null,
          publishFailed: feed?.gridPublishFailed == true,
        );
        if (feed != null) {
          cards.add(
            _PostItCard(
              color: color,
              kind: kind,
              filled: true,
              title: 'Threads',
              subtitle: timeFmt.format(feed.calendarAt!),
              footer: _postFooter(feed),
              onTap: () => onOpen(feed.id),
            ),
          );
        } else {
          cards.add(
            _PostItCard(
              color: color,
              kind: kind,
              filled: false,
              title: 'Threads',
              subtitle: slot.timeLabel,
              footer: kind == GridSpotKind.brandActive ? 'segue Feed' : '',
              onTap: () => onOpenSlot(slot),
            ),
          );
        }
      } else {
        final post = _metaPostFor(slot);
        final kind = _kind(
          slotPast: past,
          hasPost: post != null,
          publishFailed: post?.gridPublishFailed == true,
        );
        if (post != null) {
          cards.add(
            _PostItCard(
              color: color,
              kind: kind,
              filled: true,
              title: post.format.label,
              subtitle: timeFmt.format(post.calendarAt!),
              footer: _postFooter(post),
              onTap: () => onOpen(post.id),
            ),
          );
        } else {
          cards.add(
            _PostItCard(
              color: color,
              kind: kind,
              filled: false,
              title: slot.gridLabel,
              subtitle: slot.timeLabel,
              footer: kind == GridSpotKind.brandActive ? 'Gerar' : '',
              onTap: () => onOpenSlot(slot),
            ),
          );
        }
      }
    }

    // Avulso / fora da grade no mesmo dia.
    // One-off / off-grid posts on the same day.
    final slottedFormats = daySlots
        .where((s) => !s.isChannelMirror)
        .map((s) => s.format)
        .toSet();
    for (final p in dayPosts) {
      if (slottedFormats.contains(p.format)) continue;
      final at = p.calendarAt;
      final past = at != null && at.isBefore(now);
      cards.add(
        _PostItCard(
          color: color,
          kind: _kind(
            slotPast: past,
            hasPost: true,
            publishFailed: p.gridPublishFailed,
          ),
          filled: true,
          title: p.format.label,
          subtitle: timeFmt.format(p.calendarAt!),
          footer: _postFooter(p),
          onTap: () => onOpen(p.id),
        ),
      );
    }

    return Container(
      color: isToday ? AppColors.muted.withValues(alpha: 0.35) : Colors.white,
      padding: const EdgeInsets.all(6),
      constraints: const BoxConstraints(minHeight: 88),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < cards.length; i++) ...[
            if (i > 0) const SizedBox(height: 4),
            cards[i],
          ],
        ],
      ),
    );
  }
}

/// Post-it da grade: tipo + horário; estilo por [GridSpotKind].
/// Grid post-it: type + time; style from [GridSpotKind].
class _PostItCard extends StatelessWidget {
  const _PostItCard({
    required this.color,
    required this.kind,
    required this.filled,
    required this.title,
    required this.subtitle,
    required this.footer,
    this.onTap,
  });

  final Color color;
  final GridSpotKind kind;
  final bool filled;
  final String title;
  final String subtitle;
  final String footer;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final pastFilled = kind == GridSpotKind.pastWithPost;
    final publishFailed = kind == GridSpotKind.publishFailed;
    final readOnly = kind == GridSpotKind.brandReadOnly;
    // Passado+post = verde; erro publicação = vermelho; passado vazio = cinza.
    // Past+post = green; publish error = red; past empty = grey.
    const pastSuccessInk = Color(0xFF1B5E20);
    const pastSuccessFill = Color(0xFFC8E6C9);
    const pastSuccessBorder = Color(0xFF66BB6A);
    const failInk = Color(0xFFB71C1C);
    const failFill = Color(0xFFFFCDD2);
    const failBorder = Color(0xFFE57373);
    const pastEmptyInk = Color(0xFF9E9E9E);
    const pastEmptyFill = Color(0xFFF5F5F5);
    const pastEmptyBorder = Color(0xFFBDBDBD);
    final Color ink;
    final Color fill;
    final Color border;
    if (publishFailed) {
      ink = failInk;
      fill = failFill;
      border = failBorder;
    } else if (pastFilled) {
      ink = pastSuccessInk;
      fill = pastSuccessFill;
      border = pastSuccessBorder;
    } else if (readOnly) {
      ink = pastEmptyInk;
      fill = pastEmptyFill;
      border = pastEmptyBorder;
    } else {
      ink = color;
      fill = filled
          ? color.withValues(alpha: 0.16)
          : color.withValues(alpha: 0.05);
      border = color.withValues(alpha: filled ? 0.55 : 0.85);
    }
    return Material(
      color: fill,
      borderRadius: BorderRadius.circular(6),
      child: InkWell(
        borderRadius: BorderRadius.circular(6),
        onTap: readOnly ? null : onTap,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 7),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(6),
            border: Border.all(
              color: border,
              width: filled || pastFilled || publishFailed ? 1 : 1.4,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                title,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w900,
                  color: ink,
                  height: 1.1,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: ink.withValues(alpha: 0.9),
                  height: 1.1,
                ),
              ),
              if (footer.isNotEmpty) ...[
                const SizedBox(height: 3),
                Text(
                  footer,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: ink.withValues(alpha: 0.75),
                    height: 1.1,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
