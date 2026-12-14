// lib/app/core/utils/wallet_labels.dart
// نقشه فارسی برچسب‌های کیف‌پول — تنها منبع حقیقت برای type/category/status.
// کلیدها دقیقاً enum‌های بک‌اند (wallet/enums.py) هستند؛ مقدار ناشناخته
// عیناً نمایش داده می‌شود (مقدار خیالی نساز).

const Map<String, String> walletTypeLabels = {
  'CREDIT': 'واریز',
  'DEBIT': 'برداشت',
  'HOLD': 'مسدودسازی',
  'RELEASE': 'آزادسازی',
};

const Map<String, String> walletCategoryLabels = {
  'TOPUP': 'شارژ کیف پول',
  'PURCHASE': 'خرید',
  'REFUND': 'بازپرداخت',
  'CASHBACK': 'بازگشت نقدی',
  'CAMPAIGN_REWARD': 'پاداش کمپین',
  'LUCKY_WHEEL_REWARD': 'پاداش گردونه',
  'REWARD_CLAWBACK': 'پس‌گرفتن جایزه',
  'CAMPAIGN_BUDGET': 'بلوک بودجهٔ کمپین',
  'BONUS': 'پاداش',
  'ADMIN_ADJUSTMENT': 'تعدیل دستی',
};

const Map<String, String> walletTxStatusLabels = {
  'PENDING': 'در انتظار',
  'COMPLETED': 'تکمیل‌شده',
  'FAILED': 'ناموفق',
  'REVERSED': 'بازگشت‌خورده',
};

const Map<String, String> walletStatusLabels = {
  'ACTIVE': 'فعال',
  'BLOCKED': 'مسدود',
  'CLOSED': 'بسته',
};

String walletTypeLabel(String v) => walletTypeLabels[v] ?? v;

String walletCategoryLabel(String v) => walletCategoryLabels[v] ?? v;

String walletTxStatusLabel(String v) => walletTxStatusLabels[v] ?? v;

String walletStatusLabel(String v) => walletStatusLabels[v] ?? v;
