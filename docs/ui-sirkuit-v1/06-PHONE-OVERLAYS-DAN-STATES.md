# Batch 6 — Dialogs, Bottom Sheets (`P1–P9`, `H3`) & States (`E1–E8`)

## 1. Pop-up, Dialog & Bottom Sheet (`39:2189`–`40:3599`, `89:5275`–`94:5909`, `17:1502`)
- `39:2189` / `94:5909` (`P1 Pop-up iklan · banner sponsor`) & `39:2272` / `89:5275` (`P2 Pop-up iklan · promo produk`) → dialog promo di `home_page.dart` / `ad_link_handler.dart`
- `40:2439` / `89:5317` (`P3 Dialog streak belajar`) → dialog streak di `home_page.dart` / `gamification_badges_section.dart`
- `40:2534` / `89:5355` (`P4 Dialog benefit anggota KTA`) → `kta_digital_card.dart`
- `40:2647` / `89:5399` (`P5 Dialog detail mitra resmi`) → `sponsor_detail_page.dart` / `home_page.dart`
- `40:2743` / `89:5443` (`P6 Mengalihkan ke marketplace`) → sheet link keluar di `ad_link_handler.dart`, `best_deals_page.dart`, `product_detail_page.dart`
- `40:3373` / `89:5461` (`P7 Sheet filter produk`) → `lib/features/shop/presentation/widgets/filter_bottom_sheet.dart`
- `40:3510` / `89:5559` (`P8 Sheet pengaturan video`) → `video_player_page.dart`
- `40:3599` / `89:5607` (`P9 Sheet pilih foto`) → `lib/core/utils/camera_picker_helper.dart`
- `17:1502` (`H3 Pop-up info terbaru`) → `push_notification_service.dart` / dialog info di `home_page.dart`

## 2. State Kosong, Error, Loading & Keamanan (`41:3353`–`41:3773`, `91:5472`)
- Buat komponen standar `lib/core/widgets/sirkuit_state_view.dart` untuk:
  - `E1 Wishlist kosong` (`wishlist_page.dart`)
  - `E2 Pencarian tidak ditemukan` (`global_search_page.dart`)
  - `E3 Notifikasi kosong` (`notification_page.dart`)
  - `E4 Tidak ada koneksi` & `E5 Gagal memuat (server)` (state error/retry di layar terkait, tetap menjaga teks pesan error yang dicek oleh tes)
  - `E6 Loading skeleton Beranda` (`skeleton_loading.dart`)
  - `E7 Snackbar & banner offline` (`offline_media_manager.dart` / banner UI)
  - `E8 Perekaman layar terdeteksi (Super Secret Mode)` (`native_security_service.dart` overlay)
