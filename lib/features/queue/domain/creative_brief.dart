import '../../generation/domain/caption_quality.dart';
import 'scene_direction.dart';
import 'social_post.dart';
import 'spoken_narration.dart';

/// Tipo de peça visual (estático vs motion).
/// Visual piece kind (static vs motion).
enum PieceKind {
  staticImage('static_image', 'Estático (imagem)'),
  motionVideo('motion_video', 'Motion / vídeo');

  const PieceKind(this.id, this.label);
  final String id;
  final String label;

  static PieceKind fromId(String raw) => PieceKind.values.firstWhere(
        (k) => k.id == raw,
        orElse: () => PieceKind.staticImage,
      );
}

/// Duração do vídeo (tamanho temporal; não é resolução).
/// Video duration (temporal length; not resolution).
enum VideoDurationPreset {
  s5('5s', '5 segundos', 5),
  s8('8s', '8 segundos', 8),
  s15('15s', '15 segundos', 15);

  const VideoDurationPreset(this.id, this.label, this.seconds);
  final String id;
  final String label;
  final int seconds;

  static VideoDurationPreset fromId(String raw) =>
      VideoDurationPreset.values.firstWhere(
        (d) => d.id == raw || '${d.seconds}' == raw || '${d.seconds}s' == raw,
        orElse: () => VideoDurationPreset.s5,
      );
}

/// Estilo de motion: cena completa vs animação leve a partir do still.
/// Motion style: full scene vs light animation from the still.
enum MotionStyle {
  /// Motion de cena completa (MP4 animado).
  /// Full-scene motion (animated MP4).
  fullScene('full_scene', 'Motion cena completa (MP4)'),
  /// Motion com tipografia animada no tempo (MP4 — não still).
  /// Motion with timed tip typography (MP4 — not a still).
  simpleFromStill('simple_from_still', 'Motion tipografia animada (MP4)');

  const MotionStyle(this.id, this.label);
  final String id;
  final String label;

  static MotionStyle fromId(String raw) => MotionStyle.values.firstWhere(
        (m) => m.id == raw,
        orElse: () => MotionStyle.simpleFromStill,
      );
}

/// Plano de áudio da peça (ImagineArt não gera trilha; vira especificação).
/// Audio plan for the piece (ImagineArt does not make the track; this is a spec).
enum AudioPlan {
  none('none', 'Sem áudio'),
  musicOnly('music_only', 'Só fundo musical'),
  narrationOnly('narration_only', 'Só narração'),
  musicAndNarration('music_and_narration', 'Música + narração');

  const AudioPlan(this.id, this.label);
  final String id;
  final String label;

  bool get needsMusic =>
      this == AudioPlan.musicOnly || this == AudioPlan.musicAndNarration;

  bool get needsNarration =>
      this == AudioPlan.narrationOnly || this == AudioPlan.musicAndNarration;

  static AudioPlan fromId(String raw) => AudioPlan.values.firstWhere(
        (a) => a.id == raw,
        orElse: () => AudioPlan.none,
      );
}

/// Quem fala na peça (auto por padrão; operador pode vetar).
/// Who speaks in the piece (auto by default; operator may override).
enum VoiceCast {
  narratorOnly('narrator_only', 'Só narrador'),
  mascotOnly('mascot_only', 'Só mascote'),
  narratorWithMascotBeats(
    'narrator_with_mascot_beats',
    'Narrador + mascote pontual',
  );

  const VoiceCast(this.id, this.label);
  final String id;
  final String label;

  bool get usesNarrator =>
      this == VoiceCast.narratorOnly ||
      this == VoiceCast.narratorWithMascotBeats;

  bool get usesMascotVoice =>
      this == VoiceCast.mascotOnly ||
      this == VoiceCast.narratorWithMascotBeats;

  static VoiceCast fromId(String raw) => VoiceCast.values.firstWhere(
        (v) => v.id == raw,
        orElse: () => VoiceCast.narratorOnly,
      );

