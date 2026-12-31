# HAFALIN: Blueprint dan Instruksi Kerja

Dokumen ini adalah acuan utama untuk AI di VS Code, dan hanya berisi aturan yang berlaku sekarang (versi 1.8.0). Riwayat perubahan ada di git. Kalau aturan berubah, ubah langsung di bagiannya, jangan menambah catatan perubahan di akhir. Kalau ada hal yang belum diatur di sini, tanya dulu, jangan menebak.

## 1. Ringkasan

HAFALIN adalah aplikasi belajar kosakata. Pengguna kenalan dulu dengan sedikit kata lewat info lengkap, lalu diuji pakai kartu.

Dua ciri khas yang tidak boleh hilang:
1. Kolom "kata Indonesia yang mirip" sebagai jembatan keledai.
2. Kata baru dianggap hafal kalau pengguna bisa mengetik jawabannya sendiri tanpa bantuan.

- Nama: HAFALIN
- Package ID: **com.lakaisha.hafalin** (final)
- Target: APK Android, aplikasi laptop Windows, dan versi web untuk iPhone. Kode harus tetap siap untuk iOS.
- Data: tersimpan di perangkat, tanpa login, bisa dipakai offline. Sinkronisasi antar perangkat pilihan pengguna dan mati dari awal (bagian 16).
- Tampilan: biru putih, modern, ringan, bergaya iOS dengan pilihan tema gelap. Detail di bagian 13.
- **Prinsip:** belajar tanpa tekanan, jadi tidak ada target harian, hari berturut-turut, dan sejenisnya. Fitur utama untuk menghafal kosakata, ditambah materi grammar dan contoh percakapan beserta latihannya. Latihan itu tidak menyimpan skor dan tidak mengubah status hafal.
- Bahasa aplikasi: Indonesia yang natural.

## 2. Teknis

- Flutter stable, Dart null safety.
- Riverpod untuk state, go_router untuk navigasi, Drift untuk database lokal.
- Package untuk pilih file, baca Excel/CSV, suara (text-to-speech), dan berbagi file: pilih yang masih aktif dirawat dan cocok dengan versi Flutter yang terpasang.
- Struktur folder per fitur. Pisahkan UI, logika, dan data.
- Aturan penilaian jawaban dan perubahan status ditulis sebagai kode terpisah dari UI, supaya bisa dites.

## 3. Struktur data

**Pembelajaran:** id, nama, bahasa, huruf khusus sendiri (untuk bahasa Lainnya), tanggal dibuat, terakhir dibuka.

**Kata:** id, id pembelajaran, urutan di file, bahasa Indonesia, bahasa asing, cara baca, contoh kalimat, arti contoh kalimat, kata Indonesia yang mirip, catatan, kategori, bintang, status (belum/sudah hafal), level ulasan (0-5), tanggal hafal, terakhir diulas, jadwal ulas berikutnya. Jumlah salah tidak disimpan, selalu dihitung dari Riwayat Jawaban.

**Sesi:** id, id pembelajaran, jenis (hafalin/ulas ulang/latihan), mode, arah tebakan, pilihan sesi (termasuk kategori dan nomor bagian), antrean dan hasil per kata, waktu mulai dan selesai, durasi aktif (jeda maksimal 60 detik), status selesai. Hafalin, Ulas Ulang, dan Latihan masing-masing punya satu sesi yang bisa dilanjutkan. Kilat tidak bisa dilanjutkan.

**Riwayat jawaban:** id, id kata, id sesi, waktu, mode, arah tebakan, percobaan pertama (ya/tidak), hasil (benar/hampir/salah/nyerah), pakai Bantuan (ya/tidak), sudah waktunya diulas (ya/tidak), kata yang tertukar.

**Riwayat status:** id kata, waktu, naik atau turun.

**Rekor Kilat:** satu per pembelajaran.

**Materi grammar:** id, id pembelajaran, urutan, judul, level, kategori, penjelasan, contoh kalimat beserta artinya, dan soal (soal, pilihan, jawaban, alasan). Tidak berhubungan dengan status hafal.

**Percakapan:** id, id pembelajaran, urutan, judul, level, kategori, situasi, dan kalimat (pembicara, kalimat, arti). Tidak berhubungan dengan status hafal.

