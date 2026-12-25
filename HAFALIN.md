# HAFALIN: Blueprint dan Instruksi Kerja

Dokumen ini adalah acuan utama untuk AI di VS Code. Kalau ada hal yang belum diatur di sini, tanya dulu, jangan menebak.

> Keputusan tambahan yang sudah disetujui ada di **bagian 14**. Kalau ada yang bertentangan, bagian 14 yang berlaku.

## 1. Ringkasan

HAFALIN adalah aplikasi belajar kosakata. Pengguna kenalan dulu dengan sedikit kata lewat info lengkap, lalu diuji pakai kartu.

Dua ciri khas yang tidak boleh hilang:
1. Kolom "kata Indonesia yang mirip" sebagai jembatan keledai.
2. Kata baru dianggap hafal kalau pengguna bisa mengetik jawabannya sendiri tanpa bantuan.

- Nama: HAFALIN
- Package ID: **com.lakaisha.hafalin** (final, lihat bagian 14)
- Target versi 1: APK Android. Kode harus tetap siap untuk iOS.
- Data: tersimpan di HP, tanpa login, bisa dipakai offline.
- Tampilan: biru putih, modern, ringan, bergaya iOS dengan pilihan tema gelap. Detail di bagian 13.
- Bahasa aplikasi: Indonesia yang natural.

## 2. Teknis

- Flutter stable, Dart null safety.
- Riverpod untuk state, go_router untuk navigasi, Drift untuk database lokal.
- Package untuk pilih file, baca Excel/CSV, suara (text-to-speech), dan berbagi file: pilih yang masih aktif dirawat dan cocok dengan versi Flutter yang terpasang.
- Struktur folder per fitur. Pisahkan UI, logika, dan data.
- Aturan penilaian jawaban dan perubahan status ditulis sebagai kode terpisah dari UI, supaya bisa dites.

## 3. Struktur data

**Pembelajaran:** id, nama, bahasa, tanggal dibuat, terakhir dibuka (bagian 14).

**Kata:** id, id pembelajaran, urutan di file, bahasa Indonesia, bahasa asing, cara baca, contoh kalimat, kata Indonesia yang mirip, status (belum/sudah hafal), level ulasan (0-5), tanggal hafal, terakhir diulas, jadwal ulas berikutnya. (Jumlah salah tidak disimpan di sini, dihitung dari Riwayat Jawaban. Lihat bagian 14.)

**Sesi:** id, id pembelajaran (kosong kalau gabungan), jenis (hafalin/ulas ulang/belajar hari ini/latihan), mode, arah tebakan, daftar kata, posisi terakhir, hasil per kata, waktu mulai dan selesai, durasi aktif (bagian 14), status selesai.

**Riwayat jawaban:** id, id kata, id sesi, waktu, mode, arah tebakan, percobaan pertama (ya/tidak), hasil (benar/hampir/salah/nyerah), pakai Bantuan (ya/tidak). Dicatat sejak tahap Hafalin karena dipakai Statistik dan Kata Bandel.

**Riwayat status:** id kata, waktu, naik atau turun.

**Rekor Kilat** dan **Pengaturan**: lihat bagian 14.

Menghapus pembelajaran ikut menghapus kata, sesi, dan riwayatnya, dan harus lewat konfirmasi.

## 4. File masukan

Format .xlsx atau .csv. Baris pertama adalah judul kolom.

| Kolom | Wajib |
|---|---|
| Bahasa Indonesia | Ya |
| Bahasa Asing | Ya |
| Cara Baca | Tidak |
| Contoh Kalimat | Tidak |
| Arti Contoh Kalimat | Tidak |
| Bahasa Indonesia yang Mirip | Tidak |
| Catatan | Tidak |

Aturan impor:
- Tampilkan pratinjau sebelum disimpan: jumlah kata yang siap masuk, dan baris bermasalah beserta alasannya.
- Baris tanpa kolom wajib dilewati, bukan menggagalkan seluruh file.
- Baris dengan pasangan Indonesia dan asing yang sama persis dianggap duplikat dan dilewati.
- Beberapa jawaban yang sama-sama benar ditulis dengan pemisah titik koma, contoh: `das Auto; der Wagen`. Garis miring juga diterima.
- File bisa ditambahkan ke pembelajaran yang sudah ada. Kata lama dan progresnya tidak boleh hilang.
- Sediakan tombol untuk mengunduh contoh template.

## 5. Halaman

Navigasi bawah berisi tiga menu: **Beranda, Statistik, Pengaturan**. Navigasi ini disembunyikan selama sesi belajar.

### A. Beranda
- **Tombol Belajar Hari Ini** di paling atas, dengan keterangan jumlahnya, misalnya "8 ulasan, 5 kata baru". Aturannya di bagian 7.
- Daftar pembelajaran: nama, bahasa, jumlah kata, progres hafalan, dan jumlah kata yang waktunya diulas.
- Tombol Tambah Pembelajaran: nama, bahasa, unggah file atau mulai kosong.
- Ubah nama, bagikan, dan hapus pembelajaran.
- Bagikan membuat file .xlsx 5 kolom lewat menu berbagi HP. Progres pribadi tidak ikut. Penerima membukanya lewat Tambah Pembelajaran.

### B. Menu Pembelajaran
- Jumlah Sudah Hafal dan Belum Hafal. Bisa dibuka jadi dua tab.
- **Hafalin:** alur belajar utama.
- **Ulas Ulang:** tampilkan jumlah kata yang waktunya diulas.
- **Latihan:** membuka halaman F.
- **Kelola Kata:** cari, tambah, ubah, hapus.
- Kalau ada sesi yang belum selesai, tampilkan tombol Lanjutkan Sesi.