  /// Sugestão automática (todas as marcas): narrador = voz masculina.
  /// Automatic suggestion (all brands): narrator = male voice.
  ///
  /// Sem mascote → só narrador.
  /// Mascote ON + 15s → narrador + falas pontuais do mascote.
  /// Mascote ON + 5/8s → só mascote.
  static VoiceCast suggest({
    required PostBrand brand,
    required bool officialMascotOn,
    required AudioPlan audioPlan,
    required VideoDurationPreset duration,
  }) {
    if (!audioPlan.needsNarration) {
      return VoiceCast.narratorOnly;
    }
    final mascotOk =
        CreativeBrief.officialMascotAllowed(brand) && officialMascotOn;
    if (!mascotOk) {
      return VoiceCast.narratorOnly;
    }
    if (duration == VideoDurationPreset.s15) {
      return VoiceCast.narratorWithMascotBeats;
    }
    return VoiceCast.mascotOnly;
  }
}

/// Público-alvo da peça (afeta tom e cena no prompt).
/// Piece audience (affects tone and scene in the prompt).
enum PieceAudience {
  mixedCare('mixed_care', 'Família + cuidador (AC)'),
  family('family', 'Família / contratante'),
  caregiver('caregiver', 'Cuidador profissional'),
  b2b('b2b', 'B2B / empresas (GAT)'),
  diarista('diarista', 'Diarista (DS)'),
  general('general', 'Geral da marca');

  const PieceAudience(this.id, this.label);
  final String id;
  final String label;

  static PieceAudience fromId(String raw) => PieceAudience.values.firstWhere(
        (a) => a.id == raw,
        orElse: () => PieceAudience.general,
      );

  static List<PieceAudience> forBrand(PostBrand brand) {
    switch (brand) {
      case PostBrand.angelsCare:
        return const [
          PieceAudience.mixedCare,
          PieceAudience.family,
          PieceAudience.caregiver,
          PieceAudience.general,
        ];
      case PostBrand.gadgetApps:
        return const [PieceAudience.b2b, PieceAudience.general];
      case PostBrand.diariaSegura:
        return const [PieceAudience.diarista, PieceAudience.general];
    }
  }
}

/// Decisões criativas obrigatórias antes de gastar crédito de arte.
/// Mandatory creative decisions before spending art credits.
class CreativeBrief {
  const CreativeBrief({
    required this.pieceKind,
    required this.useAnjelino,
    required this.audioPlan,
    required this.audience,
    required this.objective,
    required this.scene,
    required this.hookOnArt,
    this.useTalkingAvatar = false,
    this.voiceCast = VoiceCast.narratorOnly,
    this.supportOnArt = '',
    this.musicMood = '',
    this.narrationScript = '',
    this.avoidNotes = '',
    this.sceneDirection = const SceneDirection(),
    this.videoDuration = VideoDurationPreset.s5,
    this.motionStyle = MotionStyle.simpleFromStill,
  });

  final PieceKind pieceKind;
  final bool useAnjelino;
  final AudioPlan audioPlan;
  final PieceAudience audience;
  final String objective;
  final String scene;
  final String hookOnArt;
  /// Narração com avatar falante (Avatar Studio). Distinto do Anjelino.
  /// Talking-avatar narration (Avatar Studio). Distinct from Anjelino.
  final bool useTalkingAvatar;
  /// Quem fala: narrador masculino / mascote / ambos (pontual).
  /// Who speaks: male narrator / mascot / both (punctual).
  final VoiceCast voiceCast;
  final String supportOnArt;
  final String musicMood;
  final String narrationScript;
  final String avoidNotes;
  /// Diretrizes 1–11 (câmera, emoção, gestos, trilha, etc.).
  /// Direction locks 1–11 (camera, emotion, gestures, soundtrack, etc.).
  final SceneDirection sceneDirection;
  /// Duração alvo do vídeo (5 / 8 / 15 s).
  /// Target video duration (5 / 8 / 15 s).
  final VideoDurationPreset videoDuration;
  /// Motion completo vs animação simples a partir do still.
  /// Full motion vs simple animation from the still.
  final MotionStyle motionStyle;

  /// Mascote oficial da marca (AC/GAT/DS) — só entra em proposta de marca ativa.
  /// Brand official mascot (AC/GAT/DS) — only in proposals for an active brand.
  static bool officialMascotAllowed(PostBrand brand) {
    switch (brand) {
      case PostBrand.angelsCare:
      case PostBrand.gadgetApps:
      case PostBrand.diariaSegura:
        return true;
    }
  }

