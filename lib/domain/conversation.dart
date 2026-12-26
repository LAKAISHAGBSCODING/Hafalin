import 'dart:convert';

import 'categories.dart';
import 'grammar.dart' show titleKey;
import 'import_parser.dart' show ImportIssue;
import 'levels.dart';
import 'marked_text.dart';
import 'study_import.dart';

/// Satu kalimat di percakapan.
class ConversationLine {
  const ConversationLine(this.speaker, this.sentence, [this.meaning = '']);
  final String speaker;
  final String sentence;
  final String meaning;
}

/// Disimpan sebagai JSON: `[["pembicara","kalimat","arti"], ...]`.
String encodeLines(List<ConversationLine> list) => jsonEncode([
  for (final l in list) [l.speaker, l.sentence, l.meaning],
]);

/// Null kalau isinya rusak.
List<ConversationLine>? tryDecodeLines(String text) {
  final Object? raw;
  try {
    raw = jsonDecode(text);
  } on FormatException {
    return null;
  }
  if (raw is! List) return null;
  final out = <ConversationLine>[];
  for (final e in raw) {
    if (e case [
      final String speaker,
      final String sentence,
      final String meaning,
    ]) {
      out.add(ConversationLine(speaker, sentence, meaning));
    } else {
      return null;
    }
  }
  return out;
}

/// Isi satu contoh percakapan.
class ConversationDraft {
  const ConversationDraft({
    required this.title,
    this.situation = '',
    this.level = '',
    this.category = '',
    this.lines = const [],
  });
  final String title;

  /// Siapa yang berbicara dan di mana, dalam bahasa Indonesia.
  final String situation;
  final String level;
  final String category;
  final List<ConversationLine> lines;

  /// Nama pembicara sesuai urutan munculnya.
  List<String> get speakers => {for (final l in lines) l.speaker}.toList();

  bool sameAs(ConversationDraft o) =>
      title == o.title &&
      situation == o.situation &&
      level == o.level &&
      categoryKey(category) == categoryKey(o.category) &&
      encodeLines(lines) == encodeLines(o.lines);
}

/// Nama kolom file percakapan.
class ConversationColumns {
  static const title = 'Judul';
  static const level = 'Level';
  static const category = 'Kategori';
  static const situation = 'Situasi';
  static const speaker = 'Pembicara';
  static const sentence = 'Kalimat';
  static const meaning = 'Arti';
  static const all = [
    title,
    level,
    category,
    situation,
    speaker,
    sentence,
    meaning,
  ];
}

class _Pending {
  _Pending(this.row, this.title);
  final int row;
  final String title;
  String level = '';
  String category = '';
  String situation = '';
  final lines = <ConversationLine>[];
}

/// Membaca file percakapan. Satu baris berisi satu kalimat, berurutan.
class ConversationParser {
  const ConversationParser();

  static const _aliases = <String, List<String>>{
    ConversationColumns.title: ['judul', 'percakapan', 'judulpercakapan'],
    ConversationColumns.level: ['level', 'tingkat'],
    ConversationColumns.category: ['kategori', 'kelompok', 'tema'],
    ConversationColumns.situation: ['situasi', 'keterangan'],
    ConversationColumns.speaker: ['pembicara', 'nama', 'peran'],
    ConversationColumns.sentence: ['kalimat', 'ucapan', 'bahasaasing'],
    ConversationColumns.meaning: ['arti', 'artikalimat', 'terjemahan'],
  };

  StudyImport<ConversationDraft> parse(
    List<List<String>> rows, {
    Map<String, ({int id, ConversationDraft draft})> existing = const {},
  }) {
    if (rows.isEmpty) return const StudyImport(fatalError: 'File kosong.');
    final sheet = StudySheet(rows, _aliases);
    if (sheet.looksLikeGrammar) {
      return const StudyImport(
        fatalError: 'Ini file grammar. Buka lewat menu Grammar.',
      );
    }
    if (!sheet.has(ConversationColumns.title) ||
        !sheet.has(ConversationColumns.sentence)) {
      return StudyImport(
        fatalError: sheet.looksLikeWords
            ? 'Ini file kosakata. Buka lewat menu Tambah dari file di '
                  'halaman pembelajaran.'
            : 'Kolom Judul dan Kalimat harus ada di baris pertama.',
      );
    }
    final issues = <ImportIssue>[];
    final found = <String, _Pending>{};
    _Pending? current;
    sheet.each(
      issues,
      onSkip: () => current = null,
      onRow: (rowNo, cell) {
        final title = cleanCategory(plainText(cell(ConversationColumns.title)));
        if (title.isNotEmpty) {
          current = found.putIfAbsent(
            titleKey(title),
            () => _Pending(rowNo, title),
          );
        }
        final p = current;
        if (p == null) {
          issues.add(ImportIssue(rowNo, 'Judul kosong'));
          return;
        }
        if (p.level.isEmpty) {
          p.level = cleanLevel(cell(ConversationColumns.level));
        }
        if (p.category.isEmpty) {
          p.category = cleanCategory(cell(ConversationColumns.category));
        }
        if (p.situation.isEmpty) {
          p.situation = plainText(cell(ConversationColumns.situation));
        }
        final sentence = cell(ConversationColumns.sentence);
        if (sentence.isEmpty) {
          issues.add(ImportIssue(rowNo, 'Kalimat kosong'));
          return;
        }
        p.lines.add(
          ConversationLine(
            cleanCategory(plainText(cell(ConversationColumns.speaker))),
            sentence,
            plainText(cell(ConversationColumns.meaning)),
          ),
        );
      },
    );

    final ready = <ConversationDraft>[];
    final updates = <({int id, ConversationDraft draft})>[];
    for (final MapEntry(:key, value: p) in found.entries) {
      // Barisnya sudah dicatat sebagai bermasalah satu per satu.
      if (p.lines.isEmpty) continue;
      final old = existing[key];
      if (old == null) {
        ready.add(
          ConversationDraft(
            title: p.title,
            situation: p.situation,
            level: p.level,
            category: p.category,
            lines: p.lines,
          ),
        );
        continue;
      }
      final o = old.draft;
      final draft = ConversationDraft(
        title: o.title,
        situation: p.situation.isEmpty ? o.situation : p.situation,
        level: p.level.isEmpty ? o.level : p.level,
        category: p.category.isEmpty ? o.category : p.category,
        lines: p.lines,
      );
      if (draft.sameAs(o)) {
        issues.add(ImportIssue(p.row, '"${p.title}" sudah ada'));
      } else {
        updates.add((id: old.id, draft: draft));
      }
    }
    issues.sort((a, b) => a.row.compareTo(b.row));
    return StudyImport(ready: ready, updates: updates, issues: issues);
  }
}
