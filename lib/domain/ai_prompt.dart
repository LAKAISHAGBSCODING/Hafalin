import 'categories.dart';
import 'conversation.dart';
import 'grammar.dart';
import 'language.dart';
import 'levels.dart';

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

/// Pilihan pengguna sebelum menyalin prompt grammar atau percakapan.
class PromptChoice {
  const PromptChoice({
    required this.level,
    required this.count,
    this.topic = '',
  });
  final String level;
  final int count;

  /// Kosong berarti AI yang memilih.
  final String topic;
}

String _names(Iterable<String> all) =>
    all.map((s) => cleanCategory(plainText(s)).replaceAll('"', "'")).join('; ');

/// Baris "sudah ada" untuk judul dan kategori, atau kosong.
String _have({
  required String noun,
  required Iterable<String> titles,
  required Iterable<String> categories,
}) {
  final used = [
    for (final g in groupByCategory(categories, (c) => c))
      if (g.name.isNotEmpty) g.name,
  ];
  return '${titles.isEmpty ? '' : '- $noun yang sudah saya punya, jangan dibuat lagi: ${_names(titles)}\n'}'
      '${used.isEmpty ? '' : '- Kategori yang sudah ada: ${_names(used)}. Pakai nama itu kalau cocok.\n'}';
}

const _csvRules = '''
- Pisahkan kolom dengan koma, dan apit SEMUA isi dengan tanda kutip dua.
- Jangan pakai tanda kutip dua di dalam isi.
- Simpan sebagai file .csv UTF-8. Kalau tidak bisa membuat file, tampilkan hanya isi CSV dalam satu blok kode.''';

const _questionRules = '''
- Soal: satu kalimat pendek dengan tepat satu bagian kosong yang ditulis ___ (tiga garis bawah). Jangan menyalin contoh kalimat.
- Pilihan: 3-4 pilihan dipisah titik koma, termasuk jawaban yang benar. Contoh: "der; den; dem"
- Hanya SATU pilihan yang benar. Pilihan lain harus jelas salah menurut aturannya, bukan sekadar kurang umum. Coba masukkan setiap pilihan ke kalimatnya untuk memastikan.
- Pengecohnya kesalahan yang wajar dibuat pemula, bukan kata asal.
- Jawaban: disalin PERSIS dari salah satu pilihan.
- Alasan: satu kalimat bahasa Indonesia yang menjelaskan kenapa jawaban itu benar.''';