**Pengaturan:** disimpan di database supaya ikut tercadangkan.

Menghapus pembelajaran ikut menghapus kata, sesi, riwayat, grammar, dan percakapannya, dan harus lewat konfirmasi.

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
| Kategori | Tidak |

Aturan impor:
- Tampilkan pratinjau sebelum disimpan: jumlah kata yang siap masuk, dan baris bermasalah beserta alasannya.
- Baris tanpa kolom wajib dilewati, bukan menggagalkan seluruh file.
- Baris dengan pasangan Indonesia dan asing yang sama persis dianggap duplikat dan dilewati.
- Beberapa jawaban yang sama-sama benar ditulis dengan pemisah titik koma, contoh: `das Auto; der Wagen`. Garis miring juga diterima.
- Garis miring di dalam tanda kurung bukan pemisah. `der/die Angestellte` dibaca sebagai `der Angestellte; die Angestellte` dan tidak masuk latihan der/die/das.
- File bisa ditambahkan ke pembelajaran yang sudah ada. Kata lama dan progresnya tidak boleh hilang.
- Kalau pasangan kata sudah ada tetapi isi lainnya berbeda, tanya dulu sebelum memperbarui. Kolom kosong di file tidak menghapus isi lama. Kalimat baru tanpa arti mengosongkan arti lama supaya tidak salah pasangan.
- CSV terbaca sebagai UTF-8, UTF-16, atau Windows-1252. Untuk yang terakhir, minta pengguna mengecek huruf khususnya. Baris dengan kolom berlebih dilewati dengan alasan.
- Pratinjau menampilkan kategori yang terbaca dan jumlah katanya.
- Sediakan tombol untuk mengunduh contoh template dan menyalin prompt AI sesuai bahasa pembelajaran. Kalau format data berubah, prompt ikut diperbarui.
- Prompt AI meminta kata Indonesia yang bunyinya mirip untuk setiap kata, dan hanya boleh kosong kalau memang tidak ada yang mendekati.
- Kalau ada kata tanpa kata mirip, Tambah dari file menawarkan prompt berisi kata-kata itu. Hasilnya diimpor sebagai pembaruan.

**File grammar** terpisah dari file kosakata, dengan kolom Materi (wajib), Level, Kategori, Penjelasan, Contoh Kalimat, Arti Contoh Kalimat, Soal, Pilihan, Jawaban, dan Alasan:
- Satu baris berisi satu contoh dan/atau satu soal. Bagian kosong di soal ditulis `___`, pilihan dipisah titik koma, dan jawaban harus ada di pilihannya. Soal yang tidak memenuhi syarat dilewati dengan alasan. Baris dengan Materi yang sama digabung, dan Materi yang kosong berarti lanjutan baris di atasnya.
- Pratinjau, baris bermasalah, dan pertanyaan sebelum memperbarui sama seperti impor kata. Contoh dari file mengganti semua contoh lama, begitu juga soal; bagian yang kosong tidak menghapus isi lama.
- Di Penjelasan, baris yang diawali `- ` tampil sebagai daftar, dan `**teks**` tampil tebal. Tanda tebal juga berlaku di contoh kalimat dan tidak dibacakan.

**File percakapan** punya kolom Judul (wajib), Level, Kategori, Situasi, Pembicara, Kalimat (wajib), dan Arti. Satu baris berisi satu kalimat, berurutan. Aturan penggabungan dan pembaruannya sama dengan grammar.

**Prompt AI grammar dan percakapan:**
- Sebelum menyalin, pengguna memilih level (A1 Pemula, A2 Dasar, B1 Menengah, B2 Menengah atas, C1 Mahir), jumlah, dan topik (boleh kosong).
- Prompt menyebut judul dan kategori yang sudah ada supaya tidak dibuat dua kali. Prompt percakapan juga membawa paling banyak 80 kata dari pembelajaran itu.
- Materi tanpa soal bisa dimintakan soalnya saja, lalu diimpor sebagai pembaruan.

## 5. Halaman

Navigasi bawah berisi tiga menu: **Beranda, Statistik, Pengaturan**. Navigasi ini disembunyikan selama belajar.

