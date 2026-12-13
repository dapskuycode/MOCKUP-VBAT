# Batch 4 — Phone Belajar Detail (`03–07`, `L1–L10`) & Auth (`S1–S8`)

## Batch 4A — Layar Belajar & Auth Aman (Tanpa Menyentuh Logika/BLoC/API)

| Figma Node | Nama Frame | File Target Flutter |
|---|---|---|
| `5:157` | `03 Detail Kelas & Syarat Sertifikat` | `lib/features/belajar/presentation/pages/course_detail_page.dart` |
| `5:239`, `91:5413` | `04 Pemutar Video` & `04b Preview habis` | `lib/features/belajar/presentation/pages/video_player_page.dart` |
| `5:288`, `91:5516` | `05 Kuis` & `05b Ujian studi kasus` | `lib/features/belajar/presentation/pages/quiz_page.dart` |
| `6:198` | `06 Sertifikat` | `lib/features/belajar/presentation/pages/certificate_page.dart` |
| `14:1103`, `14:1148`, `14:1205` | `L1 Pilih Paket`, `L2 Checkout`, `L3 Status Pembayaran` | `lib/features/belajar/presentation/pages/pricelist_page.dart` |
| `15:1138` | `L6 Tugas Praktik` | `lib/features/belajar/presentation/pages/assignment_page.dart` |
| `15:1183` | `L7 Hasil Kuis` | `lib/features/belajar/presentation/pages/learning_results_page.dart` |
| `15:1230`, `15:1288` | `L8 Hasil Belajar & Dokumen`, `L9 Unduhan Offline` | `lib/features/belajar/presentation/pages/learning_dashboard_page.dart` |
| `15:1341` | `L10 Hardware Solution (terbuka)` | `lib/features/belajar/presentation/pages/hardware_solution_page.dart` |
| `16:1194` | `S1 Splash` | `lib/features/onboarding/presentation/pages/splash_page.dart` |
| `16:1200`, `93:6168` | `S2 Onboarding (1/3)` & `S8 Tour aplikasi` | `lib/features/onboarding/presentation/pages/onboarding_page.dart`, `slide_satu.dart`, `slide_dua.dart`, `slide_tiga.dart` |
| `16:1224` | `S3 Masuk` | `lib/features/auth/presentation/pages/login_page.dart` |
| `16:1268` | `S4 Daftar` | `lib/features/auth/presentation/pages/register_page.dart` |
| `16:1316` | `S5 Verifikasi OTP` | `lib/features/auth/presentation/pages/otp_verification_page.dart` |
| `16:1342` | `S6 Lupa Kata Sandi` | `lib/features/auth/presentation/pages/forgot_password_page.dart` |
| `16:1362` | `S7 Buat Kata Sandi Baru` | `lib/features/auth/presentation/pages/reset_password_page.dart` |

## Batch 4B — Layar Belajar UI-Only (Konfirmasi Sebelum Eksekusi)
- `14:1232` (`L4 Silabus`) → `lib/features/belajar/presentation/pages/course_syllabus_page.dart`
- `14:1294` (`L5 Bacaan PDF/E-book`) → `lib/features/belajar/presentation/pages/ebook_page.dart`, `material_text_page.dart`, `material_completion_bar.dart`
- **Aturan Wajib Batch 4B:** Tidak boleh mengubah state, `onTap` handler, label tes (`Bacaan teks · wajib`, `Tautan eksternal · opsional`, `Akses dicabut`), maupun pemanggilan API. Laporkan jika ikon materi teks/link diganti.
