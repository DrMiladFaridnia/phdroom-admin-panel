import "package:flutter/widgets.dart";

import "../../../l10n/ai_gateway_strings.dart";

/// Unstyled draft banner for host pages (R-STY: no theme / kit dependency).
///
/// Shows the mandatory «پیش‌نویس» label and optional body. Host supplies layout.
class DraftBanner extends StatelessWidget {
  const DraftBanner({
    super.key,
    required this.body,
    this.onGenerate,
    this.onApprove,
    this.loading = false,
    this.showApprove = false,
  });

  final String body;
  final VoidCallback? onGenerate;
  final VoidCallback? onApprove;
  final bool loading;
  final bool showApprove;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(AiGatewayStrings.draftLabel),
        if (body.isNotEmpty) Text(body),
        if (onGenerate != null)
          GestureDetector(
            onTap: loading ? null : onGenerate,
            child: Text(
              loading
                  ? AiGatewayStrings.draftWorking
                  : AiGatewayStrings.smartDraftAction,
            ),
          ),
        if (showApprove && onApprove != null)
          GestureDetector(
            onTap: loading ? null : onApprove,
            child: const Text(AiGatewayStrings.approve),
          ),
      ],
    );
  }
}