### A. Beranda
- Daftar pembelajaran: nama, bahasa, jumlah kata, progres hafalan, dan jumlah kata yang waktunya diulas.
- **Cari Kata** di semua pembelajaran, dari bahasa asing atau artinya. Aksen tidak perlu diketik. Hasilnya membuka lembar detail kata.
- Tambah Pembelajaran: nama, bahasa, unggah file atau mulai kosong.
- Ubah nama, bagikan, dan hapus pembelajaran. Bagikan membuat file .xlsx dengan semua kolom di bagian 4 lewat menu berbagi HP. Progres pribadi, grammar, dan percakapan tidak ikut.
- Pengingat cadangan setelah 14 hari. "Nanti saja" menundanya 7 hari.

### B. Menu Pembelajaran
Urutan dari atas:
1. Nama, progres, serta jumlah Belum Hafal dan Sudah Hafal yang bisa diketuk untuk membuka daftarnya (Belum, Hafal, Bintang).
2. Tombol lanjutkan kalau ada sesi yang belum selesai.
3. **Kartu biru kategori:** kategori yang sedang dipelajari, progres, satu tombol besar, dan tautan ke semua kategori.
4. **Buku Kata**, **Grammar**, **Percakapan**, dan **Ulas Ulang**. Grammar dan Percakapan tetap tampil walaupun belum ada kata.
5. **Latihan** dan kata pilihan (halaman F). Pilihan "Kategori ini | Semua kata" menentukan sumber kata, bawaannya kategori yang sedang dipelajari.

Kelola Kata (cari, tambah, ubah, hapus) ada di ikon kanan atas.

### C. Kategori
- Kata dipelajari per kategori, misalnya Hewan atau Makanan. "Hewan" dan "hewan" dianggap sama. Urutannya mengikuti file.
- Semua kategori langsung terbuka dan urutannya bebas. Kategori yang terakhir dipelajari dilanjutkan di Menu Pembelajaran. Tidak ada batas harian.
- Kategori dengan kata lebih banyak dari "Kata per bagian" (bawaan 20, bisa 5-50) dibagi menjadi Bagian 1, 2, dan seterusnya. Sisa yang kurang dari seperempat ukuran bagian ikut bagian terakhir.
- Bagian berikutnya terbuka setelah semua kata di bagian sebelumnya hafal. Kunci ini hanya berlaku di dalam satu kategori, dan bagian yang pernah terbuka tidak terkunci lagi.
- Setiap bagian punya tiga langkah. Urutannya disarankan, tidak dikunci:
  1. **Kenali:** kartu bolak-balik bebas tanpa nilai, urut sesuai file. Ketuk untuk membalik, geser untuk pindah. Setelah kartu terakhir ada halaman penutup.
  2. **Latih:** 4 Pilihan, Indonesia ke Bahasa Asing.
  3. **Uji:** Hafalin (halaman D). Kalau semua katanya sudah hafal, Uji berupa latihan Ketik.
- Kata tanpa kategori tampil paling akhir dan tetap bisa dipelajari. Halaman ini menawarkan prompt AI berisi kata-kata itu, dan hasilnya diimpor sebagai pembaruan.

### D. Hafalin
1. **Pilih kata:** dari langkah Uji, atau lewat "Hafalin pilih sendiri" (jumlah dan urutan bebas, dari Belum Hafal).
2. **Layar Hafalan:** info lengkap hanya untuk kata yang dipilih. Layar lebar memakai tabel, layar HP memakai kotak ke bawah. Ikon mata menyembunyikan bahasa asing atau bahasa Indonesia; Catatan ikut tersembunyi selama salah satunya ditutup, dan arti kalimat ikut tertutup bersama kolom Indonesia. Kolom kosong tidak ditampilkan di kotak HP.
3. **Layar Kartu:** hanya kata dari kelompok tadi, selalu diacak. Selalu mode Ketik, Indonesia ke Bahasa Asing.

**Akhir sesi:** ringkasan angka, lalu kata dikelompokkan per hasil dengan tombol suara. Kata yang memang sudah hafal dan dijawab benar ditulis terpisah. Tombolnya Ulangi yang Salah dan langkah berikutnya. Kelompok berikutnya tetap dari kategori yang sedang dipelajari.