  /// Compat: mesmo que [officialMascotAllowed] (flag Firestore continua `useAnjelino`).
  /// Compat: same as [officialMascotAllowed] (Firestore flag remains `useAnjelino`).
  static bool anjelinoAllowed(PostBrand brand) => officialMascotAllowed(brand);

  /// Rótulo do toggle de mascote por marca.
  /// Mascot toggle label by brand.
  static String officialMascotLabelPt(PostBrand brand) {
    switch (brand) {
      case PostBrand.angelsCare:
        return 'Anjelino';
      case PostBrand.gadgetApps:
        return 'Mascote GAT';
      case PostBrand.diariaSegura:
        return 'Mascote DS';
    }
  }

  /// Default sensato por marca/formato (ainda exige textos obrigatórios).
  /// Sensible default by brand/format (required texts still must be filled).
  static CreativeBrief defaultsFor({
    required PostBrand brand,
    required PostFormat format,
  }) {
    final motion = format == PostFormat.reels;
    final audience = PieceAudience.forBrand(brand).first;
    return CreativeBrief(
      pieceKind: motion ? PieceKind.motionVideo : PieceKind.staticImage,
      // Mascote opcional: operador liga quando a peça pedir.
      // Mascot optional: operator turns it on when the piece needs it.
      useAnjelino: false,
      audioPlan: AudioPlan.none,
      audience: audience,
      objective: '',
      scene: '',
      hookOnArt: '',
      useTalkingAvatar: false,
      voiceCast: VoiceCast.suggest(
        brand: brand,
        officialMascotOn: false,
        audioPlan: AudioPlan.none,
        duration: VideoDurationPreset.s5,
      ),
      musicMood: '',
      videoDuration: VideoDurationPreset.s5,
      motionStyle: MotionStyle.simpleFromStill,
    );
  }

  /// Brief para envelope de vídeo estático mudo (plataformas que exigem MP4).
  /// Brief for silent static video envelope (platforms that require MP4).
  CreativeBrief asSimpleStillAnimation({
    VideoDurationPreset duration = VideoDurationPreset.s5,
  }) {
    return copyWith(
      pieceKind: PieceKind.motionVideo,
      motionStyle: MotionStyle.simpleFromStill,
      videoDuration: duration,
      audioPlan: AudioPlan.none,
      musicMood: '',
      narrationScript: '',
      useTalkingAvatar: false,
    );
  }

  CreativeBrief copyWith({
    PieceKind? pieceKind,
    bool? useAnjelino,
    AudioPlan? audioPlan,
    PieceAudience? audience,
    String? objective,
    String? scene,
    String? hookOnArt,
    bool? useTalkingAvatar,
    VoiceCast? voiceCast,
    String? supportOnArt,
    String? musicMood,
    String? narrationScript,
    String? avoidNotes,
    SceneDirection? sceneDirection,
    VideoDurationPreset? videoDuration,
    MotionStyle? motionStyle,
  }) {
    return CreativeBrief(
      pieceKind: pieceKind ?? this.pieceKind,
      useAnjelino: useAnjelino ?? this.useAnjelino,
      audioPlan: audioPlan ?? this.audioPlan,
      audience: audience ?? this.audience,
      objective: objective ?? this.objective,
      scene: scene ?? this.scene,
      hookOnArt: hookOnArt ?? this.hookOnArt,
      useTalkingAvatar: useTalkingAvatar ?? this.useTalkingAvatar,
      voiceCast: voiceCast ?? this.voiceCast,
      supportOnArt: supportOnArt ?? this.supportOnArt,
      musicMood: musicMood ?? this.musicMood,
      narrationScript: narrationScript ?? this.narrationScript,
      avoidNotes: avoidNotes ?? this.avoidNotes,
      sceneDirection: sceneDirection ?? this.sceneDirection,
      videoDuration: videoDuration ?? this.videoDuration,
      motionStyle: motionStyle ?? this.motionStyle,
    );
  }

