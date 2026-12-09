import 'package:flutter/material.dart';

import '../../../../core/app_colors.dart';
import '../../domain/post_flow_step.dart';

/// Barra das 4 etapas — bullets clicáveis para voltar/avançar (só etapas liberadas).
/// 4-stage bar — clickable bullets to go back/forward (unlocked stages only).
class PostStepBar extends StatelessWidget {
  const PostStepBar({
    super.key,
    required this.current,
    required this.onStepTap,
  });

  /// Etapa alcançada pelo status do post.
  /// Stage reached by the post status.
  final PostFlowStep current;

  /// Toque em etapa liberada (número ≤ current).
  /// Tap on an unlocked stage (number ≤ current).
  final ValueChanged<PostFlowStep> onStepTap;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            for (final step in PostFlowStep.values) ...[
              if (step.number > 1)
                Expanded(
                  child: Container(
                    height: 2,
                    color: step.number <= current.number
                        ? AppColors.primary
                        : AppColors.border,
                  ),
                ),
              _StepChip(
                number: step.number,
                label: step.labelPt,
                active: step.number == current.number,
                done: step.number < current.number,
                enabled: step.number <= current.number,
                onTap: () => onStepTap(step),
              ),
            ],
          ],
        ),
        const SizedBox(height: 10),
        Text(
          current.hintPt,
          style: TextStyle(
            fontSize: 14,
            height: 1.35,
            fontWeight: FontWeight.w600,
            color: AppColors.text.withValues(alpha: 0.8),
          ),
        ),
      ],
    );
  }
}

class _StepChip extends StatelessWidget {
  const _StepChip({
    required this.number,
    required this.label,
    required this.active,
    required this.done,
    required this.enabled,
    required this.onTap,
  });

  final int number;
  final String label;
  final bool active;
  final bool done;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = active || done ? AppColors.primary : AppColors.border;
    return InkWell(
      onTap: enabled ? onTap : null,
      borderRadius: BorderRadius.circular(20),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
        child: Column(
          children: [
            CircleAvatar(
              radius: 14,
              backgroundColor: color,
              child: done && !active
                  ? const Icon(Icons.check, size: 16, color: Colors.white)
                  : Text(
                      '$number',
                      style: TextStyle(
                        color: active || done ? Colors.white : AppColors.text,
                        fontWeight: FontWeight.w800,
                        fontSize: 12,
                      ),
                    ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: active ? FontWeight.w800 : FontWeight.w600,
                color: enabled
                    ? (active
                        ? AppColors.text
                        : AppColors.text.withValues(alpha: 0.7))
                    : AppColors.text.withValues(alpha: 0.35),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
