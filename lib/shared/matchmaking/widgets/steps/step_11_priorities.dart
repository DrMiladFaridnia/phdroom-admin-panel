// lib/app/widgets/matchmaking/steps/step_11_priorities.dart
//
// اولویت‌های ازدواج — بخش ۱ (مشخصات پایه، تحصیلات، شغل و درآمد)

import 'package:flutter/material.dart';
import 'package:smart_admin_app/shared/matchmaking/models/matchmaking_form_model.dart';
import 'package:smart_admin_app/shared/matchmaking/widgets/step_header.dart';
import 'package:smart_admin_app/shared/matchmaking/widgets/priority/priority_data.dart';
import 'package:smart_admin_app/shared/matchmaking/widgets/priority/priority_selector.dart';

class Step11Priorities extends StatefulWidget {
  final MatchmakingFormData formData;
  final Function(MatchmakingFormData) onChanged;

  const Step11Priorities({
    super.key,
    required this.formData,
    required this.onChanged,
  });

  @override
  State<Step11Priorities> createState() => _Step11PrioritiesState();
}

class _Step11PrioritiesState extends State<Step11Priorities> {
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
          subtitle: 'مشخصات پایه، تحصیلات و وضعیت شغلی همسر',
          icon: Icons.format_list_numbered_rtl_rounded,
        ),
        const SizedBox(height: 16),
        PrioritySelector(
          formData: _data,
          onChanged: widget.onChanged,
          groups: PriorityData.sectionOneGroups,
        ),
      ],
    );
  }
}
