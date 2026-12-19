import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../core/app_colors.dart';
import '../../auth/data/auth_service.dart';
import '../../settings/data/publisher_settings_service.dart';
import '../data/social_posts_repository.dart';
import '../domain/calendar_focus.dart';
import '../domain/editorial_strategy.dart';
import '../domain/fixed_weekly_grid.dart';
import '../domain/grid_slot_post_match.dart';
import '../domain/post_code.dart';
import '../domain/posting_schedule_policy.dart';
import '../domain/social_post.dart';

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

  static const _weekdayPt = ['Seg', 'Ter', 'Qua', 'Qui', 'Sex', 'Sáb', 'Dom'];

  @override
  void initState() {
    super.initState();
    // ?day= só é respeitado se o app pediu (fim de post). F5 / link → semana de hoje.
    // ?day= is honored only if the app asked (post finished). F5 / link → today's week.
    final hadDay = (widget.focusDay ?? '').trim().isNotEmpty;
    final focus = FixedWeeklyGrid.tryParseDayKey(
      CalendarFocus.consume(widget.focusDay),
    );
    _weekStart = _mondayOf(focus ?? DateTime.now());
    if (hadDay && focus == null) {
      // Limpa o ?day= antigo da URL para o próximo F5 também cair em hoje.
      // Clears the stale ?day= from the URL so the next F5 also lands on today.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) context.go('/');
      });
    }
  }

  @override
  void didUpdateWidget(covariant HomePage oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Query ?day= mudou (voltar do post com fromDay) → reabrir essa semana.
    // Query ?day= changed (back from post with fromDay) → reopen that week.
    if (widget.focusDay != oldWidget.focusDay) {
      final focus = FixedWeeklyGrid.tryParseDayKey(
        CalendarFocus.consume(widget.focusDay),
      );
      if (focus != null) {
        setState(() => _weekStart = _mondayOf(focus));
      }
    }
  }

  /// Abre o post empilhando a rota e gravando a semana visível para o voltar.
  /// Opens the post by pushing the route and recording the visible week for back.
  void _openPostKeepingWeek(String id) {
    final fromDay = _dayKey(_weekStart);
    context.push('/post/$id?fromDay=$fromDay');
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
                  leading: Icon(
                    Icons.calendar_month,
                    color: _brandColor(PostBrand.angelsCare),
                  ),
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
                  subtitle: const Text('Reutilizar still e legenda · novo ID'),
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
    final options =
        <({FixedEditorialSlot slot, DateTime day, DateTime when})>[];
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
        return const Color(0xFF795548);
      case PostBrand.diariaSegura:
        return const Color(0xFF1565C0);
    }
  }

  /// Grade: resultado publicado/baixado/erro Meta (spot “fechado”).
  /// Grid: published/downloaded/Meta-error outcome (spot “closed”).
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
    }).toList()..sort((a, b) => a.calendarAt!.compareTo(b.calendarAt!));
  }

  /// Grade: em produção (não publicado) — não parece “Gerar” vazio nem “Publicado”.
  /// Grid: in production (not published) — not empty “Gerar” nor “Published”.
  List<SocialPost> _productionInWeek(List<SocialPost> all) {
    final end = _weekStart.add(const Duration(days: 7));
    return all.where((p) {
      final at = p.calendarAt;
      if (at == null) return false;
      if (!PostCode.statusCountsTowardSequence(p.status)) return false;
      if (p.status == PostStatus.publicado ||
          p.status == PostStatus.usoExterno ||
          p.status == PostStatus.erro) {
        return false;
      }
      return !at.isBefore(_weekStart) && at.isBefore(end);
    }).toList()..sort((a, b) => a.calendarAt!.compareTo(b.calendarAt!));
  }

  /// Rodapé curto do post-it em produção (antes do Meta).
  /// Short in-production post-it footer (before Meta).
  static String productionSpotFooter(SocialPost post) {
    final code = post.displayCode;
    switch (post.status) {
      case PostStatus.aprovado:
        return '$code · agendado';
      case PostStatus.pendente:
        return '$code · programar';
      case PostStatus.revisaoPrompt:
        return '$code · texto';
      case PostStatus.aguardandoStillCursor:
      case PostStatus.revisaoStill:
        return '$code · still';
      case PostStatus.aguardandoArteCursor:
      case PostStatus.gerando:
      case PostStatus.gerandoStill:
        return '$code · arte';
      case PostStatus.erroGeracao:
        return '$code · erro arte';
      default:
        return '$code · em produção';
    }
  }

  /// Post que já ocupa o slot (produção) — mesmo dia + horário do post-it.
  /// Post that already occupies the slot (production) — same day + post-it time.
  SocialPost? _occupyingSlotPost({
    required List<SocialPost> all,
    required PostBrand brand,
    required PostFormat format,
    required DateTime day,
    required int hour,
    required int minute,
  }) {
    return pickPostForGridSlot(
      candidates: all.where((p) {
        if (p.brand != brand || p.format != format) return false;
        if (!PostCode.statusCountsTowardSequence(p.status)) return false;
        // Já na grade (publicado/baixado/erro): o post-it cuida do clique.
        // Already on the grid (published/downloaded/error): the post-it handles tap.
        if (p.status == PostStatus.publicado ||
            p.status == PostStatus.usoExterno ||
            p.status == PostStatus.erro) {
          return false;
        }
        final at = p.calendarAt;
        return at != null && _sameDay(at, day);
      }).toList(),
      hour: hour,
      minute: minute,
    );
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
      hour: slot.hour,
      minute: slot.minute,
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
    return all.where(_needsOperatorAction).toList()..sort((a, b) {
      final aAt = a.calendarAt ?? a.createdAt ?? epoch;
      final bAt = b.calendarAt ?? b.createdAt ?? epoch;
      return bAt.compareTo(aAt);
    });
  }

  int _actionNeededCount(List<SocialPost> all) =>
      _actionNeededPosts(all).length;

  /// Aviso laranja: 1 pendência → edição desse post; vários → fila (escolhe qual).
  /// Orange banner: 1 pending → that post’s edit; several → queue (pick which).
  void _openActionNeededOrQueue(List<SocialPost> all) {
    final items = _actionNeededPosts(all);
    if (items.isEmpty) {
      context.go('/fila');
      return;
    }
    if (items.length == 1) {
      // Um só: mesma tela que o clique no spot (preserva semana do panorama).
      // Single item: same screen as spot tap (keeps panorama week).
      _openPostKeepingWeek(items.first.id);
      return;
    }
    // Vários: a fila evita abrir um post “aleatório” diferente do spot.
    // Several: queue avoids opening a random post different from the spot.
    context.go('/fila');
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
        title: const Text('Gadget Publisher'),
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
              title: const Text('Início'),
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
              final productionPosts = _productionInWeek(all);
              final actionCount = _actionNeededCount(all);
              final publishFails = _publishFailureCount(all);
              final publishQueued = _publishQueuedCount(all);

              // Conteúdo centralizado com largura máxima (padrão do site Angel's Care).
              // Content centered with a max width (Angel's Care site standard).
              return Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1100),
                  // O botão "Novo post" fica dentro da coluna central, não no canto da janela.
                  // The "Novo post" button sits inside the centered column, not at the window corner.
                  child: Stack(
                    children: [
                      ListView(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
                        children: [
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
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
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
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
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
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                subtitle: const Text(
                                  'Toque para abrir a edição (Validar legenda / arte / programar).',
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
                                  () => _weekStart = _weekStart.subtract(
                                    const Duration(days: 7),
                                  ),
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
                                  () => _weekStart = _weekStart.add(
                                    const Duration(days: 7),
                                  ),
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
                                    quota: EditorialStrategy.quotaFor(brand),
                                    // Mesmos posts que aparecem na grade desta semana.
                                    // Same posts that appear in this week's grid.
                                    weekPosts: [
                                      ...weekPosts,
                                      ...productionPosts,
                                    ],
                                  ),
                              ],
                            ),
                          const SizedBox(height: 12),
                          _MacroWeekGrid(
                            weekStart: _weekStart,
                            weekdayLabels: _weekdayPt,
                            today: today,
                            posts: weekPosts,
                            productionPosts: productionPosts,
                            brands: activeBrands,
                            timeFmt: timeFmt,
                            brandColor: _brandColor,
                            sameDay: _sameDay,
                            onOpen: _openPostKeepingWeek,
                            onOpenSlot: (slot, day) {
                              // Em andamento neste slot (Reels/Feed ou espelho YT/Threads) → edição.
                              // In progress on this slot (Reels/Feed or YT/Threads mirror) → edit.
                              final occupying = _occupyingForGridSlot(
                                all: all,
                                slot: slot,
                                day: day,
                              );
                              if (occupying != null) {
                                _openPostKeepingWeek(occupying.id);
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
                      ),
                      Positioned(
                        right: 16,
                        bottom: 16,
                        child: FloatingActionButton.extended(
                          onPressed: () => _openNewPostMenu(context),
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          icon: const Icon(Icons.add),
                          label: const Text('Novo post'),
                        ),
                      ),
                    ],
                  ),
                ),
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
    required this.quota,
    required this.weekPosts,
  });

  final PostBrand brand;
  final Color color;
  final BrandWeeklyQuota quota;

  /// Posts da semana exibida (publicados + em produção).
  /// Posts of the displayed week (published + in production).
  final List<SocialPost> weekPosts;

  @override
  Widget build(BuildContext context) {
    int count(PostFormat format) =>
        weekPosts.where((p) => p.brand == brand && p.format == format).length;
    final f = count(PostFormat.feed);
    final r = count(PostFormat.reels);
    final s = count(PostFormat.stories);
    final q = quota;
    final total = f + r + s;
    final target = q.feed + q.reels + q.stories;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.45)),
      ),
      child: Text(
        '${brand.label}: $total/$target · '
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
    required this.productionPosts,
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

  /// Em produção na semana (ainda não publicado).
  /// In production this week (not published yet).
  final List<SocialPost> productionPosts;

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

  /// Abaixo disso a semana vira lista de um dia por vez.
  /// Below this width the week becomes a one-day-at-a-time list.
  static const _narrowBreakpoint = 800.0;

  /// Célula de uma marca em um dia (usada na grade e na lista do celular).
  /// One brand's cell for a day (used by the grid and the phone list).
  Widget _cellFor(PostBrand brand, DateTime day) {
    final dayKey = DateTime(day.year, day.month, day.day);
    final dayPosts = posts
        .where(
          (p) =>
              p.brand == brand &&
              p.calendarAt != null &&
              sameDay(p.calendarAt!, day),
        )
        .toList();
    final dayProduction = productionPosts
        .where(
          (p) =>
              p.brand == brand &&
              p.calendarAt != null &&
              sameDay(p.calendarAt!, day),
        )
        .toList();
    return _DayBrandCell(
      dayPosts: dayPosts,
      dayProduction: dayProduction,
      daySlots: FixedWeeklyGrid.slotsFor(brand: brand, day: dayKey),
      color: brandColor(brand),
      timeFmt: timeFmt,
      isToday: sameDay(day, today),
      now: today,
      day: dayKey,
      onOpen: onOpen,
      onOpenSlot: (slot) => onOpenSlot(slot, dayKey),
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < _narrowBreakpoint) {
          return _MobileDayView(
            weekStart: weekStart,
            weekdayLabels: weekdayLabels,
            today: today,
            brands: brands,
            brandColor: brandColor,
            sameDay: sameDay,
            cellFor: _cellFor,
          );
        }
        return _weekTable();
      },
    );
  }

  Widget _weekTable() {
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
                  highlight: sameDay(weekStart.add(Duration(days: i)), today),
                ),
            ],
          ),
          for (final brand in brands)
            TableRow(
              children: [
                // fill: a cor da marca cobre a linha toda (a de baixo igual à de cima).
                // fill: the brand color covers the whole row (lower matches upper).
                TableCell(
                  verticalAlignment: TableCellVerticalAlignment.fill,
                  child: _BrandLabelCell(
                    brand: brand,
                    color: brandColor(brand),
                  ),
                ),
                for (var i = 0; i < 7; i++)
                  _cellFor(brand, weekStart.add(Duration(days: i))),
              ],
            ),
        ],
      ),
    );
  }
}

