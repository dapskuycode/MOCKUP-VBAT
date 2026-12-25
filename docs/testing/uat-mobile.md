# UAT Mobile VBAT Ponsel

Uji terima di **HP Android fisik** terhadap server **staging**. Kasus ini dijalankan manusia, tidak otomatis. Strategi tes lengkap ada di [README.md](README.md).

## Cara memakai

- Pasang APK yang menunjuk ke staging (`API_BASE_URL` staging, lihat `tool/build_release.ps1`). Catat versi di kolom catatan sesi.
- Siapkan akun uji: **A** siswa baru tanpa paket, **B** siswa dengan paket aktif + KTA, **C** alumni yang masa gratisnya sudah habis, **D** akun Google. Admin web dipegang orang lain atau tab lain.
- Pembayaran memakai **Midtrans sandbox** (simulator VA/QRIS sandbox), bukan uang asli.
- Isi kolom Status dengan `Lulus`, `Gagal (catatan)`, atau `Dilewati (alasan)`. Kasus gagal dilaporkan dengan tangkapan layar (kecuali layar aman), jam, dan akun.
- Kasus yang mulai atau berakhir di panel admin merujuk ke `UAT-WEB-xx` (panel admin) dan `UAT-SYS-xx` (server, webhook, jadwal) di `VBAT-WEBSITE/docs/testing/`. Nomor yang dirujuk tiap kasus adalah ID di [uat-web.md](../../../VBAT-WEBSITE/docs/testing/uat-web.md).

Catatan sesi: tanggal ______ · penguji ______ · HP/Android ______ · versi aplikasi ______ · server ______

## A. Akun dan sesi

| ID | Prasyarat | Langkah | Hasil yang diharapkan | Status |
|---|---|---|---|---|
| UAT-MOB-01 | Aplikasi baru dipasang, belum pernah dibuka | 1. Buka aplikasi. 2. Lewati onboarding sampai halaman masuk. 3. Pilih "Masuk sebagai tamu". | Splash tidak macet walau server lambat. Onboarding tampil sekali saja. Tamu bisa melihat Beranda dan katalog, tetapi materi berbayar terkunci. | |
| UAT-MOB-02 | Email baru yang belum terdaftar | 1. Daftar dengan nama, email, sandi. 2. Ulangi pendaftaran dengan email yang sama. 3. Tekan Daftar berulang kali dengan cepat sampai ditolak. | Langkah 1 langsung masuk ke akun baru. Langkah 2 menampilkan pesan bahasa Indonesia bahwa email sudah terdaftar, tidak masuk. Langkah 3 menampilkan "Terlalu banyak percobaan...", bukan teks Inggris. | |
| UAT-MOB-03 | Akun A | 1. Masuk dengan sandi salah. 2. Masuk dengan sandi benar. 3. Tutup lalu buka lagi aplikasi. | Sandi salah: pesan jelas, tetap di halaman masuk. Sandi benar: masuk, nama dan KTA (bila ada) tampil. Setelah dibuka lagi tetap masuk. | |
| UAT-MOB-04 | Akun D, HP dengan Google Play | 1. Tekan "Masuk dengan Google", tutup pemilih akun. 2. Ulangi dan pilih akun. 3. Keluar, lalu masuk Google lagi. | Menutup pemilih tidak menampilkan error. Memilih akun langsung masuk. Setelah keluar, pemilih akun muncul lagi (tidak otomatis memakai akun lama). Bila email itu sudah punya sandi, aplikasi meminta sandi dengan email terisi. (`UAT-SYS-20`) | |
| UAT-MOB-05 | Akun A, kotak masuk email bisa dibuka | 1. Lupa sandi, isi email. 2. Masukkan kode 6 digit yang salah. 3. Masukkan kode benar dan sandi baru. 4. Masuk dengan sandi baru. | Kode salah ditolak dengan pesan. Kode benar mengganti sandi. Sandi lama tidak berlaku lagi. Butuh server email nyata (bukan `MAIL_MAILER=log`). (`UAT-SYS-10`, `UAT-SYS-21`) | |
| UAT-MOB-06 | Akun B masuk, ada unduhan offline | 1. Profil, Keluar. 2. Buka Unduhan. | Kembali ke tamu. Unduhan offline akun B terhapus dari HP. Notifikasi pribadi akun B hilang. | |
| UAT-MOB-07 | Akun B masuk di HP ini | 1. Admin mencabut sesi/sandi akun B atau token kedaluwarsa (`UAT-SYS-21`, `UAT-WEB-19`). 2. Di HP, pindah tab atau tarik untuk memuat ulang. | Satu halaman masuk muncul (tidak bertumpuk), dari tab mana pun. Data akun B tidak tampil lagi. Setelah masuk lagi, aplikasi kembali ke halaman semula. | |
| UAT-MOB-08 | Akun B masuk, satu PDF sudah diunduh | 1. Matikan internet (mode pesawat). 2. Tutup paksa dan buka aplikasi. 3. Buka Unduhan dan PDF. 4. Buka halaman lain. 5. Nyalakan internet dan kembali ke aplikasi. | Aplikasi terbuka tanpa error. PDF offline terbaca. Halaman online menampilkan pesan tanpa sinyal dan tombol coba lagi, tanpa data palsu, dan pengguna tidak tampak keluar akun. Setelah online, sesi dan data kembali tanpa masuk ulang. | |
| UAT-MOB-09 | Admin menaikkan `min_app_version` di atas versi APK (`UAT-WEB-21`, `UAT-SYS-22`) | 1. Buka aplikasi. 2. Tekan tombol pembaruan. 3. Admin mengembalikan versi minimum. | Hanya halaman "Perbarui aplikasi" yang tampil, tidak bisa dilewati. Tombol "Buka toko aplikasi" membuka Play Store. Setelah dikembalikan, aplikasi terbuka normal. | |
| UAT-MOB-10 | Akun A masuk | 1. Profil, Edit Profil, ganti foto dengan JPG kecil. 2. Coba file lebih dari batas atau bukan gambar. 3. Hapus foto. | Foto baru tampil langsung. File besar/salah jenis ditolak sebelum dikirim. Hapus foto berhasil setelah server menjawab. | |
| UAT-MOB-11 | Akun uji khusus (boleh dihapus), satu dengan sandi, satu Google | 1. Profil, Hapus akun, isi sandi salah. 2. Isi sandi benar. 3. Untuk akun Google: konfirmasi lewat Google, lalu tutup pemilih. | Sandi salah ditolak dengan alasan dari server. Sandi benar menghapus akun dan kembali ke tamu. Menutup pemilih Google tidak menghapus apa pun. Akun tidak bisa dipakai masuk lagi (`UAT-WEB-32`, `UAT-SYS-18`). | |

