import 'creative_brief.dart';
import 'social_post.dart';

/// Direção de uma persona na cena (emoção, olhar, gesto, microação).
/// Per-persona scene direction (emotion, gaze, gesture, micro-action).
class PersonaDirection {
  const PersonaDirection({
    required this.roleId,
    required this.roleLabelPt,
    this.emotion = '',
    this.gaze = '',
    this.gesture = '',
    this.microAction = '',
  });

  final String roleId;
  final String roleLabelPt;
  final String emotion;
  final String gaze;
  final String gesture;
  final String microAction;

  Map<String, dynamic> toMap() => {
        'roleId': roleId,
        'roleLabelPt': roleLabelPt,
        'emotion': emotion,
        'gaze': gaze,
        'gesture': gesture,
        'microAction': microAction,
      };

  factory PersonaDirection.fromMap(Map<String, dynamic>? raw) {
    if (raw == null) {
      return const PersonaDirection(roleId: '', roleLabelPt: '');
    }
    return PersonaDirection(
      roleId: '${raw['roleId'] ?? ''}',
      roleLabelPt: '${raw['roleLabelPt'] ?? ''}',
      emotion: '${raw['emotion'] ?? ''}',
      gaze: '${raw['gaze'] ?? ''}',
      gesture: '${raw['gesture'] ?? ''}',
      microAction: '${raw['microAction'] ?? ''}',
    );
  }
}

/// Diretrizes visuais/sonoras aprovadas (itens 1–11) para a peça.
/// Approved visual/audio direction locks (items 1–11) for the piece.
class SceneDirection {
  const SceneDirection({
    this.cameraDistance = 'medium_shot',
    this.cameraAngle = 'eye_level',
    this.cameraMotion = 'static_locked',
    this.cameraOrbit = 'no_orbit',
    this.framingType = 'two_person_dialogue',
    this.environmentEmotion = 'warm_safe',
    this.personas = const [],
    this.primaryInteraction = '',
    this.secondaryInteraction = '',
    this.lighting = 'soft_window_daylight',
    this.backgroundType = 'brazilian_living_room',
    this.requiredProps = const [],
    this.environmentDensity = 'balanced_lived_in',
    this.motionPace = 'still_hold',
    this.logoZone = 'logo_top_left',
    this.textZone = 'text_top_band',
    this.peopleZone = 'people_center',
    this.musicRole = 'none',
    this.musicInstruments = const [],
    this.musicTempoBpm = 0,
    this.musicDynamics = 'low',
    this.musicNotes = '',
  });

  final String cameraDistance;
  final String cameraAngle;
  final String cameraMotion;
  final String cameraOrbit;
  final String framingType;
  final String environmentEmotion;
  final List<PersonaDirection> personas;
  final String primaryInteraction;
  final String secondaryInteraction;
  final String lighting;
  final String backgroundType;
  final List<String> requiredProps;
  final String environmentDensity;
  final String motionPace;
  final String logoZone;
  final String textZone;
  final String peopleZone;
  final String musicRole;
  final List<String> musicInstruments;
  final int musicTempoBpm;
  final String musicDynamics;
  final String musicNotes;