/// Visão de um dia por vez no celular (estilo Google Agenda): faixa de dias
/// da semana + uma seção por marca com os mesmos post-its da grade.
/// One-day-at-a-time phone view (Google Calendar style): week day strip plus
/// one section per brand with the same post-its as the grid.
class _MobileDayView extends StatefulWidget {
  const _MobileDayView({
    required this.weekStart,
    required this.weekdayLabels,
    required this.today,
    required this.brands,
    required this.brandColor,
    required this.sameDay,
    required this.cellFor,
  });

  final DateTime weekStart;
  final List<String> weekdayLabels;
  final DateTime today;
  final List<PostBrand> brands;
  final Color Function(PostBrand) brandColor;
  final bool Function(DateTime, DateTime) sameDay;
  final Widget Function(PostBrand brand, DateTime day) cellFor;

  @override
  State<_MobileDayView> createState() => _MobileDayViewState();
}

class _MobileDayViewState extends State<_MobileDayView> {
  late int _index = _initialIndex();

  /// Hoje, se estiver na semana mostrada; senão segunda.
  /// Today when inside the shown week; otherwise Monday.
  int _initialIndex() {
    for (var i = 0; i < 7; i++) {
      if (widget.sameDay(
        widget.weekStart.add(Duration(days: i)),
        widget.today,
      )) {
        return i;
      }
    }
    return 0;
  }

