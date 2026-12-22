import 'creative_brief.dart';
import 'posting_schedule_policy.dart';
import 'social_post.dart';

/// Slot fixo do calendário editorial — Meta + espelhos Threads (Feed) e YT (Reels).
/// Fixed editorial-calendar slot — Meta + Threads (Feed) and YT (Reels) mirrors.
class FixedEditorialSlot {
  const FixedEditorialSlot({
    required this.brand,
    required this.format,
    required this.weekday,
    required this.hour,
    required this.minute,
    this.youtubeMirror = false,
    this.threadsMirror = false,
    this.linkedinMirror = false,
  });

  final PostBrand brand;

  /// Formato da peça gerada (YT espelha Reels; Threads espelha Feed).
  /// Generated piece format (YT mirrors Reels; Threads mirrors Feed).
  final PostFormat format;

  /// 1 = segunda … 7 = domingo (DateTime.weekday).
  /// 1 = Monday … 7 = Sunday (DateTime.weekday).
  final int weekday;
  final int hour;
  final int minute;

  /// Post-it YouTube separado, mesmo horário — reusa o vídeo do Reels.
  /// Separate YouTube post-it, same time — reuses the Reels video.
  final bool youtubeMirror;

  /// Post-it Threads separado, mesmo horário — reusa a still do Feed.
  /// Separate Threads post-it, same time — reuses the Feed still.
  final bool threadsMirror;

  /// Post-it LinkedIn separado, mesmo horário — reusa a still do Feed (só AGC).
  /// Separate LinkedIn post-it, same time — reuses the Feed still (AGC only).
  final bool linkedinMirror;

  /// Espelho de canal (não gera peça nova).
  /// Channel mirror (does not generate a new piece).
  bool get isChannelMirror => youtubeMirror || threadsMirror || linkedinMirror;

  DateTime atOnWeek(DateTime weekMonday) {
    final start = DateTime(weekMonday.year, weekMonday.month, weekMonday.day);
    final day = start.add(Duration(days: weekday - DateTime.monday));
    return DateTime(day.year, day.month, day.day, hour, minute);
  }

  String get timeLabel =>
      '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';

  /// Rótulo do post-it na grade.
  /// Grid post-it label.
  String get gridLabel {
    if (youtubeMirror) return 'YouTube';
    if (threadsMirror) return 'Threads';
    if (linkedinMirror) return 'LinkedIn';
    return format.label;
  }
}

/// Grade engessada: 3 Meta/marca + Threads (Feed) + YT (Reels dual).
/// Locked grid: 3 Meta/brand + Threads (Feed) + YT (dual Reels).
abstract final class FixedWeeklyGrid {
  /// Teto de geração: 3 peças novas por marca por semana (YT não gera de novo).
  /// Generation cap: 3 new pieces per brand per week (YT does not regenerate).
  static const maxPostsPerBrandPerWeek = 3;

  /// Primeiro dia com o canal LinkedIn (21/12/2026); antes disso não há spot.
  /// First day with the LinkedIn channel (2026-12-21); no spot before it.
  static final linkedinStartDay = DateTime(2026, 12, 21);

  /// Início da grade balanceada (segunda 28/12/2026); antes dela vale a antiga.
  /// Start of the balanced grid (Monday 2026-12-28); the old one applies before it.
  static final balancedGridStartDay = DateTime(2026, 12, 28);

