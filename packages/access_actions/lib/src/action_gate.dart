import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'providers.dart';

class ActionGate extends ConsumerWidget {
  const ActionGate({
    super.key,
    required this.code,
    required this.child,
    this.fallback = const SizedBox.shrink(),
  });

  final String code;
  final Widget child;
  final Widget fallback;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ok = ref.watch(canProvider(code));
    return ok ? child : fallback;
  }
}
