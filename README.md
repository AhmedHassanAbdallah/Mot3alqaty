# متعلقاتي 🎒

تطبيق موبايل (Android / iPhone) لتسجيل المتعلقات الشخصية اللي بتدخل بيها من بوابة الشغل:

- **تسجيل دخول متعلقات**: اسم الحاجة + العدد + ملاحظات، وبيتسجل تاريخ ووقت الدخول (تقدر تغيّره).
- **خروج**: زرار "خروج" جنب كل حاجة (أو "خروج الكل")، فتتشال من القايمة وتتنقل لـ **سجل المتعلقات** بتاريخ الدخول والخروج والمدة اللي فضلتها جوه.
- **السجل**: متقسم حسب يوم الخروج، فيه بحث، وتقدر "تدخّل الحاجة تاني النهارده" بضغطة.
- **اقتراحات سريعة**: الحاجات اللي بتسجلها كل يوم بتظهر كاختيارات جاهزة.
- **تسجيل دخول بحساب جوجل** + **نسخ احتياطي تلقائي على Google Drive** بعد كل تغيير، واسترجاع النسخة لو غيرت الموبايل أو مسحت التطبيق.
  النسخة بتتحفظ في ملف `Mot3alqaty_backup.json` على الدرايف بتاعك.

البيانات بتتحفظ على الموبايل نفسه، فالتطبيق بيشتغل من غير نت، والنسخ الاحتياطي بيحصل لما النت يرجع وتعمل أي تغيير أو تضغط "انسخ دلوقتي".

---

## إزاي تحمّل التطبيق

كل مرة الكود يتحدث على GitHub، بيتبني ملف APK أوتوماتيك:

1. افتح صفحة **Releases** في الريبو ده.
2. حمّل `Mot3alqaty.apk` من آخر نسخة.
3. افتحه على الموبايل ووافق على "التثبيت من مصادر غير معروفة".

---

## إعداد تسجيل الدخول بجوجل والدرايف (مرة واحدة بس)

جوجل لازم تعرف التطبيق عشان تسمحله بتسجيل الدخول والوصول للدرايف.

### 1) سر التوقيع في GitHub
مفتاح توقيع التطبيق محفوظ **متشفر** في `android/app/release.jks.enc`.
ضيف كلمة السر بتاعته كـ Secret:

**Settings → Secrets and variables → Actions → New repository secret**
- Name: `ANDROID_KEYSTORE_PASSWORD`
- Secret: (كلمة السر اللي اتبعتتلك)

### 2) مشروع على Google Cloud
1. ادخل على https://console.cloud.google.com واعمل مشروع جديد (مثلاً `Mot3alqaty`).
2. **APIs & Services → Library** ← دوّر على **Google Drive API** ← **Enable**.
3. **Google Auth Platform → Branding** (أو OAuth consent screen):
   اسم التطبيق `متعلقاتي` + إيميلك. النوع **External**.
4. **Audience**: اضغط **Publish app** (الصلاحية المستخدمة `drive.file` مش محتاجة مراجعة من جوجل).
   أو سيبه Testing وضيف إيميلك في **Test users**.
5. **Clients → Create client → Android**:
   - Package name: `com.mot3alqaty.mot3alqaty`
   - SHA-1:
     ```
     A7:DF:C3:62:30:5D:BB:CA:D4:82:00:AB:CC:1C:6D:2B:8F:40:DA:DA
     ```
6. **Clients → Create client → Web application** (أي اسم) ← انسخ الـ **Client ID**
   (شكله `xxxxxxxx.apps.googleusercontent.com`).

### 3) حط الـ Web Client ID
**Settings → Secrets and variables → Actions → Variables → New repository variable**
- Name: `GOOGLE_WEB_CLIENT_ID`
- Value: الـ Client ID اللي نسخته

(أو اكتبه في `lib/config.dart` في المتغير `_hardcoded`.)

### 4) ابني من جديد
**Actions → بناء تطبيق متعلقاتي (APK) → Run workflow**، وبعد ما يخلص حمّل الـ APK من **Releases**.

---

## للمطورين

```bash
flutter pub get
flutter test
flutter run --dart-define=GOOGLE_WEB_CLIENT_ID=xxxx.apps.googleusercontent.com
```

| الملف | الوظيفة |
|---|---|
| `lib/models/item.dart` | شكل البيانات (اسم، عدد، ملاحظات، وقت دخول، وقت خروج) |
| `lib/services/items_store.dart` | الحفظ على الموبايل + الدخول/الخروج/السجل |
| `lib/services/account_service.dart` | تسجيل الدخول بجوجل + النسخ الاحتياطي والاسترجاع من Drive |
| `lib/screens/` | الشاشات: الدخول، الرئيسية (معايا جوه + السجل)، الإضافة، الإعدادات |
| `.github/workflows/build-apk.yml` | بناء الـ APK ونشره في Releases |

للتوقيع محلياً: اعمل `android/key.properties` فيه `storeFile`, `storePassword`, `keyAlias`, `keyPassword` (الملف ده متجاهل في git).

على iPhone: محتاج عميل OAuth من نوع iOS وتضيف `GIDClientID` والـ URL scheme في `ios/Runner/Info.plist` (شوف توثيق `google_sign_in_ios`).
