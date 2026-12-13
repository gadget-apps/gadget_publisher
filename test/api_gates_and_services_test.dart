import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:gadget_publisher/features/generation/domain/generation_service_gates.dart';
import 'package:gadget_publisher/features/generation/domain/imagineart_catalog.dart';
import 'package:gadget_publisher/features/generation/domain/media_upload_rules.dart';
import 'package:gadget_publisher/features/generation/domain/reject_reason_category.dart';
import 'package:gadget_publisher/features/generation/domain/still_kit_agent_rules.dart';
import 'package:gadget_publisher/features/queue/domain/art_engine.dart';
import 'package:gadget_publisher/features/queue/domain/creative_brief.dart';
import 'package:gadget_publisher/features/queue/domain/post_flow_step.dart';
import 'package:gadget_publisher/features/queue/domain/social_post.dart';
import 'package:gadget_publisher/features/queue/domain/text_engine.dart';
import 'package:gadget_publisher/features/settings/domain/publisher_settings.dart';

const _still =
    'https://firebasestorage.googleapis.com/v0/b/x/o/still.jpg';
const _mp4 =
    'https://firebasestorage.googleapis.com/v0/b/x/o/motion.mp4';

SocialPost _post({
  required PostStatus status,
  PostFormat format = PostFormat.reels,
  PieceKind kind = PieceKind.motionVideo,
  String? stillUrl,
  String? mediaUrl,
  String prompt = 'prompt longo o suficiente para gates',
}) {
  return SocialPost(
    id: 'api-gates',
    brand: PostBrand.angelsCare,
    format: format,
    channels: const [PostChannel.instagram],
    status: status,
    origin: PostOrigin.ia,
    caption: 'c' * 50,
    captionSuggested: 'c' * 50,
    captionEdited: false,
    mediaUrl: mediaUrl,
    stillUrl: stillUrl,
    briefing: 'b',
    creativeBrief: CreativeBrief(
      pieceKind: kind,
      useAnjelino: false,
      audioPlan: AudioPlan.none,
      audience: PieceAudience.caregiver,
      objective: 'objetivo de teste suficientemente claro para o brief',
      scene: 'cena de teste com fundo, logo e hierarquia de texto definidos',
      hookOnArt: 'Gancho',
    ),
    imagePrompt: prompt,
    imagineArtPlan: const ImagineArtPlan(
      steps: [],
      summaryPt: '',
      creditWarningPt: '',
    ),
    artEngine: ArtEngine.imagineArt,
    textEngine: TextEngine.gemini,
    improvementCount: 0,
    createdByUid: 't',
    createdByEmail: 't@t',
    createdAt: DateTime(2026, 12, 9),
  );
}

