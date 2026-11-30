/// Catálogo das capacidades ImagineArt usadas pelo Publisher (dashboard atual).
/// ImagineArt capabilities the Publisher routes to (current dashboard).
enum ImagineArtCapability {
  createImage(
    'create_image',
    'Create Image',
    'Imagem a partir de texto',
  ),
  styleReference(
    'style_reference',
    'Style Reference',
    'Copiar estilo / referência oficial (ex.: Anjelino)',
  ),
  imageUpscale(
    'image_upscale',
    'Image Upscale',
    'Aumentar nitidez da arte final',
  ),
  textToVideo(
    'text_to_video',
    'Text to Video',
    'Vídeo direto do prompt',
  ),
  imageToVideo(
    'image_to_video',
    'Image to Video',
    'Animar uma imagem-chave',
  ),
  lipsyncStudio(
    'lipsync_studio',
    'Lipsync Studio',
    'Fazer o rosto falar um roteiro',
  ),
  avatarStudio(
    'avatar_studio',
    'Avatar Studio',
    'Vídeo com avatar falante',
  ),
  textToSpeech(
    'text_to_speech',
    'Text to Speech',
    'Narração / voice-over',
  ),
  music(
    'music',
    'Music',
    'Trilha a partir de texto',
  ),
  soundEffects(
    'sound_effects',
    'Sound Effects',
    'Efeitos sonoros pontuais',
  );

  const ImagineArtCapability(this.id, this.productName, this.labelPt);
  final String id;
  final String productName;
  final String labelPt;

  static ImagineArtCapability fromId(String raw) =>
      ImagineArtCapability.values.firstWhere(
        (c) => c.id == raw,
        orElse: () => ImagineArtCapability.createImage,
      );
}

/// Um passo do pipeline (ordem = execução).
/// One pipeline step (order = execution).
class ImagineArtStep {
  const ImagineArtStep({
    required this.capability,
    required this.reasonPt,
  });

  final ImagineArtCapability capability;
  final String reasonPt;

  Map<String, dynamic> toMap() => {
        'capability': capability.id,
        'reasonPt': reasonPt,
      };

  factory ImagineArtStep.fromMap(Map<String, dynamic> raw) => ImagineArtStep(
        capability: ImagineArtCapability.fromId('${raw['capability'] ?? ''}'),
        reasonPt: '${raw['reasonPt'] ?? ''}',
      );
}

/// Nível de confiança da decisão automática.
/// Confidence level of the automatic decision.
enum DecisionConfidence {
  high('high', 'Alta', 90),
  medium('medium', 'Média', 70),
  low('low', 'Baixa', 40);

  const DecisionConfidence(this.id, this.labelPt, this.score);
  final String id;
  final String labelPt;
  final int score;

  static DecisionConfidence fromId(String raw) =>
      DecisionConfidence.values.firstWhere(
        (c) => c.id == raw,
        orElse: () => DecisionConfidence.low,
      );

  bool get allowsCreditSpend => this != DecisionConfidence.low;
}

/// Plano ImagineArt decidido pelo sistema (revisável antes do crédito).
/// System-decided ImagineArt plan (reviewable before spending credit).
class ImagineArtPlan {
  const ImagineArtPlan({
    required this.steps,
    required this.summaryPt,
    required this.creditWarningPt,
    this.confidence = DecisionConfidence.medium,
    this.rationalePt = const [],
    this.blockersPt = const [],
    this.autoFixesPt = const [],
  });

  final List<ImagineArtStep> steps;
  final String summaryPt;
  final String creditWarningPt;
  final DecisionConfidence confidence;
  final List<String> rationalePt;
  final List<String> blockersPt;
  final List<String> autoFixesPt;

  bool get isEmpty => steps.isEmpty;

  bool get canSpendCredits =>
      blockersPt.isEmpty && confidence.allowsCreditSpend && steps.isNotEmpty;

  String get toolsLine =>
      steps.map((s) => s.capability.productName).join(' → ');

  Map<String, dynamic> toMap() => {
        'steps': steps.map((s) => s.toMap()).toList(),
        'summaryPt': summaryPt,
        'creditWarningPt': creditWarningPt,
        'confidence': confidence.id,
        'rationalePt': rationalePt,
        'blockersPt': blockersPt,
        'autoFixesPt': autoFixesPt,
      };

  factory ImagineArtPlan.fromMap(Map<String, dynamic>? raw) {
    if (raw == null) {
      return const ImagineArtPlan(
        steps: [],
        summaryPt: '',
        creditWarningPt: '',
      );
    }
    final stepRaw = (raw['steps'] as List?) ?? const [];
    return ImagineArtPlan(
      steps: stepRaw
          .whereType<Map>()
          .map((m) => ImagineArtStep.fromMap(Map<String, dynamic>.from(m)))
          .toList(),
      summaryPt: '${raw['summaryPt'] ?? ''}',
      creditWarningPt: '${raw['creditWarningPt'] ?? ''}',
      confidence: DecisionConfidence.fromId('${raw['confidence'] ?? ''}'),
      rationalePt: (raw['rationalePt'] as List?)?.map((e) => '$e').toList() ??
          const [],
      blockersPt:
          (raw['blockersPt'] as List?)?.map((e) => '$e').toList() ?? const [],
      autoFixesPt:
          (raw['autoFixesPt'] as List?)?.map((e) => '$e').toList() ?? const [],
    );
  }

  /// Bloco em inglês injetado no prompt da API ImagineArt.
  /// English block injected into the ImagineArt API prompt.
  String toPromptBlockEn() {
    if (steps.isEmpty) return '';
    final buf = StringBuffer()
      ..writeln(
        'IMAGINEART PIPELINE (decided by Publisher — do not improvise tools):',
      )
      ..writeln(
        'Confidence: ${confidence.labelPt} (${confidence.score}%).',
      )
      ..writeln(summaryPt);
    for (var i = 0; i < steps.length; i++) {
      final s = steps[i];
      buf.writeln(
        '${i + 1}. ${s.capability.productName}: ${s.reasonPt}',
      );
    }
    if (rationalePt.isNotEmpty) {
      buf.writeln('Decision criteria: ${rationalePt.join(' | ')}');
    }
    buf.writeln('Credit note: $creditWarningPt');
    return buf.toString().trim();
  }
}
