import 'social_post.dart';

/// Etapa simples do operador no detalhe do post (3 passos).
/// Simple operator step on the post detail (3 steps).
enum PostFlowStep {
  text(1, 'Texto'),
  still(2, 'Still'),
  review(3, 'Publicar');

  const PostFlowStep(this.number, this.labelPt);
  final int number;
  final String labelPt;

  /// Mapeia status do post para a etapa visível.
  /// Maps post status to the visible step.
  static PostFlowStep fromPost(SocialPost post) {
    switch (post.status) {
      case PostStatus.revisaoPrompt:
      case PostStatus.rascunho:
        return PostFlowStep.text;
      case PostStatus.gerandoStill:
      case PostStatus.aguardandoStillCursor:
        return PostFlowStep.still;
      case PostStatus.revisaoStill:
        // Still anexado: MOTION ainda gera vídeo nesta etapa visual “Still”
        // até haver MP4; STILL já vai para revisar/publicar.
        // Still attached: MOTION still generates video in this visual “Still”
        // step until MP4 exists; STILL already goes to review/publish.
        if (post.isStaticPiece && post.canApproveStillAsFinal) {
          return PostFlowStep.review;
        }
        return PostFlowStep.still;
      case PostStatus.gerando:
      case PostStatus.aguardandoArteCursor:
      case PostStatus.erroGeracao:
        return PostFlowStep.still;
      case PostStatus.pendente:
      case PostStatus.aprovado:
      case PostStatus.publicado:
      case PostStatus.usoExterno:
      case PostStatus.erro:
        return PostFlowStep.review;
    }
  }
}
