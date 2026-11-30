import 'scene_direction.dart';
import 'social_post.dart';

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
    this.supportOnArt = '',
    this.musicMood = '',
    this.narrationScript = '',
    this.avoidNotes = '',
    this.sceneDirection = const SceneDirection(),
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
  final String supportOnArt;
  final String musicMood;
  final String narrationScript;
  final String avoidNotes;
  /// Diretrizes 1–11 (câmera, emoção, gestos, trilha, etc.).
  /// Direction locks 1–11 (camera, emotion, gestures, soundtrack, etc.).
  final SceneDirection sceneDirection;

  /// Mascote oficial da marca (Anjelino na AC; mascote GAT na Gadget Apps).
  /// Brand official mascot (Anjelino on AC; GAT mascot on Gadget Apps).
  static bool officialMascotAllowed(PostBrand brand) =>
      brand == PostBrand.angelsCare || brand == PostBrand.gadgetApps;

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
        return 'Mascote';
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
      useAnjelino: officialMascotAllowed(brand),
      audioPlan: motion ? AudioPlan.musicOnly : AudioPlan.none,
      audience: audience,
      objective: '',
      scene: '',
      hookOnArt: '',
      useTalkingAvatar: false,
      musicMood: motion ? 'instrumento leve, sem letra, ritmo calmo' : '',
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
    String? supportOnArt,
    String? musicMood,
    String? narrationScript,
    String? avoidNotes,
    SceneDirection? sceneDirection,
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
      supportOnArt: supportOnArt ?? this.supportOnArt,
      musicMood: musicMood ?? this.musicMood,
      narrationScript: narrationScript ?? this.narrationScript,
      avoidNotes: avoidNotes ?? this.avoidNotes,
      sceneDirection: sceneDirection ?? this.sceneDirection,
    );
  }

  /// Normaliza Anjelino, público e preenche direção se estiver vazia.
  /// Normalizes Anjelino, audience and fills direction when empty.
  CreativeBrief normalizedFor(PostBrand brand) {
    var next = this;
    if (!officialMascotAllowed(brand) && useAnjelino) {
      next = next.copyWith(useAnjelino: false);
    }
    final allowed = PieceAudience.forBrand(brand);
    if (!allowed.contains(next.audience)) {
      next = next.copyWith(audience: allowed.first);
    }
    // Se não há personas na direção, aplica defaults validados 1–11.
    // If direction has no personas, apply validated defaults 1–11.
    if (next.sceneDirection.personas.isEmpty) {
      next = next.copyWith(
        sceneDirection: SceneDirection.defaultsFor(brand: brand, brief: next),
      );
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
    if (brief.audioPlan.needsNarration &&
        brief.narrationScript.trim().length < 12) {
      errors.add('Com narração: escreva o roteiro falado (mín. 12 caracteres).');
    }
    if (brief.useAnjelino && !officialMascotAllowed(brand)) {
      errors.add(
        'Mascote oficial só é permitido no Angel\'s Care ou Gadget Apps.',
      );
    }
    if (brief.useTalkingAvatar && !brief.audioPlan.needsNarration) {
      errors.add(
        'Avatar falante exige plano de áudio com narração '
        '(Só narração ou Música + narração).',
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
        'audience': audience.id,
        'objective': objective.trim(),
        'scene': scene.trim(),
        'hookOnArt': hookOnArt.trim(),
        'supportOnArt': supportOnArt.trim(),
        'musicMood': musicMood.trim(),
        'narrationScript': narrationScript.trim(),
        'avoidNotes': avoidNotes.trim(),
        'sceneDirection': sceneDirection.toMap(),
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
    return CreativeBrief(
      pieceKind: PieceKind.fromId('${raw['pieceKind'] ?? ''}'),
      useAnjelino: raw['useAnjelino'] == true,
      useTalkingAvatar: raw['useTalkingAvatar'] == true,
      audioPlan: AudioPlan.fromId('${raw['audioPlan'] ?? ''}'),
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
    );
  }

  String get summaryPt =>
      '${pieceKind.label} · ${audience.label} · '
      'Mascote oficial: ${useAnjelino ? 'sim' : 'não'} · '
      'Avatar falante: ${useTalkingAvatar ? 'sim' : 'não'} · '
      'Áudio: ${audioPlan.label}';
}
