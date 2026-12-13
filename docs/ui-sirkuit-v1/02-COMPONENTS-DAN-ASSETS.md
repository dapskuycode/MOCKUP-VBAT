# Batch 2 — Components (`1:3`) & Ikonografi Duotone Sirkuit

## 1. Inventaris Node Figma (`1:3 Components`)
- Primitif UI: `Button` (`2:14`), `Chip` (`2:19`), `Badge` (`2:32`), `StatusPill` (`2:45`), `ProgressBar` (`2:64`), `TextField` (`9:26`)
- Item & Kartu: `LessonRow` (`2:85`), `QuizOption` (`2:98`), `CourseCard` (`3:44`, `44:228`), `ProductCard` (`49:1302`), `IconTile` (`25:316`), `KtaCard` (`9:89`), `TierBadge` (`26:81`), `ShopHeader` (`27:327`)
- Feed & Loading: `FeedSkeleton` (`50:295`), `FeedFooter` (`50:313`)
- Aset & Ikon: `Icons · Duotone Sirkuit` (`25:15`), `Assets · gambar dari aplikasi` (`21:15`), `Ikon · cek light & dark` (`79:6814`)

---

## 2. Rencana Implementasi
1. **Unduh Aset SVG/PNG dari Figma:**
   - Tarik `get_design_context` pada `25:15` (`Icons · Duotone Sirkuit`) dan `21:15` (`Assets`).
   - Unduh file SVG/PNG ke `assets/icons/sirkuit/` dan `assets/images/` menggunakan `curl -L`.
   - Daftarkan `- assets/icons/sirkuit/` di `pubspec.yaml` (jangan gunakan URL sementara Figma di runtime).
2. **Buat `lib/core/widgets/sirkuit_components.dart`:**
   - `SirkuitButton` (primary, secondary/outlined, subtle, danger — tinggi min `48 dp`).
   - `SirkuitChip` & `SirkuitStatusPill` (`Aktif`, `GRATIS`, `Best Deal`, `Terkunci`).
   - `SirkuitProgressBar` (`progressTrack`, `progressFill`, `progressDone`).
   - `SirkuitIconTile` (`25:316` — tile ikon duotone bulat/squircle Light & Dark).
   - `SirkuitProductCard` (`49:1302`) & `SirkuitCourseCard` (`3:44`, `44:228`).
3. **Perbarui Widget Bersama Eksisting:**
   - `lib/core/widgets/skeleton_loading.dart` (`FeedSkeleton` & `FeedFooter`).
   - `lib/core/widgets/horizontal_sponsor_slider.dart` & `event_promo_carousel.dart`.
   - **Jaga kompatibilitas:** `lib/core/widgets/sponsor_tier_badge.dart` tidak diubah bila berisiko mematahkan golden test `test/visual/sponsor_badge_visual_test.dart`.