### C. Hafalin
1. **Pilih jumlah kata:** 5, 10, 15, atau isi sendiri. Kata diambil dari Belum Hafal, acak atau urut file. Kalau sisa kata lebih sedikit, pakai semua yang ada.
2. **Layar Hafalan:** info lengkap hanya untuk kata yang dipilih. Layar lebar memakai tabel 5 kolom, layar HP memakai kotak ke bawah. Ikon mata untuk menyembunyikan bahasa asing atau bahasa Indonesia. Kolom kosong tidak ditampilkan di kotak HP.
3. **Layar Kartu:** hanya kata dari kelompok tadi, dan urutannya selalu diacak supaya tidak hafal urutan. Mode awal Ketik Jawaban, arah Indonesia ke Bahasa Asing.

### D. Sudah Hafal dan Ulas Ulang
- Daftar kata hafal, terakhir diulas, dan jadwal ulas berikutnya.
- Ulas Ulang: pilih jumlah (5, 10, semua) dan urutan (waktunya diulas, paling lama belum diulas, atau acak).
- Tombol Kembalikan ke Belum Hafal per kata.

### E. Layar Akhir Sesi
- Jumlah hafal/bertahan, salah/keluar, dan daftar katanya.
- Tombol Ulangi yang Salah dan Lanjut Kelompok Berikutnya.

### F. Latihan

| Latihan | Isi |
|---|---|
| **Kilat** | 4 Pilihan sebanyak mungkin dalam 60 detik dengan rekor pribadi, atau **Santai** tanpa waktu dan tanpa rekor |
| **Cocokkan** | Pasangkan kata dengan artinya, 5 pasang sekali tampil |
| **Susun Kalimat** | Urutkan kata dari contoh kalimat yang diacak |
| **der / die / das** | Muncul kata benda tanpa artikel, pilih artikelnya. Hanya untuk bahasa Jerman |
| **Dengar dan Ketik** | Suara diputar, ketik kata asingnya. Ada tombol putar ulang dan putar pelan |
| **Kata Bandel** | Kata yang sering salah, dengan mode Ketik |
| **Lengkapi Kalimat** | Isi kata yang kosong di contoh kalimat |
| **Latihan Bebas** | Atur sendiri mode, arah, sumber, dan jumlah kata |

- Selain Kilat, pilih 10, 20, atau semua kata. Pilihan terakhir diingat, jadi latihan bisa dimulai dengan satu ketukan.
- Setelah selesai, tampilkan hasil dan daftar kata yang salah. Di Kilat, jawaban yang benar terlihat sebentar setiap kali salah.
- Latihan yang belum bisa dipakai tetap terlihat, dengan alasannya. Contoh: "Butuh minimal 5 kata benda dengan artikel" atau "Suara bahasa Jerman belum ada di HP ini".
- Artikel dikenali dari jawaban pertama yang diawali der, die, atau das.

### G. Statistik

Bisa dilihat untuk semua pembelajaran atau satu saja, dalam rentang 7 hari, 30 hari, atau semua. Urutan dari atas:

1. **Kata Sudah Hafal:** jumlah sekarang dari semua kata, dan grafik perkembangannya.
2. **Daya ingat:** persentase ulasan yang sudah waktunya dan dijawab benar tanpa Bantuan pada percobaan pertama. Muncul setelah 10 ulasan.
3. **Kata tersulit:** 10 kata yang paling sering salah, dengan tombol untuk langsung melatihnya.

Aturan statistik:
- Semua angka dihitung dari riwayat asli. Jangan memakai data palsu.
- Kalau data belum cukup, tulis apa yang dibutuhkan.
- Menyentuh grafik menampilkan tanggal dan angka pastinya.

### H. Pengaturan
- Tema: terang, gelap, ikut HP.
- Jumlah kata baru per hari dan batas ulasan per sesi.
- Pengingat harian: nyala/mati dan jam.
- Wajib artikel der/die/das: ya/tidak.
- Cadangkan dan pulihkan data.

## 6. Mode kartu

Pengaturan sebelum main: arah tebakan, jumlah, urutan, serta tampilkan atau sembunyikan Cara Baca dan Contoh Kalimat.
- Di Latihan Bebas, pengguna juga memilih sumber kata: Belum Hafal, Sudah Hafal, atau semua.
- Untuk arah Indonesia ke Bahasa Asing, Cara Baca dan Contoh Kalimat bisa membocorkan jawaban. Kalau dinyalakan di mode Ketik, anggap sebagai Bantuan.

| Mode | Cara main | Pengaruh ke status |
|---|---|---|
| Ketik Jawaban | Ketik jawaban. Ada tombol Bantuan dan Nyerah | Bisa mengubah status, lihat bagian 7 |
| 4 Pilihan | 1 benar, 3 pengecoh dari pembelajaran yang sama | Tidak ada |
| Kartu Bolak-Balik | Tebak, balik, lalu pilih Lupa atau Ingat. Bisa juga digeser: kanan ingat, kiri lupa | Tidak ada |
| Dengar dan Ketik | Dengar suara, ketik kata asingnya | Tidak ada |
| der / die / das | Pilih artikel kata benda | Tidak ada |
| Lengkapi Kalimat | Ketik kata yang kosong di contoh kalimat | Tidak ada |

- **Buat kata mirip dari kartu:** setelah jawaban salah, tampilkan tombol "Buat kata mirip", atau "Ubah kata mirip" kalau sudah ada isinya. Pengguna mengetik di panel bawah tanpa keluar dari sesi, dan hasilnya langsung tersimpan ke kata itu.
- Bantuan bertahap: tekan pertama memunculkan kata Indonesia yang mirip, lalu setiap tekan membuka satu huruf (`der H•••`). Kalau kolom mirip kosong, langsung huruf. Huruf terakhir tidak dibuka.
- 4 Pilihan butuh minimal 4 jawaban berbeda. Kalau kurang, nonaktifkan mode dan jelaskan alasannya. Pengecoh tidak boleh ikut benar.
- Kata yang salah atau Lupa diulang di akhir sesi, kecuali di Kilat 60 Detik.

## 7. Aturan status hafal

**Awal:** semua kata baru berstatus Belum Hafal.