  /// Defaults por marca / Lino / estático vs motion (itens validados 1–11).
  /// Defaults by brand / Lino / static vs motion (validated items 1–11).
  ///
  /// [varietySalt]: a cada post novo muda câmera/fundo/props/trilha.
  /// [varietySalt]: each new post changes camera/background/props/bed.
  factory SceneDirection.defaultsFor({
    required PostBrand brand,
    required CreativeBrief brief,
    int? varietySalt,
  }) {
    final salt = (varietySalt ??
            Object.hash(
              brief.objective,
              brief.hookOnArt,
              brief.scene,
              DateTime.now().microsecondsSinceEpoch,
            ))
        .abs();
    final simple = brief.motionStyle == MotionStyle.simpleFromStill &&
        brief.pieceKind == PieceKind.motionVideo;
    final motion = brief.pieceKind == PieceKind.motionVideo && !simple;
    final withLino = brand == PostBrand.angelsCare && brief.useAnjelino;
    final withGatMascot =
        brand == PostBrand.gadgetApps && brief.useAnjelino;
    final withDsMascot =
        brand == PostBrand.diariaSegura && brief.useAnjelino;
    final needsMusic = brief.audioPlan.needsMusic && !simple;
    final acBg = brand == PostBrand.angelsCare
        ? _acBackgroundFromScene(brief.scene, salt)
        : '';
    final acProps = brand == PostBrand.angelsCare
        ? _acPropsForBackground(acBg, salt)
        : const <String>[];
    final gatBg = brand == PostBrand.gadgetApps
        ? _gatBackgroundFromScene(brief.scene, salt)
        : '';
    final gatProps = brand == PostBrand.gadgetApps
        ? _gatPropsForBackground(gatBg, salt, withGatMascot)
        : const <String>[];
    final dsBg = brand == PostBrand.diariaSegura
        ? _dsBackgroundFromScene(brief.scene, salt)
        : '';
    final dsProps = brand == PostBrand.diariaSegura
        ? _dsPropsForBackground(dsBg, salt, withDsMascot)
        : const <String>[];
    final camDist = _pickConst(
      const ['medium_shot', 'medium_wide', 'close_two_shot', 'wide_establishing'],
      salt,
      0,
    );
    final camAngle = _pickConst(
      const ['eye_level', 'slight_high_angle', 'slight_low_angle'],
      salt,
      1,
    );
    final musicPack = _pickMusicPack(brand, salt);

    // Animação simples: composição travada; só micro-movimento de objetos + SFX.
    // Simple animation: locked composition; object micro-motion only + SFX.
    if (simple) {
      return SceneDirection(
        cameraDistance: camDist,
        cameraAngle: camAngle,
        cameraMotion: 'static_locked',
        cameraOrbit: 'no_orbit',
        framingType: 'task_led',
        environmentEmotion: brand == PostBrand.angelsCare
            ? 'warm_safe'
            : brand == PostBrand.gadgetApps
                ? 'confident_professional'
                : 'focused_practical',
        personas: const [],
        primaryInteraction: 'objects_subtle_float',
        secondaryInteraction: 'light_shimmer_pulse',
        lighting: brand == PostBrand.diariaSegura
            ? _pickConst(
                const [
                  'cool_clean_daylight',
                  'bright_window_crosslight',
                  'morning_veranda_breeze_light',
                ],
                salt,
                2,
              )
            : brand == PostBrand.gadgetApps
                ? _pickConst(
                    const [
                      'neutral_studio_even',
                      'warm_practical_desk_lamp',
                      'soft_window_side_light',
                    ],
                    salt,
                    2,
                  )
                : _pickConst(
                    const [
                      'soft_window_daylight',
                      'warm_afternoon_side',
                      'soft_morning_glow',
                    ],
                    salt,
                    2,
                  ),
        backgroundType: brand == PostBrand.angelsCare
            ? acBg
            : brand == PostBrand.gadgetApps
                ? gatBg
                : dsBg,
        requiredProps: brand == PostBrand.angelsCare
            ? acProps
            : brand == PostBrand.gadgetApps
                ? gatProps
                : dsProps,
        environmentDensity: 'sparse_clean',
        motionPace: 'subtle_object_float',
        logoZone: 'logo_top_left',
        textZone: 'text_top_band',
        peopleZone: 'people_center',
        musicRole: 'supportive_bed',
        musicInstruments: musicPack.$1,
        musicTempoBpm: musicPack.$2,
        musicDynamics: 'low',
        musicNotes:
            'Instrumental bed only (${brief.videoDuration.seconds}s); no narration; '
            'fade in/out. Concept salt=$salt — different room/camera/bed each post. '
            'Keep logo and on-image text perfectly still.',
      );
    }

    switch (brand) {
      case PostBrand.angelsCare:
        // Cast pela audiência: família | cuidador | ponte (mixed).
        // Cast by audience: family | caregiver | bridge (mixed).
        final familyOnly = brief.audience == PieceAudience.family;
        final bridge = brief.audience == PieceAudience.mixedCare;
        // Cuidador sempre no toque de cuidado; familiar só em dica família/ponte.
        // Caregiver always does care-touch; family only on family/bridge tips.
        final includeFamily = familyOnly || bridge;
        const includeCaregiver = true;
        // Motion palestra: cast enxuto (cuidador+assistido); still pode ter familiar.
        // Lecture motion: sparse cast (caregiver+elderly); still may include family.
        final lectureMotion = motion;
        const includeCaregiverMotion = includeCaregiver;
        final includeFamilyMotion = lectureMotion ? false : includeFamily;

        final String framing;
        if (lectureMotion) {
          framing = withLino ? 'lecture_presenter' : 'tip_demo_sparse';
        } else if (withLino) {
          framing = 'hero_plus_support';
        } else if (includeFamily) {
          framing = 'three_person_home_group';
        } else {
          framing = 'caregiver_elderly_pair';
        }
        final String primary;
        if (lectureMotion) {
          primary = withLino
              ? 'lino_lectures_tip_humans_silent_demo'
              : 'silent_humans_demo_tip_matching_narration';
        } else if (withLino) {
          primary = includeFamily
              ? 'lino_guides_caregiver_elderly_family_observes'
              : 'lino_guides_caregiver_elderly';
        } else if (includeFamily) {
          primary = 'caregiver_supports_elderly_family_observes';
        } else {
          primary = 'caregiver_supports_elderly';
        }
        final String secondary;
        if (lectureMotion) {
          secondary =
              'soft_blurred_contextual_bg_plate_secondary_to_brand_presentation';
        } else if (includeFamily) {
          secondary =
              'caregiver_only_care_touch_family_observes_no_family_pro_touch';
        } else {
          secondary = 'caregiver_elderly_focus_only';
        }
        return SceneDirection(
          cameraDistance: withLino ? 'medium_wide' : camDist,
          cameraAngle: camAngle,
          cameraMotion: motion
              ? (withLino ? 'gentle_arc' : 'slow_push_in')
              : 'static_locked',
          cameraOrbit: motion
              ? (withLino ? 'interaction_orbit' : 'gentle_orbit_right')
              : 'no_orbit',
          framingType: framing,
          environmentEmotion: 'warm_safe',
          // Motion: Lino apresentador + ≤2 humanos mudos. Still: até 3 + LINO.
          // Motion: Lino presenter + ≤2 silent humans. Still: up to 3 + LINO.
          personas: [
            if (withLino)
              PersonaDirection(
                roleId: 'lino',
                roleLabelPt: 'Lino',
                emotion: 'welcoming',
                gaze: lectureMotion
                    ? 'look_toward_camera_or_tip'
                    : 'look_at_other_person',
                // Ancorado; palestra = gesto didático; still = guia na cena.
                // Grounded; lecture = didactic gesture; still = scene guide.
                gesture: lectureMotion
                    ? 'lecture_presenter_gesture'
                    : 'grounded_guiding_gesture',
                microAction: lectureMotion
                    ? 'presents_tip_like_lecture_no_lip_sync'
                    : 'points_to_tip_while_standing_or_leaning_in_scene',
              ),
            if (includeCaregiverMotion)
              const PersonaDirection(
                roleId: 'caregiver',
                roleLabelPt: 'Cuidador',
                emotion: 'reassuring',
                gaze: 'look_at_elderly_only',
                // Uniforme; mãos só no assistido ou no objeto — NUNCA no familiar (se houver).
                // Uniform; hands only on recipient or prop — NEVER on the family member (if any).
                gesture: 'reassuring_hand_toward_elderly_only',
                microAction:
                    'supports_elderly_or_prop_zero_contact_with_family_silent',
              ),
            const PersonaDirection(
              roleId: 'elderly',
              roleLabelPt: 'Assistido',
              emotion: 'calm',
              gaze: 'look_at_other_person',
              // Aparência 80+ obrigatória (série visual AC).
              // Must appear 80+ years old (AC visual series).
              gesture: 'relaxed_seated_age_80_plus',
              microAction: 'soft_smile_onset_silent',
            ),
            if (includeFamilyMotion)
              const PersonaDirection(
                roleId: 'family',
                roleLabelPt: 'Familiar',
                emotion: 'hopeful',
                gaze: 'look_at_elderly_only',
                // Familiar só observa — NUNCA toque de cuidado (premissa do app).
                // Family only observes — NEVER care-touch (app premise).
                gesture: 'hands_down_observing_no_care_touch',
                microAction:
                    'stands_aside_observes_zero_care_touch_zero_pro_contact_silent',
              ),
          ],
          primaryInteraction: primary,
          // Toque de cuidado = só cuidador; familiar observa sem tocar.
          // Care-touch = caregiver only; family observes without touching.
          secondaryInteraction: secondary,
          lighting: _pickConst(
            const [
              'soft_window_daylight',
              'warm_afternoon_side',
              'soft_morning_glow',
            ],
            salt,
            2,
          ),
          // Fundo/props seguem a dica — não travar sempre na sala com poltrona.
          // Background/props follow the tip — never lock every post to armchair living room.
          backgroundType: acBg,
          requiredProps: [
            ...acProps,
            if (lectureMotion) 'tip_visual_prop_or_checklist',
          ],
          environmentDensity:
              lectureMotion ? 'sparse_clean' : 'balanced_lived_in',
          motionPace: lectureMotion
              ? 'lecture_didactic'
              : (motion ? 'slow_care' : 'still_hold'),
          logoZone: 'logo_top_left',
          textZone: 'text_top_band',
          // Palestra: marca/apresentador nítidos; fundo humano desfocado.
          // Lecture: brand/presenter sharp; human background soft-focus.
          peopleZone: lectureMotion && withLino
              ? 'presenter_foreground_support_mid'
              : 'people_midground_same_plane_as_adults',
          musicRole: needsMusic ? 'supportive_bed' : 'none',
          musicInstruments: needsMusic ? musicPack.$1 : const [],
          musicTempoBpm: needsMusic ? musicPack.$2 : 0,
          musicDynamics: 'low',
          musicNotes: needsMusic
              ? 'Instrumental only; fade in/out soft; duck under narration if any.'
              : '',
        );
      case PostBrand.gadgetApps:
        return SceneDirection(
          cameraDistance: withGatMascot ? 'medium_wide' : 'medium_shot',
          cameraAngle: 'eye_level',
          cameraMotion: motion
              ? (withGatMascot ? 'gentle_arc' : 'soft_lateral_slide')
              : 'static_locked',
          cameraOrbit: 'no_orbit',
          framingType: motion
              ? (withGatMascot ? 'lecture_presenter' : 'tip_demo_sparse')
              : (withGatMascot ? 'hero_plus_support' : 'task_led'),
          environmentEmotion: 'confident_professional',
          // Motion palestra: mascote apresentador; humano B2B só se sem mascote.
          // Lecture motion: mascot presenter; B2B human only if no mascot.
          personas: [
            if (withGatMascot)
              PersonaDirection(
                roleId: 'gat_mascot',
                roleLabelPt: 'Mascote GAT',
                emotion: 'welcoming',
                gaze: motion ? 'look_toward_camera_or_tip' : 'look_at_task',
                gesture: motion
                    ? 'lecture_presenter_gesture'
                    : 'open_welcoming_pose',
                microAction: motion
                    ? 'presents_method_like_lecture_no_lip_sync'
                    : 'points_to_tip',
              ),
            if (!motion || !withGatMascot)
              const PersonaDirection(
                roleId: 'pro',
                roleLabelPt: 'Profissional B2B (se houver)',
                emotion: 'focused',
                gaze: 'look_at_task',
                gesture: 'hands_on_task',
                microAction: 'checks_list_mark_silent',
              ),
          ],
          primaryInteraction: motion
              ? (withGatMascot
                  ? 'mascot_lectures_method_silent_demo'
                  : 'silent_process_demo_matching_narration')
              : (withGatMascot
                  ? 'mascot_guides_method'
                  : 'shared_attention_on_routine'),
          secondaryInteraction: motion
              ? 'soft_blurred_contextual_bg_plate_secondary_to_brand_presentation'
              : (withGatMascot
                  ? 'shared_attention_on_routine'
                  : 'task_handoff'),
          lighting: _pickConst(
            const [
              'neutral_studio_even',
              'warm_practical_desk_lamp',
              'soft_window_side_light',
            ],
            salt,
            4,
          ),
          // GAT still/motion: fundo e props seguem a CENA ELABORADA única do índice.
          // GAT still/motion: background and props follow the index's unique CENA ELABORADA.
          backgroundType: gatBg,
          requiredProps: gatProps,
          environmentDensity: motion ? 'sparse_clean' : 'dense_task_led',
          motionPace: motion ? 'lecture_didactic' : 'still_hold',
          logoZone: 'logo_top_left',
          textZone: 'text_lower_third',
          peopleZone: withGatMascot
              ? (motion
                  ? 'presenter_foreground_support_mid'
                  : 'people_center_low')
              : 'people_center',
          musicRole: needsMusic ? 'brand_affirmation_bed' : 'none',
          musicInstruments: needsMusic
              ? const ['subtle_electronic_pulse', 'clean_plucks']
              : const [],
          musicTempoBpm: needsMusic ? 100 : 0,
          musicDynamics: 'low',
          musicNotes: needsMusic
              ? 'Sober B2B bed; no hype drops; instrumental only; duck under narration.'
              : '',
        );
      case PostBrand.diariaSegura:
        return SceneDirection(
          cameraDistance: withDsMascot ? 'medium_wide' : 'medium_shot',
          cameraAngle: 'eye_level',
          cameraMotion: motion ? 'soft_lateral_slide' : 'static_locked',
          cameraOrbit:
              motion ? 'environment_reveal_orbit' : 'no_orbit',
          framingType: motion
              ? (withDsMascot ? 'lecture_presenter' : 'tip_demo_sparse')
              : (withDsMascot ? 'hero_plus_support' : 'task_led'),
          environmentEmotion: 'focused_practical',
          personas: [
            const PersonaDirection(
              roleId: 'diarista',
              roleLabelPt: 'Diarista',
              emotion: 'focused',
              gaze: 'look_at_task',
              gesture: 'hands_on_task',
              microAction: 'wipes_or_organizes_silent',
            ),
            if (withDsMascot)
              PersonaDirection(
                roleId: 'ds_mascot',
                roleLabelPt: 'Mascote DS',
                emotion: 'helpful',
                gaze: motion ? 'look_toward_camera_or_tip' : 'look_at_task',
                gesture: motion
                    ? 'lecture_presenter_gesture'
                    : 'points_or_guides',
                microAction: motion
                    ? 'presents_cleaning_tip_like_lecture_no_lip_sync'
                    : 'assists_cleaning_tip',
              ),
          ],
          primaryInteraction: motion
              ? (withDsMascot
                  ? 'mascot_lectures_cleaning_tip_silent_demo'
                  : 'silent_cleaning_demo_matching_narration')
              : (withDsMascot
                  ? 'mascot_guides_diarista_tip'
                  : 'shared_attention_on_routine'),
          secondaryInteraction: motion
              ? 'soft_blurred_contextual_bg_plate_secondary_to_brand_presentation'
              : (withDsMascot
                  ? 'shared_attention_on_routine'
                  : 'task_handoff'),
          lighting: _pickConst(
            const [
              'cool_clean_daylight',
              'bright_window_crosslight',
              'morning_veranda_breeze_light',
            ],
            salt,
            4,
          ),
          backgroundType: dsBg,
          requiredProps: dsProps,
          environmentDensity:
              motion ? 'sparse_clean' : 'balanced_lived_in',
          motionPace: motion ? 'lecture_didactic' : 'still_hold',
          logoZone: 'logo_top_left',
          textZone: 'text_top_band',
          peopleZone: withDsMascot
              ? (motion
                  ? 'presenter_foreground_support_mid'
                  : 'people_center_low')
              : 'people_center',
          musicRole: needsMusic ? 'practical_bed' : 'none',
          musicInstruments:
              needsMusic ? const ['clean_plucks'] : const [],
          musicTempoBpm: needsMusic ? 92 : 0,
          musicDynamics: 'low',
          musicNotes: needsMusic
              ? 'Practical clean bed; no drama; instrumental only; duck under narration.'
              : '',
        );
    }
  }

