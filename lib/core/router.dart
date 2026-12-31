import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../domain/models.dart';
import '../features/confusion/confusion_page.dart';
import '../features/conversation/conversation_import_page.dart';
import '../features/conversation/conversation_page.dart';
import '../features/course/add_course_page.dart';
import '../features/course/book_page.dart';
import '../features/course/course_page.dart';
import '../features/course/import_page.dart';
import '../features/course/manage_words_page.dart';
import '../features/course/word_lists_page.dart';
import '../features/games/arrange_page.dart';
import '../features/games/match_page.dart';
import '../features/games/speak_page.dart';
import '../features/grammar/grammar_import_page.dart';
import '../features/grammar/grammar_page.dart';
import '../features/home/home_page.dart';
import '../features/listen/listen_page.dart';
import '../features/practice/kilat_page.dart';
import '../domain/stages.dart';
import '../features/stages/flashcards_page.dart';
import '../features/practice/practice_setup_page.dart';
import '../features/search/search_page.dart';
import '../features/session/session_page.dart';
import '../features/settings/settings_page.dart';
import '../features/setup/hafalin_setup_page.dart';
import '../features/setup/review_setup_page.dart';
import '../features/similar/similar_page.dart';
import '../features/stats/stats_page.dart';
import '../features/stages/stage_page.dart';
import '../features/sync/sync_page.dart';
import 'browser.dart';
import 'device.dart';
import 'shell.dart';
import 'widgets/wide_page.dart';

final _rootKey = GlobalKey<NavigatorState>();

int _id(GoRouterState s, String name) => int.parse(s.pathParameters[name]!);