**Naik ke Sudah Hafal** kalau semua ini terpenuhi:
- Mode Ketik, arah Indonesia ke Bahasa Asing.
- Benar pada percobaan pertama di sesi itu.
- Tanpa Bantuan.

Pengulangan di akhir sesi hanya latihan dan tidak menaikkan status, karena jawabannya baru saja ditampilkan. Kata itu bisa naik di sesi berikutnya.

**Jadwal ulas.** Kata yang baru hafal dijadwalkan diulas 1 hari kemudian (level 1). Setiap lulus Ulas Ulang yang memang sudah waktunya, jaraknya naik:

| Level | Jarak ulas berikutnya |
|---|---|
| 1 | 1 hari |
| 2 | 3 hari |
| 3 | 7 hari |
| 4 | 14 hari |
| 5 | 30 hari |

Kata level 5 yang lulus tetap diulas tiap 30 hari. Mengulas sebelum waktunya boleh dan memperbarui tanggal terakhir diulas, tapi level dan jadwal tidak berubah.

**Hasil Ulas Ulang** (selalu Ketik, Indonesia ke Bahasa Asing):
- Benar tanpa Bantuan: tetap Sudah Hafal.
- Salah, pakai Bantuan, atau Nyerah: memakai 1 dari 3 kesempatan. Kata tetap Sudah Hafal, level tetap, dan diulas lagi besok. Info lengkap ditampilkan.
- Gagal 3 kali ulas berturut-turut: kembali ke Belum Hafal, level jadi 0. Jawaban benar tanpa Bantuan mengembalikan kesempatan jadi 3; "hampir" tidak mengubah hitungan.

**Latihan:** Latihan Bebas dan Kata Bandel boleh menaikkan status sesuai syarat di atas. Latihan lain tidak mengubah status. Semua latihan tidak pernah menurunkan status. Hanya Ulas Ulang, termasuk bagian ulasan di Belajar Hari Ini, dan tombol manual yang bisa menurunkan.

**Belajar Hari Ini:**
1. Mulai dari kata yang waktunya diulas dari semua pembelajaran, dikelompokkan per pembelajaran supaya bahasanya tidak tercampur. Yang paling lama terlewat didahulukan. Awalnya maksimal 20 kata per sesi. Aturannya sama dengan Ulas Ulang.
2. Lanjut ke kata baru dari pembelajaran yang terakhir dibuka. Awalnya 5 kata per hari, lewat Layar Hafalan lalu Ketik. Aturannya sama dengan Hafalin.
3. Kalau ulasan yang menumpuk lebih dari 30, kata baru dilewati dulu dan pengguna diberi tahu alasannya. Pengguna tetap boleh menambah sendiri.
4. Kalau semua sudah selesai, tampilkan "Selesai untuk hari ini" dan pilihan untuk latihan.

**Kata Bandel:** kata yang salah minimal 3 kali dari 10 jawaban percobaan pertama terakhir. Kata keluar sendiri dari daftar kalau sudah tidak memenuhi syarat itu.

## 8. Penilaian jawaban ketik

Periksa dengan urutan ini:
1. Abaikan huruf besar/kecil, spasi berlebih, dan tanda baca di akhir.
2. Cocok dengan salah satu jawaban yang dipisah titik koma atau garis miring: **benar**. Isi tanda kurung tidak wajib diketik.
3. Untuk bahasa Jerman, `ae`, `oe`, `ue`, `ss` diterima sebagai `ä`, `ö`, `ü`, `ß`. Bentuk yang tepat tetap ditampilkan.
4. Jawaban adalah kata lain di pembelajaran yang sama dengan arti Indonesia yang sama: **tidak dihitung salah**. Tampilkan "Itu juga benar, tapi yang dicari kata lain", lalu coba lagi.
5. Kata bendanya benar tapi artikel der/die/das salah atau tidak ditulis: **salah**, dengan pesan khusus soal artikel. Sediakan pengaturan untuk tidak mewajibkan artikel.
6. Hanya beda 1 huruf dan jawabannya minimal 5 huruf: tampilkan "Hampir, cek ejaannya" dan beri 1 kesempatan. Kalau lalu benar, status kata tidak berubah: tidak naik, tidak turun. Di Ulas Ulang, jadwalnya menjadi besok.
7. Selain itu: **salah**. Tampilkan jawaban dan info lengkap.

## 9. Kenyamanan

- Tombol huruf khusus di bawah kotak ketik, sesuai bahasa. Jerman: ä, ö, ü, ß.
- Ikon speaker untuk kata dan contoh kalimat. Di arah Indonesia ke Bahasa Asing, speaker baru muncul setelah menjawab. Kalau suara bahasa itu tidak ada di HP, beri tahu pengguna.
- Sesi tersimpan otomatis setiap selesai satu kartu, jadi aman kalau aplikasi tertutup.
- Pengingat harian lewat notifikasi lokal, tanpa internet. Tawarkan setelah sesi pertama selesai, jangan saat aplikasi baru dibuka. Isinya jumlah nyata, misalnya "8 kata waktunya diulas", dan tidak dikirim kalau tidak ada ulasan. Jadwalkan 7 hari ke depan dari perkiraan ulasan, lalu perbarui setiap sesi selesai. Kalau izin ditolak, aplikasi tetap berjalan normal.
- Cadangkan semua data, termasuk riwayat dan pengaturan, ke satu file dan pulihkan dari file itu. Beri peringatan sebelum menimpa data.
- Setiap halaman punya tampilan memuat, kosong, dan error yang jelas.

## 10. Batas versi

**Versi 1:** semua di atas.

**Nanti saja:** versi laptop dengan tombol pintas, sinkronisasi antar perangkat, dan rilis iOS.

**Tidak dibuat:** login, peringkat, chat AI, koin, dan hadiah.

## 11. Tahapan kerja

