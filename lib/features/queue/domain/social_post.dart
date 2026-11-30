import 'package:cloud_firestore/cloud_firestore.dart';

import '../../generation/domain/imagineart_catalog.dart';
import 'art_engine.dart';
import 'creative_brief.dart';
import 'text_engine.dart';

/// Marcas do ecossistema publicáveis pelo Gadget Publisher.
/// Ecosystem brands publishable by Gadget Publisher.
enum PostBrand {
  angelsCare('angels_care', "Angel's Care"),
  gadgetApps('gadget_apps', 'Gadget Apps'),
  diariaSegura('diaria_segura', 'DiáriaSegura');

  const PostBrand(this.id, this.label);
  final String id;
  final String label;

  static PostBrand fromId(String raw) => PostBrand.values.firstWhere(
        (b) => b.id == raw,
        orElse: () => PostBrand.gadgetApps,
      );
}

/// Formatos de peça (Feed / Reels / Stories).
/// Creative formats (Feed / Reels / Stories).
enum PostFormat {
  feed('feed', 'Feed'),
  reels('reels', 'Reels'),
  stories('stories', 'Stories');

  const PostFormat(this.id, this.label);
  final String id;
  final String label;

  static PostFormat fromId(String raw) => PostFormat.values.firstWhere(
        (f) => f.id == raw,
        orElse: () => PostFormat.feed,
      );
}

/// Canais Meta (sem grupos / LinkedIn).
/// Meta channels (no groups / LinkedIn).
enum PostChannel {
  facebookPage('facebook_page', 'Facebook Página'),
  instagram('instagram', 'Instagram');

  const PostChannel(this.id, this.label);
  final String id;
  final String label;

  static PostChannel? tryParse(String raw) {
    for (final c in PostChannel.values) {
      if (c.id == raw) return c;
    }
    return null;
  }
}

/// Origem do material na fila.
/// Queue item material origin.
enum PostOrigin {
  ia('ia'),
  upload('upload'),
  iaMelhoria('ia_melhoria');

  const PostOrigin(this.id);
  final String id;

  static PostOrigin fromId(String raw) => PostOrigin.values.firstWhere(
        (o) => o.id == raw,
        orElse: () => PostOrigin.ia,
      );
}

/// Status do ciclo montar prompt → gerar arte → aprovar → publicar.
/// Lifecycle: draft prompt → generate art → approve → publish.
enum PostStatus {
  gerando('gerando'),
  revisaoPrompt('revisao_prompt'),
  gerandoStill('gerando_still'),
  aguardandoStillCursor('aguardando_still_cursor'),
  revisaoStill('revisao_still'),
  aguardandoArteCursor('aguardando_arte_cursor'),
  pendente('pendente'),
  aprovado('aprovado'),
  publicado('publicado'),
  erro('erro'),
  erroGeracao('erro_geracao'),
  rascunho('rascunho');

  const PostStatus(this.id);
  final String id;

  static PostStatus fromId(String raw) => PostStatus.values.firstWhere(
        (s) => s.id == raw,
        orElse: () => PostStatus.pendente,
      );

  String get labelPt {
    switch (this) {
      case PostStatus.gerando:
        return 'Gerando';
      case PostStatus.revisaoPrompt:
        return 'Revisar prompt';
      case PostStatus.gerandoStill:
        return 'Gerando still';
      case PostStatus.aguardandoStillCursor:
        return 'Aguardando still Cursor';
      case PostStatus.revisaoStill:
        return 'Revisar still';
      case PostStatus.aguardandoArteCursor:
        return 'Aguardando arte Cursor';
      case PostStatus.pendente:
        return 'Pendente';
      case PostStatus.aprovado:
        return 'Aprovado';
      case PostStatus.publicado:
        return 'Publicado';
      case PostStatus.erro:
        return 'Erro';
      case PostStatus.erroGeracao:
        return 'Erro de geração';
      case PostStatus.rascunho:
        return 'Rascunho';
    }
  }
}

