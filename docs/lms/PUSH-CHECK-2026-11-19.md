# Pemeriksaan publikasi perbaikan Shop dan navigasi autentikasi

19 November 2026. Pengguna meminta seluruh perubahan repo di-commit/push ke `progress-lms`. Web dan mobile di-fetch sebelum publikasi, keduanya ahead/behind 0/0. Web tidak memiliki perubahan baru.

Cakupan mobile: perbaikan overflow Shop, kartu produk bersama Shop/Best Deal, pencegahan penumpukan login setelah logout, tes regresi, laporan implementasi dan dua lockfile SwiftPM Xcode. Lockfile hanya memuat URL/versi/revisi dependensi publik; konfigurasi rahasia tidak disertakan.

- Tes gabungan sebelum push: `flutter test test/auth_navigation_test.dart test/auth_session_test.dart test/shop_card_layout_test.dart --reporter expanded` — **32 tes lulus**.
- Analyzer file UI Shop/Best Deal, navigasi utama, profil tamu dan tes terkait sudah lulus pada pemeriksaan perbaikan masing-masing.
- Build iOS debug tanpa signing berhasil pada pemeriksaan UI Shop. Tidak mengklaim instalasi/UAT perangkat atau pengiriman FCM nyata sudah lulus.
- Suite penuh sebelumnya memiliki dua kegagalan golden badge sponsor; gambar acuan tidak diganti untuk menutupi kegagalan tersebut. Tes gabungan di atas tidak mencakup golden itu.

Tidak melakukan merge, deploy atau migrasi database utama. Push harus dikonfirmasi dari remote; laporan ini mencatat cakupan dan hasil pemeriksaan sebelum pengiriman.
