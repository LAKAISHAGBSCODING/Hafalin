import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';
import '../../domain/categories.dart';
import '../../domain/conversation.dart';
import '../../domain/grammar.dart' show titleKey;
import '../../domain/language.dart';
import '../library/study_list.dart';

/// Form percakapan sebagai halaman penuh. [taken]: kunci judul yang sudah
/// dipakai.
Future<ConversationDraft?> showConversationForm(
  BuildContext context, {
  required Language language,
  required Set<String> taken,
  List<String> categories = const [],
  ConversationDraft? initial,
}) => Navigator.of(context, rootNavigator: true).push<ConversationDraft>(
  MaterialPageRoute(
    fullscreenDialog: true,
    builder: (_) => _ConversationForm(
      language: language,
      taken: taken,
      categories: categories,
      initial: initial ?? const ConversationDraft(title: ''),
    ),
  ),
);

class _LineFields {
  _LineFields([ConversationLine l = const ConversationLine('', '')])
    : speaker = TextEditingController(text: l.speaker),
      sentence = TextEditingController(text: l.sentence),
      meaning = TextEditingController(text: l.meaning);
  final TextEditingController speaker;
  final TextEditingController sentence;
  final TextEditingController meaning;

  ConversationLine get line => ConversationLine(
    cleanCategory(speaker.text),
    sentence.text.trim(),
    meaning.text.trim(),
  );

  void dispose() {
    speaker.dispose();
    sentence.dispose();
    meaning.dispose();
  }
}

class _ConversationForm extends StatefulWidget {
  const _ConversationForm({
    required this.language,
    required this.taken,
    required this.categories,
    required this.initial,
  });
  final Language language;
  final Set<String> taken;
  final List<String> categories;
  final ConversationDraft initial;

  @override
  State<_ConversationForm> createState() => _ConversationFormState();
}

class _ConversationFormState extends State<_ConversationForm> {
  late final _title = TextEditingController(text: widget.initial.title);
  late final _situation = TextEditingController(text: widget.initial.situation);
  late final _category = TextEditingController(text: widget.initial.category);
  late String _level = widget.initial.level;
  late final List<_LineFields> _lines = [
    for (final l in widget.initial.lines) _LineFields(l),
    if (widget.initial.lines.isEmpty) ...[
      _LineFields(const ConversationLine('A', '')),
      _LineFields(const ConversationLine('B', '')),
    ],
  ];

  /// Kolom yang sudah dihapus, dibuang bersama halamannya.
  final _removed = <_LineFields>[];
  String? _error;

  @override
  void dispose() {
    _title.dispose();
    _situation.dispose();
    _category.dispose();
    for (final l in [..._lines, ..._removed]) {
      l.dispose();
    }
    super.dispose();
  }

  ConversationDraft get _draft => ConversationDraft(
    title: cleanCategory(_title.text),
    situation: _situation.text.trim(),
    level: _level,
    category: cleanCategory(_category.text),
    lines: [
      for (final f in _lines)
        if (f.line.sentence.isNotEmpty || f.line.meaning.isNotEmpty) f.line,
    ],
  );

  /// Pembicara baris baru: bergantian seperti dua baris sebelumnya.
  void _addLine() => setState(
    () => _lines.add(
      _LineFields(
        ConversationLine(
          _lines.length < 2 ? '' : _lines[_lines.length - 2].speaker.text,
          '',
        ),
      ),
    ),
  );

  void _save() {
    final d = _draft;
    final error = d.title.isEmpty
        ? 'Judul percakapan wajib diisi.'
        : widget.taken.contains(titleKey(d.title))
        ? 'Percakapan dengan judul itu sudah ada.'
        : d.lines.any((l) => l.sentence.isEmpty)
        ? 'Ada arti yang kalimatnya masih kosong.'
        : d.lines.isEmpty
        ? 'Isi minimal satu kalimat.'
        : null;
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    Navigator.pop(context, d);
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final dir = widget.language.rtl ? TextDirection.rtl : TextDirection.ltr;
    final isNew = widget.initial.title.isEmpty;
    return StudyFormFrame(
      title: isNew ? 'Tambah percakapan' : 'Ubah percakapan',
      error: _error,
      changed: () => !_draft.sameAs(widget.initial),
      onSave: _save,
      children: [
        TextField(
          controller: _title,
          autofocus: isNew,
          textCapitalization: TextCapitalization.sentences,
          textInputAction: TextInputAction.next,
          decoration: const InputDecoration(
            labelText: 'Judul percakapan',
            hintText: 'Contoh: Memesan kopi',
          ),
        ),
        const SizedBox(height: Dimens.s3),
        TextField(
          controller: _situation,
          maxLines: null,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(
            labelText: 'Situasi (opsional)',
            hintText: 'Contoh: Lena memesan kopi di kafe',
          ),
        ),
        const SizedBox(height: Dimens.s4),
        LevelCategoryFields(
          level: _level,
          onLevel: (v) => setState(() => _level = v),
          category: _category,
          categories: widget.categories,
          hint: 'Contoh: Makan dan minum',
        ),
        const SizedBox(height: Dimens.s6),
        Text('Kalimat', style: t.titleMedium),
        Text(
          'Kata yang diapit **dua bintang** dipakai untuk soal isi bagian '
          'kosong.',
          style: t.bodySmall,
        ),
        for (final (i, f) in _lines.indexed)
          FormBlock(
            key: ObjectKey(f),
            title: 'Kalimat ${i + 1}',
            onRemove: () => setState(() => _removed.add(_lines.removeAt(i))),
            children: [
              TextField(
                controller: f.speaker,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(labelText: 'Pembicara'),
              ),
              TextField(
                controller: f.sentence,
                maxLines: null,
                textDirection: dir,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(labelText: 'Ucapan'),
              ),
              TextField(
                controller: f.meaning,
                maxLines: null,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(labelText: 'Artinya'),
              ),
            ],
          ),
        const SizedBox(height: Dimens.s3),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: _addLine,
            icon: const Icon(Icons.add),
            label: const Text('Tambah kalimat'),
          ),
        ),
      ],
    );
  }
}