  /// Escolhe item estável a partir do salt (lane evita colisão entre campos).
  /// Picks a stable item from salt (lane avoids collisions across fields).
  static String _pickConst(List<String> options, int salt, int lane) {
    if (options.isEmpty) return '';
    return options[(salt + lane * 17).abs() % options.length];
  }

  /// Fundo AC pela LOCATION específica da dica; senão roda cômodos distintos.
  /// AC background from tip's specific LOCATION; else rolls distinct rooms.
  static String _acBackgroundFromScene(String scene, int salt) {
    // Isola o trecho LOCATION / CONTEXTO DA DICA para não bater em instruções fixas do Lino.
    // Isolates LOCATION / CONTEXTO DA DICA so fixed Lino instructions do not false-match.
    final full = scene.toLowerCase();
    final locIdx = full.indexOf('location:');
    final s = locIdx >= 0 ? full.substring(locIdx) : full;

    if (s.contains('laptop') || s.contains('home office')) {
      return 'brazilian_home_office_laptop';
    }
    if (s.contains('bathroom') ||
        s.contains('washbasin') ||
        s.contains('banho')) {
      return 'brazilian_bathroom_doorway';
    }
    if (s.contains('night hallway') ||
        s.contains('slipper') ||
        s.contains('queda')) {
      return 'brazilian_night_hallway';
    }
    if (s.contains('foyer') ||
        s.contains('front-door') ||
        s.contains('shift change') ||
        s.contains('bags/keys') ||
        s.contains('plantão')) {
      return 'brazilian_entry_handoff';
    }
    if (s.contains('veranda') ||
        s.contains('balcony') ||
        s.contains('sunroom') ||
        s.contains('garden') ||
        s.contains('porch')) {
      return 'brazilian_sunroom_window';
    }
    if (s.contains('walker') || s.contains('corridor')) {
      return 'brazilian_hallway_walker';
    }
    if (s.contains('water') ||
        s.contains('hydrat') ||
        s.contains('pitcher') ||
        s.contains('copo')) {
      return 'brazilian_kitchen_hydration_nook';
    }
    if (s.contains('bedroom') ||
        s.contains('bedside') ||
        s.contains('transfer belt') ||
        s.contains('escuta')) {
      return 'brazilian_bedroom_edge';
    }
    if (s.contains('entrance') || s.contains('hallway doorway')) {
      return 'brazilian_entry_handoff';
    }
    if (s.contains('kitchen') ||
        s.contains('dining') ||
        s.contains('shared agenda')) {
      return 'brazilian_kitchen_table_with_phone';
    }
    const rooms = <String>[
      'brazilian_kitchen_table',
      'brazilian_bedroom_edge',
      'brazilian_sunroom_window',
      'brazilian_dining_nook',
      'brazilian_entry_handoff',
      'brazilian_bathroom_doorway',
      'brazilian_living_room_variant',
    ];
    return rooms[salt % rooms.length];
  }

