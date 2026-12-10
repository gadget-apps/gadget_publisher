import '../../queue/domain/creative_brief.dart';
import '../../queue/domain/social_post.dart';
import 'brand_voice_profile.dart';
import 'motion_lecture_strategy.dart';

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
    if (b.pieceKind == PieceKind.motionVideo) {
      buf.writeln('Estratégia vídeo: ${MotionLectureStrategy.statementPt}');
    }
    buf.writeln('');

    buf.writeln('1) Objetivo da peça');
    buf.writeln(_orDash(b.objective));
    buf.writeln('');

    buf.writeln('2) Personagens / papéis');
    for (final line in _castLines(brand, b)) {
      buf.writeln('· $line');
    }
    if (b.pieceKind == PieceKind.motionVideo) {
      buf.writeln(
        '· Palestra: só o NARRADOR fala; atores mudos; ação visual = '
        '${MotionLectureStrategy.visualActionFromNarrationPt(
          b.narrationScript.trim().isNotEmpty ? b.narrationScript : b.hookOnArt,
        )}',
      );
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
      buf.writeln('· Quem fala: ${b.whoSpeaksSummaryPt}');
      if (!(b.useTalkingAvatar && !b.useAnjelino)) {
        buf.writeln(
          '· Voz: ${BrandVoiceProfile.castLockLinePt(
            brand: brand,
            voiceCast: b.voiceCast,
            officialMascotOn: b.useAnjelino,
          )}',
        );
      }
      buf.writeln('· Roteiro: "${b.narrationScript.trim()}"');
    }
    if (b.useTalkingAvatar) {
      buf.writeln(
        b.useAnjelino
            ? '· Avatar falante: pedido reinterpretado (mascote oficial manda no visual)'
            : '· Avatar falante: sim — ele fala o roteiro',
      );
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
        final familyOnly = b.audience == PieceAudience.family;
        final bridge = b.audience == PieceAudience.mixedCare;
        return [
          'Série visual: mesma roupa/escala/logo/idades em todos os posts AC',
          if (familyOnly)
            'Cast FAMÍLIA: familiar + assistido 80+ (SEM cuidador de uniforme)',
          if (bridge)
            'Cast PONTE: cuidador + assistido 80+ + familiar',
          if (!familyOnly && !bridge)
            'Cast CUIDADOR: cuidador + assistido 80+ (SEM familiar)',
          if (b.useAnjelino)
            'Lino (Anjelino): mascote oficial 3D LIGADO nesta peça; Style Reference; não redesenhar',
          if (b.useAnjelino)
            'Lino roupa (igual em todo post): moletom laranja AC, jeans claro, tênis branco, '
                'asas douradas, olhos âmbar, cabelo castanho ondulado',
          if (b.useAnjelino)
            'Lino presença: ancorado no ambiente; gesto/ação no contexto — nunca voando nem pose aleatória',
          if (b.useAnjelino)
            'PREMISSA Lino: ~1,50 m vs adulto (topo da cabeça no OMBRO/QUEIXO; mesmo plano). '
                'Mesma escala em todos os posts. '
                'Proibido anãozinho (cintura/joelho) e gigante (ombro/adulto / 1º plano)',
          if (!b.useAnjelino)
            'Lino: OFF nesta peça (opcional — ligar só se quiser)',
          if (!familyOnly)
            'Cuidador profissional: SEMPRE o mesmo uniforme '
                '(scrub/polo claro + calça de trabalho; nunca jeans/roupa de casa)',
          'Assistido (idoso): ESSENCIAL — aparência 80+',
          if (b.useAnjelino)
            'Regra visual: Lino estilizado + humanos fotorealistas (não cartoon/CGI 3D nos humanos)',
          if (!b.useAnjelino)
            'Regra visual: sem Lino; mundo 3D CGI estilizado obrigatório (padrão da série — não fotoreal)',
          if (b.pieceKind == PieceKind.motionVideo)
            'Motion palestra: Lino apresentador + até 2 humanos mudos (sem trio ponte)',
          if (b.pieceKind != PieceKind.motionVideo)
            'Regra cast: toda a cena → no máximo 3 personas + LINO',
          'Regra idade: assistido com aparência 80+',
          if (bridge)
            'Regra toque (ponte): familiar↔profissional ZERO contato; '
                'carinho/toque só com o assistido 80+',
          if (familyOnly)
            'Regra toque (família): familiar pode apoiar o assistido 80+',
        ];
      case PostBrand.gadgetApps:
        return [
          'Série visual: mesmas proporções do mascote e wardrobe B2B em todos os posts GAT',
          'Mascote GAT: OPCIONAL (não é obrigatório em todo post)',
          if (b.useAnjelino)
            'Mascote GAT v3: LIGADO; Style Reference das matrizes oficiais; não redesenhar',
          if (b.useAnjelino)
            'Mascote GAT look (v3 aprovado): corpo branco simples; viseira preta + '
                'dois olhos laranja; foguete oficial GAT no peito; bandeja hover '
                'com aro laranja; corpo inteiro com margem (sem cortar)',
          if (b.useAnjelino)
            'Matrizes oficiais: transparente / 9x16 transparente / bokeh / '
                'logo branca no canto / 9x16 creme→laranja',
          if (b.useAnjelino)
            'Logo no canto sobre laranja: SEMPRE branca (peito do mascote = foguete laranja)',
          if (b.useAnjelino)
            'Regra visual: mascote estilizado + humanos B2B fotorealistas (se houver)',
          if (!b.useAnjelino)
            'Mascote OFF: logo/foguete como foco; pessoas B2B só se necessárias',
          if (b.pieceKind == PieceKind.motionVideo && b.useAnjelino)
            'Motion palestra: mascote apresentador; humano B2B opcional/mudo',
          'Profissionais B2B: blazer/polo sóbrio (sem scrub AC, sem avental DS)',
          'Proibido: Lino, cuidador, cena de cuidado, diarista, robô modular antigo',
        ];
      case PostBrand.diariaSegura:
        return [
          'Série visual: mesmo guarda-roupa prático e mundo azul–cinza em todos os posts DS',
          'Diarista e/ou contexto doméstico simples',
          'Diarista: avental ou top sólido prático + calça de trabalho',
          'Logo: casa/escudo transparente (Diária navy / Segura sky)',
          if (b.pieceKind == PieceKind.motionVideo)
            'Motion palestra: mascote (se ON) apresenta; diarista muda demonstra a dica',
          'Proibido: Lino, cena de cuidado AC, foguete GAT',
        ];
    }
  }

  String _orDash(String raw) {
    final t = raw.trim();
    return t.isEmpty ? '—' : t;
  }
}