## B. Beranda, katalog, belanja

| ID | Prasyarat | Langkah | Hasil yang diharapkan | Status |
|---|---|---|---|---|
| UAT-MOB-12 | Admin mengisi banner, popup, event (`UAT-WEB-22`, `UAT-WEB-08`) | 1. Buka Beranda. 2. Putar preview video kelas berbayar sebagai tamu. 3. Tekan kartu kelas. | Isi sama dengan panel admin, tidak ada data contoh. Popup tampil sekali. Preview berhenti di 10 detik dan menawarkan paket. Kartu membuka halaman kelas. | |
| UAT-MOB-13 | - | 1. Buka katalog dan kelas gratis. 2. Cari kata yang ada dan yang tidak ada. 3. Buka satu kelas gratis. | Hasil cari dari server, "tidak ditemukan" dibedakan dari gagal muat. Kelas gratis terbuka tanpa bayar. (`UAT-WEB-07`) | |
| UAT-MOB-14 | Akun A masuk | 1. Simpan produk ke wishlist. 2. Keluar, masuk akun lain. 3. Masuk lagi ke akun A. | Wishlist akun lain kosong/berbeda. Wishlist akun A kembali. | |
| UAT-MOB-15 | Admin mengisi produk toko resmi dan e-book/Pusat Informasi | 1. Buka Toko Resmi, tekan produk. 2. Buka E-book dari Belajar dan Profil. 3. Buka Pusat Informasi, cari dan buka satu info. | Produk membuka marketplace setelah konfirmasi. E-book menampilkan PDF modul kelas yang dimiliki saja. Kategori info sesuai server. (`UAT-WEB-23`) | |
| UAT-MOB-16 | Akun alumni dengan konter | 1. Profil, daftar konter alumni, kirim. 2. Admin menyetujui atau menolak (`UAT-WEB-24`). 3. Buka Direktori konter. | Form tervalidasi dan status "menunggu admin". Setelah disetujui, konter tampil di direktori kota yang benar. Bila ditolak, alasannya tampil. | |

