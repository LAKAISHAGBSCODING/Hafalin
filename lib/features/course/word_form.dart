import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/common.dart';
import '../../data/database.dart';
import '../../domain/categories.dart';
import '../../domain/import_parser.dart';

/// Form tambah/ubah kata dalam bottom sheet. Mengembalikan draft atau null.
Future<WordDraft?> showWordForm(
  BuildContext context, {
  Word? word,
  bool rtl = false,
  List<String> categories = const [],
}) => showModalBottomSheet<WordDraft>(
  useRootNavigator: true,
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  builder: (_) => _WordForm(word: word, rtl: rtl, categories: categories),
);

class _WordForm extends StatefulWidget {
  const _WordForm({this.word, required this.rtl, required this.categories});
  final Word? word;
  final bool rtl;

  /// Kategori yang sudah ada, untuk dipilih langsung.
  final List<String> categories;

  @override
  State<_WordForm> createState() => _WordFormState();
}

class _WordFormState extends State<_WordForm> {
  late final _id = TextEditingController(text: widget.word?.indonesian);
  late final _fo = TextEditingController(text: widget.word?.foreign);
  late final _reading = TextEditingController(text: widget.word?.reading);
  late final _example = TextEditingController(text: widget.word?.example);
  late final _exampleMeaning = TextEditingController(
    text: widget.word?.exampleMeaning,
  );
  late final _mnemonic = TextEditingController(text: widget.word?.mnemonic);
  late final _note = TextEditingController(text: widget.word?.note);
  late final _category = TextEditingController(text: widget.word?.category);
  String? _error;

  @override
  void dispose() {
    for (final c in [
      _id,
      _fo,
      _reading,
      _example,
      _exampleMeaning,
      _mnemonic,
      _note,
      _category,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  void _submit() {
    if (_id.text.trim().isEmpty || _fo.text.trim().isEmpty) {
      setState(() => _error = 'Bahasa Indonesia dan Bahasa Asing wajib diisi.');
      return;
    }
    Navigator.pop(
      context,
      WordDraft(
        indonesian: _id.text,
        foreign: _fo.text,
        reading: _reading.text,
        example: _example.text,
        exampleMeaning: _exampleMeaning.text,
        mnemonic: _mnemonic.text,
        note: _note.text,
        category: _category.text,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final dir = widget.rtl ? TextDirection.rtl : TextDirection.ltr;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(Dimens.s5, 0, Dimens.s5, Dimens.s5),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              widget.word == null ? 'Tambah kata' : 'Ubah kata',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: Dimens.s4),
            TextField(
              controller: _id,
              autofocus: widget.word == null,
              decoration: const InputDecoration(labelText: 'Bahasa Indonesia'),
            ),
            const SizedBox(height: Dimens.s3),
            TextField(
              controller: _fo,
              textDirection: dir,
              decoration: const InputDecoration(
                labelText: 'Bahasa Asing',
                helperText: 'Beberapa jawaban benar dipisah ; atau /',
              ),
            ),
            const SizedBox(height: Dimens.s3),
            TextField(
              controller: _reading,
              decoration: const InputDecoration(labelText: 'Cara Baca'),
            ),
            const SizedBox(height: Dimens.s3),
            TextField(
              controller: _example,
              textDirection: dir,
              maxLines: null,
              decoration: const InputDecoration(labelText: 'Contoh Kalimat'),
            ),
            const SizedBox(height: Dimens.s3),
            TextField(
              controller: _exampleMeaning,
              maxLines: null,
              decoration: const InputDecoration(
                labelText: 'Arti Contoh Kalimat',
              ),
            ),
            const SizedBox(height: Dimens.s3),
            TextField(
              controller: _mnemonic,
              decoration: const InputDecoration(
                labelText: 'Kata Indonesia yang mirip',
                helperText: 'Jembatan keledai, contoh: Hund → hantu',
              ),
            ),
            const SizedBox(height: Dimens.s3),
            TextField(
              controller: _note,
              maxLines: null,
              decoration: const InputDecoration(
                labelText: 'Catatan',
                helperText: 'Penjelasan singkat, tampil setelah menjawab',
              ),
            ),
            const SizedBox(height: Dimens.s3),
            TextField(
              controller: _category,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Kategori',
                helperText:
                    'Contoh: Hewan. Pilih yang sudah ada atau ketik baru',
              ),
              onChanged: (_) => setState(() {}),
            ),
            if (widget.categories.isNotEmpty) ...[
              const SizedBox(height: Dimens.s2),
              ChoiceChips<String>(
                options: widget.categories,
                selected: widget.categories.firstWhere(
                  (x) => categoryKey(x) == categoryKey(_category.text),
                  orElse: () => '',
                ),
                label: (x) => x,
                onSelected: (x) => setState(() => _category.text = x),
              ),
            ],
            if (_error != null) ...[
              const SizedBox(height: Dimens.s3),
              Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
            const SizedBox(height: Dimens.s5),
            FilledButton(onPressed: _submit, child: const Text('Simpan')),
          ],
        ),
      ),
    );
  }
}
