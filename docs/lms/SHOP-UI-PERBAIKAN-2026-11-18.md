# Perbaikan layout Shop dan kartu Best Deal

18 November 2026, branch `progress-lms`. Catatan implementasi sebelum publikasi 19 November; pemeriksaan sebelum push ada di `PUSH-CHECK-2026-11-19.md`. Arah visual mengikuti screenshot dan komponen Shop/Beranda yang diminta pengguna: katalog teknisi ponsel, biru VBAT, gambar produk penuh dengan informasi di atas gradient bawah. ENERGY 2 / RHYTHM 2 / MOTION 1; tanpa animasi baru.

- Tinggi selector brand menyediakan ruang untuk logo, nama dan badge tier, termasuk penyesuaian ukuran teks. Badge menyesuaikan lebar kartu; judul bagian dapat membungkus.
- Ringkasan sponsor memakai Wrap untuk tier/jumlah produk. Pada layar sempit atau teks besar, tombol Kunjungi Toko berada di bawah informasi agar tidak berebut lebar.
- Shop dan Best Deal memakai `CatalogProductCard`: gambar penuh, badge, nama sponsor/produk, rating, harga dan wishlist. Best Deal mempertahankan tujuan marketplace serta harga diskon/asli dari data. Shop mempertahankan navigasi detail produk.
- Tinggi grid mengikuti lebar kartu dan skala teks. Label panjang dibatasi tanpa memaksa Row melewati batas.

Validasi: 16 tes widget `shop_card_layout_test.dart` lulus pada lebar 320/390/402/820, skala teks 1/2, tema terang/gelap. Callback kartu, wishlist dan Kunjungi Toko diperiksa. Analyzer lima file terkait: tidak ada issue. Build `flutter build ios --debug --no-codesign` berhasil; tidak melakukan signing/install atau UAT pada iPhone pengguna. Hasil gambar widget adalah fixture, bukan screenshot perangkat.

Ulangi di perangkat: hot restart (`R`) pada terminal Flutter; buka Shop, cek selector brand dan banner sponsor; buka Best Deal, cek kartu dan wishlist, pencarian/filter serta tujuan marketplace. Periksa teks besar dan tema gelap. File SwiftPM hasil setup iOS yang sudah ada sebelum pekerjaan tidak diubah/dihapus.