### E. Ulas Ulang, Buku Kata, Grammar, dan Percakapan
- **Ulas Ulang:** pilih jumlah dan urutan (waktunya diulas, paling lama belum diulas, atau acak). Bisa juga mengulas semua kata yang sudah hafal kapan saja; ini hanya latihan, jadi status, level, dan jadwal tidak berubah.
- Daftar Sudah Hafal menampilkan terakhir diulas, jadwal berikutnya, dan tombol Kembalikan ke Belum Hafal.
- **Buku Kata:** halaman baca berisi semua kata atau semua contoh kalimat, dikelompokkan dan bisa disaring per kategori. Tidak ada soal dan status tidak berubah. Kata mirip tampil di bawah cara baca. Ketuk baris untuk membuka detail kata, yang punya tombol Buat kata mirip kalau masih kosong.
- **Grammar:** daftar materi per kategori yang bisa dicari dan disaring per level. Halaman materi berisi penjelasan, contoh kalimat dengan arti dan tombol suara, serta tautan ke materi berikutnya dan sebelumnya. Materi dan soal bisa ditulis sendiri, diubah, dihapus, atau ditambah dari file.
- **Percakapan:** daftar dengan pencarian, level, dan kategori yang sama. Satu percakapan tampil sebagai gelembung obrolan, bisa diputar dari awal sampai akhir (layar tetap menyala, berhenti kalau aplikasi ditinggal), dan artinya bisa disembunyikan lalu dibuka satu per satu.
- **Ucapkan contoh** (grammar): contoh kalimat dibaca keras-keras dan dinilai seperti Ucapkan di bagian F.
- **Ngobrol** (percakapan): pilih peran, aplikasi membacakan pembicara lain, dan pengguna mengucapkan bagiannya. Mikrofon ditahan selama bicara, sama seperti Ucapkan. Nilai mulai 70% langsung lanjut, di bawahnya boleh diulang atau dilewati. Kalimat pengguna bisa disembunyikan supaya diucapkan dari ingatan; ketuk untuk melihatnya. Tidak ada skor atau rekaman yang disimpan.
- **Latihan grammar dan percakapan:** soal pilihan, per judul atau campuran (paling banyak 10) dari yang sedang tampil. Soal percakapan dibuat otomatis dari kalimatnya: isi bagian kosong (kata yang ditebalkan didahulukan), pilih balasan, dan pilih arti. Alasan atau kalimat lengkapnya tampil setelah menjawab. Yang salah diulang sekali di akhir. Hasilnya tidak disimpan, tidak masuk statistik, dan status kata tidak berubah.

### F. Latihan

| Latihan | Isi |
|---|---|
| **Latihan Bebas** | Rekomendasi siap mulai, atau atur sendiri mode, arah, sumber, dan jumlah kata |
| **Cocokkan** | Pasangkan kata dengan artinya, 5 pasang sekali tampil, paling banyak 30 kata. Dalam satu ronde tidak ada arti atau jawaban yang sama |
| **Kilat** | 4 Pilihan sebanyak mungkin dalam 60 detik dengan rekor pribadi, atau **Santai** tanpa waktu dan tanpa rekor. Kilat dari satu kategori tidak dihitung sebagai rekor |
| **der / die / das** | Pilih artikel kata benda. Hanya untuk bahasa Jerman |
| **Lengkapi Kalimat** | Ketik kata yang kosong di contoh kalimat. Hanya untuk kata yang bentuknya persis ada di kalimat. Kata benda boleh dijawab dengan atau tanpa artikel |
| **Susun Kalimat** | Urutkan kata dari contoh kalimat (3 sampai 14 kata), paling banyak 15 kalimat. Tidak untuk bahasa tanpa spasi |
| **Dengarkan Otomatis** | Kata, arti, contoh kalimat, dan artinya dibacakan berurutan. Layar tetap menyala, suara berhenti kalau aplikasi ditinggal |
| **Dengar dan Ketik** | Suara diputar, ketik kata asingnya. Ada putar ulang dan putar pelan |
| **Ucapkan** | Ucapkan katanya, lalu dinilai 0 sampai 100% per kata: hijau mulai 90, kuning mulai 70, sisanya merah. Yang dinilai adalah seberapa jelas pengenal suara perangkat mengenalinya, bukan bunyi huruf satu per satu. Mikrofon ditahan selama bicara dan dilepas kalau selesai, dengan gelombang suara dan keterangan apakah suaranya masuk. Paling banyak 15 kata, boleh diulang, tidak menyimpan rekaman maupun skor. Tidak ada di aplikasi Windows |
| **Kata Berbintang** | Kata yang ditandai pengguna dari kartu, Layar Hafalan, atau daftar kata |
| **Kata Bandel** | Kata yang sering salah, dengan mode Ketik (syarat di bagian 7) |
| **Mirip tapi Beda** | Kata yang mudah tertukar, dicari sendiri dari kata yang sudah ada dan tidak disimpan: **Bunyi** (bunyi atau tulisan hampir sama), **Awalan** (kata kerja Jerman dari akar yang sama), dan **Arti** (arti Indonesianya sama). Latihannya memilih kata yang tepat di antara yang mirip, paling banyak 10 soal, tidak dicatat, dan tidak mengubah status. Kelompok Arti hanya untuk dibandingkan. Detail kata juga menampilkan sampai 4 kata yang mirip |
| **Sering Tertukar** | Dua kata yang tertukar 2 kali tampil berdampingan. Hilang setelah keduanya dijawab benar 2 kali. Kilat tidak ikut dicatat |