  /// Props alinhados ao fundo — evita sempre sofá/poltrona.
  /// Props aligned to background — avoids always sofa/armchair.
  static List<String> _acPropsForBackground(String bg, int salt) {
    switch (bg) {
      case 'brazilian_home_office_laptop':
        return const ['wood_desk', 'open_laptop_rear_lid_only_screen_hidden', 'coffee_mug'];
      case 'brazilian_bathroom_doorway':
        return const ['washbasin', 'towel', 'doorway_frame'];
      case 'brazilian_kitchen_table_with_phone':
      case 'brazilian_kitchen_table':
        return const ['dining_table', 'smartphone_rear_case_only_screen_hidden', 'mug'];
      case 'brazilian_night_hallway':
        return const ['night_light', 'firm_slippers', 'cleared_floor'];
      case 'brazilian_bedroom_edge':
        return const ['bedside_chairs', 'soft_lamp', 'blanket'];
      case 'brazilian_entry_handoff':
        return const ['side_table', 'keys_or_bag', 'doorway'];
      case 'brazilian_hallway_walker':
        return const ['walker_frame', 'corridor_handrail', 'bright_runner_free_floor'];
      case 'brazilian_kitchen_hydration_nook':
        return const ['water_glass', 'sunlit_table', 'pitcher'];
      case 'brazilian_sunroom_window':
        return const ['veranda_armchair', 'potted_plants', 'sheer_breeze_curtain'];
      case 'brazilian_dining_nook':
        return const ['dining_nook_table', 'napkin', 'eyeglasses'];
      default:
        const variants = <List<String>>[
          ['window_with_sheer_curtain', 'side_table', 'eyeglasses'],
          ['reading_chair', 'plant', 'water_glass'],
          ['sofa_or_armchair', 'window_with_sheer_curtain', 'mug'],
        ];
        return variants[salt % variants.length];
    }
  }