  /// Grade antiga (até 27/12/2026): terça a domingo, sem segunda nem sábado.
  /// Old grid (until 2026-12-27): Tuesday to Sunday, no Monday or Saturday.
  /// Stories ficam manuais (fase 1) — fora desta grade.
  /// Stories stay manual (phase 1) — outside this grid.
  static const legacySlots = <FixedEditorialSlot>[
    // —— Angel's Care: 2 Feed (+Threads) + 1 Reels (+YT) ——
    FixedEditorialSlot(
      brand: PostBrand.angelsCare,
      format: PostFormat.feed,
      weekday: DateTime.tuesday,
      hour: 11,
      minute: 30,
    ),
    FixedEditorialSlot(
      brand: PostBrand.angelsCare,
      format: PostFormat.feed,
      weekday: DateTime.tuesday,
      hour: 11,
      minute: 30,
      threadsMirror: true,
    ),
    FixedEditorialSlot(
      brand: PostBrand.angelsCare,
      format: PostFormat.feed,
      weekday: DateTime.tuesday,
      hour: 11,
      minute: 30,
      linkedinMirror: true,
    ),
    FixedEditorialSlot(
      brand: PostBrand.angelsCare,
      format: PostFormat.reels,
      weekday: DateTime.wednesday,
      hour: 19,
      minute: 0,
    ),
    FixedEditorialSlot(
      brand: PostBrand.angelsCare,
      format: PostFormat.reels,
      weekday: DateTime.wednesday,
      hour: 19,
      minute: 0,
      youtubeMirror: true,
    ),
    FixedEditorialSlot(
      brand: PostBrand.angelsCare,
      format: PostFormat.feed,
      weekday: DateTime.friday,
      hour: 11,
      minute: 30,
    ),
    FixedEditorialSlot(
      brand: PostBrand.angelsCare,
      format: PostFormat.feed,
      weekday: DateTime.friday,
      hour: 11,
      minute: 30,
      threadsMirror: true,
    ),
    FixedEditorialSlot(
      brand: PostBrand.angelsCare,
      format: PostFormat.feed,
      weekday: DateTime.friday,
      hour: 11,
      minute: 30,
      linkedinMirror: true,
    ),

    // —— Gadget Apps: 2 Feed (+Threads) + 1 Reels (+YT) ——
    FixedEditorialSlot(
      brand: PostBrand.gadgetApps,
      format: PostFormat.feed,
      weekday: DateTime.wednesday,
      hour: 11,
      minute: 30,
    ),
    FixedEditorialSlot(
      brand: PostBrand.gadgetApps,
      format: PostFormat.feed,
      weekday: DateTime.wednesday,
      hour: 11,
      minute: 30,
      threadsMirror: true,
    ),
    FixedEditorialSlot(
      brand: PostBrand.gadgetApps,
      format: PostFormat.feed,
      weekday: DateTime.wednesday,
      hour: 11,
      minute: 30,
      linkedinMirror: true,
    ),
    FixedEditorialSlot(
      brand: PostBrand.gadgetApps,
      format: PostFormat.reels,
      weekday: DateTime.thursday,
      hour: 19,
      minute: 0,
    ),
    FixedEditorialSlot(
      brand: PostBrand.gadgetApps,
      format: PostFormat.reels,
      weekday: DateTime.thursday,
      hour: 19,
      minute: 0,
      youtubeMirror: true,
    ),
    FixedEditorialSlot(
      brand: PostBrand.gadgetApps,
      format: PostFormat.feed,
      weekday: DateTime.sunday,
      hour: 11,
      minute: 30,
    ),
    FixedEditorialSlot(
      brand: PostBrand.gadgetApps,
      format: PostFormat.feed,
      weekday: DateTime.sunday,
      hour: 11,
      minute: 30,
      threadsMirror: true,
    ),
    FixedEditorialSlot(
      brand: PostBrand.gadgetApps,
      format: PostFormat.feed,
      weekday: DateTime.sunday,
      hour: 11,
      minute: 30,
      linkedinMirror: true,
    ),

    // —— DiáriaSegura: 1 Feed (+Threads) + 2 Reels; YT no Reels de sexta ——
    FixedEditorialSlot(
      brand: PostBrand.diariaSegura,
      format: PostFormat.reels,
      weekday: DateTime.tuesday,
      hour: 19,
      minute: 0,
    ),
    FixedEditorialSlot(
      brand: PostBrand.diariaSegura,
      format: PostFormat.feed,
      weekday: DateTime.thursday,
      hour: 11,
      minute: 30,
    ),
    FixedEditorialSlot(
      brand: PostBrand.diariaSegura,
      format: PostFormat.feed,
      weekday: DateTime.thursday,
      hour: 11,
      minute: 30,
      threadsMirror: true,
    ),
    FixedEditorialSlot(
      brand: PostBrand.diariaSegura,
      format: PostFormat.feed,
      weekday: DateTime.thursday,
      hour: 11,
      minute: 30,
      linkedinMirror: true,
    ),
    FixedEditorialSlot(
      brand: PostBrand.diariaSegura,
      format: PostFormat.reels,
      weekday: DateTime.friday,
      hour: 19,
      minute: 0,
    ),
    FixedEditorialSlot(
      brand: PostBrand.diariaSegura,
      format: PostFormat.reels,
      weekday: DateTime.friday,
      hour: 19,
      minute: 0,
      youtubeMirror: true,
    ),
  ];