  /// Normaliza Anjelino, público, voz, "Inteligência Artificial" e preenche direção.
  /// Normalizes Anjelino, audience, voice cast, "Inteligência Artificial" and fills direction.
  CreativeBrief normalizedFor(PostBrand brand) {
    var next = this;
    final cleanHook = expandAiAbbreviationPt(next.hookOnArt);
    final cleanSupport = expandAiAbbreviationPt(next.supportOnArt);
    if (cleanHook != next.hookOnArt || cleanSupport != next.supportOnArt) {
      next = next.copyWith(
        hookOnArt: cleanHook,
        supportOnArt: cleanSupport,
      );
    }
    if (!officialMascotAllowed(brand) && useAnjelino) {
      next = next.copyWith(useAnjelino: false);
    }
    final allowed = PieceAudience.forBrand(brand);
    if (!allowed.contains(next.audience)) {
      next = next.copyWith(audience: allowed.first);
    }
    // Cast inválido (pede mascote sem mascote) → só narrador masculino.
    // Invalid cast (needs mascot without mascot) → male narrator only.
    if (next.voiceCast.usesMascotVoice && !next.useAnjelino) {
      next = next.copyWith(voiceCast: VoiceCast.narratorOnly);
    }
    // Se não há personas na direção, aplica defaults validados 1–11.
    // If direction has no personas, apply validated defaults 1–11.
    if (next.sceneDirection.personas.isEmpty) {
      next = next.copyWith(
        sceneDirection: SceneDirection.defaultsFor(brand: brand, brief: next),
      );
    }
    // Narração: falável + fecho de marca/site/bio/contato.
    // Narration: speakable + brand/site/bio/contact sign-off.
    if (next.narrationScript.trim().isNotEmpty ||
        next.audioPlan.needsNarration) {
      final spoken = SpokenNarration.ensureSigned(
        next.narrationScript,
        brand,
      );
      if (spoken != next.narrationScript.trim()) {
        next = next.copyWith(narrationScript: spoken);
      }
    }
    return next;
  }

  /// Erros que bloqueiam montagem do prompt / gasto de crédito.
  /// Errors that block prompt build / credit spend.
  List<String> validationErrors(PostBrand brand) {
    final brief = normalizedFor(brand);
    final errors = <String>[];
    if (brief.objective.trim().length < 12) {
      errors.add('Informe o objetivo da peça (mín. 12 caracteres).');
    }
    if (brief.scene.trim().length < 20) {
      errors.add('Descreva a cena com concreto (mín. 20 caracteres).');
    }
    if (brief.hookOnArt.trim().length < 3) {
      errors.add('Informe o gancho/texto principal que aparece na arte.');
    }
    if (brief.audioPlan.needsMusic && brief.musicMood.trim().length < 8) {
      errors.add('Com música: descreva o clima da trilha (ex.: calmo, sem letra).');
    }
    if (brief.audioPlan.needsNarration) {
      final raw = narrationScript.trim();
      if (SpokenNarration.hasForbidden(raw)) {
        errors.add(SpokenNarration.blockReasonPt(raw));
      } else if (SpokenNarration.sanitize(raw).length < 12) {
        errors.add(
          'Com narração: escreva o roteiro falado (mín. 12 caracteres), '
          'só frases em PT-BR — sem +, #, setas ou parênteses.',
        );
      }
    }
    if (brief.useAnjelino && !officialMascotAllowed(brand)) {
      errors.add(
        'Mascote oficial só é permitido no Angel\'s Care ou Gadget Apps.',
      );
    }
    if (brief.useTalkingAvatar) {
      // Evita lip-sync: fala vai para narrador em off, não boca do personagem.
      // Avoids lip-sync: speech goes to off-camera narrator, not character mouth.
      errors.add(
        'Avatar falante (lip-sync) está desativado. '
        'Use narração em off (Só narrador) ou só música.',
      );
    }
    if (brief.useTalkingAvatar && !brief.audioPlan.needsNarration) {
      errors.add(
        'Avatar falante exige plano de áudio com narração '
        '(Só narração ou Música + narração).',
      );
    }
    if (brief.audioPlan.needsNarration &&
        brief.voiceCast.usesMascotVoice &&
        !brief.useAnjelino) {
      errors.add(
        'Quem fala usa voz do mascote: ligue o mascote oficial '
        'ou escolha "Só narrador".',
      );
    }
    return errors;
  }

  bool isCompleteFor(PostBrand brand) => validationErrors(brand).isEmpty;

