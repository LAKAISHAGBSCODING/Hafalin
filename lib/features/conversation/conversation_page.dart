import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/device.dart';
import '../../core/providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/common.dart';
import '../../data/database.dart';
import '../../data/repositories.dart';
import '../../domain/categories.dart';
import '../../domain/conversation.dart';
import '../../domain/grammar.dart' show titleKey;
import '../../domain/language.dart';
import '../../domain/marked_text.dart';
import '../../domain/quiz.dart';
import '../../domain/text_utils.dart';
import '../../services/screen_service.dart';
import '../../services/tts_service.dart';
import '../course/course_providers.dart';
import '../games/score_view.dart';
import '../library/marked_text.dart';
import '../library/quiz_page.dart';
import '../library/study_list.dart';
import '../session/word_info.dart';
import 'conversation_form.dart';
import 'role_play_page.dart';

List<String> _categories(List<Conversation> all) => [
  for (final g in groupByCategory(all, (x) => x.category))
    if (g.name.isNotEmpty) g.name,
];

/// Daftar contoh percakapan. Tidak mengubah status kata.
class ConversationsPage extends ConsumerWidget {
  const ConversationsPage({super.key, required this.courseId});
  final int courseId;

  Future<void> _add(BuildContext context, WidgetRef ref, Language lang) async {
    final repo = ref.read(conversationRepoProvider);
    final all = await repo.byCourse(courseId);
    if (!context.mounted) return;
    final draft = await showConversationForm(
      context,
      language: lang,
      categories: _categories(all),
      taken: {for (final x in all) titleKey(x.title)},
    );
    if (draft != null) await repo.addAll(courseId, [draft]);
  }

  StudyEntry _entry(int id, ConversationDraft d) => StudyEntry(
    id: id,
    title: d.title,
    level: d.level,
    category: d.category,
    info: '${d.lines.length} kalimat',
    summary: d.situation.isEmpty
        ? plainText(d.lines.firstOrNull?.sentence ?? '')
        : d.situation,
    searchText: plainText(
      [
        d.title,
        d.category,
        d.situation,
        for (final l in d.lines) '${l.sentence} ${l.meaning}',
      ].join(' '),
    ),
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final value = ref.watch(courseConversationsProvider(courseId));
    final course = ref.watch(courseProvider(courseId)).value;
    final lang = Language.of(course?.language ?? Language.other);
    void openImport() => context.push('/percakapan/$courseId/impor');
    return Scaffold(
      appBar: AppBar(
        title: const Text('Percakapan'),
        actions: [
          IconButton(
            tooltip: 'Tambah dari file atau AI',
            icon: const Icon(Icons.upload_file_outlined),
            onPressed: openImport,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _add(context, ref, lang),
        backgroundColor: context.colors.primary,
        foregroundColor: context.colors.onPrimary,
        elevation: 2,
        shape: const StadiumBorder(),
        icon: const Icon(Icons.add),
        label: const Text('Tambah percakapan'),
      ),
      body: AsyncView(
        value: value,
        onRetry: () => ref.invalidate(courseConversationsProvider(courseId)),
        data: (list) {
          if (list.isEmpty) {
            return Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.only(bottom: 88),
                child: EmptyView(
                  icon: Icons.forum_outlined,
                  title: 'Belum ada percakapan',
                  message:
                      'Minta AI membuatkan percakapan sesuai levelmu, atau '
                      'tulis sendiri. Soalnya dibuat otomatis.',
                  action: FilledButton.icon(
                    onPressed: openImport,
                    icon: const Icon(Icons.auto_awesome_outlined),
                    label: const Text('Buat dengan AI'),
                  ),
                ),
              ),
            );
          }
          final drafts = {for (final x in list) x.id: x.draft};
          return StudyList(
            entries: [
              for (final MapEntry(:key, :value) in drafts.entries)
                _entry(key, value),
            ],
            searchHint: 'Cari judul atau kalimat',
            onOpen: (id) => context.push('/percakapan/$courseId/$id'),
            header: (shown) => shown.isEmpty
                ? null
                : ListGroup(
                    children: [
                      ListGroupRow(
                        icon: Icons.quiz_rounded,
                        color: HafalinColors.tileOrange,
                        title: 'Latihan campuran',
                        subtitle: 'Sampai 10 soal acak',
                        onTap: () => startQuiz(
                          context,
                          title: 'Latihan Percakapan',
                          language: lang,
                          build: (rng) => mixedConversationQuiz([
                            for (final id in shown) drafts[id]!,
                          ], rng),
                        ),
                      ),
                    ],
                  ),
          );
        },
      ),
    );
  }
}