## C. Pembayaran dan akses

| ID | Prasyarat | Langkah | Hasil yang diharapkan | Status |
|---|---|---|---|---|
| UAT-MOB-17 | Tamu | 1. Pilih paket, tekan Bayar sekarang. 2. Masuk akun A. | Diarahkan ke halaman masuk tanpa membuat transaksi. Setelah masuk, kembali ke checkout yang sama. | |
| UAT-MOB-18 | Akun A, Midtrans sandbox aktif | 1. Checkout paket Android dengan Virtual Account. 2. Bayar VA di simulator sandbox. 3. Kembali ke aplikasi dan tunggu halaman status. | Status berubah dari "Menunggu pembayaran" ke "Pembayaran berhasil" tanpa tekan apa pun (paling lama 3 menit, atau langsung saat kembali ke aplikasi). Kelas Android terbuka, KTA tampil di Profil, premium aktif. Transaksi lunas di admin (`UAT-SYS-01`, `UAT-WEB-14`). | |
| UAT-MOB-19 | Akun baru lain, sandbox | 1. Checkout dengan QRIS / e-wallet. 2. Bayar di simulator QRIS. | Sama seperti UAT-MOB-18 untuk metode QRIS. (`UAT-SYS-02`) | |
| UAT-MOB-20 | Akun A, transaksi pending | 1. Buat transaksi lalu tutup halaman Snap tanpa bayar. 2. Buka Riwayat transaksi, tekan transaksi itu. 3. Tekan "Lanjutkan pembayaran". 4. Kembali, pilih "Ganti metode pembayaran" ke QRIS. | Transaksi pending membuka statusnya sendiri. Snap yang sama terbuka. Ganti metode mengganti pesanan lama (hanya satu pesanan terbuka per paket). | |
| UAT-MOB-21 | Transaksi VA pending | 1. Biarkan sampai kedaluwarsa atau minta admin/`UAT-SYS-03` menandai kedaluwarsa. 2. Lihat halaman status dan Riwayat. | Status "Kedaluwarsa", tombol "Mulai lagi" ke daftar paket, tidak ada tombol lanjutkan bayar. Kelas tetap terkunci, premium tidak aktif. | |
| UAT-MOB-22 | Transaksi pending | 1. Batalkan transaksi (simulator sandbox atau admin). 2. Lihat halaman status. | Status "Dibatalkan", akses tidak terbuka, tombol "Mulai lagi". (`UAT-SYS-04`) | |
| UAT-MOB-23 | Admin mematikan `payments_enabled` (`UAT-WEB-21`, `UAT-SYS-22`) | 1. Buka checkout. | Tombol bayar diganti "Hubungi admin" yang membuka WhatsApp admin. Tidak ada transaksi dibuat. | |
| UAT-MOB-24 | Paket sudah dimiliki akun B | 1. Coba checkout paket yang sama. | Halaman bayar tidak dibuka; pesan server tampil (mis. "Kamu sudah memiliki semua kelas di paket ini."). (`UAT-SYS-07`) | |
| UAT-MOB-25 | Akun C (alumni, masa gratis habis), paket perpanjangan aktif (`UAT-WEB-13`, `UAT-SYS-12`) | 1. Buka Langganan. 2. Tekan Perpanjang Rp100.000/tahun dan bayar sandbox. | Sebelum bayar: "Akses Berakhir", KTA tetap "Berlaku selamanya", tombol perpanjang membuka paket perpanjangan. Setelah lunas: kelas terbuka lagi sampai tanggal baru. | |
| UAT-MOB-26 | Akun dengan akses berbatas waktu yang sudah lewat (admin mengatur tanggal, `UAT-WEB-10`, `UAT-SYS-11`, `UAT-SYS-14`) | 1. Buka Kelas Saya dan satu materi. 2. Buka tautan notifikasi ke materi itu. | Materi terkunci dengan penjelasan, termasuk lewat tautan. KTA dan sertifikat lama tetap ada. | |
| UAT-MOB-27 | Akun B dengan beberapa transaksi | 1. Buka Riwayat transaksi, gulir ke bawah, pakai filter. 2. Matikan internet lalu muat ulang. | Halaman kedua dimuat sekali tanpa baris ganda. Filter mencari di halaman berikut. Tanpa internet: pesan dan coba lagi, tidak ada transaksi contoh. | |

