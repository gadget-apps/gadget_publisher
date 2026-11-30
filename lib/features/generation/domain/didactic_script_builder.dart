import '../../queue/domain/creative_brief.dart';
import '../../queue/domain/social_post.dart';

/// Monta um roteiro didático em PT-BR para o operador validar a cena.
/// Builds a didactic PT-BR script so the operator can validate the scene.
///
/// Não substitui o prompt técnico em inglês da API.
/// Does not replace the technical English API prompt.
class DidacticScriptBuilder {
  const DidacticScriptBuilder();

  /// Texto legível, em itens, para revisão humana.
  /// Readable itemized text for human review.
  String build({
    required PostBrand brand,
    required PostFormat format,
    required CreativeBrief brief,
    String stillEngine = '',
  }) {
    final b = brief.normalizedFor(brand);
    final d = b.sceneDirection;
    final buf = StringBuffer();

    buf.writeln('ROTEIRO DIDÁTICO — para validar a cena');
    buf.writeln('Marca: ${brand.label}');
    buf.writeln('Formato: ${format.label}');
    buf.writeln('Tipo de peça: ${b.pieceKind.label}');
    buf.writeln('Público: ${b.audience.label}');
    buf.writeln('');

    buf.writeln('1) Objetivo da peça');
    buf.writeln(_orDash(b.objective));
    buf.writeln('');

    buf.writeln('2) Personagens / papéis');
    for (final line in _castLines(brand, b)) {
      buf.writeln('· $line');
    }
    buf.writeln('');

    buf.writeln('3) Ambiente (cena)');
    buf.writeln(_orDash(b.scene));
    buf.writeln('');

    buf.writeln('4) Diretrizes de cena (itens 1–11)');
    buf.writeln(d.toDidacticPt());
    buf.writeln('');

    buf.writeln('5) Texto na arte (PT-BR exato)');
    buf.writeln('· Gancho: "${b.hookOnArt.trim()}"');
    if (b.supportOnArt.trim().isNotEmpty) {
      buf.writeln('· Apoio: "${b.supportOnArt.trim()}"');
    }
    buf.writeln('· Estilo: palestrante / hierarquia limpa; logo sem fundo; sem card branco pesado');
    buf.writeln('');

    buf.writeln('6) Áudio');
    buf.writeln('· Plano: ${b.audioPlan.label}');
    if (b.audioPlan.needsMusic) {
      buf.writeln('· Mood legado: ${_orDash(b.musicMood)}');
    }
    if (b.audioPlan.needsNarration) {
      buf.writeln('· Narração: "${b.narrationScript.trim()}"');
    }
    if (b.useTalkingAvatar) {
      buf.writeln('· Avatar falante: sim');
    }
    buf.writeln('');

    buf.writeln('7) Evitar');
    buf.writeln(_orDash(b.avoidNotes));
    if (stillEngine.trim().isNotEmpty) {
      buf.writeln('');
      buf.writeln('Still gerado por: $stillEngine');
    }

    return buf.toString().trim();
  }

  List<String> _castLines(PostBrand brand, CreativeBrief b) {
    switch (brand) {
      case PostBrand.angelsCare:
        return [
          if (b.useAnjelino)
            'Lino (Anjelino): mascote oficial 3D; herói visual; Style Reference; não redesenhar',
          if (b.useAnjelino)
            'Lino presença: ancorado no ambiente; gesto/ação no contexto — nunca voando nem pose aleatória',
          'Cuidador profissional: permitido — sempre de uniforme',
          'Familiar / contratante: permitido',
          'Assistido (idoso): permitido',
          if (b.useAnjelino)
            'Regra visual: Lino estilizado + humanos fotorealistas (não Pixar)',
          if (!b.useAnjelino)
            'Regra visual: sem Lino; mundo Pixar-like permitido',
          'Regra cast: personagem cuidador → uniforme obrigatório',
          'Regra cast: toda a cena → no máximo 3 personas + LINO',
          'Regra idade: assistido com aparência 70+',
          'Regra toque (falha grave se violar): familiar↔profissional ZERO contato '
              '(sem mão nas costas/ombro; espaço entre corpos); '
              'carinho/toque só com o assistido 70+',
        ];
      case PostBrand.gadgetApps:
        return [
          if (b.useAnjelino)
            'Mascote GAT: humanoide 3D oficial; herói visual; Style Reference; não redesenhar',
          if (b.useAnjelino)
            'Regra visual: mascote estilizado + humanos B2B fotorealistas (se houver)',
          if (!b.useAnjelino)
            'Preferência: logo/foguete como foco; pessoas B2B só se necessárias',
          'Proibido: Lino, cuidador, cena de cuidado, diarista',
        ];
      case PostBrand.diariaSegura:
        return const [
          'Diarista e/ou contexto doméstico simples',
          'Proibido: Lino, cena de cuidado AC, foguete GAT',
        ];
    }
  }

  String _orDash(String raw) {
    final t = raw.trim();
    return t.isEmpty ? '—' : t;
  }
}