/// Item da fila `social_posts`.
/// Queue item in `social_posts`.
class SocialPost {
  SocialPost({
    required this.id,
    required this.brand,
    required this.format,
    required this.channels,
    required this.status,
    required this.origin,
    required this.caption,
    required this.captionSuggested,
    required this.captionEdited,
    required this.mediaUrl,
    required this.briefing,
    required this.creativeBrief,
    required this.imagePrompt,
    required this.imagineArtPlan,
    required this.artEngine,
    required this.textEngine,
    required this.improvementCount,
    required this.createdByUid,
    required this.createdByEmail,
    required this.createdAt,
    this.updatedAt,
    this.approvedAt,
    this.publishedAt,
    this.scheduleAt,
    this.approvedByUid,
    this.errorMessage,
    this.rejectReason,
    this.generationProvider,
    this.stillUrl,
    this.stillEngine,
  });

  final String id;
  final PostBrand brand;
  final PostFormat format;
  final List<PostChannel> channels;
  final PostStatus status;
  final PostOrigin origin;
  final String caption;
  final String captionSuggested;
  final bool captionEdited;
  final String? mediaUrl;
  /// Still intermediário (gerado fora do app / anexado) antes do motor final.
  /// Intermediate still (generated outside the app / attached) before final engine.
  final String? stillUrl;
  /// Origem do still (ex.: cursor_chat).
  /// Still origin (e.g. cursor_chat).
  final String? stillEngine;
  final String briefing;
  /// Decisões criativas (tipo de peça, Anjelino, áudio) da solicitação.
  /// Creative decisions (piece kind, Anjelino, audio) from the request.
  final CreativeBrief creativeBrief;
  /// Prompt enviado ao gerador de imagem (ImagineArt) após sua confirmação.
  /// Image-generator prompt (ImagineArt), only after you confirm.
  final String imagePrompt;
  /// Pipeline de ferramentas ImagineArt decidido pelo sistema.
  /// System-decided ImagineArt tool pipeline.
  final ImagineArtPlan imagineArtPlan;
  /// Motor que gera a arte final (ImagineArt ou Cursor).
  /// Engine that generates the final art (ImagineArt or Cursor).
  final ArtEngine artEngine;
  /// Motor de texto da proposta (rotação Gemini → Cursor).
  /// Text proposal engine (Gemini → Cursor rotation).
  final TextEngine textEngine;
  final int improvementCount;
  final String createdByUid;
  final String createdByEmail;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final DateTime? approvedAt;
  final DateTime? publishedAt;
  final DateTime? scheduleAt;
  final String? approvedByUid;
  final String? errorMessage;
  final String? rejectReason;
  final String? generationProvider;

  /// Arte ainda é substituto local (placehold), não ImagineArt.
  /// Creative is still a local stand-in (placehold), not ImagineArt.
  bool get isStubMedia {
    final url = mediaUrl ?? '';
    final provider = generationProvider ?? '';
    return provider.contains('local_stub') || url.contains('placehold.co');
  }

  static const maxImprovements = 3;

  bool get canImprove =>
      improvementCount < maxImprovements &&
      (status == PostStatus.pendente ||
          status == PostStatus.rascunho ||
          status == PostStatus.erroGeracao);

  /// Pode aprovar o texto e liberar o still fora do app (Cursor chat).
  /// May approve text and release the still outside the app (Cursor chat).
  bool get canConfirmStill =>
      status == PostStatus.revisaoPrompt && imagePrompt.trim().isNotEmpty;

  /// Aguardando still gerado fora do app (anexar no Publisher).
  /// Waiting for still generated outside the app (attach in Publisher).
  bool get canAttachCursorStill =>
      status == PostStatus.aguardandoStillCursor &&
      imagePrompt.trim().isNotEmpty;

  /// Pode escolher o motor final (ImagineArt | Cursor) após still.
  /// May choose the final engine (ImagineArt | Cursor) after still.
  bool get canConfirmArt =>
      status == PostStatus.revisaoStill &&
      (stillUrl ?? '').trim().isNotEmpty &&
      imagePrompt.trim().isNotEmpty;

  /// Aguardando a arte gerada no chat Cursor.
  /// Waiting for art generated in the Cursor chat.
  bool get canAttachCursorArt =>
      status == PostStatus.aguardandoArteCursor &&
      artEngine == ArtEngine.cursor &&
      imagePrompt.trim().isNotEmpty;

