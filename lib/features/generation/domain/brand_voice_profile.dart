import '../../queue/domain/creative_brief.dart';
import '../../queue/domain/social_post.dart';

/// Narrador masculino padrão — comando para a ImagineArt (Text to Speech).
/// Default male narrator — ImagineArt Text to Speech command.
///
/// O Publisher não sintetiza esta voz localmente; só envia a especificação.
/// The Publisher does not synthesize this voice locally; it only sends the spec.
class NarratorVoiceProfile {
  const NarratorVoiceProfile._();

  static const engine = 'imagineart_tts';
  static const language = 'pt-BR';
  static const sex = 'male';
  static const labelPt = 'Narrador masculino pt-BR (ImagineArt TTS)';
  static const lockLinePt =
      'COMANDO IMAGINEART TTS — NARRADOR (todas as marcas): voz MASCULINA '
      'brasileira (pt-BR), natural e sóbria, SEM nasalidade forte, '
      'SEM pitch de criança, SEM efeito robótico do mascote.';
  static const lockLineEn =
      'IMAGINEART TTS COMMAND — NARRATOR (all brands): MALE Brazilian '
      'Portuguese (pt-BR), natural and sober, NOT heavily nasal, '
      'NO child pitch, NO mascot robot effect. Execute via Text to Speech.';
}

/// Perfil de voz oficial do mascote por marca (Edge TTS + filtro ffmpeg do kit).
/// Official per-brand mascot voice profile (Edge TTS + kit ffmpeg filter).
///
/// Fonte: assets/brand_kits/*/identidade.json + config_voz_*.txt
/// Source: assets/brand_kits/*/identidade.json + config_voz_*.txt
class BrandVoiceProfile {
  const BrandVoiceProfile({
    required this.brand,
    required this.engine,
    required this.voice,
    required this.language,
    required this.rate,
    required this.ffmpegFilter,
    required this.sampleFile,
    required this.configFile,
    required this.labelPt,
    required this.lockLinePt,
    required this.lockLineEn,
    required this.requiresOfficialMascot,
  });

  final PostBrand brand;
  final String engine;
  final String voice;
  final String language;

  /// Velocidade Edge TTS (ex. "-12%" ou "+0%").
  /// Edge TTS rate (e.g. "-12%" or "+0%").
  final String rate;

  final String ffmpegFilter;
  final String sampleFile;
  final String configFile;
  final String labelPt;

  /// Linha curta para handoff / didática (PT-BR).
  /// Short line for handoff / didactic (PT-BR).
  final String lockLinePt;

  /// Linha curta para prompt ImagineArt (EN).
  /// Short line for ImagineArt prompt (EN).
  final String lockLineEn;

  /// Só aplica quando o mascote oficial da marca está ligado no brief.
  /// Only applies when the brand's official mascot is ON in the brief.
  final bool requiresOfficialMascot;

  /// Retorna o perfil oficial do mascote, ou null se a marca não tem.
  /// Returns the official mascot profile, or null if the brand has none.
  static BrandVoiceProfile? forBrand(PostBrand brand) {
    switch (brand) {
      case PostBrand.angelsCare:
        return _ac;
      case PostBrand.gadgetApps:
        return _gat;
      case PostBrand.diariaSegura:
        return null;
    }
  }

  /// True quando a narração desta peça deve usar a voz oficial do mascote.
  /// True when this piece's narration must use the official mascot voice.
  bool appliesTo({required bool officialMascotOn}) {
    if (!requiresOfficialMascot) return true;
    return officialMascotOn;
  }

  /// Lock EN do cast de voz (narrador masculino ± mascote).
  /// EN lock for the voice cast (male narrator ± mascot).
  static String promptAudioLockEn({
    required PostBrand brand,
    required VoiceCast voiceCast,
    required bool officialMascotOn,
  }) {
    final mascot = forBrand(brand);
    switch (voiceCast) {
      case VoiceCast.narratorOnly:
        return NarratorVoiceProfile.lockLineEn;
      case VoiceCast.mascotOnly:
        if (mascot != null &&
            mascot.appliesTo(officialMascotOn: officialMascotOn)) {
          return mascot.lockLineEn;
        }
        return NarratorVoiceProfile.lockLineEn;
      case VoiceCast.narratorWithMascotBeats:
        final mascotLine = (mascot != null &&
                mascot.appliesTo(officialMascotOn: officialMascotOn))
            ? mascot.lockLineEn
            : '';
        return '${NarratorVoiceProfile.lockLineEn} '
            'Body copy = male narrator. Mascot gets only 1–2 short beats/'
            'interjections (not the full script). $mascotLine';
    }
  }

  /// Lock PT do cast (handoff / didática).
  /// PT lock for the cast (handoff / didactic).
  static String castLockLinePt({
    required PostBrand brand,
    required VoiceCast voiceCast,
    required bool officialMascotOn,
  }) {
    final mascot = forBrand(brand);
    switch (voiceCast) {
      case VoiceCast.narratorOnly:
        return NarratorVoiceProfile.lockLinePt;
      case VoiceCast.mascotOnly:
        if (mascot != null &&
            mascot.appliesTo(officialMascotOn: officialMascotOn)) {
          return mascot.lockLinePt;
        }
        return NarratorVoiceProfile.lockLinePt;
      case VoiceCast.narratorWithMascotBeats:
        final mascotBit = (mascot != null &&
                mascot.appliesTo(officialMascotOn: officialMascotOn))
            ? ' Mascote: ${mascot.labelPt} só em 1–2 falas curtas.'
            : '';
        return '${NarratorVoiceProfile.lockLinePt} '
            'Corpo do texto = narrador. '
            'Mascote só em interjeições pontuais.$mascotBit';
    }
  }

