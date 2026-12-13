# Master Plan Perbaikan UI `VBAT-MOBILE` — Design System "Sirkuit" v1

- **Worktree & Branch:** `VBAT-MOBILE-UI` · branch `ui/figma-sirkuit-v1` (dibuat dari `main` `00d3cd6`)
- **Sumber Desain Resmi:** Figma `VBAT-Ponsel · Design System - UI v1` (`fileKey: yBtfY28tzkbPcnYwehy4i8`)
- **Pengecualian Utama:** Seluruh tampilan diselaraskan dengan Figma **kecuali Navbar bawah**, yang tetap mempertahankan **1 tombol tengah yang lebih menonjol** (tab **Belajar**, posisi tengah: `Beranda · Belanja · [Belajar] · Informasi · Akun`).

---

## Aturan Kerja & Anti-Regresi
1. **Fokus UI-Only:** Jangan mengubah kontrak API, logika BLoC/Cubit, aturan akses/entitlement, maupun teks pesan error/validasi yang dicek tes.
2. **Jangan gunakan `git stash`** dan jangan menyentuh `.worktrees/`.
3. **Aset Figma:** Semua URL sementara `/api/mcp/asset/...` wajib diunduh ke `assets/images/` atau `assets/icons/` (tidak pernah dipakai langsung di runtime).
4. **Verifikasi Wajib per Batch:** Jalankan `flutter analyze` dan `flutter test` setelah setiap batch selesai.
5. **Konfirmasi Khusus Batch 4B:** File `course_syllabus_page.dart`, `material_text_page.dart`, `material_completion_bar.dart`, dan `video_preview_widget.dart` hanya diubah tampilan secara *UI-only* setelah konfirmasi sebelum Batch 4B dieksekusi.

---

## Peta Batch Berurutan

| Batch | Fokus | Dokumen Acuan | Status |
|---|---|---|---|
| **Batch 0** | Pembuatan folder khusus & dokumen planning | `00-MASTER-PLAN.md` s/d `07-TABLET-ADAPTIVE.md` | Selesai |
| **Batch 1** | Foundations (`1:2`) + Navbar tombol tengah menonjol | [01-FOUNDATIONS-DAN-NAVBAR.md](01-FOUNDATIONS-DAN-NAVBAR.md) | Selesai (Terverifikasi) |
| **Batch 2** | Components (`1:3`) & Ikonografi Duotone Sirkuit | [02-COMPONENTS-DAN-ASSETS.md](02-COMPONENTS-DAN-ASSETS.md) | Selesai (Terverifikasi) |
| **Batch 3** | Phone Core Tabs (`01`, `02`, `B1`, `I1`, `A1`, `F1–F2`) | [03-PHONE-CORE-TABS.md](03-PHONE-CORE-TABS.md) | Selesai (Terverifikasi) |
| **Batch 4** | Phone Belajar Detail (`03–07`, `L1–L10`) & Auth (`S1–S8`) | [04-PHONE-BELAJAR-DAN-AUTH.md](04-PHONE-BELAJAR-DAN-AUTH.md) | Selesai (Terverifikasi) |
| **Batch 5** | Phone Belanja (`08`, `B2–B9`), Akun (`A2–A9`), Info (`I2`, `H1–H2`) | [05-PHONE-BELANJA-AKUN-INFO.md](05-PHONE-BELANJA-AKUN-INFO.md) | Selesai (Terverifikasi) |
| **Batch 6** | Overlays (`P1–P9`, `H3`) & States (`E1–E8`) | [06-PHONE-OVERLAYS-DAN-STATES.md](06-PHONE-OVERLAYS-DAN-STATES.md) | Selesai (Terverifikasi setelah uji akhir) |
| **Batch 7** | Tablet Adaptive Layouts (`TB01–TB23` pada `1:5`) | [07-TABLET-ADAPTIVE.md](07-TABLET-ADAPTIVE.md) | Selesai (Terverifikasi setelah uji akhir) |
