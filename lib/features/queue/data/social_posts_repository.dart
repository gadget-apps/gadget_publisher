import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../generation/domain/imagineart_catalog.dart';
import '../domain/art_engine.dart';
import '../domain/creative_brief.dart';
import '../domain/post_code.dart';
import '../domain/repost_platforms.dart';
import '../domain/social_post.dart';
import '../domain/text_engine.dart';

/// Persistência da fila `social_posts` no Firestore do portal.
/// Persistence for the `social_posts` queue on portal Firestore.
class SocialPostsRepository {
  SocialPostsRepository({
    FirebaseFirestore? db,
    FirebaseAuth? auth,
  })  : _db = db ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  final FirebaseFirestore _db;
  final FirebaseAuth _auth;

  CollectionReference<Map<String, dynamic>> get _col =>
      _db.collection('social_posts');

  Stream<List<SocialPost>> watchQueue({
    PostStatus? status,
    PostBrand? brand,
    PostFormat? format,
    PostChannel? channel,
  }) {
    // Só orderBy createdAt no servidor — evita índice composto status+createdAt.
    // Server uses only orderBy createdAt — avoids status+createdAt composite index.
    // Status/marca/formato filtram no cliente (fila privada, volume baixo do MVP).
    // Status/brand/format are filtered client-side (private queue, low MVP volume).
    return _col
        .orderBy('createdAt', descending: true)
        .limit(100)
        .snapshots()
        .map((snap) {
      var items = snap.docs.map(SocialPost.fromDoc).toList();
      if (status != null) {
        items = items.where((p) => p.status == status).toList();
      }
      if (brand != null) {
        items = items.where((p) => p.brand == brand).toList();
      }
      if (format != null) {
        items = items.where((p) => p.format == format).toList();
      }
      if (channel != null) {
        items = items.where((p) => p.channels.contains(channel)).toList();
      }
      return items;
    });
  }

  Future<SocialPost?> getById(String id) async {
    final doc = await _col.doc(id).get();
    if (!doc.exists) return null;
    return SocialPost.fromDoc(doc);
  }

  Stream<SocialPost?> watchById(String id) {
    return _col.doc(id).snapshots().map((doc) {
      if (!doc.exists) return null;
      return SocialPost.fromDoc(doc);
    });
  }

  Future<String> createRequest({
    required PostBrand brand,
    required PostFormat format,
    required List<PostChannel> channels,
    required String briefing,
    required CreativeBrief creativeBrief,
    required PostOrigin origin,
    required PostStatus initialStatus,
    String caption = '',
    String captionSuggested = '',
    String imagePrompt = '',
    ImagineArtPlan? imagineArtPlan,
    ArtEngine artEngine = ArtEngine.cursor,
    TextEngine textEngine = TextEngine.gemini,
    String? mediaUrl,
    String? stillUrl,
    /// Slot da grade engessada (Feed/Reels já decididos — sem converter still↔motion).
    /// Locked weekly-grid slot (Feed/Reels already decided — no still↔motion convert).
    bool fromWeeklyGrid = false,
    DateTime? gridScheduleAt,
    String? repostedFromId,
    String? stillEngine,
    String? generationProvider,
    bool captionEdited = false,
    bool publishImmediately = false,
  }) async {
    final user = _auth.currentUser;
    if (channels.isEmpty) {
      throw ArgumentError('Selecione ao menos um canal.');
    }
    // ID do doc = código operacional (pastas, fila e URL usam o mesmo).
    // Doc ID = operational code (folders, queue and URL share it).
    // Dia do código = data de agendamento da grade (nunca “hoje” na grade).
    // Code day = grid schedule date (never “today” for grid posts).
    if (fromWeeklyGrid && gridScheduleAt == null) {
      throw ArgumentError(
        'Post da grade exige data de agendamento (gridScheduleAt).',
      );
    }
    final code = await allocatePostCode(
      brand: brand,
      day: gridScheduleAt,
    );
    final ref = _col.doc(code);
    final fromId = (repostedFromId ?? '').trim();
    await ref.set({
      'brand': brand.id,
      'format': format.id,
      'channels': channels.map((c) => c.id).toList(),
      'status': initialStatus.id,
      'origin': origin.id,
      'briefing': briefing.trim(),
      'creativeBrief': creativeBrief.normalizedFor(brand).toMap(),
      'caption': caption,
      'captionSuggested': captionSuggested,
      'captionEdited': captionEdited,
      'imagePrompt': imagePrompt,
      'imagineArtPlan': (imagineArtPlan ??
              const ImagineArtPlan(
                steps: [],
                summaryPt: '',
                creditWarningPt: '',
              ))
          .toMap(),
      'artEngine': artEngine.id,
      'textEngine': textEngine.id,
      'mediaUrl': mediaUrl,
      'stillUrl': stillUrl,
      if (stillEngine != null) 'stillEngine': stillEngine,
      if (generationProvider != null) 'generationProvider': generationProvider,
      'fromWeeklyGrid': fromWeeklyGrid,
      if (gridScheduleAt != null)
        'gridScheduleAt': Timestamp.fromDate(gridScheduleAt),
      if (fromId.isNotEmpty) 'repostedFromId': fromId,
      'postCode': code,
      'improvementCount': 0,
      'createdByUid': user?.uid ?? 'private_owner',
      'createdByEmail': user?.email ?? 'private@local',
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
      'errorMessage': null,
      'rejectReason': null,
      'agendarEm': null,
      'approvedAt': null,
      'publishedAt': null,
      'approvedByUid': null,
      if (publishImmediately) ...{
        'approvedAt': FieldValue.serverTimestamp(),
        'approvedByUid': user?.uid ?? 'private_owner',
        'statusPublishQueued': true,
        'publishNote': 'Repostagem na fila de publicação imediata.',
      },
    });
    return code;
  }