1. **Persiapan:** jalankan `flutter doctor`, cek folder, buat proyek, navigasi, serta tema terang dan gelap sesuai bagian 13. Buat dulu satu contoh Beranda dan satu contoh Layar Kartu dengan data contoh, lalu tunggu persetujuan saya soal desainnya.
2. **Data:** database, Beranda, tambah/ubah/hapus pembelajaran, Kelola Kata.
3. **Impor:** template, unggah file, pratinjau.
4. **Aturan inti:** penilaian jawaban dan status hafal, lengkap dengan tes otomatis untuk setiap aturan di bagian 7 dan 8.
5. **Hafalin:** pilih jumlah, Layar Hafalan, mode Ketik, huruf khusus, buat kata mirip dari kartu, akhir sesi, simpan dan lanjutkan sesi, serta pencatatan riwayat.
6. **Ulas Ulang dan Belajar Hari Ini:** jadwal, daftar Sudah Hafal, dan alur gabungan, lengkap dengan tes otomatis.
7. **Cadangan dan APK percobaan:** cadangkan dan pulihkan data, buat keystore, atur signing release, lalu buat APK. Saya pakai 3-5 hari dan memberi masukan. Pakai keystore yang sama untuk semua APK berikutnya supaya pembaruan tidak menghapus data. Perubahan database setelah ini wajib memakai migrasi.
8. **Latihan:** 4 Pilihan, Kartu Bolak-Balik, suara, dan semua latihan di halaman F.
9. **Statistik:** semua isi halaman G. Tes otomatis untuk daya ingat dan pergantian hari.
10. **Pelengkap:** pengingat harian dan bagikan pembelajaran.
11. **APK akhir:** ikon, splash screen, nomor versi, tes menyeluruh, lalu `flutter build apk --release`.

## 12. Aturan untuk AI

1. Mulai dengan membaca dokumen ini, lalu sampaikan rencana dan pertanyaan. TUNGGU persetujuan saya sebelum menulis kode.
2. Kerjakan satu tahap setiap kali. Jangan membuat tombol atau fitur palsu.
3. Setelah tiap tahap, jalankan `flutter analyze` dan `flutter test`, perbaiki errornya, lalu jelaskan cara mengetesnya di HP. Tunggu saya bilang "lanjut".
4. Jangan menghapus file, mengganti teknologi, atau mengubah aturan di dokumen ini tanpa izin.
5. DILARANG melakukan `git push`. Push hanya saya lakukan sendiri.
6. Password keystore saya isi sendiri. Masukkan keystore dan `key.properties` ke `.gitignore`, dan ingatkan saya mem-backup keystore.
7. Di akhir, sebutkan lokasi APK dan beri checklist tes di HP asli.

## 13. Desain

**Kesan:** bersih, tenang, ringan. Kata yang dipelajari selalu jadi hal paling menonjol di layar.

### Warna

| Peran | Terang | Gelap |
|---|---|---|
| Latar | `#F2F2F7` | `#000000` |
| Permukaan | `#FFFFFF` | `#1C1C1E` |
| Kontrol (segmen, tombol tenang) | `#E5E5EC` | `#2C2C30` |
| Teks utama | `#111113` | `#F7F7FA` |
| Teks kedua | `#636369` | `#A3A3AB` |
| Biru utama | `#005CD0` | `#3B96FF` |
| Teks di tombol biru | `#FFFFFF` | `#00142E` |
| Benar / hafal | `#156A30` | `#32D05C` |
| Salah / keluar | `#BE0F1B` | `#FF6B63` |
| Bantuan / hampir | `#854B00` | `#FFB340` |

- Biru dipakai untuk aksi utama dan progres saja. Untuk hasil jawaban, hijau, merah, dan kuning hanya dipakai sesuai arti di atas. Pengecualian: ikon menu memakai kotak berwarna (`HafalinColors.tile...`) sebagai pembeda menu.
- Kontras semua warna tulisan minimal 4,5 dan diperiksa di `test/widget_test.dart`.
- Benar dan salah selalu disertai ikon atau teks, tidak hanya warna.
- Tema awal mengikuti HP. Pilihan pengguna disimpan.
- Semua warna diambil dari satu file tema. Jangan menulis kode warna langsung di halaman.

### Permukaan
- Tanpa blur dan tanpa efek kaca, supaya ringan di HP lama. Bar bawah padat dengan garis tipis.
- Isi dikelompokkan dalam kotak membulat tanpa garis tepi (`ListGroup`, atau `GroupedItem` untuk daftar panjang), dipisah garis tipis.
- Menu pilihan muncul dari bawah (`showActions`), pesan penting di tengah (`showAlert`), pilihan berderet memakai `Segments`, dan saklar memakai `SwitchRow`.

### Huruf dan bentuk
- Font Inter, disimpan di aset aplikasi supaya jalan offline. Hanya berisi huruf Latin; bahasa lain memakai font HP.
- Judul halaman utama 32, kata di kartu 34 (bisa kecil atau besar lewat Pengaturan), isi 16, keterangan 13-14. Tata letak tidak boleh rusak saat ukuran huruf HP diperbesar.
- Jarak memakai kelipatan 4. Sudut 22 untuk kartu soal, 16 untuk kelompok, 13 untuk tombol dan kotak ketik.
- Area sentuh minimal 48 x 48.

### Gerak
- Pindah halaman bergeser dari kanan dan bisa ditutup dengan menggeser dari tepi kiri. Gulir memantul di ujung.
- Yang bisa ditekan mengecil sedikit (`Pressable`). Muncul elemen 180-250 ms, balik kartu sekitar 350 ms.
- Animasi hanya mengubah posisi, skala, putaran, atau transparansi.
- Getar halus saat menjawab dan membalik kartu, bisa dimatikan.
- Hormati pengaturan kurangi animasi di HP.