  /// Feed 11:30 + espelhos Threads e LinkedIn (mesmo horário, reusam a still).
  /// Feed 11:30 + Threads and LinkedIn mirrors (same time, reuse the still).
  static List<FixedEditorialSlot> _feedWithMirrors(
    PostBrand brand,
    int weekday,
  ) {
    FixedEditorialSlot at({bool threads = false, bool linkedin = false}) =>
        FixedEditorialSlot(
          brand: brand,
          format: PostFormat.feed,
          weekday: weekday,
          hour: 11,
          minute: 30,
          threadsMirror: threads,
          linkedinMirror: linkedin,
        );
    return [at(), at(threads: true), at(linkedin: true)];
  }

  /// Reels 19:00, com espelho YouTube quando for o Reels dual da marca.
  /// Reels 19:00, with a YouTube mirror when it is the brand's dual Reels.
  static List<FixedEditorialSlot> _reels(
    PostBrand brand,
    int weekday, {
    bool youtube = false,
  }) {
    FixedEditorialSlot at({bool yt = false}) => FixedEditorialSlot(
      brand: brand,
      format: PostFormat.reels,
      weekday: weekday,
      hour: 19,
      minute: 0,
      youtubeMirror: yt,
    );
    return [at(), if (youtube) at(yt: true)];
  }

  /// Grade balanceada (todas as semanas a partir de 28/12/2026): todo dia tem
  /// post; cada marca posta 3x com 2–3 dias entre posts (AGC ter/qui/sáb, GAT
  /// qua/sex/dom, DSG seg/qua/sex). AGC e DSG: 1 Feed + 2 Reels; GAT: 2 Feed +
  /// 1 Reels (os Feeds alimentam a página da GAT no LinkedIn). Todo Reels vai
  /// também ao YouTube Shorts. Dia com 2 marcas = 1 Feed 11:30 + 1 Reels
  /// 19:00, então o LinkedIn recebe no máximo 1 post por dia (só Feed).
  /// Balanced grid (every week from 2026-12-28): every day has a post; each
  /// brand posts 3x with 2–3 days between posts (AGC Tue/Thu/Sat, GAT
  /// Wed/Fri/Sun, DSG Mon/Wed/Fri). AGC and DSG: 1 Feed + 2 Reels; GAT: 2 Feed
  /// + 1 Reels (the Feeds feed the GAT LinkedIn page). Every Reels also goes
  /// to YouTube Shorts. A day with 2 brands = 1 Feed 11:30 + 1 Reels 19:00, so
  /// LinkedIn gets at most 1 post per day (Feed only).
  static final slots = <FixedEditorialSlot>[
    // Seg: DSG Reels
    ..._reels(PostBrand.diariaSegura, DateTime.monday, youtube: true),
    // Ter: AGC Feed
    ..._feedWithMirrors(PostBrand.angelsCare, DateTime.tuesday),
    // Qua: GAT Feed + DSG Reels
    ..._feedWithMirrors(PostBrand.gadgetApps, DateTime.wednesday),
    ..._reels(PostBrand.diariaSegura, DateTime.wednesday, youtube: true),
    // Qui: AGC Reels
    ..._reels(PostBrand.angelsCare, DateTime.thursday, youtube: true),
    // Sex: DSG Feed + GAT Reels
    ..._feedWithMirrors(PostBrand.diariaSegura, DateTime.friday),
    ..._reels(PostBrand.gadgetApps, DateTime.friday, youtube: true),
    // Sáb: AGC Reels
    ..._reels(PostBrand.angelsCare, DateTime.saturday, youtube: true),
    // Dom: GAT Feed
    ..._feedWithMirrors(PostBrand.gadgetApps, DateTime.sunday),
  ];

