# Batch 7 — Tablet Adaptive Layouts (`1:5 Screens · Tablet`, `TB01–TB23`)

Gunakan `SirkuitBreakpoints` (`Medium 600–839 dp`, `Expanded 840–1199 dp`, `Large >= 1200 dp`, maks lebar konten `1200 dp`) dan `VbatNavRail` pada semua layar berikut (gunakan seri `TB*`, **bukan** frame lama `7:49` `T1` atau `7:178` `T2`):

| Seri Figma | Layar Target | Pola Adaptif Tablet |
|---|---|---|
| `TB01` (`64:241`, `64:1395`) | `HomePage` | Grid produk 3/4/5 kolom, header terpusat maks `1200 dp` |
| `TB02` (`65:1874`, `65:1967`) | `LearningPage` | Grid kelas 2–3 kolom + kartu progres di atas |
| `TB03` (`65:2061`, `65:2168`) | `CourseDetailPage` / `VideoPlayerPage` | Landscape: pemutar video kiri + silabus kanan berdampingan |
| `TB04` (`65:2275`, `65:2357`) | `QuizPage` | Panel soal terpusat + navigasi nomor soal |
| `TB05`–`TB07`, `TB11`–`TB14` | `ShopPage`, `ProductDetailPage`, `SponsorDetailPage`, `BestDealsPage`, `BrandPage`, `WishlistPage` | Grid 3–5 kolom, detail produk 2 kolom (galeri kiri + info/CTA kanan) |
| `TB08` (`69:3464`, `69:3607`, `83:8928`) | `ProfilePage` | Landscape: KTA & ringkasan kiri + menu akun kanan |
| `TB09` (`69:3732`, `69:3788`) | `LoginPage` / `RegisterPage` | Split card / form terpusat dengan ilustrasi brand |
| `TB10`, `TB10b`, `TB10c` | Dialog sponsor, `FilterBottomSheet`, konfirmasi | Dialog terpusat & *side sheet* untuk filter produk pada Landscape |
| `TB15`–`TB20` | `GlobalSearchPage`, `EbookPage`, `HardwareSolutionPage`, `PricelistPage`, `ForumPage`, `EditProfilePage` | List-detail 2 panel untuk informasi/pembaca & form 1 kolom terpusat maks `640–760 dp` |
| `TB21`–`TB23` (`116:5512`–`116:6377`) | `LearningPage` Jelajahi, Materi Gratis, Unduhan | Grid adaptif + filter panel responsif |
