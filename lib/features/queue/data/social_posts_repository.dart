import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../generation/domain/imagineart_catalog.dart';
import '../domain/art_engine.dart';
import '../domain/creative_brief.dart';
import '../domain/post_code.dart';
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
    ArtEngine artEngine = ArtEngine.imagineArt,
    TextEngine textEngine = TextEngine.gemini,
    String? mediaUrl,
    String? stillUrl,
    /// Slot da grade engessada (Feed/Reels já decididos — sem converter still↔motion).
    /// Locked weekly-grid slot (Feed/Reels already decided — no still↔motion convert).
    bool fromWeeklyGrid = false,
    DateTime? gridScheduleAt,
  }) async {
    final user = _auth.currentUser;
    if (channels.isEmpty) {
      throw ArgumentError('Selecione ao menos um canal.');
    }
    // ID do doc = código operacional (pastas, fila e URL usam o mesmo).
    // Doc ID = operational code (folders, queue and URL share it).
    final code = await allocatePostCode(brand: brand);
    final ref = _col.doc(code);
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
      'captionEdited': false,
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
      'fromWeeklyGrid': fromWeeklyGrid,
      if (gridScheduleAt != null)
        'gridScheduleAt': Timestamp.fromDate(gridScheduleAt),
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
    });
    return code;
  }

  /// Reserva o próximo `MARCA-AAAAMMDD-NNN` (transação no publisher_settings).
  /// Reserves the next `BRAND-YYYYMMDD-NNN` (transaction on publisher_settings).
  Future<String> allocatePostCode({
    required PostBrand brand,
    DateTime? day,
  }) async {
    final when = day ?? DateTime.now();
    final prefix = PostCode.dayPrefix(brand: brand, day: when);
    final counterRef =
        _db.collection('publisher_settings').doc('post_seq_$prefix');
    final sequence = await _db.runTransaction<int>((tx) async {
      final snap = await tx.get(counterRef);
      final next = (snap.data()?['next'] as num?)?.toInt() ?? 1;
      tx.set(
        counterRef,
        {
          'next': next + 1,
          'brand': brand.id,
          'brandCode': brand.code,
          'day': PostCode.dayStamp(when),
          'prefix': prefix,
          'updatedAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );
      return next;
    });
    return PostCode.format(brand: brand, day: when, sequence: sequence);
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

  /// Bloqueia aprovar motion com o still no lugar do vídeo.
  /// Blocks approving motion when the still stands in for the video.
  Future<void> _assertPublishableFinalArt(String id) async {
    final post = await getById(id);
    if (post == null) {
      throw StateError('Post $id não encontrado.');
    }
    if (!post.hasPublishableFinalArt) {
      throw StateError(
        'Config MOTION: ainda não há vídeo validado (só o still). '
        'Gere e valide a cena final antes de agenda/publicar.',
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

  Future<void> saveCaption(String id, String caption, {required bool edited}) {
    return updateFields(id, {
      'caption': caption,
      'captionEdited': edited,
    });
  }

  /// Apaga um item só se ainda estiver antes do gasto ImagineArt.
  /// Deletes one item only if it is still before ImagineArt spend.
  Future<void> deletePermanently(String id) async {
    final post = await getById(id);
    if (post == null) {
      throw StateError('Post não encontrado.');
    }
    if (!post.canDeletePermanently) {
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