  /// Grade vigente para o dia: antiga antes de 28/12/2026, balanceada depois.
  /// Grid in force for the day: old before 2026-12-28, balanced after.
  static List<FixedEditorialSlot> slotsOn(DateTime day) {
    final dayOnly = DateTime(day.year, day.month, day.day);
    return dayOnly.isBefore(balancedGridStartDay) ? legacySlots : slots;
  }

  /// Slots da marca naquele dia civil (Meta / Threads / YouTube).
  /// Brand slots on that calendar day (Meta / Threads / YouTube).
  static List<FixedEditorialSlot> slotsFor({
    required PostBrand brand,
    required DateTime day,
  }) {
    final wd = day.weekday;
    final dayOnly = DateTime(day.year, day.month, day.day);
    return [
      for (final s in slotsOn(dayOnly))
        if (s.brand == brand &&
            s.weekday == wd &&
            // LinkedIn só existe a partir do início; antes disso não houve post.
            // LinkedIn only exists from its start date; no posts happened before.
            !(s.linkedinMirror && dayOnly.isBefore(linkedinStartDay)))
          s,
    ];
  }

  /// Este dia/marca é o Reels dual (também YouTube Shorts).
  /// This brand/day is the dual Reels (also YouTube Shorts).
  static bool isYoutubeDualReelsDay({
    required PostBrand brand,
    required DateTime day,
  }) {
    final wd = day.weekday;
    return slotsOn(day).any(
      (s) =>
          s.youtubeMirror &&
          s.brand == brand &&
          s.weekday == wd &&
          s.format == PostFormat.reels,
    );
  }

  /// Grade automática: Feed/Stories = STILL; Reels (+ YT dual) = MOTION.
  /// Automatic grid: Feed/Stories = STILL; Reels (+ dual YT) = MOTION.
  static PieceKind pieceKindForAutomatedFormat(PostFormat format) {
    switch (format) {
      case PostFormat.reels:
        return PieceKind.motionVideo;
      case PostFormat.feed:
      case PostFormat.stories:
        return PieceKind.staticImage;
    }
  }

  /// Canais do slot: Stories → só IG; Reels → Meta (+ YT dual); Feed → Meta.
  /// Slot channels: Stories → IG only; Reels → Meta (+ dual YT); Feed → Meta.
  static List<PostChannel> channelsForGridSlot({
    required PostBrand brand,
    required PostFormat format,
    DateTime? day,
  }) {
    if (format == PostFormat.stories) {
      return List<PostChannel>.of(PostingSchedulePolicy.storiesChannels);
    }
    final base = <PostChannel>[
      PostChannel.facebookPage,
      PostChannel.instagram,
      PostChannel.threads,
    ];
    if (format == PostFormat.reels &&
        day != null &&
        isYoutubeDualReelsDay(brand: brand, day: day)) {
      base.add(PostChannel.youtube);
    }
    return PostingSchedulePolicy.withLinkedin(format, base);
  }

  /// Dia civil já passou (antes de hoje) — não gera material novo nesse slot.
  /// Calendar day already passed (before today) — do not generate new material for that slot.
  static bool isPastCalendarDay(DateTime day, {DateTime? now}) {
    final n = now ?? DateTime.now();
    final today = DateTime(n.year, n.month, n.day);
    final d = DateTime(day.year, day.month, day.day);
    return d.isBefore(today);
  }

  /// Instantâneo do slot (dia + HH:mm) já passou — bloqueia geração.
  /// Slot instant (day + HH:mm) already passed — blocks generation.
  static bool isPastGridScheduleAt({
    required DateTime day,
    required int hour,
    required int minute,
    DateTime? now,
  }) {
    final n = now ?? DateTime.now();
    final at = DateTime(day.year, day.month, day.day, hour, minute);
    return at.isBefore(n);
  }

