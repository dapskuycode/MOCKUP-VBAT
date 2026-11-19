# Login berulang setelah logout

19 November 2026. Catatan implementasi perbaikan navigasi. Perubahan disertakan dalam publikasi branch `progress-lms`; pemeriksaan sebelum push ada di `PUSH-CHECK-2026-11-19.md`. Konfirmasi pengiriman menggunakan status remote Git, bukan laporan tes ini.

## Penyebab

`MainScaffold` dan `GuestProfilePage` sama-sama menjadwalkan `context.push('/login')` dari `build` ketika sesi tidak aktif. Sesudah logout pada tab Akun, keduanya aktif. Halaman di bawah route login tetap hidup dan membaca MediaQuery; perubahan ukuran/inset keyboard dapat membangunnya kembali lalu menambahkan login berulang. Dugaan awal gangguan render iOS belum menjelaskan sumber navigasi ini.

## Perubahan

- Builder tab Akun hanya memilih profil pengguna/tamu; profil tamu tidak membuka route dari build.
- Logout pada tab Akun ditangani listener perubahan sesi yang dipasang/dilepas bersama MainScaffold, bukan setiap rebuild.
- Pembukaan login dari tab memakai guard selama route login masih terbuka, serta pemeriksaan route utama sedang aktif. Halaman di belakang login/daftar tidak menambahkan route baru.
- Tidak mengubah transport backend, kredensial, aturan autentikasi, atau konfigurasi renderer.

## Validasi

`flutter test test/auth_navigation_test.dart test/auth_session_test.dart --reporter expanded`: **16 tes lulus**. Tes baru memeriksa rebuild guest tanpa tindakan, logout dua siklus, input email/nama, inset keyboard naik/turun delapan frame, jumlah push login dan Back, serta permintaan membuka login berulang. Analyzer pada dua source terkait dan tes baru: **tidak ada issue**. Ini regresi widget, belum UAT native iPhone.

## Ulangi pada perangkat

Hentikan sesi Flutter dan jalankan ulang untuk membuang stack lama. Login → Akun → logout → login/Daftar → tekan kolom nama dan ketik → tutup/buka keyboard → Back. Ulangi dua kali. Harus hanya ada satu login untuk satu pembukaan, dan tidak muncul login baru hanya karena keyboard/theme berubah. Catat route/log bila gejala masih terjadi. Perubahan Shop sebelumnya serta file SwiftPM setup perangkat tetap dipertahankan.