/// Satu percakapan sebagai gelembung obrolan, bisa diputar dari awal sampai
/// akhir dan dijadikan soal.
class ConversationPage extends ConsumerStatefulWidget {
  const ConversationPage({
    super.key,
    required this.courseId,
    required this.conversationId,
  });
  final int courseId;
  final int conversationId;

  @override
  ConsumerState<ConversationPage> createState() => _ConversationPageState();
}

class _ConversationPageState extends ConsumerState<ConversationPage> {
  late final TtsService _tts = ref.read(ttsProvider);
  final _screen = ScreenService();
  late final AppLifecycleListener _lifecycle;
  final _keys = <int, GlobalKey>{};

  bool _hideMeaning = false;

  /// Baris yang artinya dibuka satu per satu selagi arti disembunyikan.
  final _revealed = <int>{};

  /// Baris yang sedang dibacakan. Null kalau tidak diputar.
  int? _playing;

  /// Naik setiap kali putaran dihentikan, supaya putaran lama tahu ia harus
  /// berhenti.
  int _run = 0;

  @override
  void initState() {
    super.initState();
    _tts;
    // Aplikasi ditinggal: berhenti, jangan berbunyi diam-diam.
    _lifecycle = AppLifecycleListener(onHide: _stop);
  }

  @override
  void dispose() {
    _run++;
    _lifecycle.dispose();
    _tts.stop();
    _screen.keepOn(false);
    super.dispose();
  }

  void _stop() {
    _run++;
    _tts.stop();
    _screen.keepOn(false);
    if (mounted) setState(() => _playing = null);
  }

  Future<void> _play(List<ConversationLine> lines, Language lang) async {
    final run = ++_run;
    if (!await _tts.isAvailable(lang)) {
      if (!mounted || run != _run) return;
      showMessage(
        context,
        missingVoice(lang.name),
      );
      return;
    }
    if (!mounted || run != _run) return;
    _screen.keepOn(true);
    for (final (i, l) in lines.indexed) {
      setState(() => _playing = i);
      final at = _keys[i]?.currentContext;
      if (at != null && at.mounted) {
        unawaited(
          Scrollable.ensureVisible(
            at,
            alignment: 0.4,
            duration: Motion.of(context, Motion.page),
          ),
        );
      }
      await _tts.speakAndWait(speakableText(plainText(l.sentence)), lang);
      if (!mounted || run != _run) return;
      await Future<void>.delayed(const Duration(milliseconds: 500));
      if (!mounted || run != _run) return;
    }
    _stop();
  }

