# راهنمای استقرار اَسِت‌ها روی سرور

## خلاصه تغییرات

داخل APK دیگر این پوشه‌ها باندل **نمی‌شوند** و از سرور خونده می‌شوند:

| پوشه | حجم |
|---|---|
| `assets/images/poster/` | 46 MB |
| `assets/images/menu_icons/` | 11.6 MB |
| `assets/images/static_images/ai_generated/` | 37.8 MB |
| `assets/images/static_images/background_images/` | 37.1 MB |
| `assets/images/static_images/product_images/` | 9 MB |
| `assets/images/static_images/placeholder_images/` | 7 MB |
| `assets/images/static_images/avatars/` | 3.5 MB |
| `assets/images/widget_images/authentication_images/` | 21.5 MB |
| `assets/images/gender_image/` | 3.7 MB |
| `assets/images/hatef_home/` | 1.9 MB |
| `assets/images/news_admin/` | 0.6 MB |
| **مجموع** | **~180 MB** |

مسیر استیجینگ محلی: `pages/_server_assets/images/…`

کد Flutter با `SmartImage.asset('assets/images/…')` تصمیم می‌گیرد که فایل
محلی است (تصاویر ریز UI) یا باید از سرور خونده شود. URL پایه از
`AppConfig.serverAssetBase` می‌آید که به‌صورت پیش‌فرض:

```
http://95.38.160.30/media/app_assets
```

API پیش‌فرض هم همان سرور است (`http://95.38.160.30`). اگر API را به LAN بدهید،
تصاویر همچنان از `SERVER_ASSET_BASE` سرور عملیاتی لود می‌شوند.

## گام ۱ — آپلود فایل‌ها روی سرور

از داخل پوشه‌ی `pages/` (روی همین لپ‌تاپ، توی یک PowerShell معمولی):

```powershell
powershell -ExecutionPolicy Bypass -File .\deploy_assets.ps1
```

خروجی باید `READY_REMOTE` و `DONE` بدهد.

اگر scp خطای permission داد، یک‌بار دستی بزن:

```powershell
ssh -i $env:USERPROFILE\.ssh\hatef-privateKey.pem ubuntu@94.183.176.85
sudo mkdir -p /var/www/app_assets
sudo chown -R ubuntu:www-data /var/www/app_assets
```

سپس `deploy_assets.ps1` را دوباره اجرا کن.

## گام ۲ — کانفیگ nginx

اسکریپت فایل `deploy\nginx_app_assets.conf` را به
`/etc/nginx/snippets/app_assets.conf` کپی می‌کند. حالا باید دستی آن را
در `server { … }` بلوکِ فعال include کنی:

```bash
ssh -i $env:USERPROFILE\.ssh\hatef-privateKey.pem ubuntu@94.183.176.85

# پیدا کردن کانفیگ فعال
sudo ls /etc/nginx/sites-enabled/

# مثال — اگر پیش‌فرض باشد:
sudo nano /etc/nginx/sites-available/default
```

داخل `server { … }` اضافه کن:

```nginx
include snippets/app_assets.conf;
```

اعمال:

```bash
sudo nginx -t && sudo systemctl reload nginx
```

## گام ۳ — تست

```powershell
curl -I http://94.183.176.85/app_assets/images/menu_icons/
```

باید `200 OK` برگرداند (نه `404`).

اگر خطای `404 Not Found` گرفتی:
- مسیر alias چک شود: `/var/www/app_assets/images/menu_icons/` وجود داشته باشد
- permission ها: `ls -la /var/www/app_assets/images/menu_icons/` — world-readable باشد
- SELinux/AppArmor مانع نشده باشد (روی اوبونتو معمولاً نه)

## گام ۴ — بیلد APK

```powershell
cd c:\Users\ACER\Documents\smart_admin\admin_app
flutter clean
flutter pub get
flutter build apk --release --target-platform android-arm64 --obfuscate --split-debug-info=build/debug-info
# پیش‌فرض AppConfig همان سرور است؛ در صورت نیاز:
#   --dart-define=API_BASE_URL=http://95.38.160.30
#   --dart-define=SERVER_ASSET_BASE=http://95.38.160.30/media/app_assets
```

خروجی: `build\app\outputs\flutter-apk\app-release.apk` (arm64، حدود ۱۸ MB)

## عیب‌یابی

**عکسی نمایش داده نمی‌شود:**
1. مرورگر را باز کن و URL را مستقیم تست کن:
   `http://95.38.160.30/media/app_assets/images/hatef_home/slide1.jpg`
2. `flutter logs` را باز کن و ببین URL کامل درخواستی چیست.
3. اگر ۴۰۴ بود: `powershell -File .\deploy_assets.ps1` (نیاز به SSH سالم)
3. `pubspec.yaml` — اگر asset declaration برای آن folder هنوز هست و فایل روی
   سرور نیست، ممکن است مسیر بک‌اند عوض شده باشد.

**فقط offline APK اجرا نمی‌شود (عکس‌ها سفید):**
انتظار می‌رود — این behavior جدید است. برای حالت offline، یا `CachedNetworkImage` را
به `placeHolderWidget` مجهز کن، یا فایل‌های کوچک‌تر را باندل نگه دار (که الان همین کار کرده‌ایم).

**برگرداندن به حالت قبل:**
```powershell
# از staging به asset برگردان
Copy-Item -Recurse -Force _server_assets\images\* assets\images\
git checkout -- pubspec.yaml lib
```
سپس APK دوباره 246 MB می‌شود.
