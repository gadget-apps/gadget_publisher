import 'package:flutter/material.dart';

import '../../../../core/app_colors.dart';

/// Resultado do diálogo pós-ação (sucesso/falha com próximo passo).
/// Post-action dialog result (success/failure with next step).
enum FlowOutcomeAction { stay, goAgenda, goQueue, runPublish }

/// Mostra sucesso ou falha de forma impossível de ignorar.
/// Shows success or failure in a way that cannot be ignored.
Future<FlowOutcomeAction?> showFlowOutcomeDialog(
  BuildContext context, {
  required bool success,
  required String title,
  required String body,
  String? primaryLabel,
  FlowOutcomeAction primaryAction = FlowOutcomeAction.stay,
  String? secondaryLabel,
  FlowOutcomeAction secondaryAction = FlowOutcomeAction.goQueue,
}) {
  return showDialog<FlowOutcomeAction>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) {
      final color = success ? AppColors.success : AppColors.exception;
      final icon = success ? Icons.check_circle : Icons.error_outline;
      return AlertDialog(
        title: Row(
          children: [
            Icon(icon, color: color, size: 28),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
        content: Text(body, style: const TextStyle(height: 1.4, fontSize: 15)),
        actions: [
          // Secundário só quando o fluxo realmente oferece atalho (ex.: pós-aprovar).
          // Secondary only when the flow truly offers a shortcut (e.g. after approve).
          if (secondaryLabel != null)
            TextButton(
              onPressed: () => Navigator.pop(ctx, secondaryAction),
              child: Text(secondaryLabel!),
            ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: color),
            onPressed: () => Navigator.pop(ctx, primaryAction),
            child: Text(primaryLabel ?? (success ? 'Entendi' : 'Fechar')),
          ),
        ],
      );
    },
  );
}
