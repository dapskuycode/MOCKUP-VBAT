# Batch 1 — Foundations (`1:2`) & Navbar Tombol Tengah Menonjol

## 1. Sumber Figma
- `7:834` **Color · Light**
- `7:949` **Color · Dark**
- `7:1064` **Tipografi · Plus Jakarta Sans**
- `7:1102` **Breakpoint & navigasi**
- `3:161` **BottomNav** & `7:48` **NavRail** *(disesuaikan dengan pengecualian tombol tengah menonjol)*

---

## 2. Token Fondasi (`lib/core/theme/sirkuit_tokens.dart` & `theme_manager.dart`)
- **Font:** `PlusJakartaSans` (`Regular` 400, `Medium` 500, `SemiBold` 600, `Bold` 700) terdaftar di `pubspec.yaml`.
- **12 Gaya Tipografi:** `display` (28/36), `titleLg` (22/28), `titleMd` (18/24), `titleSm` (16/22), `bodyLg` (16/24), `bodyMd` (14/20), `bodySm` (12/16), `labelLg` (14/20), `labelMd` (12/16), `labelSm` (11/14), `priceMd` (16/20), `priceLg` (22/28).
- **Light & Dark Tokens:** `bgCanvas`, `bgSurface`, `bgSurfaceRaised`, `bgBrand`, `bgBrandSubtle`, `bgPromoSubtle`, `bgMuted`, `textPrimary`, `textSecondary`, `textTertiary`, `textOnBrand`, `textBrand`, `textPrice`, `textSuccess`, `textWarning`, `textDanger`, `textDisabled`, `borderDefault`, `borderStrong`, `actionPrimary`, `actionOnPrimary`, `actionPrimaryPressed`, `actionDisabled`, `progressTrack`, `progressFill`, `progressDone`, `badgePromo`, `badgeOnPromo`, `statusSuccess`, `statusWarning`, `statusDanger`, plus warna tier (`tierDiamond`, `tierGold`, `tierSilver`, `tierBronze`).
- **Shadow & Elevation Token:** `SirkuitShadows.card(isDark)` dan `SirkuitShadows.floatingCta(tokens)` untuk konsistensi elevasi di Light & Dark mode.

---

## 3. Desain Navbar Khusus (Pengecualian Figma)
- **Aturan Produk:** Tetap mempertahankan **1 tombol tengah yang lebih menonjol** pada navigasi bawah (`VbatBottomNav`), dengan urutan:
  `Beranda (0)` · `Belanja (1)` · **`[Belajar (2)]`** · `Informasi (3)` · `Akun (4)`
- **Spesifikasi `VbatBottomNav` (`< 600 dp`):**
  - Bar datar bersih (`tokens.bgSurface`, border atas `1px` `tokens.borderDefault`, tinggi konten `64 dp` + `viewPadding.bottom`).
  - 4 tab samping (`Beranda`, `Belanja`, `Informasi`, `Akun`): indikator pill `tokens.bgBrandSubtle` saat aktif, ikon `24 dp`, label `SirkuitTypography.labelSm`, minimal target sentuh `48 dp`. Tab `Akun` tetap menampilkan `PulsingSignalDot` bila profil belum lengkap.
  - **1 tombol tengah menonjol (`Belajar`, indeks `2`):** tombol bulat `56×56 dp` yang menonjol ke atas (`top: -18`), memakai ring border `3 dp` `tokens.bgSurface`, gradasi/warna `tokens.bgBrand` → `tokens.actionPrimary` saat aktif (atau `tokens.bgBrandSubtle` / `tokens.bgSurfaceRaised` dengan ikon `tokens.textBrand` saat tidak aktif), shadow lembut, dan label `Belajar` di bawahnya.
- **Spesifikasi `VbatNavRail` (`>= 600 dp`):**
  - Lebar `96 dp`, logo VBAT `48×48` di atas, daftar 5 tab dengan `Belajar` tetap memiliki penekanan tombol menonjol (atau badge highlight khusus) dan `MainScaffold` tetap menjaga redirect `/login` pada tab `2`, `3`, `4`.

---

## 4. Target File & Verifikasi
- `lib/core/theme/sirkuit_tokens.dart`
- `lib/core/theme/theme_manager.dart`
- `lib/core/widgets/vbat_navigation.dart`
- `lib/features/main_navigation/presentation/pages/main_scaffold.dart`
- Verifikasi: `flutter analyze`, `flutter test` (`113/113` lulus).
