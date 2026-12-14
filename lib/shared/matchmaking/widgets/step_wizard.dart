// lib/app/widgets/matchmaking/common/step_wizard.dart
//
// هم‌استایل با مرجع: ResponsiveGridRow از StepCard

import 'package:flutter/material.dart';
import 'package:responsive_grid/responsive_grid.dart';
import 'package:smart_admin_app/shared/matchmaking/widgets/step_card.dart';

class StepWizard extends StatelessWidget {
  final int currentStep;
  final int totalSteps;
  final List<String> stepTitles;
  final List<num> stepValues;
  final List<Widget> stepIcons;
  final List<Color> stepColors;
  final List<Color>? stepIconColors;
  final Function(int) onStepTap;

  const StepWizard({
    super.key,
    required this.currentStep,
    required this.totalSteps,
    required this.stepTitles,
    required this.stepValues,
    required this.stepIcons,
    required this.stepColors,
    this.stepIconColors,
    required this.onStepTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: ResponsiveGridRow(
        rowSegments: 100,
        children: List.generate(totalSteps, (index) {
          final isActive = index == currentStep;
          final isCompleted = index < currentStep;
          final progress = isCompleted
              ? 1.0
              : isActive
              ? 0.5
              : 0.0;

          Color? iconColor;
          if (stepIconColors != null && index < stepIconColors!.length) {
            iconColor = stepIconColors![index % stepIconColors!.length];
          }

          final lg = totalSteps <= 5 ? 20 : 100 ~/ totalSteps;

          return ResponsiveGridCol(
            lg: lg,
            md: totalSteps <= 3 ? 33 : 50,
            xs: 100,
            child: Padding(
              padding: const EdgeInsets.all(4),
              child: StepCard(
                title: stepTitles[index],
                value: stepValues[index],
                icon: stepIcons[index],
                color: stepColors[index % stepColors.length],
                iconColor: iconColor,
                progress: progress,
                isActive: isActive,
                isCompleted: isCompleted,
                onTap: () => onStepTap(index),
              ),
            ),
          );
        }),
      ),
    );
  }
}