### Tata letak
- Beranda: kotak cari, lalu daftar pembelajaran dengan nama, progres, dan jumlah kata yang waktunya diulas.
- Menu Pembelajaran: kartu tahap jadi satu-satunya yang berwarna penuh. Latihan berupa kisi dua kolom per kelompok, dan menjadi daftar satu kolom kalau huruf HP besar.
- Statistik: satu kolom dengan jarak lega, hanya tiga bagian.
- Layar Kartu: fokus ke soal. Hanya ada progres, kartu, kotak ketik, huruf khusus, dan tombol. Kotak ketik dan tombol tetap terlihat saat keyboard terbuka.

### Yang harus dihindari
- Gradasi ungu-biru, bola cahaya blur di latar, dan efek neon.
- Emoji sebagai ikon.
- Semua hal dimasukkan ke kotak berbayang dengan bentuk dan ukuran yang sama.
- Kotak statistik atau label yang tidak membantu belajar.
- Kalimat kosong seperti "Tingkatkan potensimu". Tulis langsung, misalnya "12 kata waktunya diulas".

## 14. Keputusan yang sudah disetujui

Dicatat 2026-12-24. Bagian ini melengkapi dan, kalau bertentangan, menggantikan bagian sebelumnya.

### Lingkungan dan repo
- **Flutter** dipasang di `C:\dev\flutter`, kanal stable. Cek dulu dengan `flutter doctor`.
- **Package ID final:** `com.lakaisha.hafalin`.
- **Git:** repo lokal, commit per tahap. Tidak ada remote dan tidak ada push. Keystore, `key.properties`, dan file rahasia lain sudah masuk `.gitignore` sebelum commit pertama.
- **Perangkat uji:** HP Android asli lewat USB.

### Bahasa pembelajaran
- Pilihan tetap: Jerman, Inggris, Jepang, Korea, Arab, Mandarin, Prancis, Spanyol, Belanda, dan **Lainnya**.
- Tiap bahasa membawa kode suara TTS, daftar huruf khusus, dan arah teks. Aturan der/die/das dan `ae/oe/ue/ss` hanya untuk Jerman.
- Untuk **Lainnya**, pengguna boleh mengisi huruf khusus sendiri, disimpan per pembelajaran.
- **Bahasa Arab tampil dari kanan ke kiri**: kata di kartu, kotak ketik, Layar Hafalan, dan daftar kata.

### Tambahan struktur data
- Pembelajaran: `terakhir dibuka`, dipakai Belajar Hari Ini. Juga huruf khusus kustom untuk bahasa Lainnya.
- Sesi: `durasi aktif`, dipakai untuk waktu belajar dengan jeda maksimal 60 detik.
- Tabel **Rekor Kilat** per pembelajaran.
- **Pengaturan** disimpan di database supaya ikut tercadangkan.
- **Kolom "jumlah salah" dihapus dari tabel Kata.** Jumlah salah selalu dihitung dari Riwayat Jawaban supaya angkanya tidak bisa berbeda.

### Aturan status dan penilaian
- **Level dan jadwal:** baru hafal = level 1, diulas 1 hari lagi. Lulus ulasan yang sudah waktunya di level N = level N+1 dengan jarak sesuai tabel (3, 7, 14, 30 hari). Level 5 tetap 30 hari. Ulasan sebelum waktunya hanya memperbarui `terakhir diulas`, level dan jadwal tidak berubah.
- **"Hampir" lalu benar di Ulas Ulang:** level tetap, jadwal ulas jadi besok.
- **"Itu juga benar, tapi yang dicari kata lain":** percobaan berikutnya masih dihitung sebagai percobaan pertama, **selama belum memakai Bantuan**.
- **Wajib artikel der/die/das:** default **ya**.

### Kata Bandel dan statistik
- Yang dihitung salah untuk Kata Bandel: hasil **salah** dan **nyerah**. Hasil **hampir** tidak dihitung.
- **Kartu Bolak-Balik** tidak dihitung untuk Kata Bandel dan Ketepatan per latihan, karena pengguna menilai sendiri. Tetap dihitung untuk jumlah kartu dijawab dan waktu belajar.

### Cadangan
- Satu file `.json` dengan **nomor versi format**.
- Isi file diperiksa dulu (versi, struktur, kelengkapan) sebelum menimpa data yang ada. Kalau tidak valid, data lama tidak disentuh.

### Font
- Inter 4.1 disimpan di `assets/fonts/` bersama file lisensi OFL-nya (menggantikan Plus Jakarta Sans sejak versi 1.1.0).

## 15. Catatan Rilis APK

- Keystore rilis: `C:\dev\hafalin-keystore\hafalin-upload.jks` (alias `hafalin`), di luar folder proyek.
- Password dan lokasi keystore ada di `android/key.properties` (masuk `.gitignore`, tidak pernah di-commit).
- Semua APK berikutnya wajib ditandatangani keystore yang sama. Kalau keystore hilang, pembaruan tidak bisa dipasang di atas versi lama dan data di HP ikut hilang. Backup keystore dan `key.properties` ke tempat aman di luar laptop.
- Versi pertama: `1.0.0+1`. Naikkan angka setelah `+` setiap membuat APK baru.
- Skema database versi 4 (sejak 1.0.15). Perubahan database setelah ini wajib memakai migrasi Drift.

## 16. Perubahan setelah tes di HP (versi 1.0.1)

- Hafalin tetap hanya mode Ketik (dikonfirmasi). 4 Pilihan dan Bolak-Balik lewat Latihan.
- Menu Pembelajaran dirapikan: progres dan dua angka di satu kartu, Hafalin dan Ulas Ulang berdampingan, semua latihan tampil langsung sebagai kotak, Kelola Kata di bawah. Fitur tidak berubah.
- Statistik ditampilkan sebagai kartu dengan kotak angka, penjelasan diringkas.
- Pilihan (bahasa, pembelajaran di Statistik) dibuka sebagai daftar dari bawah, bukan dropdown.
- Tombol teks diberi latar supaya terlihat sebagai tombol.
- Di 4 Pilihan dan Kilat, pilihan berbahasa asing langsung diucapkan saat diketuk.
- Suara benar dan salah setelah menjawab. Bisa dimatikan di Pengaturan > Suara (bawaan: nyala). "Hampir" tidak berbunyi.