  Future<void> _menu(Conversation item, Language lang) async {
    _stop();
    final pick = await showActions<String>(
      context,
      title: item.title,
      actions: const [
        SheetAction('ubah', 'Ubah', Icons.edit_outlined),
        SheetAction(
          'hapus',
          'Hapus',
          Icons.delete_outline_rounded,
          destructive: true,
        ),
      ],
    );
    if (!mounted) return;
    final repo = ref.read(conversationRepoProvider);
    if (pick == 'ubah') {
      final all = await repo.byCourse(widget.courseId);
      if (!mounted) return;
      final draft = await showConversationForm(
        context,
        language: lang,
        initial: item.draft,
        categories: _categories(all),
        taken: {
          for (final x in all)
            if (x.id != item.id) titleKey(x.title),
        },
      );
      if (draft != null) await repo.update(item.id, draft);
    } else if (pick == 'hapus') {
      final ok = await confirm(
        context,
        title: 'Hapus percakapan?',
        message: '"${item.title}" akan dihapus.',
        confirmLabel: 'Hapus',
        destructive: true,
      );
      if (!ok || !mounted) return;
      context.pop();
      await repo.delete(item.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final value = ref.watch(courseConversationsProvider(widget.courseId));
    final course = ref.watch(courseProvider(widget.courseId)).value;
    final lang = Language.of(course?.language ?? Language.other);
    final item = value.value
        ?.where((x) => x.id == widget.conversationId)
        .firstOrNull;
    final d = item?.draft;
    return Scaffold(
      appBar: AppBar(
        actions: [
          if (d != null && d.lines.any((l) => l.meaning.isNotEmpty))
            IconButton(
              tooltip: _hideMeaning ? 'Tampilkan arti' : 'Sembunyikan arti',
              icon: Icon(
                _hideMeaning
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
              ),
              onPressed: () => setState(() {
                _hideMeaning = !_hideMeaning;
                _revealed.clear();
              }),
            ),
          if (item != null)
            IconButton(
              tooltip: 'Menu percakapan',
              icon: const Icon(Icons.more_horiz_rounded),
              onPressed: () => _menu(item, lang),
            ),
        ],
      ),
      bottomNavigationBar: d == null
          ? null
          : BottomBar(
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.all(Dimens.s4),
                  child: Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _playing != null
                              ? _stop
                              : () => _play(d.lines, lang),
                          icon: Icon(
                            _playing != null
                                ? Icons.stop_rounded
                                : Icons.play_arrow_rounded,
                          ),
                          label: Text(_playing != null ? 'Berhenti' : 'Putar'),
                        ),
                      ),
                      const SizedBox(width: Dimens.s3),
                      Expanded(
                        child: FilledButton(
                          onPressed: () {
                            _stop();
                            startQuiz(
                              context,
                              title: 'Latihan',
                              language: lang,
                              build: (rng) => conversationQuiz(d, rng),
                            );
                          },
                          child: const Text('Latihan'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
      body: AsyncView(
        value: value,
        data: (_) => d == null
            ? const EmptyView(
                icon: Icons.search_off,
                title: 'Percakapan tidak ditemukan',
              )
            : _content(context, d, lang),
      ),
    );
  }

  Widget _content(BuildContext context, ConversationDraft d, Language lang) {
    final t = Theme.of(context).textTheme;
    final c = context.colors;
    final speakers = d.speakers;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        Dimens.s5,
        Dimens.s2,
        Dimens.s5,
        Dimens.s6,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          StudyHeading(title: d.title, level: d.level, category: d.category),
          if (d.situation.isNotEmpty) ...[
            const SizedBox(height: Dimens.s3),
            Text(
              d.situation,
              style: t.bodyLarge?.copyWith(color: c.textSecondary),
            ),
          ],
          const SizedBox(height: Dimens.s4),
          if (canSpeak(lang) && d.lines.isNotEmpty) ...[
            ListGroup(
              children: [
                ListGroupRow(
                  icon: Icons.record_voice_over_rounded,
                  color: HafalinColors.tilePurple,
                  title: 'Ngobrol',
                  subtitle: 'Pilih peranmu, lalu jawab dengan suara',
                  onTap: () {
                    _stop();
                    startRolePlay(context, draft: d, language: lang);
                  },
                ),
              ],
            ),
            const SizedBox(height: Dimens.s2),
          ],
          for (final (i, l) in d.lines.indexed)
            _Bubble(
              key: _keys.putIfAbsent(i, GlobalKey.new),
              line: l,
              language: lang,
              // Pembicara pertama di kiri, berikutnya di kanan.
              right: speakers.indexOf(l.speaker).isOdd,
              color:
                  _speakerColors[math.max(0, speakers.indexOf(l.speaker)) %
                      _speakerColors.length],
              showName:
                  l.speaker.isNotEmpty &&
                  (i == 0 || d.lines[i - 1].speaker != l.speaker),
              playing: _playing == i,
              hideMeaning: _hideMeaning && !_revealed.contains(i),
              onTap: _hideMeaning
                  ? () => setState(() {
                      if (!_revealed.remove(i)) _revealed.add(i);
                    })
                  : null,
              onSpeak: _stop,
            ),
        ],
      ),
    );
  }
}

/// Pembeda pembicara, dipakai di bulatan inisialnya.
const _speakerColors = [
  HafalinColors.tileIndigo,
  HafalinColors.tileTeal,
  HafalinColors.tilePink,
  HafalinColors.tileGreen,
];

/// Inisial dan nama pembicara di atas gelembungnya.
class _Speaker extends StatelessWidget {
  const _Speaker(this.name, this.color, {required this.right});
  final String name;
  final Color color;
  final bool right;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    textDirection: right ? TextDirection.rtl : TextDirection.ltr,
    spacing: Dimens.s2,
    children: [
      ExcludeSemantics(
        child: Container(
          width: 24,
          height: 24,
          alignment: Alignment.center,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          child: Text(
            name.characters.first.toUpperCase(),
            textScaler: TextScaler.noScaling,
            style: const TextStyle(
              fontSize: 12,
              height: 1,
              fontWeight: FontWeight.w700,
              color: HafalinColors.onTile,
            ),
          ),
        ),
      ),
      Flexible(
        child: Text(name, style: Theme.of(context).textTheme.labelMedium),
      ),
    ],
  );
}