  /// Trilha instrumental diferente por salt (sem letra).
  /// Different instrumental bed by salt (no lyrics).
  static (List<String>, int) _pickMusicPack(PostBrand brand, int salt) {
    if (brand == PostBrand.gadgetApps) {
      const packs = <(List<String>, int)>[
        (['soft_synths', 'light_pulse'], 88),
        (['clean_plucks', 'soft_pads'], 92),
        (['warm_pads', 'subtle_click'], 84),
      ];
      return packs[salt % packs.length];
    }
    if (brand == PostBrand.diariaSegura) {
      const packs = <(List<String>, int)>[
        (['clean_plucks'], 92),
        (['soft_ukulele', 'soft_pads'], 96),
        (['light_mallet', 'soft_pads'], 90),
      ];
      return packs[salt % packs.length];
    }
    const packs = <(List<String>, int)>[
      (['soft_piano', 'soft_pads'], 70),
      (['nylon_guitar', 'soft_pads'], 74),
      (['warm_strings', 'soft_pads'], 68),
      (['celesta', 'soft_pads'], 72),
      (['soft_ukulele', 'soft_pads'], 76),
      (['warm_pads', 'gentle_bell'], 66),
    ];
    return packs[salt % packs.length];
  }

  /// Fundo GAT derivado da CENA ELABORADA única do índice.
  /// GAT background derived from the index's unique CENA ELABORADA.
  static String _gatBackgroundFromScene(String scene, int salt) {
    final s = scene.toLowerCase();
    if (s.contains('galpão') || s.contains('expedição') || s.contains('leitor')) {
      return 'gat_logistics_dispatch_bay';
    }
    if (s.contains('cafeteria') || s.contains('bistrô')) {
      return 'gat_executive_cafe_table';
    }
    if (s.contains('auditório') || s.contains('palco') || s.contains('workshop')) {
      return 'gat_training_auditorium_stage';
    }
    if (s.contains('quadro de vidro') || s.contains('post-its') || s.contains('fluxograma')) {
      return 'gat_glass_board_mapping_room';
    }
    if (s.contains('cozinha') || s.contains('bancadas conectadas') || s.contains('estações')) {
      return 'gat_connected_stations_studio';
    }
    if (s.contains('recepção') || s.contains('balcão de atendimento') || s.contains('headset')) {
      return 'gat_customer_ops_frontdesk';
    }
    if (s.contains('sala de reunião') || s.contains('mesa redonda') || s.contains('board')) {
      return 'gat_executive_roundtable_room';
    }
    if (s.contains('sofá') || s.contains('lounge') || s.contains('poltrona')) {
      return 'gat_modern_office_lounge';
    }
    const rooms = <String>[
      'gat_clean_tech_workspace',
      'gat_product_war_room_dusk',
      'gat_go_live_ops_desk',
      'gat_discovery_round_table',
      'gat_commercial_tech_meeting',
      'gat_glass_board_mapping_room',
      'gat_customer_ops_frontdesk',
    ];
    return rooms[salt % rooms.length];
  }