## D. Belajar (LMS)

| ID | Prasyarat | Langkah | Hasil yang diharapkan | Status |
|---|---|---|---|---|
| UAT-MOB-28 | Akun B, kelas berisi video | 1. Putar video, coba geser maju dan percepat. 2. Tutup di tengah, buka lagi. 3. Tonton sampai selesai. | Tidak bisa melompat atau mempercepat. Melanjutkan dari posisi server. Selesai setelah sekitar 95% ditonton, progres naik. | |
| UAT-MOB-29 | Materi teks | 1. Buka materi teks. 2. Gulir sampai akhir lalu tandai selesai. | Tombol selesai aktif hanya setelah sampai akhir. | |
| UAT-MOB-30 | Kuis aktif | 1. Mulai kuis, jawab sebagian, tutup aplikasi. 2. Buka lagi dan lanjutkan, kirim. | Jawaban dan tanda ragu kembali dari server. Nilai tampil sesuai server. | |
| UAT-MOB-31 | Tugas aktif | 1. Simpan draf, unggah file, kirim. 2. Admin mengembalikan untuk revisi (`UAT-WEB-09`). 3. Kirim ulang. 4. Admin memberi nilai. | Draf tersimpan, bukti kirim tampil. Status "dikembalikan" dengan catatan, bisa kirim ulang. Nilai dan umpan balik tampil setelah dirilis. | |
| UAT-MOB-32 | Semua materi kelas selesai | 1. Buka halaman kelulusan. 2. Terbitkan sertifikat, bagikan. 3. Atur sertifikat publik, pindai QR dari HP lain. | Sertifikat berisi nama dan kelas yang benar. QR membuka halaman verifikasi yang menampilkan data server. Sertifikat privat tidak membagikan tautan. (`UAT-WEB-17`, `UAT-SYS-15`) | |
| UAT-MOB-33 | Nomor sertifikat dicabut admin (`UAT-WEB-17`) | 1. Verifikasi nomor itu di aplikasi. 2. Verifikasi nomor acak. | Tampil "Sertifikat dicabut" dengan status "Dicabut" beserta tanggal dan jam pencabutan (WIB), tanpa gambar sertifikat dan tidak dinyatakan valid. Nomor acak "tidak ditemukan" tanpa nama siapa pun. | |
| UAT-MOB-34 | Akun A, kelas belum 100% | 1. Buka Hardware Solution. 2. Tekan kelas terkunci. | Kasus terkunci, lembar "Hardware Solution masih terkunci" dengan progres dan tombol lanjutkan kelas. (`UAT-SYS-13`) | |
| UAT-MOB-35 | Kelas 100% tetapi tanpa premium aktif (`UAT-SYS-13`) | 1. Buka Hardware Solution. 2. Tekan kelas terkunci. | Tetap terkunci, tidak ada daftar kasus. Tekan kelas itu: lembar terkunci menyebut kelas sudah selesai dan premium perlu diaktifkan (bukan "Selesaikan semua materi"). Tombol "Beli atau perpanjang premium" membuka halaman Langganan. | |
| UAT-MOB-36 | Akun B: kelas 100% dan premium aktif | 1. Buka Hardware Solution, filter brand dan kategori. | Kasus kelas itu terbuka. Filter brand/kategori bekerja. (`UAT-SYS-13`) | |
| UAT-MOB-37 | Akun B dengan KTA | 1. Buka kartu KTA, tampilkan QR. 2. Pindai dari HP lain. 3. Admin menonaktifkan KTA (`UAT-WEB-16`, `UAT-WEB-18`). | QR membuka verifikasi dengan nama tersamar dan status aktif. Setelah dinonaktifkan: kartu tidak tampil aktif dan verifikasi tidak menyatakan sah. | |
| UAT-MOB-38 | Akun B | 1. Selesaikan satu materi. 2. Buka Profil, badge dan streak. | Streak dan badge berubah sesuai server, tidak ada angka contoh. (`UAT-SYS-17`) | |
| UAT-MOB-39 | Akun premium (B) dan akun tanpa premium (A) | 1. Buka Bantuan, cari tombol Pak Tomi. | Hanya akun premium melihat tombol dan nomor VIP. Setelah keluar, nomor tidak tersisa. | |

