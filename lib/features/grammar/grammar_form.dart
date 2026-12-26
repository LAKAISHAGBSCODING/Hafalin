import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';
import '../../domain/categories.dart';
import '../../domain/grammar.dart';
import '../../domain/language.dart';
import '../library/study_list.dart';

/// Form materi grammar sebagai halaman penuh, supaya tulisan panjang tidak
/// hilang karena tergeser. [taken]: kunci judul yang sudah dipakai.
Future<GrammarDraft?> showGrammarForm(
  BuildContext context, {
  required Language language,
  required Set<String> taken,
  List<String> categories = const [],
  GrammarDraft? initial,
}) => Navigator.of(context, rootNavigator: true).push<GrammarDraft>(
  MaterialPageRoute(
    fullscreenDialog: true,
    builder: (_) => _GrammarForm(
      language: language,
      taken: taken,
      categories: categories,
      initial: initial ?? const GrammarDraft(title: ''),
    ),
  ),
);

/// Beberapa kolom teks yang ditambah dan dihapus bersama.
class _Fields {
  _Fields(List<String> values)
    : all = [for (final v in values) TextEditingController(text: v)];
  final List<TextEditingController> all;

  List<String> get values => [for (final c in all) c.text.trim()];
  bool get isEmpty => values.every((v) => v.isEmpty);

  void dispose() {
    for (final c in all) {
      c.dispose();
    }
  }
}

class _GrammarForm extends StatefulWidget {
  const _GrammarForm({
    required this.language,
    required this.taken,
    required this.categories,
    required this.initial,
  });
  final Language language;
  final Set<String> taken;
  final List<String> categories;
  final GrammarDraft initial;

  @override
  State<_GrammarForm> createState() => _GrammarFormState();
}

class _GrammarFormState extends State<_GrammarForm> {
  late final _title = TextEditingController(text: widget.initial.title);
  late final _category = TextEditingController(text: widget.initial.category);
  late final _explanation = TextEditingController(
    text: widget.initial.explanation,
  );
  late String _level = widget.initial.level;
  late final List<_Fields> _examples = [
    for (final e in widget.initial.examples) _Fields([e.sentence, e.meaning]),
    if (widget.initial.examples.isEmpty) _Fields(['', '']),
  ];
  late final List<_Fields> _questions = [
    for (final q in widget.initial.questions)
      _Fields([q.question, q.options.join('; '), q.answer, q.reason]),
  ];

  /// Kolom yang sudah dihapus, dibuang bersama halamannya.
  final _removed = <_Fields>[];

  /// Isi awal menurut form, untuk mengetahui ada perubahan atau tidak.
  late final String _before = _snapshot();
  String? _error;

  @override
  void initState() {
    super.initState();
    _before;
  }

  @override
  void dispose() {
    _title.dispose();
    _category.dispose();
    _explanation.dispose();
    for (final f in [..._examples, ..._questions, ..._removed]) {
      f.dispose();
    }
    super.dispose();
  }

  String _snapshot() => [
    _title.text.trim(),
    _level,
    _category.text.trim(),
    _explanation.text.trim(),
    for (final f in [..._examples, ..._questions])
      if (!f.isEmpty) ...f.values,
  ].join('\u0000');

  void _save() {
    final title = cleanCategory(_title.text);
    final explanation = _explanation.text.trim();
    final examples = [
      for (final f in _examples)
        if (!f.isEmpty) GrammarExample(f.values[0], f.values[1]),
    ];
    final questions = <GrammarQuestion>[];
    String? questionError;
    for (final (i, f) in _questions.indexed) {
      if (f.isEmpty) continue;
      final [question, options, answer, reason] = f.values;
      final p = GrammarQuestion.parse(
        question: question,
        options: options,
        answer: answer,
        reason: reason,
      );
      if (p.value != null) questions.add(p.value!);
      if (p.error != null) questionError ??= 'Soal ${i + 1}: ${p.error}.';
    }
    final error = title.isEmpty
        ? 'Judul materi wajib diisi.'
        : widget.taken.contains(titleKey(title))
        ? 'Materi dengan judul itu sudah ada.'
        : examples.any((e) => e.sentence.isEmpty)
        ? 'Ada arti yang contoh kalimatnya masih kosong.'
        : questionError ??
              (explanation.isEmpty && examples.isEmpty && questions.isEmpty
                  ? 'Isi penjelasan, contoh kalimat, atau soal.'
                  : null);
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    Navigator.pop(
      context,
      GrammarDraft(
        title: title,
        level: _level,
        category: cleanCategory(_category.text),
        explanation: explanation,
        examples: examples,
        questions: questions,
      ),
    );
  }