  static List<String> _gatPropsForBackground(
    String bg,
    int salt,
    bool withMascot,
  ) {
    final specific = switch (bg) {
      'gat_logistics_dispatch_bay' => const ['dispatch_counter', 'barcode_scanner', 'clean_tablet'],
      'gat_executive_cafe_table' => const ['wood_bistro_table', 'espresso_cup', 'slim_laptop'],
      'gat_training_auditorium_stage' => const ['speaker_lectern', 'projection_screen', 'notebook'],
      'gat_glass_board_mapping_room' => const ['glass_flow_board', 'sticky_cards', 'markers'],
      'gat_connected_stations_studio' => const ['linked_workstations', 'status_cards', 'clean_monitors'],
      'gat_customer_ops_frontdesk' => const ['headset', 'service_counter', 'clean_screen'],
      'gat_executive_roundtable_room' => const ['round_meeting_table', 'printed_brief', 'laptop_3_4'],
      'gat_modern_office_lounge' => const ['lounge_armchair', 'tablet', 'side_lamp'],
      _ => <String>[
          'minimal_desk',
          _pickConst(
            const [
              'process_board_or_cards',
              'dual_monitors_kanban',
              'release_checklist',
              'proposal_wireframes',
              'ops_runbook_headset',
            ],
            salt,
            6,
          ),
        ],
    };
    return [
      'rocket_logo_mark',
      if (withMascot) 'mascot_official_ref',
      ...specific,
    ];
  }

  /// Fundo DS derivado da CENA ELABORADA única do índice (24 ambientes domésticos).
  /// DS background derived from the index's unique CENA ELABORADA (24 domestic settings).
  static String _dsBackgroundFromScene(String scene, int salt) {
    final s = scene.toLowerCase();
    if (s.contains('estante alta')) return 'ds_living_high_bookshelf';
    if (s.contains('aparador de madeira') || s.contains('sala de jantar')) {
      return 'ds_dining_wood_sideboard';
    }
    if (s.contains('box de vidro') || s.contains('banheiro')) {
      return 'ds_bright_bathroom_vanity';
    }
    if (s.contains('lavanderia') || s.contains('varal')) {
      return 'ds_sunlit_laundry_veranda';
    }
    if (s.contains('corredor de apartamento') || s.contains('piso')) {
      return 'ds_apartment_hallway_floor';
    }
    if (s.contains('mesa da copa') || s.contains('calendário')) {
      return 'ds_breakfast_nook_planning';
    }
    if (s.contains('porta de entrada') || s.contains('hall de entrada')) {
      return 'ds_home_entryway_arrival';
    }
    if (s.contains('varanda') || s.contains('porta de correr')) {
      return 'ds_balcony_sliding_glass';
    }
    if (s.contains('home office') || s.contains('monitor') || s.contains('teclado')) {
      return 'ds_home_office_desk_care';
    }
    if (s.contains('closet') || s.contains('quarto claro') || s.contains('cabeceira')) {
      return 'ds_bright_bedroom_organizer';
    }
    const rooms = <String>[
      'ds_living_high_bookshelf',
      'ds_bright_bathroom_vanity',
      'ds_sunlit_laundry_veranda',
      'ds_home_entryway_arrival',
      'ds_balcony_sliding_glass',
      'ds_dining_wood_sideboard',
      'ds_bright_bedroom_organizer',
    ];
    return rooms[salt % rooms.length];
  }