- Pilihan jumlah terakhir diingat. Rekomendasi tidak mengubah pilihan yang diingat.
- Setelah selesai, tampilkan hasil dan daftar kata yang salah. Di Kilat, jawaban yang benar terlihat sebentar setiap kali salah.
- Latihan yang belum bisa dipakai tetap terlihat, dengan alasannya. Contoh: "Butuh minimal 5 kata benda dengan artikel".
- Artikel dikenali dari jawaban pertama yang diawali der, die, atau das.
- Cocokkan dan Susun Kalimat tidak masuk riwayat.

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
- Tema (terang, gelap, ikut HP), ukuran kata di kartu, dan getar halus.
- Kata per bagian dan wajib artikel der/die/das (bawaan: ya).
- Suara: bacakan kata otomatis, serta suara benar dan salah (bawaan: nyala). Sama dengan lembar Suara di kanan atas sesi.
- Pengingat harian: nyala/mati dan jam.
- Cadangkan dan pulihkan data, dengan tanggal cadangan terakhir.

## 6. Mode kartu

- Di Latihan Bebas, pengguna memilih sumber kata: Belum Hafal, Sudah Hafal, atau semua.
- Cara Baca dan Contoh Kalimat baru muncul setelah menjawab, jadi tidak dihitung sebagai Bantuan. Catatan juga tampil setelah menjawab dan tidak ikut dinilai.

| Mode | Cara main | Pengaruh ke status |
|---|---|---|
| Ketik Jawaban | Ketik jawaban. Ada tombol Bantuan dan Nyerah | Bisa mengubah status, lihat bagian 7 |
| 4 Pilihan | 1 benar, 3 pengecoh dari pembelajaran yang sama | Tidak ada |
| Kartu Bolak-Balik | Ketuk untuk membalik berkali-kali, lalu pilih Lupa atau Ingat. Bisa juga digeser: kanan ingat, kiri lupa | Tidak ada |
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

Kata level 5 yang lulus tetap diulas tiap 30 hari. Mengulas sebelum waktunya boleh, tapi level dan jadwal tidak berubah.

**Hasil Ulas Ulang** (selalu Ketik, Indonesia ke Bahasa Asing):
- Benar tanpa Bantuan: tetap Sudah Hafal.
- Salah, pakai Bantuan, atau Nyerah: memakai 1 dari 3 kesempatan. Kata tetap Sudah Hafal, level tetap, dan diulas lagi besok. Info lengkap ditampilkan.
- Gagal 3 kali ulas berturut-turut: kembali ke Belum Hafal, level jadi 0. Jawaban benar tanpa Bantuan mengembalikan kesempatan jadi 3; "hampir" tidak mengubah hitungan.

**Latihan:** Latihan Bebas dan Kata Bandel boleh menaikkan status sesuai syarat di atas. Latihan lain tidak mengubah status. Semua latihan tidak pernah menurunkan status. Hanya Ulas Ulang dan tombol manual yang bisa menurunkan.