  /// Raiz concentrada das postagens (Marketing → Posts Redes Sociais).
  /// Concentrated posts root (Marketing → Posts Redes Sociais).
  static const postsRootWindows =
      r'G:\Meu Drive\GadgetApps\Marketing\Posts Redes Sociais';

  /// Biblioteca permanente por marca (Marcas\{brandId}).
  /// Permanent library per brand (Marcas\{brandId}).
  String get postsBrandFolderWindows =>
      '$postsRootWindows\\Marcas\\${brand.id}';

  /// Pasta ÚNICA de envio às IAs (sem subpasta por post).
  /// Single folder for AI handoff (no per-post subfolder).
  String get postsPackageFolderWindows =>
      '$postsRootWindows\\Envio_IA';

  /// Compat: mesma pasta única.
  /// Compat: same single folder.
  String get postsGeneratedFolderWindows => postsPackageFolderWindows;

  /// Pares rótulo → arquivos em Envio_IA\ (após prepare-post-package).
  /// Label → files in Envio_IA\ (after prepare-post-package).
  List<({String label, String path})> get handoffKitFiles {
    final pkg = postsPackageFolderWindows;
    switch (brand) {
      case PostBrand.angelsCare:
        return [
          if (creativeBrief.useAnjelino)
            (
              label: 'Lino / Anjelino (Style Reference)',
              path: '$pkg\\lino_mascote.png',
            ),
          if (creativeBrief.useAnjelino)
            (
              label: 'Lino transparente',
              path: '$pkg\\lino_transparente.png',
            ),
          (
            label: 'Logo Angel\'s Care',
            path: '$pkg\\logo.png',
          ),
          (
            label: 'Ícone AC',
            path: '$pkg\\icone.png',
          ),
          if (creativeBrief.useAnjelino)
            (
              label: 'Cena sala residencial',
              path: '$pkg\\cena_sala_residencial.jpg',
            ),
        ];
      case PostBrand.gadgetApps:
        return [
          if (creativeBrief.useAnjelino)
            (
              label: 'Mascote oficial GAT',
              path: '$pkg\\mascote_oficial.jpg',
            ),
          (
            label: 'Logo Gadget Apps',
            path: '$pkg\\logo.png',
          ),
        ];
      case PostBrand.diariaSegura:
        return [
          (
            label: 'Logo DiáriaSegura',
            path: '$pkg\\logo.png',
          ),
          (
            label: 'Ícone DiáriaSegura',
            path: '$pkg\\icone.png',
          ),
        ];
    }
  }

  /// Só os caminhos absolutos (um por linha) — fácil colar / abrir no Explorer.
  /// Absolute paths only (one per line) — easy to paste / open in Explorer.
  String get handoffKitPathsOnly {
    return handoffKitFiles.map((e) => e.path).join('\n');
  }

  /// Objetos de cena obrigatórios (props) em PT-BR — não são arquivos no disco.
  /// Required scene props in PT-BR — not files on disk.
  List<String> get handoffSceneObjectsPt {
    final props = creativeBrief.sceneDirection.requiredProps;
    if (props.isEmpty) return const [];
    return props.map(_propLabelPt).toList();
  }

  static String _propLabelPt(String id) {
    switch (id) {
      case 'sofa_or_armchair':
        return 'Sofá ou poltrona';
      case 'window_with_sheer_curtain':
        return 'Janela com cortina leve';
      case 'eyeglasses':
        return 'Óculos (sempre no mesmo lugar, ao alcance)';
      case 'water_glass':
        return 'Copo d\'água (ao alcance de quem está sentado)';
      case 'rocket_logo_mark':
        return 'Marca/foguete oficial Gadget Apps';
      case 'mascot_official_ref':
        return 'Mascote oficial GAT (Style Reference)';
      case 'minimal_desk':
        return 'Mesa mínima / workspace limpo';
      case 'process_board_or_cards':
        return 'Quadro ou cards de processo/método';
      case 'cleaning_caddy':
        return 'Cesto/kit de limpeza';
      case 'checklist_or_agenda':
        return 'Checklist ou agenda';
      case 'organized_shelf':
        return 'Prateleira organizada';
      default:
        return id;
    }
  }

