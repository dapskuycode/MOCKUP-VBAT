# Batch 3 — Phone Core Tabs (`01`, `02`, `B1`, `I1`, `A1`, `F1–F2`)

## Pemetaan Figma → File Flutter

| Figma Node | Nama Frame | File Target Flutter | Catatan Implementasi |
|---|---|---|---|
| `45:3993`, `45:4103`, `45:3551` | `01 Beranda · Compact` (Light, Dark, Full Scroll) | `lib/features/home/presentation/pages/home_page.dart`, `home_header_sliver.dart` | Strip status atas (*Sertifikat Saya*, *Streak Belajar*, *Member*), 5 quick-menu `SirkuitIconTile`, banner video/iklan, `Flash Event VBAT`, blok `BEST DEAL` dengan timer gelap, serta aturan feed `F1` (`52:5530`) & `F2` (`58:5973`). |
| `4:151`, `7:653` | `02 Kelas Saya · Compact` (Light & Dark) | `lib/features/belajar/presentation/pages/learning_page.dart` | Lengkapi dengan kartu ringkasan progres / *Lanjutkan* (jika tersedia dari state), ikon duotone `SirkuitIconTile`, tetap pertahankan chip `Kelas Saya` / `Katalog`, tombol `Coba lagi`, dan paginasi untuk `student_courses_test.dart`. |
| `10:453` | `B1 Belanja · Compact` | `lib/features/shop/presentation/pages/shop_page.dart` | Header search + wishlist/notif, banner Flash Event (`bgPromoSubtle`), 3 kartu shortcut (*Semua Alat*, *Best Deal*, *Mitra Resmi*), 5 kategori `SirkuitIconTile`, slider *Brand & Mitra Resmi* (`SponsorStoreCard`), dan grid produk 2 kolom. |
| `17:1238` | `I1 Pusat Informasi · Compact` | `lib/features/forum/presentation/pages/forum_page.dart` | Header bersih, filter chip kategori, dan kartu thread/informasi dengan tipografi & token Sirkuit Light/Dark. |
| `12:854`, `83:5041` | `A1 Akun · Profil + KTA` (Light & Dark) | `lib/features/profile/presentation/pages/profile_page.dart`, `kta_digital_card.dart`, `gamification_badges_section.dart` | Finalisasi `KtaDigitalCard` (`9:89`) dan `GamificationBadgesSection` agar 100% selaras dengan `A1 Akun` Light & Dark tanpa mengubah logika QR verifikasi. |