class _Bubble extends StatelessWidget {
  const _Bubble({
    super.key,
    required this.line,
    required this.language,
    required this.right,
    required this.color,
    required this.showName,
    required this.playing,
    required this.hideMeaning,
    required this.onTap,
    required this.onSpeak,
  });
  final ConversationLine line;
  final Language language;
  final bool right;
  final Color color;
  final bool showName;
  final bool playing;
  final bool hideMeaning;
  final VoidCallback? onTap;

  /// Dipanggil sebelum suara baris ini diputar sendiri.
  final VoidCallback onSpeak;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = Theme.of(context).textTheme;
    const big = Radius.circular(18);
    const small = Radius.circular(6);
    return Padding(
      padding: EdgeInsets.only(
        top: showName ? Dimens.s3 : Dimens.s1,
        left: right ? Dimens.s10 : 0,
        right: right ? 0 : Dimens.s10,
      ),
      child: Column(
        crossAxisAlignment: right
            ? CrossAxisAlignment.end
            : CrossAxisAlignment.start,
        children: [
          if (showName)
            Padding(
              padding: const EdgeInsets.only(bottom: Dimens.s1),
              child: _Speaker(line.speaker, color, right: right),
            ),
          Material(
            color: right ? c.fill : c.surface,
            clipBehavior: Clip.antiAlias,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.only(
                topLeft: right ? big : small,
                topRight: right ? small : big,
                bottomLeft: big,
                bottomRight: big,
              ),
              side: BorderSide(
                width: 2,
                color: playing ? c.primary : Colors.transparent,
              ),
            ),
            child: InkWell(
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  Dimens.s4,
                  Dimens.s2,
                  Dimens.s1,
                  Dimens.s2,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: Column(
                        crossAxisAlignment: language.rtl
                            ? CrossAxisAlignment.end
                            : CrossAxisAlignment.start,
                        children: [
                          MarkedText(line.sentence, rtl: language.rtl),
                          if (line.meaning.isNotEmpty)
                            Text(
                              hideMeaning
                                  ? 'Ketuk untuk lihat arti'
                                  : line.meaning,
                              style: t.bodyMedium?.copyWith(
                                color: c.textSecondary,
                                fontStyle: hideMeaning
                                    ? FontStyle.italic
                                    : null,
                              ),
                            ),
                        ],
                      ),
                    ),
                    // Menyentuh tombol suara menghentikan putaran penuh.
                    Listener(
                      onPointerDown: (_) => onSpeak(),
                      child: SpeakButton(
                        text: plainText(line.sentence),
                        language: language,
                        size: 20,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
