# Graph VBAT Ponsel setelah kurasi

129 node · 238 hubungan · 13 komunitas.

## Cakupan
- 84 file Dart di lib/, pubspec.yaml, README.md, dan final_requirements_vbatponsel.md.
- Node kode diringkas pada tingkat file; daftar simbol disimpan pada atribut symbols.
- Ikon, gambar, video, kode platform bawaan, dan widget dekoratif tidak dimasukkan.
- Hubungan import lokal dibaca langsung dari sumber. Hubungan lain dipertahankan dari graph awal dengan bukti asal.
- Beberapa jenis hubungan pada pasangan file yang sama digabung; atribut relations dan evidence mempertahankan rinciannya.
- Hubungan antarfile tidak membuktikan urutan eksekusi saat runtime.
- Cadangan lengkap tersedia di backups/before-curation/. Tidak ada kode aplikasi yang diubah.

## Pemeriksaan
- Tidak ada endpoint hilang, self-loop, atau hubungan yang hilang akibat penggabungan endpoint.
- Semua import lokal yang diperiksa merujuk ke file yang ada.
- Token ekstraksi baru: tidak ada panggilan model tambahan untuk kurasi deterministik ini. Pemakaian token sesi tidak tersedia.
- graphify-out/ berada di working tree Git dan belum di-commit.

## Komunitas
- Navigasi dan Pengaturan: 25 node; kohesi 0.13333333333333333.
- Kebutuhan Fitur Akhir: 25 node; kohesi 0.10666666666666667.
- Arsitektur dan Lingkup Produk: 19 node; kohesi 0.10526315789473684.
- Katalog Toko dan Sponsor: 15 node; kohesi 0.23809523809523808.
- Autentikasi dan Data Kelas: 13 node; kohesi 0.2692307692307692.
- Sesi dan Membership: 10 node; kohesi 0.3111111111111111.
- Layanan Inti dan Video: 9 node; kohesi 0.2222222222222222.
- Akses dan Detail Kelas: 5 node; kohesi 0.4.
- Alur Onboarding: 4 node; kohesi 0.5.
- Modul core/presentation/pages/notification page: 1 node; kohesi 1.0.
- Modul navigation cubit: 1 node; kohesi 1.0.
- Modul filter bottom sheet: 1 node; kohesi 1.0.
- Modul pubspec.yaml: 1 node; kohesi 1.0.

## Penggunaan
- graph.html: tampilan interaktif; graph.json: data untuk penelusuran.
- curation.json: cakupan dan statistik kurasi; GRAPH_HEALTH.txt: diagnostik.
- Jalankan ulang curate_graph.py memakai interpreter di .graphify_python untuk menyusun ulang tampilan ini.
- Skrip memakai graph cadangan sebagai baseline simbol dan dokumen. Import lokal dibaca dari kode saat skrip dijalankan. Setelah perubahan kode besar, ekstraksi baseline perlu diperbarui terlebih dahulu.
- Perintah graphify update biasa menghasilkan graph simbol dan dapat menambah detail kembali; jalankan kurasi setelah memperbarui baseline untuk mempertahankan tampilan ringkas.
