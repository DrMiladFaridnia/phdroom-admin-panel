// Stepper داینامیک گردش‌کار پرونده — فقط از CaseWorkflowRuntime می‌خواند.

import 'package:flutter/material.dart';

import 'package:smart_admin_app/shared/matchmaking/models/case_workflow_runtime.dart';

class WorkflowStepper extends StatelessWidget {
  const WorkflowStepper({
    super.key,
    required this.runtime,
    this.terminalLabel,
  });

  final CaseWorkflowRuntime runtime;
  final String? terminalLabel;

  @override
  Widget build(BuildContext context) {
    final steps = runtime.pathSteps;
    if (steps.isEmpty) return const SizedBox.shrink();

    final allDone = steps.every((s) => s.isDone);
    final showTerminal =
        allDone && terminalLabel != null && terminalLabel!.trim().isNotEmpty;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final step in steps) ...[
          _Node(step: step),
          const SizedBox(width: 12),
        ],
        if (showTerminal) ...[
          Icon(Icons.flag_rounded, color: Theme.of(context).colorScheme.primary),
          const SizedBox(width: 6),
          Text(terminalLabel!),
        ],
      ],
    );
  }
}

class _Node extends StatelessWidget {
  const _Node({required this.step});

  final CaseMacroStep step;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        CircleAvatar(
          radius: 14,
          backgroundColor: step.isDone
              ? theme.colorScheme.primary
              : step.isActive
                  ? theme.colorScheme.primaryContainer
                  : theme.colorScheme.surfaceContainerHighest,
          child: step.isDone
              ? const Icon(Icons.check_rounded, size: 16, color: Colors.white)
              : Text(
                  '${step.position}',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
        ),
        const SizedBox(height: 6),
        Text(step.title, style: const TextStyle(fontSize: 12)),
        if (step.isActive && step.roleTitle.trim().isNotEmpty) ...[
          const SizedBox(height: 2),
          Text(
            step.roleTitle,
            style: TextStyle(
              fontSize: 11,
              color: theme.colorScheme.primary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ],
    );
  }
}