void main() {
  group('API MediaUpload — regras', () {
    test('sanitizeMediaFileName', () {
      expect(sanitizeMediaFileName('still AC (1).jpg'), 'still_AC__1_.jpg');
      expect(sanitizeMediaFileName('ok_name-1.mp4'), 'ok_name-1.mp4');
    });

    test('motion content-type e extensão', () {
      expect(isAllowedMotionFileName('a.mp4'), isTrue);
      expect(isAllowedMotionFileName('a.webm'), isTrue);
      expect(isAllowedMotionFileName('a.mov'), isTrue);
      expect(isAllowedMotionFileName('a.jpg'), isFalse);
      expect(motionContentTypeForFileName('x.webm'), 'video/webm');
      expect(motionContentTypeForFileName('x.mov'), 'video/quicktime');
      expect(motionContentTypeForFileName('x.mp4'), 'video/mp4');
    });

    test('owned path + skip delete', () {
      expect(isOwnedSocialPostsPath('social_posts/u/a.jpg'), isTrue);
      expect(isOwnedSocialPostsPath('other/u/a.jpg'), isFalse);
      expect(shouldSkipDeleteOwnedUrl(null), isTrue);
      expect(shouldSkipDeleteOwnedUrl(''), isTrue);
      expect(shouldSkipDeleteOwnedUrl('data:image/png;base64,aaa'), isTrue);
      expect(shouldSkipDeleteOwnedUrl(_still), isFalse);
    });

    test('decode data-URL', () {
      final b64 = base64Encode([1, 2, 3, 4]);
      final bytes = tryDecodeDataUrlBytes('data:image/png;base64,$b64');
      expect(bytes, isNotNull);
      expect(bytes, [1, 2, 3, 4]);
      expect(tryDecodeDataUrlBytes(_still), isNull);
      expect(
        () => tryDecodeDataUrlBytes('data:broken'),
        throwsArgumentError,
      );
    });
  });

  group('API Still-kit agent — contrato /prepare', () {
    test('URI e body', () {
      expect(
        stillKitPrepareUri().toString(),
        'http://127.0.0.1:7921/prepare',
      );
      final body = stillKitPrepareRequestBody(
        postId: 'abc',
        brandId: 'angels_care',
        withMascot: true,
        prompt: 'pedido',
      );
      expect(body['postId'], 'abc');
      expect(body['brand'], 'angels_care');
      expect(body['withMascot'], isTrue);
      expect(body['prompt'], 'pedido');
    });

    test('mensagens offline / HTTP / UI', () {
      expect(
        stillKitAgentOfflineMessage('x'),
        contains('127.0.0.1:7921'),
      );
      expect(
        stillKitAgentOfflineMessage('x'),
        contains('still-kit-local-agent.ps1'),
      );
      expect(
        stillKitAgentOfflineMessage('x'),
        contains('Serviço local do kit'),
      );
      expect(
        stillKitAgentStoppedUiMessage(),
        contains('porta 7921'),
      );
      expect(
        stillKitAgentHttpFailMessage(statusCode: 500, body: 'boom'),
        contains('500'),
      );
      expect(isStillKitHttpOk(200), isTrue);
      expect(isStillKitHttpOk(299), isTrue);
      expect(isStillKitHttpOk(199), isFalse);
      expect(isStillKitHttpOk(300), isFalse);
    });

    test('parse folder da resposta', () {
      expect(
        stillKitFolderFromResponseBody('{"folder":"G:\\\\Envio_IA\\\\abc"}'),
        r'G:\Envio_IA\abc',
      );
      expect(stillKitFolderFromResponseBody('{'), isNull);
      expect(stillKitFolderFromResponseBody('{"folder":""}'), isNull);
      expect(
        resolveStillKitFolder(
          responseBody: '{}',
          fallbackFolder: r'G:\fallback',
        ),
        r'G:\fallback',
      );
    });
  });

  group('API GenerationService — gates de todas as rotinas', () {
    test('deliverCursorStill', () {
      expect(
        gateDeliverCursorStill(
          _post(
            status: PostStatus.aguardandoStillCursor,
            format: PostFormat.feed,
            kind: PieceKind.staticImage,
          ),
        ),
        isNull,
      );
      expect(
        gateDeliverCursorStill(
          _post(
            status: PostStatus.revisaoStill,
            format: PostFormat.feed,
            kind: PieceKind.staticImage,
            stillUrl: _still,
          ),
        ),
        isNull,
      );
      expect(
        gateDeliverCursorStill(
          _post(
            status: PostStatus.revisaoPrompt,
            format: PostFormat.feed,
            kind: PieceKind.staticImage,
          ),
        ),
        isNull,
      );
      expect(
        gateDeliverCursorStill(_post(status: PostStatus.revisaoPrompt)),
        isNotNull,
        reason: 'MOTION não anexa still',
      );
      expect(gateStillUrlNotEmpty(''), isNotNull);
      expect(gateStillUrlNotEmpty(_still), isNull);
    });

    test('regenerateCaptionFromStill', () {
      expect(
        gateRegenerateCaptionFromStill(
          _post(status: PostStatus.revisaoStill, stillUrl: _still),
        ),
        isNull,
      );
      expect(
        gateRegenerateCaptionFromStill(
          _post(status: PostStatus.revisaoPrompt),
        ),
        isNotNull,
      );
      expect(
        gateRegenerateCaptionFromStill(
          _post(status: PostStatus.revisaoStill, stillUrl: null),
        ),
        isNotNull,
      );
    });

    test('attachMotion + bytes', () {
      expect(
        gateAttachMotion(_post(status: PostStatus.revisaoPrompt)),
        isNull,
      );
      expect(
        gateAttachMotion(
          _post(status: PostStatus.revisaoStill, stillUrl: _still),
        ),
        isNull,
      );
      expect(
        gateAttachMotion(_post(status: PostStatus.publicado, mediaUrl: _mp4)),
        isNotNull,
      );
      expect(
        gateMotionBytes(bytesEmpty: true, fileName: 'a.mp4'),
        isNotNull,
      );
      expect(
        gateMotionBytes(bytesEmpty: false, fileName: 'a.jpg'),
        isNotNull,
      );
      expect(
        gateMotionBytes(bytesEmpty: false, fileName: 'a.mp4'),
        isNull,
      );
      expect(
        attachMotionSuccessFields(mediaUrl: _mp4)['status'],
        PostStatus.pendente.id,
      );
      expect(
        attachMotionSuccessFields(mediaUrl: _mp4)['artEngine'],
        ArtEngine.cursor.id,
      );
    });

    test('reopenPromptReview / wizard / mistaken still', () {
      expect(
        gateReopenPromptReview(
          _post(status: PostStatus.revisaoStill, stillUrl: _still),
        ),
        isNull,
      );
      expect(
        gateReopenPromptReview(_post(status: PostStatus.publicado)),
        isNotNull,
      );
      expect(
        gateGoToWizardStep(
          post: _post(status: PostStatus.revisaoStill, stillUrl: _still),
          target: PostFlowStep.publicar,
        ),
        isNotNull,
      );
      expect(
        gateGoToWizardStep(
          post: _post(status: PostStatus.pendente, mediaUrl: _mp4),
          target: PostFlowStep.arte,
        ),
        isNull,
      );
      expect(
        wizardArteStatusFor(
          _post(status: PostStatus.pendente, stillUrl: _still),
        ),
        PostStatus.aguardandoArteCursor,
      );
      expect(
        wizardArteStatusFor(
          _post(
            status: PostStatus.pendente,
            format: PostFormat.feed,
            kind: PieceKind.staticImage,
          ),
        ),
        PostStatus.aguardandoStillCursor,
      );
      expect(
        wizardArteStatusFor(
          _post(
            status: PostStatus.pendente,
            format: PostFormat.feed,
            kind: PieceKind.staticImage,
            stillUrl: _still,
          ),
        ),
        PostStatus.revisaoStill,
      );
      expect(
        gateReopenMistakenStillForMotion(
          _post(
            status: PostStatus.pendente,
            stillUrl: _still,
            mediaUrl: _still,
          ),
        ),
        isNull,
      );
      expect(
        gateReopenMistakenStillForMotion(
          _post(status: PostStatus.pendente, mediaUrl: _mp4, stillUrl: _still),
        ),
        isNotNull,
      );
    });

    test('approveStillAsFinal / confirmStill / caption fields', () {
      expect(
        gateApproveStillAsFinal(
          _post(
            status: PostStatus.revisaoStill,
            format: PostFormat.feed,
            kind: PieceKind.staticImage,
            stillUrl: _still,
          ),
        ),
        isNotNull,
        reason: 'aprovar still desligado — anexa e programa',
      );
      expect(
        gateApproveStillAsFinal(
          _post(status: PostStatus.revisaoStill, stillUrl: _still),
        ),
        isNotNull,
      );
      expect(
        gateConfirmStillGeneration(_post(status: PostStatus.revisaoPrompt)),
        isNull,
      );
      expect(
        gateConfirmStillGeneration(_post(status: PostStatus.pendente)),
        isNotNull,
      );
      expect(
        revisaoStillAfterCaptionFields(caption: 'legenda')['status'],
        PostStatus.revisaoStill.id,
      );
    });
  });

  group('API PublisherSettings', () {
    test('defaults / copy / firestore roundtrip', () {
      final d = PublisherSettings.defaults();
      expect(d.enabledBrands, PostBrand.values);
      final off = d.copyWithBrand(brand: PostBrand.gadgetApps, enabled: false);
      expect(off.isBrandEnabled(PostBrand.gadgetApps), isFalse);
      expect(off.isBrandEnabled(PostBrand.angelsCare), isTrue);
      final map = off.toFirestore();
      final back = PublisherSettings.fromFirestore(map);
      expect(back.isBrandEnabled(PostBrand.gadgetApps), isFalse);
      expect(PublisherSettings.fromFirestore(null).enabledBrands.length, 3);
    });
  });

  group('API RejectReasonCategory', () {
    test('toFeedback estruturado', () {
      expect(
        RejectReasonCategory.legenda.toFeedback(''),
        'Reprovado [legenda]: Legenda / ângulo da dica',
      );
      expect(
        RejectReasonCategory.rosto.toFeedback(' asymmetric'),
        contains('Rosto'),
      );
      expect(RejectReasonCategory.values.length, 7);
    });
  });

  group('API ArtEngine / TextEngine ids', () {
    test('fromId estável', () {
      expect(ArtEngine.fromId('cursor'), ArtEngine.cursor);
      expect(ArtEngine.fromId('imagine_art'), ArtEngine.imagineArt);
      expect(TextEngine.fromId('gemini'), TextEngine.gemini);
    });
  });
}