/// Prompt untuk membuat file materi grammar beserta soalnya. [existing]:
/// materi yang sudah ada, supaya tidak dibuat dua kali.
String aiGrammarPrompt(
  Language language,
  PromptChoice choice, {
  List<GrammarDraft> existing = const [],
}) {
  final name = language.isOther ? '[nama bahasa]' : language.name;
  final level = levelLabel(choice.level);
  return '''
Buatkan file CSV materi grammar bahasa $name untuk aplikasi belajar saya. Saya orang Indonesia dan membacanya sendiri tanpa guru.
Level: $level. Jumlah: ${choice.count} materi.
Materi: ${choice.topic.isEmpty ? 'pilih sendiri yang paling dibutuhkan di level ini' : choice.topic}

Baris pertama harus persis:
"${GrammarColumns.all.join('","')}"

SUSUNAN BARIS
- Setiap materi punya 5 baris berderet. Setiap baris berisi satu contoh kalimat dan satu soal, jadi tiap materi punya 5 contoh dan 5 soal.
- Materi, Level, dan Kategori diisi di setiap baris dengan ejaan yang PERSIS sama.
- Penjelasan hanya diisi di baris pertama materi itu. Baris berikutnya kosong: ""

ATURAN TIAP KOLOM

1. Materi
- Judul singkat, 1-6 kata. Satu materi membahas satu aturan saja. Aturan yang besar dipecah menjadi beberapa materi.
- Urutkan dari yang paling dasar.
2. Level: tulis "${choice.level}".
3. Kategori
- Kelompok materinya dalam bahasa Indonesia, 1-3 kata. Contoh: "Kata kerja", "Artikel", "Susunan kalimat".
${_have(noun: 'Materi', titles: existing.map((d) => d.title), categories: existing.map((d) => d.category))}
4. Penjelasan
- Bahasa Indonesia sederhana, 3-8 baris pendek. Jelaskan istilah asing saat pertama kali dipakai.
- Urutannya: kapan dipakai, bagaimana bentuknya, lalu pengecualian atau kesalahan yang sering dibuat orang Indonesia.
- Untuk daftar atau perubahan bentuk, tulis satu butir per baris dan awali dengan "- ". Jangan membuat tabel. Pindah baris di dalam kolom ini boleh.
- Apit bagian terpenting dengan dua bintang, contoh: **den**. Jangan memakai format lain.

5. Contoh Kalimat
- Satu kalimat pendek yang wajar dalam bahasa $name saja, sesuai level, tanpa terjemahan dan tanpa cara baca.
- Kalimatnya harus benar-benar memakai aturan di materi itu. Apit bagian yang menunjukkan aturannya dengan dua bintang.
6. Arti Contoh Kalimat
- Terjemahan bahasa Indonesia yang wajar, bukan kata per kata. Tanpa tanda bintang.

7-10. Soal, Pilihan, Jawaban, Alasan
$_questionRules

ATURAN FILE
- Setiap baris harus punya tepat ${GrammarColumns.all.length} kolom.
$_csvRules

CONTOH YANG BENAR${language.isGerman ? '' : ' (contohnya bahasa Jerman, ikuti formatnya saja)'}
$_grammarSample

Sebelum menjawab, periksa ulang: aturannya benar, setiap soal hanya punya satu jawaban yang benar, jawabannya ada di pilihan, dan setiap baris punya ${GrammarColumns.all.length} kolom.
''';
}

const _grammarSample = '''
"Akkusativ","A1","Kasus","Dipakai untuk objek, yaitu benda atau orang yang dikenai tindakan.
Hanya artikel **der** yang berubah:
- der menjadi **den**
- die dan das tetap
- ein menjadi **einen** untuk kata der
Kesalahan umum: mengubah die dan das juga.","Ich trinke **den** Kaffee.","Saya minum kopi itu.","Er kauft ___ Tisch.","der; den; dem","den","Tisch adalah kata der dan menjadi objek, jadi der berubah menjadi den."
"Akkusativ","A1","Kasus","","Sie hat **einen** Hund.","Dia punya seekor anjing.","Wir lesen ___ Buch.","den; das; dem","das","Buch adalah kata das, dan das tidak berubah di Akkusativ."''';

/// Prompt untuk menambah soal ke materi yang sudah ada. Hasilnya diimpor
/// sebagai pembaruan, jadi judulnya tidak boleh berubah.
String aiGrammarQuestionsPrompt(Language language, List<GrammarDraft> topics) {
  final name = language.isOther ? '[nama bahasa]' : language.name;
  return '''
Buatkan soal latihan grammar bahasa $name dari materi saya di bawah, lalu buatkan file CSV-nya. Buat 5 soal untuk SETIAP materi.

Baris pertama harus persis:
"${GrammarColumns.questionsOnly.join('","')}"

ATURAN
- Satu baris berisi satu soal. Materi disalin PERSIS dari judul di bawah.
$_questionRules
- Tingkat kesulitannya mengikuti level materinya.

ATURAN FILE
- Setiap baris harus punya tepat ${GrammarColumns.questionsOnly.length} kolom.
$_csvRules

CONTOH BARIS YANG BENAR${language.isGerman ? '' : ' (contohnya bahasa Jerman, ikuti formatnya saja)'}
"Akkusativ","Er kauft ___ Tisch.","der; den; dem","den","Tisch adalah kata der dan menjadi objek, jadi der berubah menjadi den."

MATERI SAYA:
${[
    for (final d in topics) 'Judul: ${d.title}${d.level.isEmpty ? '' : '\nLevel: ${levelLabel(d.level)}'}\n${d.explanation.isEmpty ? [for (final e in d.examples) e.sentence].join('\n') : d.explanation}',
  ].join('\n\n')}
''';
}