  Map<String, dynamic> toMap() => {
        'pieceKind': pieceKind.id,
        'useAnjelino': useAnjelino,
        'useTalkingAvatar': useTalkingAvatar,
        'audioPlan': audioPlan.id,
        'voiceCast': voiceCast.id,
        'audience': audience.id,
        'objective': objective.trim(),
        'scene': scene.trim(),
        'hookOnArt': hookOnArt.trim(),
        'supportOnArt': supportOnArt.trim(),
        'musicMood': musicMood.trim(),
        // toMap sem marca: só limpa símbolos; fecho completo em normalizedFor.
        // toMap without brand: strip symbols only; full sign-off in normalizedFor.
        'narrationScript': SpokenNarration.sanitize(narrationScript),
        'avoidNotes': avoidNotes.trim(),
        'sceneDirection': sceneDirection.toMap(),
        'videoDuration': videoDuration.id,
        'videoDurationSeconds': videoDuration.seconds,
        'motionStyle': motionStyle.id,
      };

  factory CreativeBrief.fromMap(Map<String, dynamic>? raw) {
    if (raw == null) {
      return const CreativeBrief(
        pieceKind: PieceKind.staticImage,
        useAnjelino: false,
        audioPlan: AudioPlan.none,
        audience: PieceAudience.general,
        objective: '',
        scene: '',
        hookOnArt: '',
      );
    }
    final directionRaw = raw['sceneDirection'];
    final durationRaw = '${raw['videoDuration'] ?? raw['videoDurationSeconds'] ?? ''}';
    return CreativeBrief(
      pieceKind: PieceKind.fromId('${raw['pieceKind'] ?? ''}'),
      useAnjelino: raw['useAnjelino'] == true,
      // Avatar falante permanece desligado em todo brief lido.
      // Talking avatar stays off on every loaded brief.
      useTalkingAvatar: false,
      audioPlan: AudioPlan.fromId('${raw['audioPlan'] ?? ''}'),
      voiceCast: VoiceCast.fromId('${raw['voiceCast'] ?? ''}'),
      audience: PieceAudience.fromId('${raw['audience'] ?? ''}'),
      objective: '${raw['objective'] ?? ''}',
      scene: '${raw['scene'] ?? ''}',
      hookOnArt: '${raw['hookOnArt'] ?? ''}',
      supportOnArt: '${raw['supportOnArt'] ?? ''}',
      musicMood: '${raw['musicMood'] ?? ''}',
      narrationScript: '${raw['narrationScript'] ?? ''}',
      avoidNotes: '${raw['avoidNotes'] ?? ''}',
      sceneDirection: SceneDirection.fromMap(
        directionRaw is Map
            ? Map<String, dynamic>.from(directionRaw)
            : null,
      ),
      videoDuration: VideoDurationPreset.fromId(durationRaw),
      motionStyle: MotionStyle.fromId('${raw['motionStyle'] ?? ''}'),
    );
  }

  /// Texto claro de áudio para UI (avatar ≠ narrador separado).
  /// Clear audio copy for UI (avatar ≠ separate narrator).
  String get audioSummaryPt {
    if (useTalkingAvatar && !useAnjelino && audioPlan.needsNarration) {
      return 'Fala do avatar (${audioPlan.label})';
    }
    return audioPlan.label;
  }

  /// Texto claro de “quem fala” — evita Avatar ON + “Só narrador”.
  /// Clear “who speaks” copy — avoids Avatar ON + “narrator only”.
  String get whoSpeaksSummaryPt {
    if (useTalkingAvatar && !useAnjelino) {
      return 'Avatar fala o roteiro (sem narrador separado)';
    }
    if (useTalkingAvatar && useAnjelino) {
      return 'Mascote no visual; fala via TTS (${voiceCast.label})';
    }
    return voiceCast.label;
  }

  String get summaryPt =>
      '${pieceKind.label} · ${audience.label} · '
      'Mascote oficial: ${useAnjelino ? 'sim' : 'não'} · '
      'Avatar falante: ${useTalkingAvatar ? 'sim — fala o roteiro' : 'não'} · '
      'Áudio: $audioSummaryPt'
      // "Quem fala" só faz sentido com narração; sem áudio/narração confunde.
      // "Who speaks" only makes sense with narration; otherwise it confuses.
      '${audioPlan.needsNarration ? ' · Quem fala: $whoSpeaksSummaryPt' : ''}'
      '${pieceKind == PieceKind.motionVideo ? ' · ${videoDuration.id} · ${motionStyle.label}' : ''}';
}
