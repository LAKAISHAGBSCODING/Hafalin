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
import '../features/stats/stats_page.dart';
import '../features/stages/stage_page.dart';
import 'shell.dart';

final _rootKey = GlobalKey<NavigatorState>();

int _id(GoRouterState s, String name) => int.parse(s.pathParameters[name]!);

/// Dibuat sekali, bukan di dalam build.
final appRouter = GoRouter(
  navigatorKey: _rootKey,
  initialLocation: '/beranda',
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
      builder: (_, s) =>
          StagePage(courseId: int.parse(s.pathParameters['id']!)),
    ),
    GoRoute(
      parentNavigatorKey: _rootKey,
      path: '/buku/:id',
      builder: (_, s) => BookPage(courseId: _id(s, 'id')),
    ),
    GoRoute(
      parentNavigatorKey: _rootKey,
      path: '/grammar/:id',
      builder: (_, s) => GrammarPage(courseId: _id(s, 'id')),
    ),
    GoRoute(
      parentNavigatorKey: _rootKey,
      path: '/grammar/:id/impor',
      builder: (_, s) => GrammarImportPage(courseId: _id(s, 'id')),
    ),
    GoRoute(
      parentNavigatorKey: _rootKey,
      path: '/grammar/:id/:topic',
      builder: (_, s) =>
          GrammarTopicPage(courseId: _id(s, 'id'), topicId: _id(s, 'topic')),
    ),
    GoRoute(
      parentNavigatorKey: _rootKey,
      path: '/percakapan/:id',
      builder: (_, s) => ConversationsPage(courseId: _id(s, 'id')),
    ),
    GoRoute(
      parentNavigatorKey: _rootKey,
      path: '/percakapan/:id/impor',
      builder: (_, s) => ConversationImportPage(courseId: _id(s, 'id')),
    ),
    GoRoute(
      parentNavigatorKey: _rootKey,
      path: '/percakapan/:id/:item',
      builder: (_, s) => ConversationPage(
        courseId: _id(s, 'id'),
        conversationId: _id(s, 'item'),
      ),
    ),
    GoRoute(
      parentNavigatorKey: _rootKey,
      path: '/hafalin/:id',
      builder: (_, s) => HafalinSetupPage(courseId: _id(s, 'id')),
    ),
    GoRoute(
      parentNavigatorKey: _rootKey,
      path: '/ulas/:id',
      builder: (_, s) => ReviewSetupPage(courseId: _id(s, 'id')),
    ),
    GoRoute(
      parentNavigatorKey: _rootKey,
      path: '/latihan/:id/:type',
      builder: (_, s) => PracticeSetupPage(
        courseId: _id(s, 'id'),
        type: PracticeType.fromId(s.pathParameters['type'])!,
        presetWordIds: s.extra is List<int> ? s.extra! as List<int> : null,
      ),
    ),
    GoRoute(
      parentNavigatorKey: _rootKey,
      path: '/kartu/:id',
      builder: (_, s) {
        final x = s.extra;
        return FlashcardsPage(
          courseId: _id(s, 'id'),
          wordIds: x is ({List<int> ids, Stage stage})
              ? x.ids
              : x is List<int>
              ? x
              : const [],
          stage: x is ({List<int> ids, Stage stage}) ? x.stage : null,
        );
      },
    ),
    GoRoute(
      parentNavigatorKey: _rootKey,
      path: '/kilat/:id',
      builder: (_, s) => KilatPage(
        courseId: _id(s, 'id'),
        wordIds: s.extra is List<int> ? s.extra! as List<int> : null,
      ),
    ),
    GoRoute(
      parentNavigatorKey: _rootKey,
      path: '/dengarkan/:id',
      builder: (_, s) => ListenPage(
        courseId: _id(s, 'id'),
        wordIds: s.extra is List<int> ? s.extra! as List<int> : null,
      ),
    ),
    GoRoute(
      parentNavigatorKey: _rootKey,
      path: '/cocokkan/:id',
      builder: (_, s) => MatchPage(
        courseId: _id(s, 'id'),
        wordIds: s.extra is List<int> ? s.extra! as List<int> : null,
      ),
    ),
    GoRoute(
      parentNavigatorKey: _rootKey,
      path: '/susun/:id',
      builder: (_, s) => ArrangePage(
        courseId: _id(s, 'id'),
        wordIds: s.extra is List<int> ? s.extra! as List<int> : null,
      ),
    ),
    GoRoute(
      parentNavigatorKey: _rootKey,
      path: '/cari',
      builder: (_, _) => const SearchPage(),
    ),
    GoRoute(
      parentNavigatorKey: _rootKey,
      path: '/tertukar/:id',
      builder: (_, s) => ConfusionPage(courseId: _id(s, 'id')),
    ),
    GoRoute(
      parentNavigatorKey: _rootKey,
      path: '/sesi/:id',
      builder: (_, s) => SessionPage(sessionId: _id(s, 'id')),
    ),
  ],
);