  /// Clona um post reutilizável em novo ID (reusa URLs; sem ImagineArt/Veo).
  /// Clones a reusable post under a new ID (reuses URLs; no ImagineArt/Veo).
  Future<String> cloneAsRepost(
    SocialPost source, {
    List<PostChannel>? channels,
    bool publishImmediately = false,
  }) async {
    if (!source.canRepost) {
      throw StateError(
        '“${source.displayCode}” não pode ser repostado '
        '(precisa de mídia e status publicado/aprovado/uso externo).',
      );
    }
    final targetChannels = List<PostChannel>.from(
      channels == null ? source.channels : RepostPlatforms.ordered(channels),
    );
    if (targetChannels.isEmpty) {
      throw ArgumentError(
        channels == null
            ? 'Post origem sem canais.'
            : 'Selecione ao menos uma plataforma.',
      );
    }
    if (publishImmediately && channels == null) {
      throw ArgumentError('Selecione ao menos uma plataforma.');
    }
    if (channels != null) {
      final error = publishImmediately
          ? RepostPlatforms.immediateError(source, targetChannels)
          : RepostPlatforms.selectionError(source, targetChannels);
      if (error != null) throw StateError(error);
    }
    if (channels != null &&
        RepostPlatforms.splitsLinkedin(source, targetChannels)) {
      throw ArgumentError(
        'O LinkedIn precisa de uma cópia separada com a imagem deste Feed.',
      );
    }
    final linkedinImage = channels != null &&
        RepostPlatforms.usesFeedImageForLinkedin(source, targetChannels);
    // Arte final pronta → pendente; motion só com still → revisão do still.
    // Final art ready → pending; motion with still only → still review.
    final PostStatus initialStatus;
    if (publishImmediately) {
      initialStatus = PostStatus.aprovado;
    } else if (linkedinImage || source.hasPublishableFinalArt) {
      initialStatus = PostStatus.pendente;
    } else if (source.isMotionPiece &&
        (source.stillUrl ?? '').trim().isNotEmpty) {
      initialStatus = PostStatus.revisaoStill;
    } else {
      initialStatus = PostStatus.pendente;
    }
    return createRequest(
      brand: source.brand,
      format: channels == null
          ? source.format
          : RepostPlatforms.formatFor(source, targetChannels),
      channels: targetChannels,
      briefing: source.briefing.trim().isEmpty
          ? 'Repost de ${source.displayCode}'
          : source.briefing,
      creativeBrief: linkedinImage
          ? RepostPlatforms.briefFor(source, targetChannels)
          : source.creativeBrief,
      origin: PostOrigin.repost,
      initialStatus: initialStatus,
      caption: publishImmediately
          ? RepostPlatforms.captionOf(source)
          : source.caption,
      captionSuggested: source.captionSuggested,
      captionEdited: source.captionEdited,
      imagePrompt: source.imagePrompt,
      imagineArtPlan: source.imagineArtPlan,
      artEngine: source.artEngine,
      textEngine: source.textEngine,
      mediaUrl: linkedinImage
          ? RepostPlatforms.linkedinMediaOf(source)
          : publishImmediately
              ? RepostPlatforms.mediaOf(source)
              : source.mediaUrl,
      stillUrl: source.stillUrl,
      stillEngine: source.stillEngine,
      generationProvider: source.generationProvider,
      fromWeeklyGrid: false,
      repostedFromId: source.displayCode,
      publishImmediately: publishImmediately,
    );
  }

