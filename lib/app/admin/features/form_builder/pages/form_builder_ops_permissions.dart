// تب‌های فرم‌ساز — فقط از طریق helper مجوز.

import 'package:access_actions/access_actions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:form_builder/form_builder.dart';

enum FormBuilderOpsTabId {
  definitions,
  responses,
}

class FormBuilderOpsTabSpec {
  const FormBuilderOpsTabSpec({
    required this.id,
    required this.label,
    required this.icon,
    required this.viewCodes,
    required this.manageCodes,
  });

  final FormBuilderOpsTabId id;
  final String label;
  final IconData icon;
  final List<String> viewCodes;
  final List<String> manageCodes;
}

const formBuilderOpsTabSpecs = <FormBuilderOpsTabSpec>[
  FormBuilderOpsTabSpec(
    id: FormBuilderOpsTabId.definitions,
    label: FormBuilderStrings.definitionsTitle,
    icon: Icons.dynamic_form_outlined,
    viewCodes: [
      FormBuilderActions.manage,
      FormBuilderActions.fill,
    ],
    manageCodes: [FormBuilderActions.manage],
  ),
  FormBuilderOpsTabSpec(
    id: FormBuilderOpsTabId.responses,
    label: FormBuilderStrings.responsesTitle,
    icon: Icons.assignment_outlined,
    viewCodes: [
      FormBuilderActions.viewResponses,
      FormBuilderActions.manage,
    ],
    manageCodes: [FormBuilderActions.manage],
  ),
];

List<FormBuilderOpsTabSpec> visibleFormBuilderOpsTabs(WidgetRef ref) {
  return [
    for (final tab in formBuilderOpsTabSpecs)
      if (ref.canAnyAction(tab.viewCodes)) tab,
  ];
}

int formBuilderOpsVisibleIndexFor(
  List<FormBuilderOpsTabSpec> visible,
  FormBuilderOpsTabId prefer,
) {
  if (visible.isEmpty) return 0;
  final i = visible.indexWhere((t) => t.id == prefer);
  return i < 0 ? 0 : i;
}