  @override
  void didUpdateWidget(covariant _MobileDayView old) {
    super.didUpdateWidget(old);
    if (!widget.sameDay(old.weekStart, widget.weekStart)) {
      _index = _initialIndex();
    }
  }

  @override
  Widget build(BuildContext context) {
    final day = widget.weekStart.add(Duration(days: _index));
    final dayKey = DateTime(day.year, day.month, day.day);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            for (var i = 0; i < 7; i++)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: _DayChip(
                    label: widget.weekdayLabels[i],
                    number: widget.weekStart
                        .add(Duration(days: i))
                        .day
                        .toString(),
                    selected: i == _index,
                    isToday: widget.sameDay(
                      widget.weekStart.add(Duration(days: i)),
                      widget.today,
                    ),
                    onTap: () => setState(() => _index = i),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 12),
        Text(
          '${widget.weekdayLabels[_index]} · ${DateFormat('dd/MM').format(dayKey)}',
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
        ),
        const SizedBox(height: 8),
        for (final brand in widget.brands) ...[
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            color: widget.brandColor(brand).withValues(alpha: 0.08),
            child: Text(
              brand.label,
              style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 13,
                color: widget.brandColor(brand),
              ),
            ),
          ),
          Container(
            decoration: BoxDecoration(
              border: Border.all(color: AppColors.border),
            ),
            child: widget.cellFor(brand, dayKey),
          ),
          const SizedBox(height: 12),
        ],
      ],
    );
  }
}