**Kata Bandel:** kata yang salah minimal 3 kali dari 10 jawaban percobaan pertama terakhir. Kata keluar sendiri dari daftar kalau sudah tidak memenuhi syarat itu. Yang dihitung salah: hasil salah dan nyerah, bukan hampir. Kartu Bolak-Balik tidak dihitung karena pengguna menilai sendiri.

## 8. Penilaian jawaban ketik

Periksa dengan urutan ini:
1. Abaikan huruf besar/kecil, spasi berlebih, dan tanda baca di akhir.
2. Cocok dengan salah satu jawaban yang dipisah titik koma atau garis miring: **benar**. Isi tanda kurung tidak wajib diketik, tapi tetap tampil di soal dan tetap membedakan arti.
3. Untuk bahasa Jerman, `ae`, `oe`, `ue`, `ss` diterima sebagai `ä`, `ö`, `ü`, `ß`. Bentuk yang tepat tetap ditampilkan.
4. Jawaban adalah kata lain di pembelajaran yang sama dengan arti Indonesia yang sama: **tidak dihitung salah**. Tampilkan "Itu juga benar, tapi yang dicari kata lain", lalu coba lagi. Percobaan berikutnya masih dihitung percobaan pertama selama belum memakai Bantuan.
5. Kata bendanya benar tapi artikel der/die/das salah atau tidak ditulis: **salah**, dengan pesan khusus soal artikel. Sediakan pengaturan untuk tidak mewajibkan artikel.
6. Hanya beda 1 huruf dan jawabannya minimal 5 huruf: tampilkan "Hampir, cek ejaannya" dan beri 1 kesempatan. Kalau lalu benar, status kata tidak berubah: tidak naik, tidak turun. Di Ulas Ulang, level tetap dan jadwalnya menjadi besok.
7. Selain itu: **salah**. Tampilkan jawaban dan info lengkap.

## 9. Kenyamanan

- Tombol huruf khusus di bawah kotak ketik, sesuai bahasa. Jerman: ä, ö, ü, ß.
- Ikon speaker untuk kata dan contoh kalimat. Di arah Indonesia ke Bahasa Asing, speaker baru muncul setelah menjawab. Kalau suara bahasa itu tidak ada di HP, beri tahu pengguna.
- Ketuk tombol suara untuk memutar, tahan untuk memutar pelan. Isi tanda kurung tidak dibacakan, dan pemisah jawaban dibaca sebagai jeda.
- Bacakan otomatis mengikuti kapan kata asing muncul: saat kartu muncul kalau soalnya bahasa asing, atau saat jawabannya terlihat. Di 4 Pilihan dan Kilat yang dibacakan adalah pilihan yang diketuk. Suara dihentikan setiap pindah kartu.
- Suara benar dan salah berbunyi setelah menjawab. "Hampir" tidak berbunyi.
- Sesi tersimpan otomatis setiap selesai satu kartu, jadi aman kalau aplikasi tertutup.
- Pengingat harian lewat notifikasi lokal, tanpa internet. Tawarkan setelah sesi pertama selesai, jangan saat aplikasi baru dibuka. Isinya jumlah nyata, misalnya "8 kata waktunya diulas", dan tidak dikirim kalau tidak ada ulasan. Jadwalkan tiap hari selama 7 hari, lalu seminggu sekali selama 12 minggu, dan perbarui setiap sesi selesai. Kalau izin ditolak, aplikasi tetap berjalan normal.
- Cadangkan semua data, termasuk riwayat dan pengaturan, ke satu file dan pulihkan dari file itu. Beri peringatan sebelum menimpa data.
- Setiap halaman punya tampilan memuat, kosong, dan error yang jelas.
- Di laptop dan web dengan keyboard (`AnswerKeys`): angka 1-4 memilih jawaban, Enter atau Spasi untuk aksi utama, panah kiri/kanan untuk Lupa/Ingat dan pindah kartu Kenali.
- Pengingat harian hanya dari HP.

## 10. Batas versi

**Nanti saja:** rilis iOS di App Store.

**Tidak dibuat:** login, peringkat, chat AI, koin, hadiah, target harian, dan hari berturut-turut.

## 11. Bahasa pembelajaran

