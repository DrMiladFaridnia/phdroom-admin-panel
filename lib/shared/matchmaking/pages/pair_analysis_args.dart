// lib/app/pages/matchmaking/pair_analysis_args.dart
//
// آرگومان‌های داشبورد تحلیل دو نفره (pair-analysis) که بدون قرار گرفتن
// در URL از طریق `extra` به مسیر منتقل می‌شوند.

class PairAnalysisArgs {
  const PairAnalysisArgs({
    required this.customerAId,
    required this.customerBId,
  });

  final int customerAId;
  final int customerBId;
}
