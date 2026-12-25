import 'categories.dart';
import 'language.dart';

/// Prompt untuk meminta AI membuat file CSV yang cocok dengan format impor.
/// Bagian dalam [kurung siku] diganti sendiri oleh pengguna.
/// [categories]: kategori yang sudah ada di pembelajaran, supaya namanya sama.
String aiCsvPrompt(Language language, {List<String> categories = const []}) {
  final name = language.isOther ? '[nama bahasa]' : language.name;
  final german = language.isGerman;
  return '''
Buatkan file CSV kosakata bahasa $name untuk aplikasi hafalan saya.
Topik/level: [kata sehari-hari, pemula]. Jumlah: [30] kata.
Kategori: [tentukan sendiri yang cocok, atau tulis: hewan, makanan, sapaan]
Kalau ada daftar kata di bagian bawah, rapikan daftar itu saja dan jangan menambah kata lain.

Baris pertama harus persis:
"Bahasa Indonesia","Bahasa Asing","Cara Baca","Contoh Kalimat","Arti Contoh Kalimat","Bahasa Indonesia yang Mirip","Catatan","Kategori"

ATURAN TIAP KOLOM

1. Bahasa Indonesia (wajib)
- Arti yang singkat dan wajar diketik sebagai jawaban.
- Jangan pakai tanda kurung, garis miring, atau penjelasan.
- Kalau ada beberapa arti yang sama-sama benar, pisahkan dengan titik koma. Contoh: "mobil; kendaraan"
- Kalau dua kata asing artinya mirip, bedakan artinya. Contoh: "dia laki-laki" dan "dia perempuan".

2. Bahasa Asing (wajib)
- Hanya jawaban yang benar, tanpa tanda kurung, garis miring, atau penjelasan.
- Beberapa bentuk yang sama-sama benar dipisah titik koma.
${german ? '- Kata benda wajib memakai der/die/das. Contoh: "das Auto; der Wagen"\n' : ''}- Jangan tulis bentuk jamak di sini. Tulis di Catatan.

3. Cara Baca
- Ejaan Indonesia, suku kata yang ditekan memakai HURUF BESAR. Hanya cara baca, tanpa penjelasan.

4. Contoh Kalimat
- Satu kalimat pendek dan sederhana dalam bahasa $name saja, tanpa terjemahan.
- Kalimatnya harus memuat salah satu kata di kolom 2 dengan ejaan yang PERSIS sama, jangan diubah bentuknya. Kata ini akan dikosongkan untuk latihan.

5. Arti Contoh Kalimat
- Terjemahan kalimat di kolom 4 dalam bahasa Indonesia yang wajar, bukan kata per kata.
- Wajib diisi kalau kolom 4 diisi.

6. Bahasa Indonesia yang Mirip
- Kata Indonesia yang BUNYINYA mirip, untuk membantu mengingat.
- Kalau tidak ada yang benar-benar mirip, kosongkan: ""

7. Catatan
- Semua penjelasan ditulis di sini: beda tiap bentuk, kapan dipakai, formal atau santai, bentuk jamak.
- Maksimal 15 kata, bahasa Indonesia sederhana. Kalau tidak perlu, kosongkan: ""

8. Kategori (wajib)
- Kelompok makna kata itu, 1-3 kata dalam bahasa Indonesia. Contoh: "Hewan", "Makanan", "Kata kerja harian".
- Satu kata hanya punya satu kategori. Tulis nama kategori dengan ejaan yang PERSIS sama di setiap baris.
- Usahakan 5-20 kata per kategori. Jangan membuat kategori yang isinya hanya 1-2 kata, gabungkan ke kategori yang paling dekat.
${_existing(categories)}
ATURAN FILE
- Urutkan baris per kategori, jadi kata dengan kategori yang sama berderet.
- Pisahkan kolom dengan koma, dan apit SEMUA isi dengan tanda kutip dua.
- Jangan pakai tanda kutip dua di dalam isi.
- Setiap baris harus punya tepat 8 kolom, tanpa baris kosong dan tanpa kata ganda.
- Simpan sebagai file .csv UTF-8. Kalau tidak bisa membuat file, tampilkan hanya isi CSV dalam satu blok kode.

CONTOH BARIS YANG BENAR${german ? '' : ' (contohnya bahasa Jerman, ikuti formatnya saja)'}
"ini","dieser; diese; dieses","DI-zer / DI-ze / DI-zes","Dieser Kaffee ist gut.","Kopi ini enak.","","dieser untuk kata der, diese untuk die dan jamak, dieses untuk das","Kata tunjuk"
"mobil","das Auto; der Wagen","das AU-to / der VA-gen","Das Auto ist rot.","Mobil itu merah.","otomotif","Jamak: die Autos, die Wagen","Kendaraan"

Sebelum menjawab, periksa ulang: setiap baris punya 8 kolom, dan kolom 1 dan 2 tidak mengandung ( ) atau /, dan nama kategori ditulis konsisten.

DAFTAR KATA SAYA:
[tempel di sini, atau hapus bagian ini]
''';
}

String _existing(List<String> categories) => categories.isEmpty
    ? ''
    : '- Kategori yang sudah ada: ${categories.join(', ')}. Pakai nama itu '
          'kalau cocok, dan buat kategori baru hanya kalau tidak ada yang '
          'cocok.\n';

/// Prompt untuk mengelompokkan kata yang sudah ada di aplikasi. Hasilnya
/// diimpor lagi: kata dikenali dari dua kolom pertama, jadi keduanya tidak
/// boleh berubah.
String aiCategoryPrompt(
  Iterable<({String indonesian, String foreign})> words, {
  List<String> categories = const [],
}) {
  String q(String s) => '"${cleanCategory(s).replaceAll('"', '""')}"';
  return '''
Kelompokkan kosakata saya ke dalam kategori, lalu buatkan file CSV-nya.

Baris pertama harus persis:
"Bahasa Indonesia","Bahasa Asing","Kategori"

ATURAN
- Salin kolom 1 dan 2 PERSIS seperti di daftar. Jangan memperbaiki, menerjemahkan, menambah, atau menghapus kata.
- Isi kolom 3 dengan kelompok makna, 1-3 kata dalam bahasa Indonesia. Contoh: "Hewan", "Makanan", "Kata kerja harian".
- Tulis nama kategori dengan ejaan yang PERSIS sama di setiap baris.
- Usahakan 5-20 kata per kategori, dan jangan membuat kategori yang isinya hanya 1-2 kata.
${_existing(categories)}- Apit SEMUA isi dengan tanda kutip dua, pisahkan kolom dengan koma.
- Simpan sebagai file .csv UTF-8. Kalau tidak bisa membuat file, tampilkan hanya isi CSV dalam satu blok kode.

DAFTAR KATA:
${[for (final w in words) '${q(w.indonesian)},${q(w.foreign)}'].join('\n')}
''';
}