  static List<String> _dsPropsForBackground(
    String bg,
    int salt,
    bool withMascot,
  ) {
    final specific = switch (bg) {
      'ds_living_high_bookshelf' => const ['high_wood_shelf', 'microfiber_duster', 'step_stool'],
      'ds_dining_wood_sideboard' => const ['wood_sideboard', 'folded_microfiber', 'spray_bottle'],
      'ds_bright_bathroom_vanity' => const ['glass_shower_frame', 'squeegee', 'nitrile_gloves'],
      'ds_sunlit_laundry_veranda' => const ['organized_caddy', 'labeled_bottles', 'airy_window'],
      'ds_apartment_hallway_floor' => const ['flat_mop', 'bucket_side', 'bright_floorboard'],
      'ds_breakfast_nook_planning' => const ['nook_table', 'smartphone_schedule', 'coffee_cup'],
      'ds_home_entryway_arrival' => const ['entry_console', 'work_tote_bag', 'keys_tray'],
      'ds_balcony_sliding_glass' => const ['sliding_glass_panel', 'lint_free_cloth', 'potted_fern'],
      'ds_home_office_desk_care' => const ['unplugged_monitor_desk', 'dry_microfiber', 'desk_lamp'],
      'ds_bright_bedroom_organizer' => const ['linen_basket', 'neat_bedside', 'open_curtains'],
      _ => <String>[
          'cleaning_caddy',
          _pickConst(
            const ['microfiber_cloth', 'squeegee', 'smartphone_schedule', 'nitrile_gloves'],
            salt,
            5,
          ),
        ],
    };
    return [
      if (withMascot) 'mascot_official_ref',
      ...specific,
    ];
  }

  Map<String, dynamic> toMap() => {
        'cameraDistance': cameraDistance,
        'cameraAngle': cameraAngle,
        'cameraMotion': cameraMotion,
        'cameraOrbit': cameraOrbit,
        'framingType': framingType,
        'environmentEmotion': environmentEmotion,
        'personas': personas.map((p) => p.toMap()).toList(),
        'primaryInteraction': primaryInteraction,
        'secondaryInteraction': secondaryInteraction,
        'lighting': lighting,
        'backgroundType': backgroundType,
        'requiredProps': requiredProps,
        'environmentDensity': environmentDensity,
        'motionPace': motionPace,
        'logoZone': logoZone,
        'textZone': textZone,
        'peopleZone': peopleZone,
        'musicRole': musicRole,
        'musicInstruments': musicInstruments,
        'musicTempoBpm': musicTempoBpm,
        'musicDynamics': musicDynamics,
        'musicNotes': musicNotes,
      };

  factory SceneDirection.fromMap(Map<String, dynamic>? raw) {
    if (raw == null) return const SceneDirection();
    final personasRaw = raw['personas'];
    final propsRaw = raw['requiredProps'];
    final instrumentsRaw = raw['musicInstruments'];
    return SceneDirection(
      cameraDistance: '${raw['cameraDistance'] ?? 'medium_shot'}',
      cameraAngle: '${raw['cameraAngle'] ?? 'eye_level'}',
      cameraMotion: '${raw['cameraMotion'] ?? 'static_locked'}',
      cameraOrbit: '${raw['cameraOrbit'] ?? 'no_orbit'}',
      framingType: '${raw['framingType'] ?? 'two_person_dialogue'}',
      environmentEmotion: '${raw['environmentEmotion'] ?? 'warm_safe'}',
      personas: personasRaw is List
          ? personasRaw
              .whereType<Map>()
              .map((e) => PersonaDirection.fromMap(
                    Map<String, dynamic>.from(e),
                  ))
              .toList()
          : const [],
      primaryInteraction: '${raw['primaryInteraction'] ?? ''}',
      secondaryInteraction: '${raw['secondaryInteraction'] ?? ''}',
      lighting: '${raw['lighting'] ?? 'soft_window_daylight'}',
      backgroundType: '${raw['backgroundType'] ?? 'brazilian_living_room'}',
      requiredProps: propsRaw is List
          ? propsRaw.map((e) => '$e').toList()
          : const [],
      environmentDensity:
          '${raw['environmentDensity'] ?? 'balanced_lived_in'}',
      motionPace: '${raw['motionPace'] ?? 'still_hold'}',
      logoZone: '${raw['logoZone'] ?? 'logo_top_left'}',
      textZone: '${raw['textZone'] ?? 'text_top_band'}',
      peopleZone: '${raw['peopleZone'] ?? 'people_center'}',
      musicRole: '${raw['musicRole'] ?? 'none'}',
      musicInstruments: instrumentsRaw is List
          ? instrumentsRaw.map((e) => '$e').toList()
          : const [],
      musicTempoBpm: int.tryParse('${raw['musicTempoBpm'] ?? 0}') ?? 0,
      musicDynamics: '${raw['musicDynamics'] ?? 'low'}',
      musicNotes: '${raw['musicNotes'] ?? ''}',
    );
  }