## 17. Perubahan setelah tes kedua (versi 1.0.2)

- Cara Baca dan Contoh Kalimat (kalau dinyalakan) baru muncul setelah menjawab, tidak lagi di soal. Karena tidak membocorkan jawaban, tidak lagi dihitung sebagai Bantuan (mengganti aturan di bagian 6 atas permintaan pengguna). Pilihan ini hanya ada di mode Ketik.
- Suara benar/salah disiapkan saat sesi dibuka supaya berbunyi tepat saat menjawab.
- Pilihan Pembelajaran di Statistik kembali berupa dropdown yang muncul tepat di bawah kolom.
- Lembar bawah (ubah kata, kata mirip) berlatar padat dan menutupi bar navigasi.
- Font Plus Jakarta Sans dipakai di semua teks, termasuk tombol dan judul.
- Logo dan nama di Beranda, gradasi biru untuk Belajar Hari Ini dan Hafalin, ikon aplikasi baru (kartu hafalan bertumpuk).
- Animasi: perpindahan halaman memudar dan bergeser sedikit (240 ms), kartu berganti tanpa bertumpuk, pesan hasil muncul halus. Semua mengikuti pengaturan kurangi animasi di HP.

## 18. Perubahan setelah tes ketiga (versi 1.0.3)

- Menu Pembelajaran disusun ulang atas permintaan pengguna: judul besar dengan lingkaran progres, lalu **Latihan** (pemanasan, paling atas) dan **Uji Hafalan** (Hafalin dan Ulas Ulang) sebagai daftar berkelompok. Tidak ada lagi tombol biru besar. Fitur dan aturan tidak berubah.
- Bacakan otomatis: ikon speaker di kanan atas setiap sesi dan Kilat. Kalau nyala, kata asing dibacakan setelah menjawab, benar atau salah; di 4 Pilihan dan Kilat yang dibacakan adalah pilihan yang diketuk. Juga bisa diatur di Pengaturan > Suara (bawaan: nyala).
- Suara benar dan salah dibuat ulang, lebih jelas dan lebih keras.

## 19. Perubahan setelah tes keempat (versi 1.0.5)

- Bacakan otomatis mengikuti kapan kata asing muncul di layar: soal berbahasa asing dibacakan saat kartu muncul; di arah Indonesia ke bahasa asing, dibacakan saat jawabannya terlihat (setelah menjawab, saat kartu Bolak-Balik dibalik, atau pilihan yang diketuk). Suara dihentikan setiap pindah kartu supaya tidak terlambat terdengar di soal baru.
- Suara benar (nada kayu dua ketukan) dan salah (nada turun pendek) diganti.
- Latihan Bebas: bagian Rekomendasi berisi template siap mulai (Pemanasan, Kartu Bolak-Balik, Latihan Ketik, Segarkan Hafalan). Template tidak mengubah pilihan yang diingat. Di bawahnya "Atur sendiri" dengan pilihan yang dirapikan; mode yang tidak bisa dipakai tampil redup dengan alasannya.
- Baris menu memakai tombol kecil (Mulai, Ulas, Buka) dan ikon dalam lingkaran, bukan tanda panah.

## 20. Tahap Belajar menggantikan Belajar Hari Ini (versi 1.0.6)

Atas permintaan pengguna, mengganti aturan di bagian 5A dan 7:
- Belajar Hari Ini dihapus, baik dari Beranda maupun dari Menu Pembelajaran. Beranda hanya berisi logo dan daftar pembelajaran.
- Penggantinya adalah Tahap Belajar di dalam setiap pembelajaran. Kata dibagi per tahap sesuai urutan file, 20 kata per tahap secara bawaan. Jumlahnya bisa diatur di Pengaturan → Tahap Belajar (5–50).
- Tidak ada batas harian. Pengguna boleh menyelesaikan tahap sebanyak apa pun dalam sehari.
- Tahap berikutnya terbuka setelah semua kata di tahap sekarang masuk Sudah Hafal. Tahap yang belum terbuka ditampilkan terkunci.
- Tahap yang sudah selesai bisa diulang lewat Latihan Bebas dengan kata dari tahap itu. Aturan statusnya sama dengan Latihan Bebas biasa.
- Kalau ada kata yang waktunya diulas, halaman Tahap Belajar menampilkan ajakan Ulas Ulang di bagian atas.
- Pengaturan "Kata baru per hari" dan "Batas ulasan per sesi" dihapus. Pengingat harian tetap menghitung ulasan dari semua pembelajaran.

## 21. Perubahan setelah tes kelima (versi 1.0.7)

- Tombol speaker di kanan atas (sesi, latihan, Kilat) membuka lembar Suara. Isinya dua sakelar: "Bacakan kata otomatis" dan "Suara benar dan salah". Keduanya sama dengan Pengaturan.
- Suara salah diganti dua nada kayu yang turun pelan, sejenis dengan suara benar.
- Halaman Tahap Belajar punya tombol "N kata/tahap" di kanan atas untuk mengubah jumlah kata per tahap (5–50). Aturannya sama dengan Pengaturan.
- Menu Pembelajaran:
  - Baris Tahap jadi kartu biru (gradasi merek) dengan garis progres, karena dipakai setiap hari.
  - Latihan jadi satu baris yang bisa dibuka dan ditutup, tertutup sejak awal.
  - Hafalin di bagian Uji Hafalan jadi kartu hijau dengan tombol penuh "Mulai Uji Hafalin", karena inilah penentu hafal. Ulas Ulang tetap baris biasa dan tombolnya biru kalau ada yang waktunya diulas.

## 22. Tahap, latihan, dan uji saling terhubung (versi 1.0.8)

