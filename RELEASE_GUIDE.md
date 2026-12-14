# راهنمای انتشار جانا (نسخهٔ ۱.۰.۳+)

این فایل قرارداد **ورژن‌بندی، نام فایل دانلود، اسپلش ویدیو، و آپلود روی سرور** است.

## آدرس‌های ثابت سرور

| مورد | آدرس |
|------|------|
| APK | `http://95.38.160.30/media/app_assets/hatef.apk` |
| اسپلش ویدیو | `http://95.38.160.30/media/app_assets/splash.mp4` |
| متادیتای نسخه | `http://95.38.160.30/media/app_assets/version.json` |
| وب فلاتر | `/var/www/smart_admin/flutter_web` |
| سایت HTML جانا | `/var/www/hatefWeb3` یا deploy از `smart_admin/website/hatef` |

نام فایل دانلود روی گوشی باید **`hatef.apk`** باشد (نه `app-release.apk`).

## نام نمایشی اپ روی گوشی

- زبان فارسی سیستم → **جانا** (`values-fa/strings.xml`)
- سایر زبان‌ها → **hatef** (`values/strings.xml`)
- در `AndroidManifest`: `android:label="@string/app_name"`

## ورژن‌بندی

در `pages/pubspec.yaml`:

```yaml
version: 1.0.3+18
```

- عدد قبل از `+` = `version_name` (نمایشی، مثل `1.0.3`)
- عدد بعد از `+` = `version_code` (باید در هر انتشار اندروید **بزرگ‌تر** شود)

هم‌زمان در `pages/release/version.json` همان اعداد را بگذارید و `apk_url` را `hatef.apk` نگه دارید.

## اسپلش ویدیو

- فایل مرجع محلی: `pages/release/splash.mp4` (از ویدیوی کاربر کپی می‌شود)
- روی سرور: `media/app_assets/splash.mp4` — **داخل APK باندل نشود** تا حجم کم بماند
- **وب:** ویدیو در `web/index.html` هنگام دانلود فلاتر پخش می‌شود؛ با اولین فریم آمادهٔ فلاتر (حتی وسط ویدیو) قطع و حذف می‌شود
- **اپ نصبی:** `HatefBootGate` ویدیو را از سرور پخش می‌کند؛ بعد از پایان (یا تایم‌اوت ایمنی) وارد اپ می‌شود؛ بدون اینترنت → «تلاش مجدد» + شمارهٔ نسخه پایین صفحه

## بیلد

```bash
cd pages

# وب (build_id را با version.json یکی کنید)
flutter build web --release --base-href /app/ --dart-define=WEB_BUILD_ID=20261115h

# اندروید arm64 (حجم کمتر)
flutter build apk --release --target-platform android-arm64
```

خروجی Gradle همچنان `app-release.apk` است؛ قبل از آپلود **تغییر نام** دهید:

```bash
copy build\app\outputs\flutter-apk\app-release.apk build\app\outputs\flutter-apk\hatef.apk
```

سپس `apk_size_bytes` در `version.json` را با حجم واقعی فایل به‌روز کنید.

## آپلود (SCP روی پورت ۲۲۲۲)

```bash
# ویدیو
scp -P 2222 -i ~/.ssh/ar-bahar-neko-privatekey.pem pages/release/splash.mp4 root@95.38.160.30:/var/www/smart_admin/media/app_assets/splash.mp4

# APK + version
scp -P 2222 -i ~/.ssh/ar-bahar-neko-privatekey.pem build/app/outputs/flutter-apk/hatef.apk root@95.38.160.30:/var/www/smart_admin/media/app_assets/hatef.apk
scp -P 2222 -i ~/.ssh/ar-bahar-neko-privatekey.pem pages/release/version.json root@95.38.160.30:/var/www/smart_admin/media/app_assets/version.json

# وب فلاتر (محتویات build/web)
# سایت HTML hatefWeb3 در صورت تغییر لینک دانلود
```

روی سرور مالکیت:

```bash
chown www-data:www-data /var/www/smart_admin/media/app_assets/hatef.apk \
  /var/www/smart_admin/media/app_assets/splash.mp4 \
  /var/www/smart_admin/media/app_assets/version.json
```

اختیاری: برای لینک‌های قدیمی، symlink بگذارید:

```bash
ln -sf hatef.apk /var/www/smart_admin/media/app_assets/app-release.apk
```

## حالت‌های آپدیت (`version.json` → `mode`)

| mode | رفتار |
|------|--------|
| `link` | فقط لینک در پروفایل |
| `soft` | دیالوگ اختیاری |
| `auto` | شروع خودکار دانلود/نوسازی |
| `force` | اجباری تا آپدیت |

جزئیات بیشتر: `APP_UPDATE.md`.

## چک‌لیست انتشار

- [ ] `pubspec` و `version.json` هم‌خوان (`version_code` / `version_name` / `WEB_BUILD_ID`)
- [ ] فایل روی سرور نامش `hatef.apk` است
- [ ] لینک‌های hatefWeb3 و لاگین به `hatef.apk` اشاره می‌کنند
- [ ] `splash.mp4` روی سرور در دسترس است
- [ ] نام لانچر: فارسی=جانا / انگلیسی=hatef
- [ ] لینک استوری: باکس primary + متن سفید
