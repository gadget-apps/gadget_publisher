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
  factory SceneDirection.defaultsFor({
    required PostBrand brand,
    required CreativeBrief brief,
  }) {
    final motion = brief.pieceKind == PieceKind.motionVideo;
    final withLino = brand == PostBrand.angelsCare && brief.useAnjelino;
    final withGatMascot =
        brand == PostBrand.gadgetApps && brief.useAnjelino;
    final needsMusic = brief.audioPlan.needsMusic;

    switch (brand) {
      case PostBrand.angelsCare:
        return SceneDirection(
          cameraDistance: withLino ? 'medium_wide' : 'medium_shot',
          cameraAngle: 'eye_level',
          cameraMotion: motion
              ? (withLino ? 'gentle_arc' : 'slow_push_in')
              : 'static_locked',
          cameraOrbit: motion
              ? (withLino ? 'interaction_orbit' : 'gentle_orbit_right')
              : 'no_orbit',
          framingType:
              withLino ? 'hero_plus_support' : 'two_person_dialogue',
          environmentEmotion: 'warm_safe',
          // Teto fixo: no máximo 3 personas + LINO (cuidador + familiar + assistido + Lino).
          // Hard ceiling: at most 3 personas + LINO (caregiver + family + elderly + Lino).
          personas: [
            if (withLino)
              const PersonaDirection(
                roleId: 'lino',
                roleLabelPt: 'Lino',
                emotion: 'welcoming',
                gaze: 'look_at_other_person',
                // Ancorado no ambiente (chão/móvel); gesto de ação no contexto — nunca voando/pose aleatória.
                // Grounded in the environment (floor/furniture); contextual action — never flying/random pose.
                gesture: 'grounded_guiding_gesture',
                microAction: 'points_to_tip_while_standing_or_leaning_in_scene',
              ),
            const PersonaDirection(
              roleId: 'caregiver',
              roleLabelPt: 'Cuidador',
              emotion: 'reassuring',
              gaze: 'look_at_elderly_only',
              // Uniforme; mãos só no assistido ou no objeto — NUNCA no familiar.
              // Uniform; hands only on recipient or prop — NEVER on the family member.
              gesture: 'reassuring_hand_toward_elderly_only',
              microAction:
                  'supports_elderly_or_prop_zero_contact_with_family',
            ),
            const PersonaDirection(
              roleId: 'family',
              roleLabelPt: 'Familiar',
              emotion: 'hopeful',
              gaze: 'shared_focus',
              // Adulto; sem toque no profissional — espaço visível entre os dois.
              // Adult; no touch with professional — visible gap between them.
              gesture: 'listening_still_hands_to_self_or_elderly_only',
              microAction: 'stands_apart_from_professional_no_contact',
            ),
            const PersonaDirection(
              roleId: 'elderly',
              roleLabelPt: 'Assistido',
              emotion: 'calm',
              gaze: 'look_at_other_person',
              // Aparência 70+ obrigatória.
              // Must appear 70+ years old.
              gesture: 'relaxed_seated_age_70_plus',
              microAction: 'soft_smile_onset',
            ),
          ],
          primaryInteraction:
              withLino ? 'lino_guides_group' : 'caregiver_supports_elderly',
          // Familiar↔profissional: sem toque. Toque/carinho só com o assistido.
          // Family↔professional: no touch. Touch/affection only with the care recipient.
          secondaryInteraction: withLino
              ? 'caregiver_supports_elderly_no_family_pro_touch'
              : 'family_and_caregiver_near_but_no_mutual_touch',
          lighting: 'soft_window_daylight',
          backgroundType: 'brazilian_living_room',
          requiredProps: const [
            'sofa_or_armchair',
            'window_with_sheer_curtain',
            'eyeglasses',
            'water_glass',
          ],
          environmentDensity: 'balanced_lived_in',
          motionPace: motion ? 'slow_care' : 'still_hold',
          logoZone: 'logo_top_left',
          textZone: 'text_top_band',
          peopleZone: withLino ? 'people_center_low' : 'people_center',
          musicRole: needsMusic ? 'supportive_bed' : 'none',
          musicInstruments:
              needsMusic ? const ['soft_piano', 'soft_pads'] : const [],
          musicTempoBpm: needsMusic ? 70 : 0,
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
          framingType: withGatMascot ? 'hero_plus_support' : 'task_led',
          environmentEmotion: 'confident_professional',
          personas: [
            if (withGatMascot)
              const PersonaDirection(
                roleId: 'gat_mascot',
                roleLabelPt: 'Mascote GAT',
                emotion: 'welcoming',
                gaze: 'look_at_task',
                gesture: 'open_welcoming_pose',
                microAction: 'points_to_tip',
              ),
            const PersonaDirection(
              roleId: 'pro',
              roleLabelPt: 'Profissional B2B (se houver)',
              emotion: 'focused',
              gaze: 'look_at_task',
              gesture: 'hands_on_task',
              microAction: 'checks_list_mark',
            ),
          ],
          primaryInteraction: withGatMascot
              ? 'mascot_guides_method'
              : 'shared_attention_on_routine',
          secondaryInteraction: withGatMascot
              ? 'shared_attention_on_routine'
              : 'task_handoff',
          lighting: 'neutral_studio_even',
          backgroundType: 'clean_tech_workspace',
          requiredProps: withGatMascot
              ? const [
                  'rocket_logo_mark',
                  'mascot_official_ref',
                  'minimal_desk',
                  'process_board_or_cards',
                ]
              : const [
                  'rocket_logo_mark',
                  'minimal_desk',
                  'process_board_or_cards',
                ],
          environmentDensity: 'sparse_clean',
          motionPace: motion ? 'crisp_professional' : 'still_hold',
          logoZone: 'logo_top_left',
          textZone: 'text_top_band',
          peopleZone:
              withGatMascot ? 'people_center_low' : 'people_center',
          musicRole: needsMusic ? 'brand_affirmation_bed' : 'none',
          musicInstruments: needsMusic
              ? const ['subtle_electronic_pulse', 'clean_plucks']
              : const [],
          musicTempoBpm: needsMusic ? 100 : 0,
          musicDynamics: 'low',
          musicNotes: needsMusic
              ? 'Sober B2B bed; no hype drops; instrumental only.'
              : '',
        );
      case PostBrand.diariaSegura:
        return SceneDirection(
          cameraDistance: 'medium_shot',
          cameraAngle: 'eye_level',
          cameraMotion: motion ? 'soft_lateral_slide' : 'static_locked',
          cameraOrbit:
              motion ? 'environment_reveal_orbit' : 'no_orbit',
          framingType: 'task_led',
          environmentEmotion: 'focused_practical',
          personas: const [
            PersonaDirection(
              roleId: 'diarista',
              roleLabelPt: 'Diarista',
              emotion: 'focused',
              gaze: 'look_at_task',
              gesture: 'hands_on_task',
              microAction: 'wipes_or_organizes',
            ),
          ],
          primaryInteraction: 'shared_attention_on_routine',
          secondaryInteraction: 'task_handoff',
          lighting: 'cool_clean_daylight',
          backgroundType: 'simple_home_interior_bluegray',
          requiredProps: const [
            'cleaning_caddy',
            'checklist_or_agenda',
            'organized_shelf',
          ],
          environmentDensity: 'balanced_lived_in',
          motionPace: motion ? 'practical_pace' : 'still_hold',
          logoZone: 'logo_top_left',
          textZone: 'text_top_band',
          peopleZone: 'people_center',
          musicRole: needsMusic ? 'practical_bed' : 'none',
          musicInstruments:
              needsMusic ? const ['clean_plucks'] : const [],
          musicTempoBpm: needsMusic ? 92 : 0,
          musicDynamics: 'low',
          musicNotes: needsMusic
              ? 'Practical clean bed; no drama; instrumental only.'
              : '',
        );
    }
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
    final caregiverUniformLock = hasCaregiver
        ? 'CAREGIVER UNIFORM LOCK: the professional caregiver character MUST wear a '
            'clear caregiver uniform — never casual/home clothes for that role.\n'
        : '';
    final linoPresenceLock = hasLino
        ? 'LINO PRESENCE LOCK: Lino must be grounded and contextualized in the environment '
            '(feet/body supported by floor or furniture — standing, sitting, or leaning). '
            'Gesture and posture must show a purposeful action tied to the tip/scene. '
            'FORBIDDEN: flying/floating in mid-air; pasted sticker placement; random idle pose.\n'
        : '';
    final humanCount = personas.where((p) => p.roleId != 'lino').length;
    final castCountLock = hasLino || humanCount > 0
        ? 'CAST COUNT LOCK (NON-NEGOTIABLE): the entire scene may have at most '
            '3 personas + LINO. Lino is extra. Exactly these humans only — '
            'NEVER a 4th human, NEVER background extras, NEVER crowd fillers. '
            'Current humans in direction: $humanCount (max 3).\n'
        : '';
    final hasElderly = personas.any((p) => p.roleId == 'elderly');
    final assistidoAgeLock = hasElderly
        ? 'AGE LOCK (NON-NEGOTIABLE): the care recipient (assistido) MUST appear '
            '70+ years old (advanced age cues). Never middle-aged or young-elderly look.\n'
        : '';
    final touchLock = hasCaregiver || personas.any((p) => p.roleId == 'family')
        ? 'TOUCH LOCK (CRITICAL — HARD FAIL IF BROKEN): '
            'Family member and professional caregiver must have ZERO physical contact. '
            'FORBIDDEN between family↔professional: hand on back, shoulder, arm, waist, or head; '
            'hug; caress; hold hands; lean against each other; any skin/clothing contact. '
            'Keep a clear empty gap between family and professional bodies. '
            'Caregiver hands may touch ONLY the care recipient (70+) or a prop (glass/eyeglasses). '
            'Family hands may touch ONLY the care recipient or a prop — never the professional. '
            'Do NOT place the professional\'s hand near the family member\'s body.\n'
        : '';
    return '''
SCENE DIRECTION LOCKS (NON-NEGOTIABLE):
CAMERA: distance=$cameraDistance; angle=$cameraAngle; motion=$cameraMotion; orbit=$cameraOrbit.
FRAMING: $framingType.
ENVIRONMENT EMOTION: $environmentEmotion — all personas must match this mood (nuance allowed, no conflict).
PERSONAS:
$personaLines
$caregiverUniformLock$linoPresenceLock$castCountLock$assistidoAgeLock${touchLock}INTERACTION: primary=$primaryInteraction; secondary=$secondaryInteraction.
LIGHTING: $lighting.
BACKGROUND: $backgroundType.
REQUIRED PROPS: ${requiredProps.isEmpty ? '(none)' : requiredProps.join(', ')}.
DENSITY: $environmentDensity.
MOTION PACE: $motionPace.
SPATIAL: people=$peopleZone; text=$textZone (speaker-style hierarchy, no heavy white card); logo=$logoZone.
LOGO RULE: transparent cutout logo only — never on a plate/card/pill background.
TEXT RULE: speaker/presenter typography on clear area; never cover faces or main interaction.
If the frame is tight: remove props first, never compress people.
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
