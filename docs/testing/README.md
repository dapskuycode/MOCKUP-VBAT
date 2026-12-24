# Strategi Tes VBAT Mobile

Tujuan: setiap perubahan diperiksa otomatis tanpa membangun APK, dan uji di HP hanya dilakukan sebelum rilis atau saat alur penting berubah.

## Tingkat tes

| Tingkat | Isi | Di mana | Kapan |
|---|---|---|---|
| Unit dan widget | `test/*_test.dart`. API diganti fixture (`FixtureAdapter` di `test/auth_session_test.dart`, server palsu di `test/offline_session_test.dart`), file contoh di `test/fixtures`, pemutar video palsu di `test/support`. Tidak memanggil server sungguhan | Lokal dan CI | Setiap push dan pull request |
| Regresi | Seluruh suite di atas, termasuk `test/regression_flow_test.dart` dan tes alur bayar, akses, offline. Peta di bawah menunjukkan tes mana menjaga alur mana | CI job `test` | Setiap push dan pull request |
| Golden (visual) | `test/visual/*_test.dart` membandingkan gambar di `test/visual/goldens`. Gambar dibuat di **Windows**; Linux merender teks sedikit berbeda | CI (runner Windows) dan lokal Windows | Setiap push. Perbarui gambar hanya bila tampilan memang sengaja diubah: `flutter test test/visual/sponsor_badge_visual_test.dart --update-goldens` |
| Analisis statis | `flutter analyze --no-fatal-infos` | CI job `test` | Setiap push dan pull request |
| Skrip rilis | `tool/build_release_test.ps1` memeriksa penolakan `tool/build_release.ps1` tanpa membangun | CI job `test` | Setiap push dan pull request |
| Build APK | `flutter build apk` debug dan rilis (kunci sekali pakai) | CI job `build-android` | Hanya bila diminta (lihat di bawah) |
| UAT | Kasus manual di HP Android fisik terhadap staging: [uat-mobile.md](uat-mobile.md) (`UAT-MOB-xx`). Sisi admin dan server: `VBAT-WEBSITE/docs/testing/uat-web.md` (`UAT-WEB-01`..`34`, `UAT-SYS-01`..`24`) | HP penguji | Sebelum rilis, dan untuk baris peta yang alurnya berubah |

## Apa yang berjalan kapan

| Kejadian | Job `test` | Job `build-android` |
|---|:-:|:-:|
| Push ke branch mana pun | ✅ | - |
| Pull request | ✅ | - |
| Actions, tests, Run workflow (manual) | ✅ | ✅ |
| Push tag `v*` (mis. `v1.0.0`) | ✅ | ✅ |

### Menjalankan build APK secara manual

1. GitHub, tab **Actions**, pilih workflow **tests**.
2. Tekan **Run workflow**, pilih branch, tekan **Run workflow**.

Atau buat tag rilis: `git tag v1.0.1` lalu `git push origin v1.0.1`.

Job ini hanya membuktikan APK debug dan rilis bisa dikompilasi (termasuk R8 dan obfuscation). APK-nya **tidak diunggah** dan memakai alamat palsu. APK untuk HP penguji dibuat dengan `tool/build_release.ps1` dan alamat staging.

## Menjalankan tes secara lokal

Mesin pengembang RAM-nya kecil, jadi jalankan per berkas atau per kelompok sekitar 10 berkas, bukan seluruh folder sekaligus.

Git Bash:

```bash
flutter analyze --no-fatal-infos
ls test/*_test.dart test/visual/*_test.dart | xargs -n 10 flutter test
git restore -- docs/lms/screenshots
```

PowerShell:

```powershell
flutter analyze --no-fatal-infos
$files = @(Get-ChildItem test\*_test.dart, test\visual\*_test.dart | ForEach-Object FullName)
for ($i = 0; $i -lt $files.Count; $i += 10) { flutter test $files[$i..([Math]::Min($i + 9, $files.Count - 1))] }
git restore -- docs/lms/screenshots
```

Satu berkas: `flutter test test/payment_flow_test.dart`. Satu tes: tambah `--plain-name "bagian nama tes"`.