Atas permintaan pengguna, Menu Pembelajaran disusun supaya latihan membantu tahap:
- **Kartu biru tahap** jadi satu-satunya tombol utama. Isinya: Tahap N dari M, garis progres, dan tiga langkah tahap itu:
  1. **Kenali**: Bolak-Balik (Bahasa Asing → Indonesia) dengan cara baca dan contoh.
  2. **Latih**: 4 Pilihan (Indonesia → Bahasa Asing).
  3. **Uji**: Hafalin (Layar Hafalan lalu Ketik). Kata yang benar masuk Sudah Hafal. Tombol ini putih penuh karena inilah penentu hafal.
  Kenali dan Latih memakai kata tahap yang belum hafal. Urutannya disarankan, tidak dikunci.
- Kalau ada kata yang waktunya diulas, ajakan Ulas muncul di dalam kartu biru.
- **Latihan** jadi deretan kartu kecil yang bisa digeser. Pilihan "Tahap N | Semua" menentukan sumber kata. Bawaannya Tahap N, supaya kata tahap itu makin familiar. Kilat dengan kata tahap tidak dihitung sebagai rekor. der/die/das, Dengar, dan Kata Bandel tetap menyaring sesuai jenisnya dari kata terpilih.
- Di halaman Tahap Belajar, ketuk sebuah tahap untuk membuka tiga langkahnya. Di tahap yang sudah selesai, Uji berupa latihan Ketik semua kata tahap itu. Di bawah daftar tahap ada "Hafalin pilih sendiri" dan "Ulas Ulang".
- Kelola Kata pindah ke ikon di kanan atas. Kartu Hafalin dan baris Ulas Ulang terpisah dihapus dari Menu Pembelajaran.

## 23. Menu Pembelajaran dibuat lega (versi 1.0.9)

Pengguna merasa susunan 1.0.8 aneh dan sempit, lalu memilih susunan "Lega & sederhana":
- Kartu biru tahap hanya berisi judul, garis progres, jumlah hafal, dan satu tombol besar "Lanjut Tahap N". Tombol itu membuka lembar tiga langkah (Kenali, Latih, Uji). "Semua tahap" tetap ada di pojok kartu.
- Ulas Ulang jadi baris sendiri di bawah kartu biru. Tombolnya biru penuh kalau ada kata yang waktunya diulas.
- Latihan kembali jadi daftar ke bawah, satu latihan per baris. Pilihan "Tahap N | Semua" tetap ada, bawaannya Tahap N.
- Aturan lain di bagian 22 tetap berlaku.

## 24. Kartu bolak-balik bebas (versi 1.0.10)

Atas permintaan pengguna:
- Langkah **Kenali** di tahap membuka halaman kartu bebas. Kartu diketuk untuk dibalik bolak-balik tanpa batas. Depan berisi kata bahasa asing dengan tombol suara, belakang berisi arti Indonesia, cara baca, contoh kalimat, dan kata mirip. Pindah kartu dengan menggeser atau tombol **Sebelumnya / Lanjut**. Kartu terakhir punya tombol Selesai. Tidak ada penilaian, jadi status kata tidak berubah dan waktunya tidak masuk Statistik.
- Kartu dipakai sesuai urutan file, berisi semua kata tahap itu.
- Mode Bolak-Balik di Latihan juga bisa diketuk untuk dibalik bolak-balik. Tombol Lupa / Lanjut tetap ada karena latihan itu menyimpan nilai.

## 25. Kenali dan Latih tidak langsung keluar (versi 1.0.11)

Atas permintaan pengguna:
- Kenali tidak punya tombol Sebelumnya / Lanjut. Pindah kartu cukup dengan geser, dan nomor kartu tampil di sebelah garis progres.
- Kata utama di depan (bahasa asing) dan di belakang (arti Indonesia) ada di posisi yang sama, supaya mata tidak perlu pindah saat kartu dibalik. Di bawahnya, dengan ukuran kecil: kata asing dengan tombol suara, Cara Baca, Contoh Kalimat, dan kata mirip.
- Setelah kartu terakhir, geseran tertahan di halaman penutup. Isinya "Lanjut ke 2. Latih" (kalau dibuka dari tahap), "Lihat kartu dari awal", dan "Keluar".
- Akhir sesi Latih dari tahap menawarkan "Lanjut ke 3. Uji (Tahap N)" atau "Keluar". Nomor tahap disimpan di opsi sesi. Sesi lama tanpa nomor tahap tetap terbaca, jadi tidak perlu migrasi database.

## 26. Catatan dan format jawaban lebih longgar (versi 1.0.12)

Atas permintaan pengguna:
- Garis miring diterima sebagai pemisah jawaban seperti titik koma, kecuali di dalam tanda kurung. `der/die Angestellte` dibaca sebagai `der Angestellte; die Angestellte` dan tidak masuk latihan der/die/das.
- Isi tanda kurung tidak wajib diketik: `ini (yang ini)` menerima `ini`. Isi kurung tetap tampil di soal dan tetap membedakan arti (`dia (perempuan)` dan `dia (laki-laki)` bukan arti yang sama).
- Suara tidak membacakan isi kurung, dan pemisah jawaban dibaca sebagai jeda.
- Kolom baru **Catatan** (opsional) untuk penjelasan singkat. Tampil setelah menjawab, tidak ikut dinilai. Di Layar Hafalan, catatan disembunyikan selama salah satu kolom ditutup.
- Database naik ke skema 2 dan cadangan ke format 2. Data lama dan cadangan lama tetap terbaca, catatannya kosong.
- Ikon speaker dan putar pelan di Dengar dan Ketik memakai warna kontras di atas biru, supaya terbaca di tema gelap dan terang.
- Kata Sudah Hafal punya 3 kesempatan di Ulas Ulang sebelum kembali ke Belum Hafal (lihat bagian 7). Hitungannya diambil dari riwayat jawaban sejak kata terakhir masuk Sudah Hafal, jadi tidak ada kolom baru.

## 27. Perbaikan hasil pemeriksaan (versi 1.0.13)

