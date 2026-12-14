// lib/app/widgets/matchmaking/steps/step_12_priorities.dart
//
// اولویت‌های ازدواج — بخش ۲ (ظاهر، دینداری، سلامت، خانواده)

import 'package:flutter/material.dart';
import 'package:smart_admin_app/shared/matchmaking/models/matchmaking_form_model.dart';
import 'package:smart_admin_app/shared/matchmaking/widgets/step_header.dart';
import 'package:smart_admin_app/shared/matchmaking/widgets/priority/priority_data.dart';
import 'package:smart_admin_app/shared/matchmaking/widgets/priority/priority_selector.dart';

class Step12Priorities extends StatefulWidget {
  final MatchmakingFormData formData;
  final Function(MatchmakingFormData) onChanged;

  const Step12Priorities({
    super.key,
    required this.formData,
    required this.onChanged,
  });

  @override
  State<Step12Priorities> createState() => _Step12PrioritiesState();
}

class _Step12PrioritiesState extends State<Step12Priorities> {
  late MatchmakingFormData _data;

  @override
  void initState() {
    super.initState();
    _data = widget.formData;
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const StepHeader(
          title: 'اولویت‌های ازدواج',
          subtitle: 'ظاهر، دینداری، سلامت و خانواده همسر',
          icon: Icons.format_list_numbered_rtl_rounded,
        ),
        const SizedBox(height: 16),
        PrioritySelector(
          formData: _data,
          onChanged: widget.onChanged,
          groups: PriorityData.sectionTwoGroups,
        ),
      ],
    );
  }
}
