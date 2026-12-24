import 'language.dart';

/// Prompt untuk meminta AI membuat file CSV yang cocok dengan format impor.
/// Bagian dalam [kurung siku] diganti sendiri oleh pengguna.
String aiCsvPrompt(Language language) {
  final name = language.isOther ? '[nama bahasa]' : language.name;
  final german = language.isGerman;
  return '''
Buatkan file CSV kosakata bahasa $name untuk aplikasi hafalan saya.
Topik/level: [kata sehari-hari, pemula]. Jumlah: [30] kata.
Kalau ada daftar kata di bagian bawah, rapikan daftar itu saja dan jangan menambah kata lain.

Baris pertama harus persis:
"Bahasa Indonesia","Bahasa Asing","Cara Baca","Contoh Kalimat","Arti Contoh Kalimat","Bahasa Indonesia yang Mirip","Catatan"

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

ATURAN FILE
- Pisahkan kolom dengan koma, dan apit SEMUA isi dengan tanda kutip dua.
- Jangan pakai tanda kutip dua di dalam isi.
- Setiap baris harus punya tepat 7 kolom, tanpa baris kosong dan tanpa kata ganda.
- Simpan sebagai file .csv UTF-8. Kalau tidak bisa membuat file, tampilkan hanya isi CSV dalam satu blok kode.

CONTOH BARIS YANG BENAR${german ? '' : ' (contohnya bahasa Jerman, ikuti formatnya saja)'}
"ini","dieser; diese; dieses","DI-zer / DI-ze / DI-zes","Dieser Kaffee ist gut.","Kopi ini enak.","","dieser untuk kata der, diese untuk die dan jamak, dieses untuk das"
"mobil","das Auto; der Wagen","das AU-to / der VA-gen","Das Auto ist rot.","Mobil itu merah.","otomotif","Jamak: die Autos, die Wagen"

Sebelum menjawab, periksa ulang: setiap baris punya 7 kolom, dan kolom 1 dan 2 tidak mengandung ( ) atau /.

DAFTAR KATA SAYA:
[tempel di sini, atau hapus bagian ini]
''';
}