  /// Motivo do passo TTS no plano ImagineArt (comando executável pela IA).
  /// Reason for the TTS step in the ImagineArt plan (AI-executable command).
  static String ttsStepReasonPt({
    required PostBrand brand,
    required VoiceCast voiceCast,
    required bool officialMascotOn,
  }) {
    switch (voiceCast) {
      case VoiceCast.narratorOnly:
        return 'ImagineArt Text to Speech: narrador masculino pt-BR '
            'natural (não anasalado).';
      case VoiceCast.mascotOnly:
        final mascot = forBrand(brand);
        if (mascot != null &&
            mascot.appliesTo(officialMascotOn: officialMascotOn)) {
          return 'ImagineArt Text to Speech: voz do mascote ${brand.label} '
              '(${mascot.labelPt}).';
        }
        return 'ImagineArt Text to Speech: narrador masculino pt-BR.';
      case VoiceCast.narratorWithMascotBeats:
        final mascot = forBrand(brand);
        final mascotBit = (mascot != null &&
                mascot.appliesTo(officialMascotOn: officialMascotOn))
            ? ' + 1–2 beats do mascote (${mascot.labelPt})'
            : '';
        return 'ImagineArt Text to Speech: narrador masculino pt-BR'
            '$mascotBit.';
    }
  }

  /// Bloco de comando colável para a ImagineArt (EN + roteiro PT).
  /// Pasteable ImagineArt command block (EN + PT script).
  static String imagineArtTtsCommandEn({
    required PostBrand brand,
    required VoiceCast voiceCast,
    required bool officialMascotOn,
    required String narrationScript,
  }) {
    final script = narrationScript.trim();
    final castLock = promptAudioLockEn(
      brand: brand,
      voiceCast: voiceCast,
      officialMascotOn: officialMascotOn,
    );
    return 'TOOL: Text to Speech.\n'
        'LANGUAGE: Brazilian Portuguese (pt-BR) — keep script wording exact.\n'
        'VOICE CAST: ${voiceCast.label}.\n'
        '$castLock\n'
        'SCRIPT (exact PT-BR):\n"$script"';
  }

  static const _gat = BrandVoiceProfile(
    brand: PostBrand.gadgetApps,
    engine: 'edge_tts',
    voice: 'pt-BR-ThalitaMultilingualNeural',
    language: 'pt-BR',
    rate: '-12%',
    ffmpegFilter:
        "afftfilt=real='hypot(re,im)*sin(0)':imag='hypot(re,im)*cos(0)':"
        'win_size=512:overlap=0.75,highpass=f=150,lowpass=f=5200,'
        'equalizer=f=1800:t=q:w=1.2:g=4,equalizer=f=2800:t=q:w=1.3:g=5,'
        'crystalizer=i=2,aecho=0.8:0.9:70:0.10,'
        'acompressor=threshold=-18dB:ratio=3:attack=5:release=60:makeup=2,'
        'alimiter=limit=0.92,loudnorm=I=-16:TP=-1.5:LRA=11',
    sampleFile: 'mascote_gat_voz.mp3',
    configFile: 'config_voz_mascote_gat.txt',
    labelPt: 'Thalita + robotize espectral LINEAR',
    lockLinePt:
        'VOZ MASCOTE GAT (oficial): feminina pt-BR-ThalitaMultilingualNeural '
        'rate -12% + robotize espectral (afftfilt LINEAR) + metal leve + '
        'eco ~70ms. Proibido voz masculina no mascote; proibido pitch criança '
        'do Lino; proibido bitcrush bruto / flanger anos 80.',
    lockLineEn:
        'IMAGINEART TTS COMMAND — OFFICIAL GAT MASCOT: feminine Brazilian '
        'voice, slightly slower, LINEAR metallic/robotic (stable buzz, no 80s '
        'wobble), light metal, short discreet echo. FORBIDDEN for mascot: '
        'male voice; child pitch; crude bitcrush; flanger/chorus/vibrato.',
    requiresOfficialMascot: true,
  );

  static const _ac = BrandVoiceProfile(
    brand: PostBrand.angelsCare,
    engine: 'edge_tts',
    voice: 'pt-BR-FranciscaNeural',
    language: 'pt-BR',
    rate: '+0%',
    ffmpegFilter:
        'asetrate=24000*1.280,aresample=24000,atempo=0.781250,treble=g=5',
    sampleFile: 'lino_voz.mp3',
    configFile: 'config_voz_lino.txt',
    labelPt: 'Francisca + pitch criança Lino',
    lockLinePt:
        'VOZ LINO (oficial): pt-BR-FranciscaNeural + filtro pitch criança '
        '(asetrate×1.28). Não usar a voz robótica do mascote GAT.',
    lockLineEn:
        'IMAGINEART TTS COMMAND — OFFICIAL LINO VOICE: youthful/child-like '
        'Brazilian Portuguese (friendly kid energy). Do not use the GAT '
        'robot voice. Do not use the adult male narrator for Lino lines.',
    requiresOfficialMascot: true,
  );
}
