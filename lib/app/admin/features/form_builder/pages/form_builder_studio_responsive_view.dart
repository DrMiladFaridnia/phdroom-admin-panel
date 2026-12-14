// Studio entry — desktop creator vs dedicated mobile app shell at 768px.
// Narrow browser width must show the app UI, never a squeezed desktop layout.
// Also dismisses the pushed studio when the shell navigates to another menu.

import 'package:flutter/material.dart';
import 'package:form_builder/form_builder.dart';
import 'package:go_router/go_router.dart';

import 'package:smart_admin_app/app/admin/features/form_builder/pages/form_builder_studio_mobile_view.dart';
import 'package:smart_admin_app/app/admin/features/form_builder/pages/form_builder_studio_view.dart';

class FormBuilderStudioResponsiveView extends StatefulWidget {
  const FormBuilderStudioResponsiveView({
    super.key,
    this.existing,
    required this.onCancel,
    required this.onSave,
  });

  final FormDefinitionData? existing;
  final VoidCallback onCancel;
  final Future<void> Function(FormBuilderStudioResult result) onSave;

  @override
  State<FormBuilderStudioResponsiveView> createState() =>
      _FormBuilderStudioResponsiveViewState();
}

class _FormBuilderStudioResponsiveViewState
    extends State<FormBuilderStudioResponsiveView> {
  GoRouterDelegate? _delegate;
  String? _pathWhenOpened;
  bool _closing = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Studio is pushed as MaterialPageRoute (outside RouteBase.builder), so
    // GoRouterState.of(context) throws and leaves the fullscreenDialog barrier.
    // Prefer GoRouter.maybeOf + router.state, which still works from a pushed route.
    final router = GoRouter.maybeOf(context);
    if (router == null) return;
    final delegate = router.routerDelegate;
    if (!identical(_delegate, delegate)) {
      _delegate?.removeListener(_onRouterChanged);
      _delegate = delegate;
      _pathWhenOpened ??= router.state.uri.path;
      _delegate!.addListener(_onRouterChanged);
    }
  }

  void _onRouterChanged() {
    if (!mounted || _closing || _delegate == null || _pathWhenOpened == null) {
      return;
    }
    final router = GoRouter.maybeOf(context);
    if (router == null) return;
    final path = router.state.uri.path;
    if (path == _pathWhenOpened) return;
    _closing = true;
    // سایدبار مسیر شل را عوض کرده — استودیوی pushشده را ببند.
    final nav = Navigator.of(context);
    if (nav.canPop()) {
      nav.pop();
    } else {
      widget.onCancel();
    }
  }

  @override
  void dispose() {
    _delegate?.removeListener(_onRouterChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // موبایل/تبلت باریک: همیشه UI اپ — هرگز اسکین فشرده‌شدهٔ دسکتاپ
        if (constraints.maxWidth >= 768) {
          return FormBuilderStudioView(
            existing: widget.existing,
            onCancel: widget.onCancel,
            onSave: widget.onSave,
          );
        }
        return FormBuilderStudioMobileView(
          existing: widget.existing,
          onCancel: widget.onCancel,
          onSave: widget.onSave,
        );
      },
    );
  }
}