  Widget _heading(String text, String help) {
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(top: Dimens.s6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(text, style: t.titleMedium),
          Text(help, style: t.bodySmall),
        ],
      ),
    );
  }

  Widget _add(String label, VoidCallback onTap) => Padding(
    padding: const EdgeInsets.only(top: Dimens.s3),
    child: Align(
      alignment: Alignment.centerLeft,
      child: TextButton.icon(
        onPressed: () => setState(onTap),
        icon: const Icon(Icons.add),
        label: Text(label),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final dir = widget.language.rtl ? TextDirection.rtl : TextDirection.ltr;
    Widget field(
      TextEditingController c,
      String label, {
      String? hint,
      bool foreign = false,
    }) => TextField(
      controller: c,
      maxLines: null,
      textDirection: foreign ? dir : null,
      decoration: InputDecoration(labelText: label, hintText: hint),
    );
    final isNew = widget.initial.title.isEmpty;
    return StudyFormFrame(
      title: isNew ? 'Tambah materi' : 'Ubah materi',
      error: _error,
      changed: () => _snapshot() != _before,
      onSave: _save,
      children: [
        TextField(
          controller: _title,
          autofocus: isNew,
          textCapitalization: TextCapitalization.sentences,
          textInputAction: TextInputAction.next,
          decoration: const InputDecoration(
            labelText: 'Judul materi',
            hintText: 'Contoh: Kalimat tanya',
          ),
        ),
        const SizedBox(height: Dimens.s4),
        LevelCategoryFields(
          level: _level,
          onLevel: (v) => setState(() => _level = v),
          category: _category,
          categories: widget.categories,
          hint: 'Contoh: Kata kerja',
        ),
        const SizedBox(height: Dimens.s4),
        TextField(
          controller: _explanation,
          minLines: 5,
          maxLines: null,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(
            labelText: 'Penjelasan',
            alignLabelWithHint: true,
            helperText:
                'Awali baris dengan - untuk daftar, dan apit kata dengan '
                '**dua bintang** supaya tebal.',
            helperMaxLines: 3,
          ),
        ),
        _heading('Contoh kalimat', 'Kalimat yang memakai aturan ini.'),
        for (final (i, f) in _examples.indexed)
          FormBlock(
            key: ObjectKey(f),
            title: 'Contoh ${i + 1}',
            onRemove: () => setState(() => _removed.add(_examples.removeAt(i))),
            children: [
              field(f.all[0], 'Kalimat', foreign: true),
              field(f.all[1], 'Artinya'),
            ],
          ),
        _add('Tambah contoh', () => _examples.add(_Fields(['', '']))),
        _heading('Soal latihan', 'Tulis ___ untuk bagian yang kosong.'),
        for (final (i, f) in _questions.indexed)
          FormBlock(
            key: ObjectKey(f),
            title: 'Soal ${i + 1}',
            onRemove: () =>
                setState(() => _removed.add(_questions.removeAt(i))),
            children: [
              field(f.all[0], 'Soal', hint: 'Ich trinke ___ Kaffee.'),
              field(f.all[1], 'Pilihan, pisahkan dengan ;', hint: 'der; den'),
              field(f.all[2], 'Jawaban yang benar', hint: 'den'),
              field(f.all[3], 'Alasan (opsional)'),
            ],
          ),
        _add('Tambah soal', () => _questions.add(_Fields(['', '', '', '']))),
      ],
    );
  }
}