## E. Notifikasi

| ID | Prasyarat | Langkah | Hasil yang diharapkan | Status |
|---|---|---|---|---|
| UAT-MOB-40 | Izin notifikasi diberikan, admin mengirim broadcast dan notifikasi pribadi (`UAT-WEB-20`, `UAT-SYS-16`) | 1. Terima notifikasi saat aplikasi tertutup, tekan. 2. Terima saat aplikasi terbuka. 3. Buka kotak masuk, tandai semua dibaca. | Push benar-benar sampai. Tap membuka halaman tujuan (pembayaran, materi, info, streak). Tanpa tautan: membuka kotak masuk. Status dibaca tersimpan di server. | |
| UAT-MOB-41 | Notifikasi berisi tautan materi kelas yang tidak dimiliki | 1. Tekan notifikasi. | Server memeriksa akses; materi tidak terbuka, ada penjelasan. (`UAT-SYS-16`) | |

## F. Offline dan keamanan

| ID | Prasyarat | Langkah | Hasil yang diharapkan | Status |
|---|---|---|---|---|
| UAT-MOB-42 | Akun B, PDF modul kelas yang dimiliki | 1. Simpan offline. 2. Mode pesawat, buka dari Unduhan, baca sampai halaman akhir. 3. Online lagi. | PDF terbuka tanpa internet. Progres baca terkirim sendiri saat online, sekali saja. | |
| UAT-MOB-43 | PDF sudah diunduh di HP ini | 1. Admin mencabut lisensi atau perangkat ini (`UAT-SYS-19`). 2. Dengan internet, buka Unduhan. 3. Mode pesawat, coba buka PDF itu. | Setelah Unduhan dibuka online, PDF itu hilang dari daftar dan tidak bisa dibuka lagi, juga tanpa internet. PDF lain tetap bisa. | |
| UAT-MOB-44 | PDF sudah diunduh | 1. Mode pesawat, majukan jam HP lebih dari 7 hari, buka PDF. 2. Kembalikan jam, buka lagi. 3. Online, buka Unduhan. | Langkah 1 menolak karena lisensi berakhir dan meminta sambungan. Langkah 2 menolak karena jam mundur. Setelah online, jam dikoreksi dan PDF terbuka lagi (bila lisensi masih berlaku di server). | |
| UAT-MOB-45 | Akun B sudah mengunduh di 2 HP lain | 1. Unduh PDF di HP ketiga. 2. Isi unduhan sampai kuota 100 MiB. 3. Coba PDF lebih dari 10 MB. | Masing-masing ditolak dengan pesan yang menjelaskan (batas perangkat, kuota, ukuran file). (`UAT-SYS-19`) | |
| UAT-MOB-46 | Akun B punya unduhan | 1. Keluar, masuk akun A di HP yang sama. 2. Buka Unduhan. | Unduhan akun B tidak terlihat dan tidak bisa dibuka akun A. | |
| UAT-MOB-47 | Akun B | 1. Coba screenshot dan rekam layar di: video kelas berbayar, kuis, materi teks, tugas, e-book berbayar, Hardware Solution, Unduhan. 2. Coba di video kelas gratis. 3. Lihat pratinjau aplikasi di daftar aplikasi terbaru. | Langkah 1: gambar hitam atau ditolak sistem. Langkah 2: screenshot boleh. Layar aman tidak tampil di pratinjau aplikasi terbaru. Tutup satu layar aman: layar aman di bawahnya tetap terlindungi. | |
| UAT-MOB-48 | Akun A, internet sangat lambat atau putus di tengah | 1. Buka Beranda, katalog, Kelas Saya, Riwayat saat koneksi putus. | Setiap halaman membedakan "gagal muat" (dengan coba lagi) dari "kosong". Tidak ada pesan exception mentah atau data contoh. | |
