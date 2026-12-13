# هالة (Hala)

متابعة الدورة الشهرية والصحة النسائية.

## التشغيل
```bash
flutter create --platforms=android,ios --org com.aliahmed --project-name hala .
rm -f test/widget_test.dart
flutter pub get
flutter test
flutter run
```
أو ارفعي المشروع على GitHub، و Actions هيبني APK وينزل في Artifacts باسم `hala-apk`.
(الـ APK موقّع بمفتاح debug: للتجربة فقط وليس للنشر.)

## Supabase (الحساب والنسخ الاحتياطي)
المشروع: `hala` (`nfwkucodztiatjncyyil`، فرانكفورت). الرابط والمفتاح العام مضمّنان في `lib/data/cloud.dart`،
والجداول وقواعد الأمان من `supabase/schema.sql` مطبّقة عليه.
**لا تضع مفتاح `service_role` أو `secret` في الكود أبدًا.**

- للتجربة: أوقف Confirm email من Authentication > Sign In / Providers > Email، وأعده قبل النشر مع Custom SMTP.
- "نسيت كلمة المرور": فعّل Custom SMTP، وأضف `{{ .Token }}` في قالب Reset Password،
  ثم أضف متغير GitHub Actions باسم `RESET_ENABLED` بقيمة `true`.
- تحذير Security Advisor عن `delete_my_account` مقصود: الدالة تحذف حساب من يستدعيها فقط.

## البنية
| المسار | المحتوى |
|---|---|
| lib/logic/cycle_engine.dart | الحسابات والتوقعات |
| lib/data | النماذج والتخزين المشفر |
| lib/screens | الشاشات |
| lib/core | الثيمات والنصوص (عربي/إنجليزي) |
| test | اختبارات الحسابات والحفظ |

## البيانات
JSON واحد مشفر على الجهاز: `profile` ، `periods[]` ، `logs{تاريخ: تسجيل}`.
الحساب اختياري، والنسخة الاحتياطية تُشفَّر على الموبايل قبل الرفع.

## قواعد الحساب
- لا يوجد افتراض 28 يوم. بدون دورتين أو طول أدخلته المستخدمة لا يوجد توقع.
- المتوسط من آخر 6 دورات، مع تجاهل الفواصل خارج 15–90 يوم.
- التبويض = الموعد المتوقع ناقص 14 يوم (تقدير)، ويختفي لو التباين أكبر من 7 أيام.

## اسألي هالة
مساعد مجاني يعمل دون إنترنت (`lib/logic/local_assistant.dart`): كلمات مفتاحية تقود إلى مقالات الموسوعة،
وأسئلة عن السجل، وتنبيه للعلامات الخطيرة. ليس نموذج ذكاء اصطناعي.
دالة `supabase/functions/assistant` (Claude API، مدفوعة) موجودة للمستقبل والتطبيق لا يستدعيها حاليًا.

## لوحة التحكم
`admin/index.html` صفحة ثابتة (GitHub Pages أو أي استضافة). لتعيين مسؤول بعد إنشاء حسابه من التطبيق، في SQL Editor:
```sql
insert into public.admins select id from auth.users where email = 'you@example.com';
```

## النشر على المتاجر
1. مفتاح توقيع: `keytool -genkey -v -keystore upload.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload`
   واربطه في `android/app/build.gradle.kts` و `key.properties` (لا ترفعهما على GitHub)، ثم `flutter build appbundle`.
2. iPhone: يحتاج جهاز Mac أو خدمة بناء، وحساب Apple Developer.
3. Play Console: نموذج Data safety، وإقرار التطبيقات الصحية، ورابط سياسة خصوصية، ورابط لحذف الحساب.
4. فعّل Confirm email و Custom SMTP.

## غير منفذ
- أداة الشاشة الرئيسية (Widget): تحتاج كود Android و iOS أصلي.
- فيديوهات تعليمية، وأشكال أيقونات بديلة.
- إدارة الترجمات والثيمات من لوحة التحكم (موجودة داخل الكود).
- رصد الأعطال التلقائي (البلاغات اليدوية فقط).

## مراجعة قبل النشر
نصوص النصائح والتنبيهات وسياسة الخصوصية مسودة وتحتاج مراجعة مختص.

الخط: Tajawal برخصة OFL.
