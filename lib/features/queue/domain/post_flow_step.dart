import 'social_post.dart';

/// 4 etapas do operador (evolução do detalhe atual — mesmas premissas).
/// 4 operator stages (evolution of current detail — same premises).
enum PostFlowStep {
  pedido(1, 'Pedido'),
  texto(2, 'Texto'),
  arte(3, 'Arte'),
  publicar(4, 'Publicar');

  const PostFlowStep(this.number, this.labelPt);
  final int number;
  final String labelPt;

  /// Mapeia status Firestore → etapa visível.
  /// Maps Firestore status → visible stage.
  static PostFlowStep fromPost(SocialPost post) {
    switch (post.status) {
      case PostStatus.rascunho:
        return PostFlowStep.pedido;
      case PostStatus.revisaoPrompt:
        return PostFlowStep.texto;
      case PostStatus.gerandoStill:
      case PostStatus.aguardandoStillCursor:
      case PostStatus.revisaoStill:
      case PostStatus.gerando:
      case PostStatus.aguardandoArteCursor:
      case PostStatus.erroGeracao:
        // STILL estático já aprovável como final → Publicar.
        // Static STILL already approvable as final → Publish.
        if (post.isStaticPiece && post.canApproveStillAsFinal) {
          return PostFlowStep.publicar;
        }
        return PostFlowStep.arte;
      case PostStatus.pendente:
      case PostStatus.aprovado:
      case PostStatus.publicado:
      case PostStatus.usoExterno:
      case PostStatus.erro:
        return PostFlowStep.publicar;
    }
  }

  String get hintPt {
    switch (this) {
      case PostFlowStep.pedido:
        return 'Defina marca, formato e recado.';
      case PostFlowStep.texto:
        return 'Revise o texto e aprove para liberar a arte.';
      case PostFlowStep.arte:
        return 'Copie o pedido, gere o still fora e anexe. Motion gera sozinho.';
      case PostFlowStep.publicar:
        return 'Valide a prévia e publique, agende ou baixe.';
    }
  }
}
