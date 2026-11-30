import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../generation/domain/imagineart_catalog.dart';
import '../domain/art_engine.dart';
import '../domain/creative_brief.dart';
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
    TextEngine textEngine = TextEngine.cursor,
    String? mediaUrl,
  }) async {
    final user = _auth.currentUser;
    if (channels.isEmpty) {
      throw ArgumentError('Selecione ao menos um canal.');
    }
    final ref = _col.doc();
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
    return ref.id;
  }

  Future<void> updateFields(String id, Map<String, dynamic> data) async {
    await _col.doc(id).update({
      ...data,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> approveNow(String id) async {
    final user = _auth.currentUser;
    await updateFields(id, {
      'status': PostStatus.aprovado.id,
      'approvedAt': FieldValue.serverTimestamp(),
      'approvedByUid': user?.uid ?? 'private_owner',
      'agendarEm': null,
      // Publicação Meta real fica para Cloud Function / worker.
      // Real Meta publish is deferred to Cloud Function / worker.
      'statusPublishQueued': true,
    });
    // MVP local: marca como publicado após “fila de publish” simulada.
    // Local MVP: mark published after simulated publish queue.
    await updateFields(id, {
      'status': PostStatus.publicado.id,
      'publishedAt': FieldValue.serverTimestamp(),
      'statusPublishQueued': false,
      'publishNote':
          'MVP: marcado publicado localmente. Integração Meta Graph API pendente.',
    });
  }

  Future<void> approveSchedule(String id, DateTime when) async {
    final user = _auth.currentUser;
    if (!when.isAfter(DateTime.now())) {
      throw ArgumentError('Informe data/hora futura para agendar.');
    }
    await updateFields(id, {
      'status': PostStatus.aprovado.id,
      'approvedAt': FieldValue.serverTimestamp(),
      'approvedByUid': user?.uid ?? 'private_owner',
      'agendarEm': Timestamp.fromDate(when),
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