/// Prompt untuk membuat file percakapan. [words]: kata di pembelajaran ini,
/// supaya percakapannya memakai kata yang sedang dipelajari.
String aiConversationPrompt(
  Language language,
  PromptChoice choice, {
  List<ConversationDraft> existing = const [],
  List<String> words = const [],
}) {
  final name = language.isOther ? '[nama bahasa]' : language.name;
  return '''
Buatkan file CSV contoh percakapan bahasa $name untuk aplikasi belajar saya.
Level: ${levelLabel(choice.level)}. Jumlah: ${choice.count} percakapan.
Situasi: ${choice.topic.isEmpty ? 'pilih sendiri situasi sehari-hari yang berguna di level ini' : choice.topic}

Baris pertama harus persis:
"${ConversationColumns.all.join('","')}"

SUSUNAN BARIS
- Satu baris berisi satu ucapan, ditulis berurutan. Setiap percakapan punya 8-12 baris dengan 2 pembicara yang bergantian.
- Judul, Level, dan Kategori diisi di setiap baris dengan ejaan yang PERSIS sama.
- Situasi hanya diisi di baris pertama percakapan itu. Baris berikutnya kosong: ""

ATURAN TIAP KOLOM
1. Judul: bahasa Indonesia, 2-5 kata. Contoh: "Memesan kopi".
2. Level: tulis "${choice.level}".
3. Kategori: kelompok situasinya, 1-3 kata. Contoh: "Makan dan minum".
${_have(noun: 'Percakapan', titles: existing.map((d) => d.title), categories: existing.map((d) => d.category))}4. Situasi: satu kalimat bahasa Indonesia tentang siapa yang berbicara dan di mana.
5. Pembicara: nama orang atau perannya, singkat dan sama terus di satu percakapan.
6. Kalimat
- Bahasa $name yang benar-benar dipakai penutur asli sehari-hari, sesuai level, paling panjang 12 kata. Tanpa terjemahan dan tanpa cara baca.
- Di setiap baris, apit SATU kata atau frasa kunci dengan dua bintang. Bagian itu dikosongkan untuk soal, jadi pilih yang penting dan bisa ditebak dari artinya. Contoh: "Ich **möchte** einen Kaffee."
- Setiap ucapan harus menyambung dengan ucapan sebelumnya. Jangan mengulang kalimat yang sama.
7. Arti: terjemahan bahasa Indonesia yang wajar, bukan kata per kata. Wajib diisi, tanpa tanda bintang.
${words.isEmpty ? '' : '\nUsahakan memakai kata yang sedang saya pelajari kalau cocok dengan situasinya, jangan dipaksakan:\n${_names(words.take(80))}\n'}
ATURAN FILE
- Setiap baris harus punya tepat ${ConversationColumns.all.length} kolom.
$_csvRules

CONTOH YANG BENAR${language.isGerman ? '' : ' (contohnya bahasa Jerman, ikuti formatnya saja)'}
$_conversationSample

Sebelum menjawab, periksa ulang: tata bahasanya benar, percakapannya wajar, dan setiap baris punya ${ConversationColumns.all.length} kolom.
''';
}

const _conversationSample = '''
"Memesan kopi","A1","Makan dan minum","Lena memesan minuman di kafe.","Pelayan","Guten Tag! Was **möchten** Sie?","Selamat siang! Mau pesan apa?"
"Memesan kopi","A1","Makan dan minum","","Lena","Ich nehme einen **Kaffee**, bitte.","Saya pesan kopi."
"Memesan kopi","A1","Makan dan minum","","Pelayan","Mit **Milch** und Zucker?","Pakai susu dan gula?"''';