class _DayChip extends StatelessWidget {
  const _DayChip({
    required this.label,
    required this.number,
    required this.selected,
    required this.isToday,
    required this.onTap,
  });

  final String label;
  final String number;
  final bool selected;
  final bool isToday;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.accent.withValues(alpha: 0.35)
              : isToday
              ? AppColors.muted
              : Colors.white,
          border: Border.all(
            color: selected ? AppColors.text : AppColors.border,
          ),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
            ),
            Text(
              number,
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
            ),
          ],
        ),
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
    required this.dayProduction,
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
  final List<SocialPost> dayProduction;
  final List<FixedEditorialSlot> daySlots;
  final Color color;
  final DateFormat timeFmt;
  final bool isToday;
  final DateTime now;
  final DateTime day;
  final void Function(String id) onOpen;
  final void Function(FixedEditorialSlot slot) onOpenSlot;

  bool _slotPast(FixedEditorialSlot slot) =>
      FixedWeeklyGrid.isPastGridScheduleAt(
        day: day,
        hour: slot.hour,
        minute: slot.minute,
        now: now,
      );

  GridSpotKind _kind({
    required bool slotPast,
    required bool hasPost,
    bool publishFailed = false,
  }) => FixedWeeklyGrid.spotKind(
    slotPast: slotPast,
    hasPost: hasPost,
    publishFailed: publishFailed,
  );

  String _postFooter(SocialPost post) =>
      '${post.displayCode} · ${post.queueStatusLabelPt}';

  /// Post do post-it: horário do slot primeiro (publicado antes de produção).
  /// Post-it post: slot time first (published before production).
  SocialPost? _slotPost(FixedEditorialSlot slot) {
    final format = slot.youtubeMirror
        ? PostFormat.reels
        : slot.threadsMirror
        ? PostFormat.feed
        : slot.format;
    final published = pickPostForGridSlot(
      candidates: dayPosts.where((p) => p.format == format).toList(),
      hour: slot.hour,
      minute: slot.minute,
    );
    if (published != null) return published;
    return pickPostForGridSlot(
      candidates: dayProduction.where((p) => p.format == format).toList(),
      hour: slot.hour,
      minute: slot.minute,
    );
  }

  bool _isPublishedOutcome(SocialPost post) =>
      post.status == PostStatus.publicado ||
      post.status == PostStatus.usoExterno ||
      post.status == PostStatus.erro;

  @override
  Widget build(BuildContext context) {
    if (daySlots.isEmpty && dayPosts.isEmpty && dayProduction.isEmpty) {
      return Container(
        color: isToday ? AppColors.muted.withValues(alpha: 0.35) : Colors.white,
        padding: const EdgeInsets.all(6),
        constraints: const BoxConstraints(minHeight: 88),
        child: Center(
          child: Text(
            '·',
            style: TextStyle(color: AppColors.text.withValues(alpha: 0.25)),
          ),
        ),
      );
    }

    final cards = <Widget>[];
    for (final slot in daySlots) {
      final past = _slotPast(slot);
      if (slot.youtubeMirror) {
        final reels = _slotPost(slot);
        final published = reels != null && _isPublishedOutcome(reels);
        final kind = _kind(
          slotPast: past,
          hasPost: published,
          publishFailed: reels?.gridPublishFailed == true,
        );
        if (reels != null) {
          cards.add(
            _PostItCard(
              color: color,
              kind: published ? kind : GridSpotKind.brandActive,
              filled: true,
              title: 'YouTube',
              subtitle: timeFmt.format(reels.calendarAt!),
              footer: published
                  ? (reels.gridPublishFailed
                        ? _postFooter(reels)
                        : reels.youtubeGridFooter)
                  : _HomePageState.productionSpotFooter(reels),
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
        final feed = _slotPost(slot);
        final published = feed != null && _isPublishedOutcome(feed);
        final kind = _kind(
          slotPast: past,
          hasPost: published,
          publishFailed: feed?.gridPublishFailed == true,
        );
        if (feed != null) {
          cards.add(
            _PostItCard(
              color: color,
              kind: published ? kind : GridSpotKind.brandActive,
              filled: true,
              title: 'Threads',
              subtitle: timeFmt.format(feed.calendarAt!),
              footer: published
                  ? _postFooter(feed)
                  : _HomePageState.productionSpotFooter(feed),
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
        final post = _slotPost(slot);
        final published = post != null && _isPublishedOutcome(post);
        final kind = _kind(
          slotPast: past,
          hasPost: published,
          publishFailed: post?.gridPublishFailed == true,
        );
        if (post != null) {
          cards.add(
            _PostItCard(
              color: color,
              kind: published ? kind : GridSpotKind.brandActive,
              filled: true,
              title: post.format.label,
              subtitle: timeFmt.format(post.calendarAt!),
              footer: published
                  ? _postFooter(post)
                  : _HomePageState.productionSpotFooter(post),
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
    for (final p in [...dayPosts, ...dayProduction]) {
      if (slottedFormats.contains(p.format)) continue;
      final at = p.calendarAt;
      final past = at != null && at.isBefore(now);
      final published = _isPublishedOutcome(p);
      cards.add(
        _PostItCard(
          color: color,
          kind: published
              ? _kind(
                  slotPast: past,
                  hasPost: true,
                  publishFailed: p.gridPublishFailed,
                )
              : GridSpotKind.brandActive,
          filled: true,
          title: p.format.label,
          subtitle: timeFmt.format(p.calendarAt!),
          footer: published
              ? _postFooter(p)
              : _HomePageState.productionSpotFooter(p),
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