  /// Reserva `MARCA-AAAAMMDD-NNN`: dia = agendamento; NNN = controle interno da marca.
  /// Reserves `BRAND-YYYYMMDD-NNN`: day = schedule; NNN = brand internal control.
  ///
  /// Controle interno: varre posts reais. Ocupado = pendente/ativo/aprovado/
  /// publicado. Falha/reprovado/excluído não ocupam. Próximo = maior+1.
  /// Internal control: scans real posts. Occupied = pending/active/approved/
  /// published. Fail/rejected/deleted do not occupy. Next = max+1.
  ///
  /// [day] = data do slot/agendamento (civil). Sem isso, usa hoje.
  /// [day] = slot/schedule calendar date. Without it, uses today.
  Future<String> allocatePostCode({
    required PostBrand brand,
    DateTime? day,
  }) async {
    final raw = day ?? DateTime.now();
    final when = DateTime(raw.year, raw.month, raw.day);
    final counterRef = _db
        .collection('publisher_settings')
        .doc('post_seq_${PostCode.brandSeqKey(brand)}');

    // Até 12 tentativas se outro cliente pegar o mesmo NNN ao mesmo tempo.
    // Up to 12 attempts if another client takes the same NNN at the same time.
    for (var attempt = 0; attempt < 12; attempt++) {
      final occupied = await _occupiedSequencesForBrand(brand);
      var next = PostCode.nextSequence(occupied);
      var code = PostCode.format(brand: brand, day: when, sequence: next);

      // ID já existe: se status liberou (reprovado/falha), apaga e reusa;
      // senão marca NNN ocupado e pega o próximo buraco.
      // ID already exists: if status freed (rejected/fail), delete and reuse;
      // else mark NNN occupied and take the next gap.
      while (true) {
        final existing = await _col.doc(code).get();
        if (!existing.exists) break;
        final data = existing.data() ?? {};
        final status = PostStatus.fromId('${data['status'] ?? ''}');
        if (!PostCode.statusCountsTowardSequence(status)) {
          await _col.doc(code).delete();
          break;
        }
        occupied.add(next);
        next = PostCode.nextSequence(occupied);
        code = PostCode.format(brand: brand, day: when, sequence: next);
      }

      final claimed = await _db.runTransaction<bool>((tx) async {
        final snap = await tx.get(_col.doc(code));
        if (snap.exists) {
          final status = PostStatus.fromId('${snap.data()?['status'] ?? ''}');
          if (PostCode.statusCountsTowardSequence(status)) {
            return false;
          }
          tx.delete(_col.doc(code));
        }
        tx.set(
          counterRef,
          {
            'next': next + 1,
            'lastAllocated': code,
            'brand': brand.id,
            'brandCode': brand.code,
            'scheduleDay': PostCode.dayStamp(when),
            'source': 'occupied_scan',
            'updatedAt': FieldValue.serverTimestamp(),
          },
          SetOptions(merge: true),
        );
        return true;
      });

      if (claimed) return code;
    }

    throw StateError(
      'Não foi possível reservar código de post para ${brand.code}. '
      'Tente de novo.',
    );
  }