  /// Visual/clique do spot: passado×post vs marca ativa/só leitura/erro.
  /// Spot look/tap: past×post vs brand active/read-only/error.
  static GridSpotKind spotKind({
    required bool slotPast,
    required bool hasPost,
    bool publishFailed = false,
  }) {
    if (hasPost && publishFailed) return GridSpotKind.publishFailed;
    if (slotPast && hasPost) return GridSpotKind.pastWithPost;
    if (slotPast) return GridSpotKind.brandReadOnly;
    return GridSpotKind.brandActive;
  }

  /// `yyyy-MM-dd` + `HH:mm` já passaram (ou só o dia, se o horário faltar).
  /// `yyyy-MM-dd` + `HH:mm` already passed (or day-only if time is missing).
  static bool isPastGridDayAndTime({
    String? dayKey,
    String? timeLabel,
    DateTime? now,
  }) {
    final n = now ?? DateTime.now();
    final at = tryParseGridScheduleAt(dayKey: dayKey, timeLabel: timeLabel);
    if (at != null) return at.isBefore(n);
    final day = tryParseDayKey(dayKey);
    if (day == null) return false;
    return isPastCalendarDay(day, now: n);
  }

  /// Converte `yyyy-MM-dd` em DateTime local (só data).
  /// Parses `yyyy-MM-dd` into a local date-only DateTime.
  static DateTime? tryParseDayKey(String? raw) {
    final t = (raw ?? '').trim();
    if (t.length < 10) return null;
    final y = int.tryParse(t.substring(0, 4));
    final m = int.tryParse(t.substring(5, 7));
    final d = int.tryParse(t.substring(8, 10));
    if (y == null || m == null || d == null) return null;
    return DateTime(y, m, d);
  }

  /// Monta data/hora do slot da grade a partir de `day` + `HH:mm`.
  /// Builds grid slot DateTime from `day` + `HH:mm`.
  static DateTime? tryParseGridScheduleAt({String? dayKey, String? timeLabel}) {
    final day = tryParseDayKey(dayKey);
    if (day == null) return null;
    final parts = (timeLabel ?? '').trim().split(RegExp(r'[:\-.]'));
    if (parts.length < 2) return null;
    final h = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    if (h == null || m == null) return null;
    if (h < 0 || h > 23 || m < 0 || m > 59) return null;
    return DateTime(day.year, day.month, day.day, h, m);
  }

  /// Data civil do slot para código/pasta (nunca “hoje” se dayKey existir).
  /// Civil slot date for code/folder (never “today” when dayKey exists).
  ///
  /// Sem horário válido, usa 12:00 no dia do slot — o AAAAMMDD do código
  /// continua sendo o dia de agendamento (ex.: 15/12 → 20261215).
  /// Without a valid time, uses 12:00 on the slot day — code YYYYMMDD stays
  /// the schedule day (e.g. 15/12 → 20261215).
  static DateTime? resolveScheduleForPostCode({
    String? dayKey,
    String? timeLabel,
  }) {
    final withTime = tryParseGridScheduleAt(
      dayKey: dayKey,
      timeLabel: timeLabel,
    );
    if (withTime != null) return withTime;
    final day = tryParseDayKey(dayKey);
    if (day == null) return null;
    return DateTime(day.year, day.month, day.day, 12, 0);
  }
}

/// Estilo do post-it na grade macro (passado / com post).
/// Macro-grid post-it style (past / has post).
enum GridSpotKind {
  /// Agora/futuro: cor da marca; abre geração ou o post.
  /// Now/future: brand color; opens generation or the post.
  brandActive,

  /// Passado sem post: cinza claro desabilitado; somente leitura.
  /// Past without post: light grey disabled; read-only.
  brandReadOnly,

  /// Passado com post: fundo verde claro + texto verde escuro (sucesso); abre o post.
  /// Past with post: light green fill + dark green text (success); opens the post.
  pastWithPost,

  /// Publicação com erro/incompleta: fundo vermelho claro + texto vermelho escuro.
  /// Failed/incomplete publish: light red fill + dark red text.
  publishFailed,
}