  /// Bloco colável: caminhos reais dos arquivos para você anexar na IA (Gemini etc.).
  /// Pasteable block: real file paths for you to attach in the AI (Gemini etc.).
  String get handoffObjectsBlockPt {
    final buf = StringBuffer()
      ..writeln('=== PASTA UNICA Envio_IA ===')
      ..writeln('postId: $id')
      ..writeln('marca: ${brand.label}')
      ..writeln(postsPackageFolderWindows)
      ..writeln()
      ..writeln(
        'Todos os arquivos estao nesta pasta (sem subpasta). '
        'Anexe um a um na IA. Apos aprovacao final, apague se quiser.',
      )
      ..writeln();
    final files = handoffKitFiles;
    if (files.isEmpty) {
      buf.writeln('(nenhum arquivo de kit listado para esta marca)');
    } else {
      var i = 1;
      for (final f in files) {
        buf.writeln('$i) ${f.label}');
        buf.writeln(f.path);
        buf.writeln();
        i++;
      }
    }
    buf.writeln('=== SÓ CAMINHOS (cola rápida) ===');
    buf.writeln(handoffKitPathsOnly);
    buf.writeln();
    buf.writeln(
      '=== NÃO SÃO ARQUIVOS (descrever no prompt; não há path) ===',
    );
    final objs = handoffSceneObjectsPt;
    if (objs.isEmpty) {
      buf.writeln('- (nenhum prop obrigatório nesta direção)');
    } else {
      for (final o in objs) {
        buf.writeln('- $o');
      }
    }
    if (brand == PostBrand.angelsCare) {
      buf.writeln();
      buf.writeln('=== LOCKS (colar no prompt da IA) ===');
      buf.writeln('- No máximo 3 personas + LINO');
      buf.writeln('- Cuidador sempre de uniforme');
      buf.writeln('- Assistido com aparência 70+');
      buf.writeln(
        '- TOQUE (falha grave): familiar↔profissional ZERO contato '
        '(proibido mão nas costas/ombro/cintura, abraço, carícia; '
        'deixar espaço visível entre os dois). '
        'Toque/carinho SÓ com o assistido 70+. '
        'Mãos do cuidador: só assistido ou objeto — nunca o familiar.',
      );
      if (creativeBrief.useAnjelino) {
        buf.writeln(
          '- Lino ancorado no ambiente, gesto de ação no contexto '
          '(nunca voando / pose aleatória)',
        );
      }
    }
    return buf.toString().trimRight();
  }

  /// Pedido colável no chat Cursor para gerar o still fora do app.
  /// Pasteable Cursor-chat request to generate the still outside the app.
  String get cursorStillHandoffPt {
    final buf = StringBuffer()
      ..writeln('Gadget Publisher — gerar STILL (fora do app)')
      ..writeln('postId: $id')
      ..writeln('marca: ${brand.label}')
      ..writeln('formato: ${format.label}')
      ..writeln('canais: ${channels.map((c) => c.label).join(', ')}')
      ..writeln('brief: ${creativeBrief.summaryPt}')
      ..writeln()
      ..writeln('Prompt EN do still:')
      ..writeln(imagePrompt.trim())
      ..writeln()
      ..writeln('Legenda (contexto):')
      ..writeln(caption.trim())
      ..writeln()
      ..writeln(
        'Ação: gerar UMA imagem still (composição intermediária). '
        'Não gaste ImagineArt. Grave o arquivo em disco e informe o '
        'caminho completo neste chat Cursor — o agente sobe e anexa '
        'no post (Aguardando still Cursor → Revisar still). '
        'O operador não carrega o arquivo físico no Publisher. '
        'Refs/objetos: copiar o bloco separado “Objetos para a IA”.',
      );
    return buf.toString();
  }