  /// Sequências ocupadas na marca (pendente/ativo/sucesso — não liberados).
  /// Occupied brand sequences (pending/active/success — not freed).
  Future<List<int>> _occupiedSequencesForBrand(PostBrand brand) async {
    final snap =
        await _col.where('brand', isEqualTo: brand.id).limit(400).get();
    final out = <int>[];
    for (final doc in snap.docs) {
      final data = doc.data();
      final status = PostStatus.fromId('${data['status'] ?? ''}');
      if (!PostCode.statusCountsTowardSequence(status)) continue;
      final rawCode = '${data['postCode'] ?? ''}'.trim();
      final parsed = PostCode.tryParse(rawCode.isNotEmpty ? rawCode : doc.id);
      if (parsed == null || parsed.brand != brand) continue;
      out.add(parsed.sequence);
    }
    return out;
  }

  Future<void> updateFields(String id, Map<String, dynamic> data) async {
    await _col.doc(id).update({
      ...data,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> approveNow(String id) async {
    await _assertPublishableFinalArt(id);
    final user = _auth.currentUser;
    // Enfileira para o worker (dryRun/Graph); não marca publicado no cliente.
    // Queues for the worker (dryRun/Graph); does not mark published on the client.
    await updateFields(id, {
      'status': PostStatus.aprovado.id,
      'approvedAt': FieldValue.serverTimestamp(),
      'approvedByUid': user?.uid ?? 'private_owner',
      'agendarEm': null,
      'statusPublishQueued': true,
      'errorMessage': null,
      'publishNote': 'Na fila de publicação (worker Meta / dryRun).',
    });
  }

  Future<void> approveSchedule(String id, DateTime when) async {
    if (!when.isAfter(DateTime.now())) {
      throw ArgumentError('Informe data/hora futura para agendar.');
    }
    await _assertPublishableFinalArt(id);
    final user = _auth.currentUser;
    await updateFields(id, {
      'status': PostStatus.aprovado.id,
      'approvedAt': FieldValue.serverTimestamp(),
      'approvedByUid': user?.uid ?? 'private_owner',
      'agendarEm': Timestamp.fromDate(when),
      'statusPublishQueued': false,
      'errorMessage': null,
      'publishNote': 'Agendado — o worker publica quando chegar a hora.',
    });
  }

  /// Garante arte final: STILL com imagem; MOTION com MP4.
  /// Ensures final art: STILL with image; MOTION with MP4.
  Future<void> _assertPublishableFinalArt(String id) async {
    final post = await getById(id);
    if (post == null) {
      throw StateError('Post $id não encontrado.');
    }
    if (post.isStaticPiece) {
      final art = (post.mediaUrl ?? post.stillUrl ?? '').trim();
      if (art.isEmpty) {
        throw StateError('Anexe o still antes de programar/publicar.');
      }
      // Legado revisaoStill: só stillUrl — espelha em mediaUrl.
      // Legacy revisaoStill: stillUrl only — mirror into mediaUrl.
      if ((post.mediaUrl ?? '').trim().isEmpty) {
        await updateFields(id, {
          'mediaUrl': art,
          'stillUrl': art,
          'status': PostStatus.pendente.id,
        });
      }
      return;
    }
    if (!post.hasPublishableFinalArt) {
      throw StateError(
        'Anexe o MP4 validado fora antes de programar/publicar.',
      );
    }
  }

  /// Valida a arte e marca para uso fora do Meta (download / outros canais).
  /// Validates art and marks for off-Meta use (download / other channels).
  Future<void> markForOtherChannels(String id) async {
    await _assertPublishableFinalArt(id);
    final user = _auth.currentUser;
    await updateFields(id, {
      'status': PostStatus.usoExterno.id,
      'approvedAt': FieldValue.serverTimestamp(),
      'approvedByUid': user?.uid ?? 'private_owner',
      'agendarEm': null,
      'statusPublishQueued': false,
      'errorMessage': null,
      'publishNote':
          'Uso externo: arte baixada/disponível para outros canais (sem Meta).',
    });
  }

  Future<void> reject(String id, String reason) async {
    final trimmed = reason.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError('Motivo de reprovação é obrigatório.');
    }
    await updateFields(id, {
      'status': PostStatus.rascunho.id,
      'rejectReason': trimmed,
    });
  }

  Future<void> saveCaption(String id, String caption, {required bool edited}) async {
    final post = await getById(id);
    final patch = <String, dynamic>{
      'caption': caption,
      'captionEdited': edited,
    };
    // Se já existe prompt técnico, atualiza só o gancho do CAPTION LOCK.
    // If a technical prompt already exists, update only the CAPTION LOCK hook.
    final current = (post?.imagePrompt ?? '').trim();
    if (current.length >= 80) {
      // Import local via string apply — CaptionLock no domínio de generation.
      // Applied below through GenerationService callers when available; here
      // keep a minimal sync so edited captions do not leave a stale lock.
      final synced = _syncCaptionLockHook(current, caption);
      if (synced != null && synced.length >= 80) {
        patch['imagePrompt'] = synced;
      }
    }
    return updateFields(id, patch);
  }

  /// Atualiza aspas do CAPTION LOCK sem reescrever a cena EN.
  /// Updates CAPTION LOCK quotes without rewriting the EN scene.
  String? _syncCaptionLockHook(String imagePrompt, String caption) {
    // Evita dependência circular: mirror leve do CaptionLock.apply.
    // Avoid circular dependency: light mirror of CaptionLock.apply.
    final hook = _illustrationHook(caption);
    if (hook.isEmpty) return null;
    final scene = _stripCaptionLock(imagePrompt);
    if (scene.isEmpty) return null;
    return 'CAPTION LOCK (NON-NEGOTIABLE — still must illustrate THIS caption):\n'
        '"$hook"\n'
        '\n'
        'SCENE / COMPOSITION (English instructions only — never paste Portuguese prose outside the quotes above):\n'
        '$scene';
  }

  String _illustrationHook(String caption) {
    var text = caption.trim();
    if (text.isEmpty) return '';
    text = text
        .replaceAll(RegExp(r'https?:\/\/\S+', caseSensitive: false), ' ')
        .replaceAll(RegExp(r'#[\wÀ-ÿ]+'), ' ')
        .trim();
    final para = text.split(RegExp(r'\n\s*\n')).first.trim();
    if (para.length <= 320) return para;
    final cut = para.substring(0, 320);
    final m = RegExp(r'^[\s\S]*?[.!?…](?=\s|$)').firstMatch(cut);
    return (m?.group(0) ?? cut).trim();
  }

  String _stripCaptionLock(String imagePrompt) {
    var scene = imagePrompt.trim();
    scene = scene
        .replaceFirst(
          RegExp(
            r'^CAPTION\s+LOCK[\s\S]*?(?=(?:SCENE\s*/\s*COMPOSITION|$))',
            caseSensitive: false,
          ),
          '',
        )
        .trim();
    scene = scene
        .replaceFirst(
          RegExp(r'^SCENE\s*/\s*COMPOSITION[^\n]*:\s*', caseSensitive: false),
          '',
        )
        .trim();
    final quoted = RegExp(r'^"([\s\S]*?)"\s*').firstMatch(scene);
    if (quoted != null) {
      final inner = (quoted.group(1) ?? '').trim();
      if (inner.length > 80 ||
          RegExp(r'[áàâãéêíóôõúç]|não ', caseSensitive: false)
              .hasMatch(inner)) {
        scene = scene.substring(quoted.end).trim();
      }
    }
    return scene;
  }

  /// Apaga um item só se ainda estiver antes do gasto ImagineArt.
  /// Deletes one item only if it is still before ImagineArt spend.
  Future<void> deletePermanently(String id) async {
    final post = await getById(id);
    if (post == null) {
      throw StateError('Post não encontrado.');
    }
    if (!post.canDeletePermanently) {
      if (post.status == PostStatus.publicado) {
        throw StateError(
          'Não dá para excluir “${post.displayCode}”: '
          'status Publicado (sucesso) — fica no histórico.',
        );
      }
      throw StateError(
        'Não dá para excluir “${post.status.labelPt}”: '
        'já existe arte ImagineArt real (não é o placeholder local).',
      );
    }
    await _col.doc(id).delete();
  }

  /// Exclusão em lote; devolve quantos apagou e quais IDs foram bloqueados.
  /// Batch delete; returns how many were removed and which IDs were blocked.
  Future<({int deleted, List<String> blockedIds})> deleteManyPermanently(
    Iterable<String> ids,
  ) async {
    var deleted = 0;
    final blocked = <String>[];
    for (final id in ids) {
      try {
        await deletePermanently(id);
        deleted++;
      } catch (_) {
        blocked.add(id);
      }
    }
    return (deleted: deleted, blockedIds: blocked);
  }
}
