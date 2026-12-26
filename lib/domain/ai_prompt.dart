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
$_mnemonicRules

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
"ini","dieser; diese; dieses","DI-zer / DI-ze / DI-zes","Dieser Kaffee ist gut.","Kopi ini enak.","disel","dieser untuk kata der, diese untuk die dan jamak, dieses untuk das","Kata tunjuk"
"mobil","das Auto; der Wagen","das AU-to / der VA-gen","Das Auto ist rot.","Mobil itu merah.","otomotif","Jamak: die Autos, die Wagen","Kendaraan"

Sebelum menjawab, periksa ulang: setiap baris punya 8 kolom, kolom 1 dan 2 tidak mengandung ( ) atau /, kolom 6 sudah dicoba diisi di setiap baris, dan nama kategori ditulis konsisten.

DAFTAR KATA SAYA:
[tempel di sini, atau hapus bagian ini]
''';
}

/// Aturan kolom kata mirip, dipakai di prompt utama dan prompt pelengkap.
const _mnemonicRules = '''
- Kata atau frasa pendek bahasa Indonesia yang BUNYINYA mirip dengan kata asingnya, sebagai jembatan untuk mengingat. Contoh: "das Auto" mirip "otomotif", "der Apfel" mirip "apel".
- Yang dicocokkan bunyinya, bukan artinya. Jangan menulis terjemahan atau sinonim.
- Usahakan SETIAP kata terisi. Cukup mirip di suku kata awal atau sebagian bunyinya, dan boleh gabungan 2-3 kata.
- Pakai kata yang benar-benar ada dan umum dipakai di Indonesia. Tulis katanya saja, tanpa penjelasan.
- Kosongkan ("") hanya kalau sudah dicoba dan tidak ada yang bunyinya mendekati.''';

String _quoted(String s) => '"${cleanCategory(s).replaceAll('"', '""')}"';

/// Prompt untuk mengisi kata mirip di kata yang sudah ada. Hasilnya diimpor
/// lagi seperti [aiCategoryPrompt], jadi dua kolom pertama tidak boleh berubah.
String aiMnemonicPrompt(
  Language language,
  Iterable<({String indonesian, String foreign})> words,
) {
  final name = language.isOther ? 'asing' : language.name;
  return '''
Carikan kata Indonesia yang bunyinya mirip untuk kosakata bahasa $name saya, lalu buatkan file CSV-nya.

Baris pertama harus persis:
"Bahasa Indonesia","Bahasa Asing","Bahasa Indonesia yang Mirip"

ATURAN
- Salin kolom 1 dan 2 PERSIS seperti di daftar. Jangan memperbaiki, menerjemahkan, menambah, atau menghapus kata.

Kolom 3, Bahasa Indonesia yang Mirip:
$_mnemonicRules

File:
- Apit SEMUA isi dengan tanda kutip dua, pisahkan kolom dengan koma.
- Simpan sebagai file .csv UTF-8. Kalau tidak bisa membuat file, tampilkan hanya isi CSV dalam satu blok kode.

DAFTAR KATA:
${[for (final w in words) '${_quoted(w.indonesian)},${_quoted(w.foreign)}'].join('\n')}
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
${[for (final w in words) '${_quoted(w.indonesian)},${_quoted(w.foreign)}'].join('\n')}
''';
}