  /// Pedido colável no chat Cursor para gerar e entregar a arte neste post.
  /// Pasteable Cursor-chat request to generate and deliver art for this post.
  String get cursorHandoffPt {
    final buf = StringBuffer()
      ..writeln('Gadget Publisher — gerar arte (motor Cursor)')
      ..writeln('postId: $id')
      ..writeln('marca: ${brand.label}')
      ..writeln('formato: ${format.label}')
      ..writeln('canais: ${channels.map((c) => c.label).join(', ')}')
      ..writeln('brief: ${creativeBrief.summaryPt}')
      ..writeln()
      ..writeln('Prompt EN da arte:')
      ..writeln(imagePrompt.trim())
      ..writeln()
      ..writeln('Legenda:')
      ..writeln(caption.trim())
      ..writeln()
      ..writeln(
        'Ação: gerar a arte final e entregar neste post '
        '(status Pendente, generationProvider cursor_chat). '
        'Refs/objetos: copiar o bloco separado “Objetos para a IA”.',
      );
    return buf.toString();
  }

  bool get canApprove => status == PostStatus.pendente && mediaUrl != null;

  /// Houve gasto real de arte ImagineArt (não conta stub nem caminho Cursor).
  /// Real ImagineArt art spend (stub and Cursor path do not count).
  bool get hasRealImagineArtSpend {
    if (artEngine == ArtEngine.cursor) return false;
    final provider = generationProvider ?? '';
    if (provider.contains('cursor')) return false;
    if (isStubMedia) return false;
    final url = mediaUrl ?? '';
    if (url.isEmpty) return false;
    // URL real (Storage / ImagineArt), não placehold/data stub.
    // Real URL (Storage / ImagineArt), not placehold/data stub.
    return true;
  }

  /// Exclusão definitiva enquanto não houver gasto real ImagineArt.
  /// Permanent delete while there is no real ImagineArt spend.
  bool get canDeletePermanently {
    if (hasRealImagineArtSpend) return false;
    // Stub/local ou ainda sem arte: pode limpar a fila sem “perder crédito”.
    // Stub/local or still no art: queue can be cleared without “losing credit”.
    return true;
  }

  factory SocialPost.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? {};
    final channelRaw = (d['channels'] as List?)?.cast<String>() ?? const [];
    return SocialPost(
      id: doc.id,
      brand: PostBrand.fromId('${d['brand'] ?? ''}'),
      format: PostFormat.fromId('${d['format'] ?? ''}'),
      channels: channelRaw
          .map(PostChannel.tryParse)
          .whereType<PostChannel>()
          .toList(),
      status: PostStatus.fromId('${d['status'] ?? ''}'),
      origin: PostOrigin.fromId('${d['origin'] ?? ''}'),
      caption: '${d['caption'] ?? ''}',
      captionSuggested: '${d['captionSuggested'] ?? ''}',
      captionEdited: d['captionEdited'] == true,
      mediaUrl: d['mediaUrl'] as String?,
      briefing: '${d['briefing'] ?? ''}',
      creativeBrief: CreativeBrief.fromMap(
        d['creativeBrief'] is Map
            ? Map<String, dynamic>.from(d['creativeBrief'] as Map)
            : null,
      ).normalizedFor(PostBrand.fromId('${d['brand'] ?? ''}')),
      imagePrompt: '${d['imagePrompt'] ?? ''}',
      imagineArtPlan: ImagineArtPlan.fromMap(
        d['imagineArtPlan'] is Map
            ? Map<String, dynamic>.from(d['imagineArtPlan'] as Map)
            : null,
      ),
      artEngine: ArtEngine.fromId('${d['artEngine'] ?? ''}'),
      textEngine: TextEngine.fromId('${d['textEngine'] ?? ''}'),
      improvementCount: (d['improvementCount'] as num?)?.toInt() ?? 0,
      createdByUid: '${d['createdByUid'] ?? ''}',
      createdByEmail: '${d['createdByEmail'] ?? ''}',
      createdAt: (d['createdAt'] as Timestamp?)?.toDate(),
      updatedAt: (d['updatedAt'] as Timestamp?)?.toDate(),
      approvedAt: (d['approvedAt'] as Timestamp?)?.toDate(),
      publishedAt: (d['publishedAt'] as Timestamp?)?.toDate(),
      scheduleAt: (d['agendarEm'] as Timestamp?)?.toDate(),
      approvedByUid: d['approvedByUid'] as String?,
      errorMessage: d['errorMessage'] as String?,
      rejectReason: d['rejectReason'] as String?,
      generationProvider: d['generationProvider'] as String?,
      stillUrl: d['stillUrl'] as String?,
      stillEngine: d['stillEngine'] as String?,
    );
  }
}
