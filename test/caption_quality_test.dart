import 'package:flutter_test/flutter_test.dart';
import 'package:gadget_publisher/features/generation/domain/caption_quality.dart';

void main() {
  group('captionPendingStillPlaceholder', () {
    test('texto oficial por marca', () {
      for (final label in ["Angel's Care", 'Gadget Apps', 'DiáriaSegura']) {
        final ph = captionPendingStillPlaceholder(label);
        expect(ph, contains(label));
        expect(ph.toLowerCase(), contains('legenda final será gerada'));
        expect(isCaptionPlaceholder(ph), isTrue);
        expect(
          isAcceptableCloudFunctionCaption(ph, brandLabel: label),
          isFalse,
        );
      }
    });
  });

  group('isCaptionPlaceholder', () {
    test('vazios e whitespace', () {
      expect(isCaptionPlaceholder(''), isTrue);
      expect(isCaptionPlaceholder('   '), isTrue);
      expect(isCaptionPlaceholder('\n\t'), isTrue);
    });

    test('placeholders oficiais por marca', () {
      for (final brand in ['Angel\'s Care', 'Gadget Apps', 'DiáriaSegura']) {
        expect(
          isCaptionPlaceholder(captionPendingStillPlaceholder(brand)),
          isTrue,
          reason: brand,
        );
      }
    });

    test('instruções de revisão', () {
      expect(isCaptionPlaceholder('Revise o prompt do still.'), isTrue);
      expect(
        isCaptionPlaceholder('Revise o prompt; legenda final ao anexar.'),
        isTrue,
      );
      expect(isCaptionPlaceholder('Revise o texto base.'), isTrue);
    });

    test('conteúdo real não é placeholder', () {
      expect(
        isCaptionPlaceholder(
          'Uniforme fixo gera confiança. Mesmo scrub todos os dias.',
        ),
        isFalse,
      );
      expect(
        isCaptionPlaceholder(
          'A legenda final do post fala de uniforme — isso é copy real.',
        ),
        isFalse,
        reason: 'só contém a frase parcial no meio, não o placeholder oficial',
      );
    });
  });

  group('looksLikeCaptionInstruction', () {
    final bad = [
      'Escreva a legenda agora',
      'Gere a legenda completa',
      'Gerar legenda do still',
      'Montar legenda com hashtags',
      'caption: foo',
      'Return ONLY JSON',
      'imagePrompt: bar',
      'Objetivo: algo',
      'Briefing: algo',
      'Creative Brief dump',
      'GOLDEN RULE: never mix',
      'Non-negotiable: keep logo',
      'Publicar uma dica genérica',
      'Afirmar a Gadget Apps',
      'Execução do prompt',
    ];
    for (final t in bad) {
      test('instrução: $t', () {
        expect(looksLikeCaptionInstruction(t), isTrue);
      });
    }

    test('legenda real não é instrução', () {
      expect(
        looksLikeCaptionInstruction(
          'Uniforme fixo gera confiança no plantão profissional.',
        ),
        isFalse,
      );
    });
  });

  group('isAcceptableCloudFunctionCaption — contrato CF↔Dart', () {
    const brand = "Angel's Care";

    test('rejeita vazia, curta, placeholder e instrução', () {
      expect(
        isAcceptableCloudFunctionCaption('', brandLabel: brand),
        isFalse,
      );
      expect(
        isAcceptableCloudFunctionCaption('x' * 39, brandLabel: brand),
        isFalse,
      );
      expect(
        isAcceptableCloudFunctionCaption(
          captionPendingStillPlaceholder(brand),
          brandLabel: brand,
        ),
        isFalse,
      );
      expect(
        isAcceptableCloudFunctionCaption(
          'Escreva a legenda completa agora.',
          brandLabel: brand,
        ),
        isFalse,
      );
    });

    test('rejeita dump de objective GAT e mistura com cuidado AC', () {
      const dump = 'Método. Entrega.\n\n'
          'Afirmar a Gadget Apps Technology no mercado: método — '
          'tom B2B sóbrio, sem hype vazio.\n\n'
          'Se fizer sentido para você, salve e compartilhe com quem vive '
          'essa rotina de cuidado no dia a dia.\n\n#GadgetApps';
      expect(looksLikeCaptionInstruction(dump), isTrue);
      expect(
        isAcceptableCloudFunctionCaption(dump, brandLabel: 'Gadget Apps'),
        isFalse,
      );
      expect(
        looksLikeBrandMixedCaption(
          'Delivery B2B.\n\nrotina de cuidado no dia a dia.\n\n#GadgetApps',
          brandLabel: 'Gadget Apps',
        ),
        isTrue,
      );
    });

    test('aceita fallback longo do still (mesmo <280)', () {
      const cap = 'Uniforme fixo gera confiança.\n\n'
          'Na arte desta peça a dica está no still: scrub/polo estável.\n\n'
          '#AngelsCare #CuidadoComCarinho';
      expect(cap.length >= 40, isTrue);
      expect(cap.length < 280, isTrue, reason: 'regressão do filtro meta');
      expect(
        isAcceptableCloudFunctionCaption(cap, brandLabel: brand),
        isTrue,
      );
      expect(isCaptionReadyForApprove(cap), isTrue);
    });

    test('aceita corpo mínimo exatamente 40', () {
      expect(
        isAcceptableCloudFunctionCaption('x' * 40, brandLabel: brand),
        isTrue,
      );
    });
  });

  group('isCaptionTooThin / isCaptionReadyForApprove', () {
    test('mínimo default 40', () {
      expect(isCaptionTooThin('x' * 39), isTrue);
      expect(isCaptionTooThin('x' * 40), isFalse);
      expect(isCaptionTooThin('  abc  ', minChars: 3), isFalse);
    });

    test('placeholder nunca ready', () {
      expect(
        isCaptionReadyForApprove(
          captionPendingStillPlaceholder("Angel's Care"),
        ),
        isFalse,
      );
    });

    test('curto demais não ready', () {
      expect(isCaptionReadyForApprove('oi'), isFalse);
    });

    test('corpo mínimo ready', () {
      expect(
        isCaptionReadyForApprove(
          'Uniforme fixo gera confiança e método no plantão profissional.',
        ),
        isTrue,
      );
    });
  });

  group('canStartMotionWithCaption', () {
    test('sempre libera motion (produto: não trava no CF)', () {
      expect(canStartMotionWithCaption(''), isTrue);
      expect(
        canStartMotionWithCaption(
          captionPendingStillPlaceholder("Angel's Care"),
        ),
        isTrue,
      );
      expect(
        canStartMotionWithCaption('Uniforme fixo gera confiança no plantão.'),
        isTrue,
      );
    });
  });

  group('motionCaptionCtaLabelPt / FromCaption', () {
    test('rótulos do botão 3)', () {
      // Motion inerte: anexa MP4 externo (sem gerar vídeo in-app).
      // Inert motion: attach external MP4 (no in-app video generation).
      expect(
        motionCaptionCtaLabelPt(captionPlaceholder: false, isRetry: false),
        'Anexar vídeo (IA externa)',
      );
      expect(
        motionCaptionCtaLabelPt(captionPlaceholder: true, isRetry: false),
        'Anexar vídeo (IA externa)',
      );
      expect(
        motionCaptionCtaLabelPt(captionPlaceholder: true, isRetry: true),
        'Anexar vídeo de novo (IA externa)',
      );
      expect(
        motionCaptionCtaLabelPt(captionPlaceholder: false, isRetry: true),
        'Anexar vídeo de novo (IA externa)',
      );
    });

    test('FromCaption amarra placeholder → rótulo anexar', () {
      expect(
        motionCaptionCtaFromCaption(
          caption: captionPendingStillPlaceholder("Angel's Care"),
          isRetry: false,
        ),
        'Anexar vídeo (IA externa)',
      );
      expect(
        motionCaptionCtaFromCaption(
          caption:
              'Uniforme fixo gera confiança e método no plantão profissional.',
          isRetry: false,
        ),
        'Anexar vídeo (IA externa)',
      );
      expect(
        motionCaptionCtaFromCaption(
          caption: 'qualquer',
          isRetry: true,
        ),
        'Anexar vídeo de novo (IA externa)',
      );
    });
  });

  group('captionAlignsWithStillHook', () {
    test('vazio / placeholder não alinha', () {
      expect(
        captionAlignsWithStillHook(
          caption: '',
          hookOnArt: 'Uniforme fixo gera confiança',
        ),
        isFalse,
      );
      expect(
        captionAlignsWithStillHook(
          caption: captionPendingStillPlaceholder("Angel's Care"),
          hookOnArt: 'Uniforme fixo gera confiança',
        ),
        isFalse,
      );
    });

    test('cita tokens do hook do still', () {
      expect(
        captionAlignsWithStillHook(
          caption:
              'Uniforme fixo gera confiança no plantão. O mesmo scrub todos os dias.',
          hookOnArt: 'Uniforme fixo gera confiança',
          supportOnArt: 'Mesmo scrub/polo',
        ),
        isTrue,
      );
    });

    test('assunto errado (plantão vs uniforme) falha', () {
      expect(
        captionAlignsWithStillHook(
          caption:
              'Registre tudo no plantão e passe o turno com clareza para a família.',
          hookOnArt: 'Uniforme fixo gera confiança',
          supportOnArt: 'Mesmo scrub/polo — presença profissional.',
        ),
        isFalse,
      );
    });

    test('sem hook: qualquer legenda real passa', () {
      expect(
        captionAlignsWithStillHook(
          caption: 'Texto qualquer com corpo suficiente para o teste.',
          hookOnArt: '',
        ),
        isTrue,
      );
    });

    test('alinha só pelo support quando hook genérico curto', () {
      expect(
        captionAlignsWithStillHook(
          caption: 'Troque o scrub limpo a cada plantão com método.',
          hookOnArt: 'Oi',
          supportOnArt: 'Scrub limpo no plantão',
        ),
        isTrue,
      );
    });
  });
}
