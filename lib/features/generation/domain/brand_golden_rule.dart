import '../../queue/domain/social_post.dart';

/// Regra de ouro do Gadget Publisher (não negociável).
/// Gadget Publisher golden rule (non-negotiable).
///
/// Identidade visual + contexto de cada marca em TODOS os posts e TODAS as gerações.
/// Visual identity + context of each brand in EVERY post and EVERY generation.
abstract final class BrandGoldenRule {
  static const statementPt =
      'Regra de ouro: seguir a identidade visual e o contexto de cada aplicação '
      'em absolutamente todos os posts e em todas as gerações — sem misturar marcas.';

  static const statementEn =
      'GOLDEN RULE (NON-NEGOTIABLE): Follow the visual identity and contextual '
      'voice of the selected brand in absolutely every post and every generation. '
      'Never mix Angel\'s Care, Gadget Apps, and DiáriaSegura assets, colors, '
      'mascots, tone, or messaging in the same piece.';

  /// Travamento de pessoas: Brasil/LatAm — bloqueia viés “coreano/asiático default” da IA.
  /// People lock: Brazil/LatAm — blocks AI default Korean/East-Asian casting bias.
  static const castingLockEn =
      'CASTING LOCK (NON-NEGOTIABLE): Any human people in the scene MUST read as '
      'Brazilian / Latin American (skin tones, facial features, hair typical of Brazil). '
      'FORBIDDEN unless the briefing explicitly asks: Korean, K-pop, East-Asian default faces, '
      'anime-idol look, Chinese/Japanese stock beauty defaults, or any ethnicity the brief did not request. '
      'Do not invent nationality or “pretty default” faces — match Brazilian everyday reality. '
      'Mascot Anjelino/Lino stays the official character design (not a Korean child substitute).';

  /// A IA executa; não decide. Tudo fora do brief/kit é proibido inventar.
  /// AI executes; does not decide. Anything outside brief/kit must not be invented.
  static const noAutonomousDecisionsEn =
      'EXECUTION-ONLY MODE (NON-NEGOTIABLE): You are a renderer, not a creative director. '
      'Do NOT invent or “improve” decisions that the Publisher already fixed. '
      'LOCKED by Publisher (obey exactly): brand, palette, logo/mascot, editorial line, '
      'on-image PT-BR quotes, audience, scene/composition notes, casting, format/aspect, '
      'and ImagineArt pipeline steps. '
      'IF SOMETHING IS NOT SPECIFIED: leave it simple/neutral — do NOT invent '
      'ethnicity, country vibes, celebrity lookalikes, extra products, extra logos, '
      'extra UI screens, medical claims, prices, URLs, QR codes, watermarks, '
      'English slogans, unrelated props, or a second story. '
      'When unsure, prefer emptiness/negative space over guessing.';

  /// Bloco obrigatório no topo de todo prompt enviado a motores de arte.
  /// Mandatory block at the top of every prompt sent to art engines.
  static String promptPreambleEn(PostBrand brand) => '''
$statementEn

$noAutonomousDecisionsEn

$castingLockEn

This piece is ONLY for: ${brand.label}.
Any instruction that conflicts with ${brand.label}'s brand kit is INVALID — obey the brand kit.
'''.trim();

  /// Texto curto para UI (fila/detalhe/solicitação).
  /// Short copy for UI (queue/detail/request).
  static const uiBannerPt =
      'Regra de ouro: identidade e contexto da marca em todo post e toda geração. Sem misturar AC / GAT / DS. Pessoas = Brasil/LatAm (sem viés coreano da IA).';
}
