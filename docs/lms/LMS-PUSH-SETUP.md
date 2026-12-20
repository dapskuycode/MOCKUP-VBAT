# Menyalakan push notification di aplikasi

Push mati secara bawaan. Tanpa nilai di bawah, aplikasi tetap jalan dan tombol "Aktifkan" memberi tahu bahwa push belum bisa diaktifkan.

1. Di Firebase Console, buat atau pilih proyek VBAT, lalu daftarkan aplikasi Android `id.nawa.vbat.vbat_ponsel`.
2. Salin nilainya dari **Project settings > General** ke berkas `firebase.env.json` (jangan di-commit):

```json
{
  "FIREBASE_PUSH_ENABLED": "true",
  "FIREBASE_PROJECT_ID": "project_id",
  "FIREBASE_API_KEY": "api_key",
  "FIREBASE_APP_ID": "mobilesdk_app_id",
  "FIREBASE_MESSAGING_SENDER_ID": "project_number"
}
```

3. Build: `flutter build apk --dart-define-from-file=firebase.env.json --dart-define=API_BASE_URL=https://...`
4. `FIREBASE_PROJECT_ID` harus sama dengan `LMS_FCM_PROJECT_ID` di server. Cek server dengan `php artisan lms:ops-status`.

iOS juga butuh `FIREBASE_IOS_BUNDLE_ID`, `FIREBASE_APP_ID` milik aplikasi iOS, kunci APNs di Firebase, dan capability Push Notifications di Xcode. Bagian iOS belum pernah diuji.
