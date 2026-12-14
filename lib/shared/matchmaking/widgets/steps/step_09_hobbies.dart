// lib/app/widgets/matchmaking/steps/step_09_hobbies.dart
//
// بخش ۹: سرگرمی‌ها و علایق — هم‌استایل با مرجع، بدون هدر، چندگزینایی با لیبل

import 'package:flutter/material.dart';
import 'package:responsive_grid/responsive_grid.dart';
import 'package:smart_admin_app/shared/matchmaking/models/matchmaking_form_model.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/widgets.dart';
import 'package:smart_admin_app/shared/matchmaking/widgets/fields.dart';
import 'package:smart_admin_app/shared/matchmaking/widgets/options_chips.dart';
import 'package:smart_admin_app/shared/matchmaking/widgets/options_data.dart';

class Step09Hobbies extends StatefulWidget {
  final MatchmakingFormData formData;
  final Function(MatchmakingFormData) onChanged;

  const Step09Hobbies({
    super.key,
    required this.formData,
    required this.onChanged,
  });

  @override
  State<Step09Hobbies> createState() => _Step09HobbiesState();
}

class _Step09HobbiesState extends State<Step09Hobbies> {
  late MatchmakingFormData _data;

  @override
  void initState() {
    super.initState();
    _data = widget.formData;
  }

  void _notify() {
    widget.onChanged(_data);
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return ShadowContainer(
      showHeader: false,
      contentPadding: const EdgeInsetsDirectional.all(0),
      child: ResponsiveGridRow(
        children: [
          ResponsiveGridCol(
            md: 12,
            lg: 12,
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  sectionLabel('علایق و سرگرمی‌ها', Icons.interests_outlined),
                  const SizedBox(height: 8),
                  MultiSelectChips(
                    title: '⬇️ می‌توانید بیش از یک مورد انتخاب کنید',
                    options: OptionsData.hobbies,
                    selected: _data.hobbies,
                    otherValue: 'other',
                    description: _data.hobbyOther,
                    onDescriptionChanged: (v) {
                      _data.hobbyOther = v;
                      _notify();
                    },
                    onChanged: (v) {
                      _data.hobbies = v;
                      _notify();
                    },
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}