`test/quiz_test.dart`, `test/results_test.dart`, dan `test/student_courses_test.dart` menulis ulang gambar di `docs/lms/screenshots/`. Kembalikan dengan `git restore -- docs/lms/screenshots` dan jangan ikut di-commit.

Analisis statis saat ini menyisakan 4 info yang diketahui di `analytics_tracker.dart`; selain itu harus 0.

## Aturan menambah tes

- Bug yang diperbaiki mendapat tes yang gagal sebelum perbaikan.
- Alur uang, akses, lisensi offline, dan keamanan wajib punya tes jalur gagal, bukan hanya jalur sukses.
- Pakai fixture yang ada; jangan memanggil staging dari tes.
- Bila alur di peta berubah, perbarui baris peta dan kasus UAT-nya.

## Peta regresi

Alur penting, tes otomatis yang menjaganya, dan kasus UAT di HP.

| Alur | Tes otomatis | UAT |
|---|---|---|
| Onboarding, mulai aplikasi, splash tidak tertahan server | `app_boot_test.dart`, `widget_test.dart` | UAT-MOB-01 |
| Daftar akun (sukses, email terpakai, dibatasi 429, profil gagal dimuat) | `auth_session_test.dart`, `no_raw_errors_test.dart` | UAT-MOB-02 |
| Masuk email/sandi, lupa sandi + kode | `auth_session_test.dart`, `app_boot_test.dart` (kembali ke checkout) | UAT-MOB-03, UAT-MOB-05 |
| Masuk Google (batal, 409, 429, tanpa Play Services) | `google_login_test.dart` | UAT-MOB-04 |
| Keluar (online dan tanpa sinyal) | `logout_offline_test.dart`, `auth_session_test.dart`, `offline_persistence_test.dart` | UAT-MOB-06 |
| 401 dan sesi kedaluwarsa (satu halaman masuk, token lama tidak mengakhiri sesi baru) | `app_boot_test.dart`, `auth_session_test.dart`, `quiz_test.dart`, `reading_test.dart`, `playback_test.dart` | UAT-MOB-07 |
| Pemulihan sesi tanpa sinyal, kembali online | `resume_refresh_test.dart`, `offline_persistence_test.dart`, `offline_session_test.dart` | UAT-MOB-08 |
| Gerbang versi minimum | `app_boot_test.dart` (grup minimum version) | UAT-MOB-09 |
| Beranda, banner, popup, preview 10 detik | `home_feed_contract_test.dart`, `video_preview_pool_test.dart`, `video_preview_widget_test.dart`, `ebook_info_test.dart` (popup info) | UAT-MOB-12 |
| Katalog, cari, kelas gratis | `global_search_page_test.dart`, `learning_search_page_test.dart`, `free_course_page_test.dart`, `phase4_catalog_help_test.dart`, `student_courses_test.dart` | UAT-MOB-13 |
| Checkout (tamu, nama, pembayaran mati, paket sudah dimiliki) | `payment_flow_test.dart` (grup checkout, one open order), `pricelist_page_test.dart` | UAT-MOB-17, UAT-MOB-23, UAT-MOB-24 |
| Polling status bayar sampai akses terbuka (VA = `all`, QRIS) | `payment_flow_test.dart` (grup payment status), `resume_refresh_test.dart` (lunas di tempat lain), `membership_status_test.dart` | UAT-MOB-18, UAT-MOB-19 |
| Pending, lanjutkan Snap, ganti metode | `payment_flow_test.dart`, `transaction_history_page_test.dart` | UAT-MOB-20 |
| Bayar kedaluwarsa, dibatalkan, gagal, refund (tanpa akses) | `payment_flow_test.dart` (`a payment that turns ... while polling opens nothing`, `a ... payment reads`) | UAT-MOB-21, UAT-MOB-22 |
| Perpanjangan alumni, akses berakhir | `subscription_page_test.dart`, `auth_session_test.dart` (premium berakhir sendiri), `lms_access_test.dart`, `student_courses_test.dart` | UAT-MOB-25, UAT-MOB-26 |
| Riwayat transaksi | `transaction_history_page_test.dart` | UAT-MOB-27 |
| Video (tanpa lompat, 95%, resume) | `playback_test.dart`, `tablet_layouts_test.dart` (tampilan) | UAT-MOB-28 |
| Materi teks | `material_text_page_test.dart` | UAT-MOB-29 |
| Kuis | `quiz_test.dart` | UAT-MOB-30 |
| Tugas dan penilaian | `assignment_test.dart` | UAT-MOB-31 |
| Progres dan kelulusan | `course_completed_page_test.dart`, `results_test.dart`, `new_user_learning_test.dart`, `phase2_integration_test.dart` | UAT-MOB-32 |
| Sertifikat dan verifikasi (QR, nomor, dicabut, kedaluwarsa) | `certificate_verification_page_test.dart`, `certificate_routes_test.dart`, `results_test.dart` | UAT-MOB-32, UAT-MOB-33 |
| Hardware Solution (100% + premium; 100% tanpa premium tetap terkunci) | `hardware_solution_page_test.dart`, `regression_flow_test.dart` (TC-NOTIF-02), `tablet_layouts_test.dart` | UAT-MOB-34, UAT-MOB-35, UAT-MOB-36 |
| KTA dan keanggotaan | `membership_status_test.dart`, `certificate_verification_page_test.dart` (grup membership QR), `app_config_store_test.dart` (tautan KTA) | UAT-MOB-37 |
| Notifikasi, kotak masuk, rute tap | `notification_routing_test.dart`, `inbox_pages_test.dart`, `batch11_offline_notifications_test.dart` (T11-04), `push_registration_test.dart`, `app_boot_test.dart` | UAT-MOB-40, UAT-MOB-41 |
| Streak dan badge | `phase2_integration_test.dart`, `account_leftovers_test.dart`, `sample_data_test.dart` | UAT-MOB-38 |
| Offline: unduh, buka, enkripsi, jam mundur, kuota, perangkat ketiga | `offline_persistence_test.dart`, `batch11_offline_notifications_test.dart`, `ebook_save_offline_test.dart`, `offline_downloads_page_test.dart`, `regression_flow_test.dart` | UAT-MOB-42, UAT-MOB-44, UAT-MOB-45 |
| Offline: lisensi dicabut server, rekonsiliasi, ganti akun | `offline_session_test.dart` (`a license the server revoked stops opening...`), `offline_persistence_test.dart`, `device_id_test.dart` | UAT-MOB-43, UAT-MOB-46 |
| Layar aman (anti-screenshot) | `secure_screen_test.dart` | UAT-MOB-47 |
| Wishlist | `wishlist_helper_test.dart`, `regression_flow_test.dart` (TC-BKM-01), `analytics_tracker_test.dart` | UAT-MOB-14 |
| E-book dan Pusat Informasi | `ebook_info_test.dart`, `reading_test.dart` | UAT-MOB-15 |
| Form konter alumni dan direktori | `alumni_shop_form_test.dart`, `phase3_features_test.dart` | UAT-MOB-16 |
| Toko resmi, belanja, brand, mitra | `official_store_page_test.dart`, `shop_live_data_test.dart`, `sponsor_tier_badge_test.dart`, `visual/sponsor_badge_visual_test.dart` | UAT-MOB-15 |
| Foto profil | `avatar_upload_test.dart` | UAT-MOB-10 |
| Hapus akun (sandi dan Google) | `google_login_test.dart` (grup delete account), `phase3_features_test.dart` | UAT-MOB-11 |
| Nomor VIP Pak Tomi, konfigurasi server | `app_config_store_test.dart`, `app_config_test.dart` | UAT-MOB-39 |
| Tanpa sinyal, tanpa data palsu, tanpa pesan mentah | `no_raw_errors_test.dart`, `sample_data_test.dart`, `safe_link_test.dart`, `media_url_test.dart` | UAT-MOB-48 |
| Rilis dan CI (APK hanya manual atau tag) | `release_guard_test.dart`, `tool/build_release_test.ps1` | - |
| Tampilan tablet, gelap, teks 200% | `tablet_layouts_test.dart`, `sirkuit_icons_dark_test.dart` | - |
