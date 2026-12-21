import '../../generation/domain/motion_lecture_strategy.dart';
import 'angels_care_tip_strategy.dart';
import 'creative_brief.dart';
import 'fixed_weekly_grid.dart';
import 'social_post.dart';

/// Mix criativo de um slot na semana (áudio / avatar / mascote / peça).
/// Creative mix for one weekly slot (audio / avatar / mascot / piece).
class WeeklyCreativePlan {
  const WeeklyCreativePlan({
    required this.brand,
    required this.slotIndex,
    required this.slotCount,
    required this.motion,
    required this.useOfficialMascot,
    required this.useTalkingAvatar,
    required this.audioPlan,
    required this.duration,
    required this.audience,
    required this.motionStyle,
    this.acTip,
  });

  final PostBrand brand;
  final int slotIndex;
  final int slotCount;
  final bool motion;
  final bool useOfficialMascot;
  final bool useTalkingAvatar;
  final AudioPlan audioPlan;
  final VideoDurationPreset duration;
  final PieceAudience audience;
  final MotionStyle motionStyle;

  /// Tema de dica AC (família / profissional / ponte) quando a marca for AC.
  /// AC tip theme (family / professional / bridge) when the brand is AC.
  final AngelsCareTipTheme? acTip;

  VoiceCast get voiceCast => VoiceCast.suggest(
    brand: brand,
    officialMascotOn: useOfficialMascot,
    audioPlan: audioPlan,
    duration: duration,
  );
}

/// Distribuição uniforme de avatar, áudio e narrativa nos posts Meta da semana.
/// Uniform weekly distribution of avatar, audio and narration across Meta posts.
abstract final class WeeklyCreativeMix {
  /// Slots Meta da marca (sem espelho YouTube), ordem da semana.
  /// Brand Meta slots (no YouTube mirror), week order.
  static List<FixedEditorialSlot> metaSlots(PostBrand brand, DateTime day) {
    final list = FixedWeeklyGrid.slotsOn(
      day,
    ).where((s) => s.brand == brand && !s.isChannelMirror).toList();
    list.sort((a, b) {
      final byDay = a.weekday.compareTo(b.weekday);
      if (byDay != 0) return byDay;
      final byHour = a.hour.compareTo(b.hour);
      if (byHour != 0) return byHour;
      return a.minute.compareTo(b.minute);
    });
    return list;
  }

  /// Índice do slot na semana (−1 se não achar).
  /// Slot index in the week (−1 if not found).
  static int slotIndexFor({
    required PostBrand brand,
    required PostFormat format,
    required DateTime day,
    required String timeLabel,
  }) {
    final parts = timeLabel.trim().split(':');
    if (parts.length < 2) return -1;
    final h = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    if (h == null || m == null) return -1;
    final list = metaSlots(brand, day);
    return list.indexWhere(
      (s) =>
          s.format == format &&
          s.weekday == day.weekday &&
          s.hour == h &&
          s.minute == m,
    );
  }

  /// Sal da semana — gira o padrão a cada semana sem perder uniformidade.
  /// Week salt — rotates the pattern each week without losing uniformity.
  static int weekSalt(DateTime day) {
    final monday = DateTime(
      day.year,
      day.month,
      day.day,
    ).subtract(Duration(days: day.weekday - DateTime.monday));
    final anchor = DateTime(2024, 1, 1);
    return monday.difference(anchor).inDays ~/ 7;
  }

  /// Plano uniforme para o slot da grade (null se não houver slots Meta).
  /// Uniform plan for the grid slot (null if no Meta slots).
  static WeeklyCreativePlan? planFor({
    required PostBrand brand,
    required PostFormat format,
    required DateTime day,
    required String timeLabel,
  }) {
    final slots = metaSlots(brand, day);
    if (slots.isEmpty) return null;
    final n = slots.length;
    final rawIndex = slotIndexFor(
      brand: brand,
      format: format,
      day: day,
      timeLabel: timeLabel,
    );
    final slotIndex = rawIndex >= 0 ? rawIndex : 0;
    // Rotação semanal: o padrão cicla; cada semana ainda cobre as combinações.
    // Weekly rotation: pattern cycles; each week still covers the combinations.
    final salt = weekSalt(day);
    final i = (slotIndex + salt) % n;
    return planAt(
      brand: brand,
      format: format,
      slotIndex: i,
      slotCount: n,
      weekSalt: salt,
    );
  }

  /// Plano pelo índice normalizado 0..n-1 (já com sal da semana aplicado).
  /// Plan by normalized index 0..n-1 (week salt already applied).
  static WeeklyCreativePlan planAt({
    required PostBrand brand,
    required PostFormat format,
    required int slotIndex,
    required int slotCount,
    int weekSalt = 0,
  }) {
    final n = slotCount <= 0 ? 1 : slotCount;
    final i = ((slotIndex % n) + n) % n;

    // Reels = sempre motion; Feed/Stories: alterna still/motion na semana.
    // Reels = always motion; Feed/Stories: alternate still/motion in the week.
    final bool motion;
    if (format == PostFormat.reels) {
      motion = true;
    } else if (format == PostFormat.stories) {
      motion = i % 2 == 1;
    } else {
      // Feed: índices pares = still; ímpares = motion.
      // Feed: even indices = still; odd = motion.
      motion = i % 2 == 1;
    }

    // Still: mascote ~50% (pares). Motion palestra: mascote ~2/3 didático.
    // Still: mascot ~50% (even). Lecture motion: mascot ~2/3 didactic.
    final useOfficialMascot = !CreativeBrief.officialMascotAllowed(brand)
        ? false
        : motion
        ? MotionLectureStrategy.preferMascotForMotionSlot(
            brand: brand,
            slotIndex: i,
          )
        : (i % 2 == 0);

    // Áudio: estático = nenhum; motion palestra = sempre narrador (± cama musical).
    // Audio: static = none; lecture motion = always narrator (± music bed).
    final AudioPlan audioPlan = !motion
        ? AudioPlan.none
        : MotionLectureStrategy.audioForMotionSlot(i);

    final durations = VideoDurationPreset.values;
    final duration = motion
        ? durations[i % durations.length]
        : VideoDurationPreset.s5;

    // Avatar falante OFF — só narrador; atores mudos na cena.
    // Talking avatar OFF — narrator only; silent actors in scene.
    const useTalkingAvatar = false;

    // AC: audiência e dica pela estratégia família/profissional/ponte.
    // AC: audience and tip from family/professional/bridge strategy.
    AngelsCareTipTheme? acTip;
    final PieceAudience audience;
    if (brand == PostBrand.angelsCare) {
      acTip = AngelsCareTipStrategy.pick(slotIndex: i, weekSalt: weekSalt);
      audience = acTip.audience;
    } else {
      final audiences = PieceAudience.forBrand(brand);
      audience = audiences[i % audiences.length];
    }

    // Motion palestra = cena completa na maioria; float raro.
    // Lecture motion = mostly full scene; rare float.
    final motionStyle = !motion
        ? MotionStyle.fullScene
        : MotionLectureStrategy.motionStyleForLectureSlot(i);

    return WeeklyCreativePlan(
      brand: brand,
      slotIndex: i,
      slotCount: n,
      motion: motion,
      useOfficialMascot: useOfficialMascot,
      useTalkingAvatar: useTalkingAvatar,
      audioPlan: audioPlan,
      duration: duration,
      audience: audience,
      motionStyle: motionStyle,
      acTip: acTip,
    );
  }
}