  /// Bloco EN para prompt de arte / still.
  /// EN block for art / still prompt.
  String toPromptBlockEn() {
    final personaLines = personas
        .map(
          (p) =>
              '- ${p.roleLabelPt}: emotion=${p.emotion}; gaze=${p.gaze}; '
              'gesture=${p.gesture}; microAction=${p.microAction}',
        )
        .join('\n');
    final hasCaregiver = personas.any((p) => p.roleId == 'caregiver');
    final hasLino = personas.any((p) => p.roleId == 'lino');
    final hasFamily = personas.any((p) => p.roleId == 'family');
    final humanCount = personas.where((p) => p.roleId != 'lino').length;
    // Travas longas de identidade ficam no BRAND IDENTITY (1×). Aqui só cena.
    // Long identity locks live in BRAND IDENTITY (1×). Here: scene ops only.
    final sceneOps = StringBuffer();
    if (hasCaregiver) {
      sceneOps.writeln(
        'SCENE OP — caregiver: keep the fixed scrub/polo from BRAND IDENTITY.',
      );
    }
    if (hasLino) {
      sceneOps.writeln(
        'SCENE OP — Lino: grounded on floor/furniture with a purposeful tip gesture; '
        'SIZE ~1.50 m — head at adult SHOULDER/chin on same floor (no mid-chest toddler, '
        'no giant/adult scale); wardrobe from BRAND IDENTITY; no flying.',
      );
    }
    if (hasLino || humanCount > 0) {
      sceneOps.writeln(
        'SCENE OP — cast count: humans listed below only (max 3). '
        'Current humans: $humanCount. Do not invent family or extras.',
      );
    }
    if (personas.any((p) => p.roleId == 'elderly')) {
      sceneOps.writeln(
        'SCENE OP — care recipient: keep 80+ look from BRAND IDENTITY.',
      );
    }
    if (hasCaregiver) {
      sceneOps.writeln(
        'SCENE OP — CARE TOUCH: ONLY the professional caregiver stands next to '
        'and touches/supports the 80+ recipient. Family NEVER does care-touch.',
      );
    }
    if (hasCaregiver && hasFamily) {
      sceneOps.writeln(
        'SCENE OP — TOUCH: ZERO contact family↔professional; visible gap; '
        'family observes aside; caregiver alone does care-touch on the elderly.',
      );
    }
    if (motionPace == 'lecture_didactic' ||
        framingType == 'lecture_presenter' ||
        framingType == 'tip_demo_sparse') {
      sceneOps.writeln(
        'SCENE OP — SIMPLE LECTURE: brand identity leads (logo/palette/typography/mascot); '
        'off-camera narrator only; human actors NEVER speak or lip-sync; '
        'keep the presentation layer simple and sharp. '
        'Optional real-life background motion matching the tip may sit BEHIND, '
        'heavily blurred / soft bokeh / low contrast — NEVER more attention than the presentation. '
        'Example: mobility tip → soft out-of-focus people walking behind the presenter.',
      );
    }
    return '''
SCENE DIRECTION (this piece only — identity locks are in BRAND IDENTITY above):
CAMERA: distance=$cameraDistance; angle=$cameraAngle; motion=$cameraMotion; orbit=$cameraOrbit.
FRAMING: $framingType.
ENVIRONMENT EMOTION: $environmentEmotion — all personas must match this mood (nuance allowed, no conflict).
PERSONAS:
$personaLines
${sceneOps.toString().trim()}
INTERACTION: primary=$primaryInteraction; secondary=$secondaryInteraction.
LIGHTING: $lighting.
BACKGROUND: $backgroundType.
REQUIRED PROPS: ${requiredProps.isEmpty ? '(none)' : requiredProps.join(', ')}.
DENSITY: $environmentDensity.
MOTION PACE: $motionPace.
SPATIAL: people=$peopleZone; text=$textZone (speaker-style hierarchy, no heavy white card); logo=$logoZone.
SOUNDTRACK: role=$musicRole; instruments=${musicInstruments.join(', ')}; tempo=${musicTempoBpm > 0 ? '$musicTempoBpm BPM' : 'n/a'}; dynamics=$musicDynamics.
${musicNotes.trim().isEmpty ? '' : 'SOUND NOTES: $musicNotes'}
'''.trim();
  }

  /// Bloco PT-BR para roteiro didático.
  /// PT-BR block for didactic script.
  String toDidacticPt() {
    final buf = StringBuffer();
    buf.writeln('Câmera: distância $cameraDistance · ângulo $cameraAngle · movimento $cameraMotion · giro $cameraOrbit');
    buf.writeln('Enquadramento: $framingType');
    buf.writeln('Emoção do ambiente: $environmentEmotion (personas espelham este clima)');
    for (final p in personas) {
      buf.writeln(
        '· ${p.roleLabelPt}: emoção ${p.emotion}; olhar ${p.gaze}; gesto ${p.gesture}; microação ${p.microAction}',
      );
    }
    buf.writeln('Interação: $primaryInteraction'
        '${secondaryInteraction.isEmpty ? '' : ' + $secondaryInteraction'}');
    buf.writeln('Iluminação: $lighting');
    buf.writeln('Background: $backgroundType');
    buf.writeln('Objetos: ${requiredProps.isEmpty ? '—' : requiredProps.join(', ')}');
    buf.writeln('Densidade: $environmentDensity');
    buf.writeln('Ritmo: $motionPace');
    buf.writeln('Zonas: personas $peopleZone · texto $textZone (estilo palestrante, sem card branco) · logo $logoZone (sem fundo)');
    buf.writeln(
      'Trilha: $musicRole'
      '${musicInstruments.isEmpty ? '' : ' · ${musicInstruments.join(', ')}'}'
      '${musicTempoBpm > 0 ? ' · ~$musicTempoBpm BPM' : ''}'
      ' · dinâmica $musicDynamics',
    );
    if (musicNotes.trim().isNotEmpty) {
      buf.writeln('Notas de áudio: $musicNotes');
    }
    return buf.toString().trim();
  }
}