/// Dibuat sekali, bukan di dalam build.
final appRouter = GoRouter(
  navigatorKey: _rootKey,
  initialLocation: launchLink == null || browser.installed
      ? '/beranda'
      : '/sinkron',
  // Di web, halaman seperti sesi butuh data yang tidak ada di alamatnya.
  overridePlatformDefaultLocation: kIsWeb,
  routes: [
    StatefulShellRoute.indexedStack(
      builder: (context, state, shell) => AppShell(shell: shell),
      branches: [
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/beranda',
              builder: (_, _) => const HomePage(),
              routes: [
                GoRoute(
                  path: 'tambah',
                  builder: (_, _) => const AddCoursePage(),
                ),
                GoRoute(
                  path: 'kursus/:id',
                  builder: (_, s) => CoursePage(courseId: _id(s, 'id')),
                  routes: [
                    GoRoute(
                      path: 'kata',
                      builder: (_, s) =>
                          ManageWordsPage(courseId: _id(s, 'id')),
                    ),
                    GoRoute(
                      path: 'daftar',
                      builder: (_, s) => WordListsPage(
                        courseId: _id(s, 'id'),
                        initialTab: switch (s.uri.queryParameters['tab']) {
                          'hafal' => 1,
                          'bintang' => 2,
                          _ => 0,
                        },
                      ),
                    ),
                    GoRoute(
                      path: 'impor',
                      builder: (_, s) => ImportPage(courseId: _id(s, 'id')),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(path: '/statistik', builder: (_, _) => const StatsPage()),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/pengaturan',
              builder: (_, _) => const SettingsPage(),
            ),
          ],
        ),
      ],
    ),
    // Halaman sesi: navigasi bawah disembunyikan.
    GoRoute(
      parentNavigatorKey: _rootKey,
      path: '/kategori/:id',
      builder: (_, s) => WidePage(child: StagePage(courseId: int.parse(s.pathParameters['id']!))),
    ),
    GoRoute(
      parentNavigatorKey: _rootKey,
      path: '/buku/:id',
      builder: (_, s) => WidePage(child: BookPage(courseId: _id(s, 'id'))),
    ),
    GoRoute(
      parentNavigatorKey: _rootKey,
      path: '/grammar/:id',
      builder: (_, s) => WidePage(child: GrammarPage(courseId: _id(s, 'id'))),
    ),
    GoRoute(
      parentNavigatorKey: _rootKey,
      path: '/grammar/:id/impor',
      builder: (_, s) => WidePage(child: GrammarImportPage(courseId: _id(s, 'id'))),
    ),
    GoRoute(
      parentNavigatorKey: _rootKey,
      path: '/grammar/:id/:topic',
      builder: (_, s) => WidePage(child: GrammarTopicPage(courseId: _id(s, 'id'), topicId: _id(s, 'topic'))),
    ),
    GoRoute(
      parentNavigatorKey: _rootKey,
      path: '/percakapan/:id',
      builder: (_, s) => WidePage(child: ConversationsPage(courseId: _id(s, 'id'))),
    ),
    GoRoute(
      parentNavigatorKey: _rootKey,
      path: '/percakapan/:id/impor',
      builder: (_, s) => WidePage(child: ConversationImportPage(courseId: _id(s, 'id'))),
    ),
    GoRoute(
      parentNavigatorKey: _rootKey,
      path: '/percakapan/:id/:item',
      builder: (_, s) => WidePage(child: ConversationPage(
        courseId: _id(s, 'id'),
        conversationId: _id(s, 'item'),
      )),
    ),
    GoRoute(
      parentNavigatorKey: _rootKey,
      path: '/hafalin/:id',
      builder: (_, s) => WidePage(child: HafalinSetupPage(courseId: _id(s, 'id'))),
    ),
    GoRoute(
      parentNavigatorKey: _rootKey,
      path: '/ulas/:id',
      builder: (_, s) => WidePage(child: ReviewSetupPage(courseId: _id(s, 'id'))),
    ),
    GoRoute(
      parentNavigatorKey: _rootKey,
      path: '/latihan/:id/:type',
      builder: (_, s) => WidePage(child: PracticeSetupPage(
        courseId: _id(s, 'id'),
        type: PracticeType.fromId(s.pathParameters['type'])!,
        presetWordIds: s.extra is List<int> ? s.extra! as List<int> : null,
      )),
    ),
    GoRoute(
      parentNavigatorKey: _rootKey,
      path: '/kartu/:id',
      builder: (_, s) {
        final x = s.extra;
        return WidePage(child: FlashcardsPage(
          courseId: _id(s, 'id'),
          wordIds: x is ({List<int> ids, Stage stage})
              ? x.ids
              : x is List<int>
              ? x
              : const [],
          stage: x is ({List<int> ids, Stage stage}) ? x.stage : null,
        ));
      },
    ),
    GoRoute(
      parentNavigatorKey: _rootKey,
      path: '/kilat/:id',
      builder: (_, s) => WidePage(child: KilatPage(
        courseId: _id(s, 'id'),
        wordIds: s.extra is List<int> ? s.extra! as List<int> : null,
      )),
    ),
    GoRoute(
      parentNavigatorKey: _rootKey,
      path: '/dengarkan/:id',
      builder: (_, s) => WidePage(child: ListenPage(
        courseId: _id(s, 'id'),
        wordIds: s.extra is List<int> ? s.extra! as List<int> : null,
      )),
    ),
    GoRoute(
      parentNavigatorKey: _rootKey,
      path: '/ucapkan/:id',
      builder: (_, s) => WidePage(child: SpeakPage(
        courseId: _id(s, 'id'),
        wordIds: s.extra is List<int> ? s.extra! as List<int> : null,
      )),
    ),
    GoRoute(
      parentNavigatorKey: _rootKey,
      path: '/cocokkan/:id',
      builder: (_, s) => WidePage(child: MatchPage(
        courseId: _id(s, 'id'),
        wordIds: s.extra is List<int> ? s.extra! as List<int> : null,
      )),
    ),
    GoRoute(
      parentNavigatorKey: _rootKey,
      path: '/susun/:id',
      builder: (_, s) => WidePage(child: ArrangePage(
        courseId: _id(s, 'id'),
        wordIds: s.extra is List<int> ? s.extra! as List<int> : null,
      )),
    ),
    GoRoute(
      parentNavigatorKey: _rootKey,
      path: '/cari',
      builder: (_, _) => const WidePage(child: SearchPage()),
    ),
    GoRoute(
      parentNavigatorKey: _rootKey,
      path: '/tertukar/:id',
      builder: (_, s) => WidePage(child: ConfusionPage(courseId: _id(s, 'id'))),
    ),
    GoRoute(
      parentNavigatorKey: _rootKey,
      path: '/mirip/:id',
      builder: (_, s) => WidePage(child: SimilarPage(courseId: _id(s, 'id'))),
    ),
    GoRoute(
      parentNavigatorKey: _rootKey,
      path: '/sesi/:id',
      builder: (_, s) => WidePage(child: SessionPage(sessionId: _id(s, 'id'))),
    ),
    GoRoute(
      parentNavigatorKey: _rootKey,
      path: '/sinkron',
      builder: (_, _) => const WidePage(child: SyncPage()),
    ),
  ],
);