- Pilihan tetap: Jerman, Inggris, Jepang, Korea, Arab, Mandarin, Prancis, Spanyol, Belanda, dan **Lainnya**.
- Tiap bahasa membawa kode suara TTS, daftar huruf khusus, dan arah teks. Aturan der/die/das dan `ae/oe/ue/ss` hanya untuk Jerman.
- Untuk **Lainnya**, pengguna boleh mengisi huruf khusus sendiri, disimpan per pembelajaran.
- **Bahasa Arab tampil dari kanan ke kiri**: kata di kartu, kotak ketik, Layar Hafalan, dan daftar kata.

## 12. Aturan untuk AI

1. Mulai dengan membaca dokumen ini, lalu sampaikan rencana dan pertanyaan. TUNGGU persetujuan saya sebelum menulis kode.
2. Kerjakan satu pekerjaan setiap kali. Jangan membuat tombol atau fitur palsu.
3. Setelah tiap pekerjaan, jalankan `flutter analyze` dan `flutter test`, perbaiki errornya, lalu jelaskan cara mengetesnya di HP. Tunggu saya bilang "lanjut".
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
- Pindah halaman bergeser dari kanan 220 ms, halaman lama diam. Di iPhone bisa ditutup dengan menggeser dari tepi kiri. Gulir memantul di ujung.
- Yang bisa ditekan mengecil sedikit (`Pressable`). Muncul elemen 140 ms, balik kartu 240 ms.
- Tidak ada blur, bayangan, atau animasi yang berputar terus. Yang sering berubah (misalnya gelombang suara) digambar terpisah dari halamannya.
- Animasi hanya mengubah posisi, skala, putaran, atau transparansi.
- Getar halus saat menjawab dan membalik kartu, bisa dimatikan.
- Hormati pengaturan kurangi animasi di HP.

### Tata letak
- Layar lebar (mulai 900): menu pindah ke samping, dan isi halaman dibatasi supaya tidak melar (`WidePage`).
- Beranda: kotak cari, lalu daftar pembelajaran dengan nama, progres, dan jumlah kata yang waktunya diulas.
- Menu Pembelajaran: kartu kategori jadi satu-satunya yang berwarna penuh. Latihan berupa kisi dua kolom per kelompok, dan menjadi daftar satu kolom kalau huruf HP besar.
- Statistik: satu kolom dengan jarak lega, hanya tiga bagian.
- Layar Kartu: fokus ke soal. Hanya ada progres, kartu, kotak ketik, huruf khusus, dan tombol. Kotak ketik dan tombol tetap terlihat saat keyboard terbuka.

### Yang harus dihindari
- Gradasi ungu-biru, bola cahaya blur di latar, dan efek neon.
- Emoji sebagai ikon.
- Semua hal dimasukkan ke kotak berbayang dengan bentuk dan ukuran yang sama.
- Kotak statistik atau label yang tidak membantu belajar.
- Kalimat kosong seperti "Tingkatkan potensimu". Tulis langsung, misalnya "12 kata waktunya diulas".

## 14. Lingkungan dan cadangan

- **Flutter** dipasang di `C:\dev\flutter`, kanal stable. Cek dulu dengan `flutter doctor`.
- **Perangkat uji:** HP Android asli lewat USB.
- Keystore, `key.properties`, dan file rahasia lain selalu ada di `.gitignore`.
- **Cadangan:** satu file `.json` dengan nomor versi format (sekarang 7). Isinya diperiksa dulu (versi, struktur, kelengkapan) sebelum menimpa data. Kalau tidak valid, data lama tidak disentuh. Cadangan versi lama tetap terbaca.
- **Font:** Inter 4.1 di `assets/fonts/` bersama lisensi OFL-nya.

## 15. Catatan Rilis APK