- **Akhir sesi:** kata yang memang sudah hafal dan dijawab benar ditulis sebagai "benar, memang sudah hafal", bukan dianggap belum masuk.
- **Impor memperbarui kata lama:** kalau pasangan kata sudah ada tetapi isi lainnya berbeda, pengguna ditanya dulu. Kolom kosong di file tidak menghapus isi lama dan progres tidak berubah.
- **Jenis teks CSV:** UTF-8, UTF-16, dan Windows-1252 terbaca. Untuk yang terakhir, pengguna diminta mengecek huruf khususnya. Baris dengan kolom berlebih dilewati dengan alasan.
- **Pengingat:** tiap hari selama 7 hari, lalu seminggu sekali selama 12 minggu.
- **Sesi:** Hafalin, Ulas Ulang, dan Latihan masing-masing punya satu sesi yang bisa dilanjutkan. Kilat tidak bisa dilanjutkan.
- **Tahap:** tahap yang pernah terbuka tidak terkunci lagi kalau ada kata lama yang kembali ke Belum Hafal.
- **Cadangan:** tanggal cadangan terakhir tampil di Pengaturan. Beranda mengingatkan setelah 14 hari, dan "Nanti saja" menundanya 7 hari.
- **Salin prompt AI** di halaman impor, sesuai bahasa pembelajaran.
- Lembar bawah dan halaman penutup kartu bisa digulir kalau huruf HP besar. Ikon notifikasi memakai siluet putih. Versi di Pengaturan harus sama dengan pubspec.yaml.
- Kode Belajar Hari Ini dan daftar latihan lama yang tidak dipakai dihapus. Riwayat lamanya tetap terbaca.

## 28. Arti contoh kalimat dan prinsip fitur (versi 1.0.14)

- **Prinsip dari pengguna:** belajar tanpa tekanan, jadi tidak ada target harian dan sejenisnya. Fitur hanya untuk menghafal kosakata.
- Kolom baru **Arti Contoh Kalimat** (opsional), juga ada di template, file yang dibagikan, form kata, dan prompt AI. Tampil redup tepat di bawah kalimatnya, dan ikut tertutup saat kolom Indonesia ditutup di Layar Hafalan.
- Saat impor memperbarui kata lama, kalimat baru tanpa arti mengosongkan arti lama supaya tidak salah pasangan.
- Panel info kata dibagi per bagian dengan garis tipis. Cara Baca pindah ke bawah kata asingnya.
- Database naik ke skema 3 dan cadangan ke format 3. Data dan cadangan lama tetap terbaca.

## 29. Latihan kalimat dan kata pilihan (versi 1.0.15)

- **Lengkapi Kalimat:** kata dikosongkan dari contoh kalimatnya, lalu diketik. Hanya untuk kata yang bentuknya persis ada di kalimat. Kata benda boleh dijawab dengan atau tanpa artikel. Status kata tidak berubah.
- **Sering Tertukar:** kalau jawaban salah ternyata kata lain di pembelajaran yang sama, pasangannya dicatat dan ditampilkan berdampingan. Masuk daftar setelah tertukar 2 kali, dan hilang setelah keduanya dijawab benar 2 kali. Kilat tidak ikut dicatat.
- **Dengarkan Otomatis:** kata, arti, contoh kalimat, dan artinya dibacakan berurutan. Layar ditahan tetap menyala, dan suara berhenti kalau aplikasi ditinggal.
- **Ulas kapan saja:** di Ulas Ulang bisa memilih semua kata yang sudah hafal. Ini hanya latihan, jadi status, level, dan jadwal tidak berubah. Pilihan ini menggantikan ulasan lebih awal.
- **Bintang:** kata bisa ditandai dari kartu, Layar Hafalan, dan daftar kata, lalu dilatih sendiri.
- Contoh kalimat sekarang menyala dari awal setelah jawaban benar.
- Kartu "Hari berturut-turut" dihapus karena terasa menekan.
- Database naik ke skema 4 dan cadangan ke format 4.

## 30. Tampilan gaya iOS dan latihan baru (versi 1.1.0)

- Seluruh tampilan diganti ke gaya iOS yang ringan (bagian 13 ditulis ulang). Aturan hafalan, database, dan format cadangan tidak berubah.
- **Kartu Bolak-Balik** bisa dijawab dengan digeser setelah dibalik.
- **Bantuan bertahap** di mode ketik membuka satu huruf setiap ditekan.
- **Cocokkan**: paling banyak 30 kata sekali main. Dalam satu ronde tidak ada dua kata dengan arti atau jawaban yang sama. Tidak mengubah status dan tidak masuk riwayat.
- **Susun Kalimat**: contoh kalimat 3 sampai 14 kata, paling banyak 15 kalimat sekali main. Tidak untuk bahasa yang ditulis tanpa spasi. Tidak mengubah status dan tidak masuk riwayat.
- **Kilat Santai**: tanpa waktu dan tanpa rekor, berhenti kapan saja.
- **Cari Kata** di Beranda mencari di semua pembelajaran, dari bahasa asing atau artinya. Aksen tidak perlu diketik. Hasilnya membuka lembar detail kata, yang juga terbuka dari daftar kata.
- **Pengaturan** baru: ukuran kata di kartu dan getar halus.
- **Statistik** diringkas menjadi tiga bagian. Hari ini, ketepatan per mode, jadwal 7 hari, dan sebaran level dihapus. Riwayatnya tetap tersimpan.
- **Tahan tombol suara** di samping kata atau kalimat untuk memutar pelan. Ketuk biasa tetap memutar normal.

## 31. Layar akhir lebih rapi (versi 1.1.1)

- Akhir sesi, akhir Kilat, dan akhir permainan memakai komponen yang sama (`result_widgets.dart`): ringkasan angka di satu kotak, lalu kata dikelompokkan dalam kotak per hasil dengan jumlahnya.
- Setiap baris berisi kata asing, artinya di bawahnya, dan tombol suara (tahan untuk putar pelan).
- Tombol di akhir Kilat menetap di bawah layar. Contoh isi di pratinjau impor memakai susunan yang sama: kata asing, lalu artinya.