- Keystore rilis: `C:\dev\hafalin-keystore\hafalin-upload.jks` (alias `hafalin`), di luar folder proyek.
- Password dan lokasi keystore ada di `android/key.properties` (masuk `.gitignore`, tidak pernah di-commit).
- Semua APK berikutnya wajib ditandatangani keystore yang sama. Kalau keystore hilang, pembaruan tidak bisa dipasang di atas versi lama dan data di HP ikut hilang. Backup keystore dan `key.properties` ke tempat aman di luar laptop.
- APK dibuat GitHub (`.github/workflows/rilis.yml`) setiap push ke `main`, dan masuk Releases sebagai `hafalin.apk` kalau tes lulus, versinya baru, dan tanda tangannya sama dengan rilis sebelumnya. Kunci rilis disimpan di Secrets lewat `alat/kunci-github.cmd`. Kalau versi Flutter di laptop naik, samakan `FLUTTER` di file itu.
- APK rilis selalu dibuat dengan `--split-per-abi --target-platform android-arm64`, sama seperti rilis sebelumnya. APK gabungan bernomor versi lebih kecil, jadi ditolak HP sebagai pembaruan.
- Naikkan angka setelah `+` di pubspec.yaml setiap membuat APK baru. Versi di `lib/core/app_info.dart` harus sama.
- Skema database versi 7 (sejak 1.4.0). Perubahan database setelah ini wajib memakai migrasi Drift.

## 16. Sinkronisasi

- **Sambungan:** satu tautan berisi alamat server dan kunci rahasia (`https://alamat/#kunci`). Siapa pun yang punya tautan bisa membuka datanya. Mati dari awal; tanpa disambungkan tidak ada tabel tambahan dan tidak ada koneksi internet.
- **Cara menyambungkan:** perangkat yang sudah tersambung menampilkan QR, perangkat baru men-scan-nya. Di Android lewat aplikasi, di iPhone lewat kamera (membuka versi web). Di laptop lewat `alat/hafalin-di-laptop.cmd`, yang membuat ikon di desktop. Tautan hanya cadangan. Pemindai QR versi web disimpan di `web/pemindai/` (zxing-wasm), tidak diambil dari situs lain; samakan versinya kalau `mobile_scanner` diperbarui.
- **Kunci:** isi dikunci AES-256-GCM di perangkat sebelum dikirim. Server hanya menyimpan nama yang disamarkan dan isi terkunci. Kunci rahasia tidak pernah dikirim.
- **Yang disinkronkan:** pembelajaran, kata beserta progresnya, grammar, percakapan, riwayat jawaban, riwayat status, dan rekor Kilat. Sesi yang belum selesai dan Pengaturan tetap per perangkat.
- **Penggabungan:** isi kata dan progres kata dinilai terpisah, masing-masing memakai yang terbaru. Riwayat dijumlahkan. Rekor memakai yang tertinggi. Yang dihapus di satu perangkat hilang di semuanya. Kata yang sama di dua perangkat disatukan saat pertama tersambung.
- **Catatan perubahan:** dicatat trigger di tabel `sync_*`, dibuat saat tersambung dan dibuang saat diputus. Kalau kolom data ditambah atau diubah, perbarui juga `SyncStore`. Sebelum menghapus kolom lewat migrasi, buang dulu trigger-nya.
- **Waktu:** saat dibuka, 15 detik setelah perubahan terakhir, saat ditinggalkan, dan tiap 2 menit selama terbuka.
- **Memulihkan cadangan** hanya boleh setelah sinkronisasi diputus.
- **Server:** folder `server/`, dipasang di akun Cloudflare milik sendiri lewat `alat/pasang-server.cmd`. Tiap orang punya kunci dan data sendiri. `server/pribadi/` berisi kunci dan tidak boleh di-commit.

### iPhone (versi web)

- Safari dan ikon Layar Utama menyimpan data terpisah. Pemasangan lewat Sinkronisasi > Tambahkan ke Layar Utama menaruh tautan sambungan di alamat halaman, jadi ikonnya langsung tersambung saat dibuka. Karena itu manifest tidak dipasang di iPhone (lihat `web/halaman.js`).
- iPhone bisa memutus penyimpanan browser saat Hafalin ditinggalkan. `reopenIfClosed` memeriksanya saat Hafalin dibuka lagi dan saat sinkron gagal, lalu memuat ulang halaman, paling sering sekali per 30 detik.
- Latihan bicara di iPhone hanya jalan di Safari, tidak di ikon Layar Utama.
- Memperbarui versi web saja: `alat\perbarui-web.cmd`. Menambah orang: `alat\tambah-teman.cmd`. Mengganti kunci: `alat\ganti-kunci.cmd`.
