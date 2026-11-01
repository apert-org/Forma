import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../design_system/components.dart';
import '../../design_system/entry_frame.dart';
import '../../design_system/tokens.dart';
import '../../design_system/icons.dart';
import '../../design_system/motion.dart';
import '../../design_system/page_motion.dart';
import '../../features/today/presentation/today_page.dart';
import '../../features/onboarding/presentation/onboarding_page.dart';
import '../../features/onboarding/application/onboarding_provider.dart';
import '../../features/workouts/presentation/catalog_pages.dart';
import '../../features/workouts/presentation/workout_pages.dart';
import '../../features/workouts/presentation/workout_editors.dart';
import '../../features/assistant/presentation/ai_settings_page.dart';
import '../../features/settings/presentation/profile_settings_page.dart';
import '../../features/settings/presentation/settings_page.dart';
import '../../features/settings/presentation/profile_page.dart';
import '../../features/workouts/domain/workout_plan.dart';
import 'app_shell.dart';
import '../../features/nutrition/presentation/nutrition_page.dart';
import '../../features/nutrition/presentation/nutrition_goals_page.dart';
import '../../features/nutrition/presentation/food_portion_add_page.dart';
import '../../features/nutrition/presentation/food_pages.dart';
import '../../features/nutrition/presentation/food_editor.dart';
import '../../features/nutrition/domain/food_library.dart';
import '../../features/nutrition/domain/food_product.dart';
import '../../features/nutrition/domain/nutrition_diary.dart';
import '../../features/progress/presentation/progress_page.dart';
import '../../features/progress/presentation/record_radar_page.dart';
import '../../features/progress/presentation/measurements_page.dart';
import '../../features/progress/presentation/add_weight_page.dart';
import '../../features/progress/presentation/records_page.dart';
import '../../features/progress/presentation/muscle_map_page.dart';
import '../../features/progress/domain/progress_entry.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  final refresh = ValueNotifier<int>(0);
  ref.listen(workoutSetupProvider, (_, _) => refresh.value++);
  final router = createAppRouter(
    refreshListenable: refresh,
    redirect: (context, state) async {
      final path = state.matchedLocation;
      Map<String, dynamic>? setup;
      try {
        setup = await ref.read(workoutSetupProvider.future);
      } catch (_) {
        return null;
      }
      if (setup == null || setup['completed'] != true) {
        return path == '/onboarding' || path == '/welcome'
            ? null
            : '/onboarding';
      }
      if (path == '/onboarding' || path == '/welcome') return '/today';
      return null;
    },
  );
  ref.onDispose(() {
    router.dispose();
    refresh.dispose();
  });
  return router;
});

GoRouter createAppRouter({
  String initialLocation = '/today',
  GoRouterRedirect? redirect,
  Listenable? refreshListenable,
}) {
  final root = GlobalKey<NavigatorState>();
  return GoRouter(
    navigatorKey: root,
    initialLocation: initialLocation,
    redirect: redirect,
    refreshListenable: refreshListenable,
    routes: [
      StatefulShellRoute(
        navigatorContainerBuilder: (context, shell, children) =>
            FormaBranchContainer(index: shell.currentIndex, children: children),
        pageBuilder: (context, state, shell) => _entryPage(
          context,
          state.pageKey,
          FormaEntryReveal(child: AppShell(navigationShell: shell)),
          animateRoute: false,
        ),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/today',
                pageBuilder: (context, state) => NoTransitionPage(
                  key: state.pageKey,
                  child: const TodayPage(),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/workouts',
                pageBuilder: (context, state) => NoTransitionPage(
                  key: state.pageKey,
                  child: const WorkoutsPage(),
                ),
                routes: [
                  GoRoute(
                    path: 'programs',
                    parentNavigatorKey: root,
                    pageBuilder: (context, state) =>
                        _page(context, state, const WorkoutProgramsPage()),
                  ),
                  GoRoute(
                    path: 'editor',
                    parentNavigatorKey: root,
                    pageBuilder: (context, state) {
                      final extra = state.extra;
                      return _page(
                        context,
                        state,
                        ProgramEditorPage(
                          program: extra is WorkoutProgram
                              ? extra
                              : extra is EditProgramOnDay
                              ? extra.program
                              : null,
                          initialDay: extra is NewProgramOnDay
                              ? extra.day
                              : extra is EditProgramOnDay
                              ? extra.day
                              : null,
                          initialExercises: extra is List<ExerciseSnapshot>
                              ? extra
                              : const [],
                          initialExercise: extra is ExerciseSnapshot
                              ? extra
                              : null,
                        ),
                      );
                    },
                  ),
                  GoRoute(
                    path: 'program/:id',
                    parentNavigatorKey: root,
                    pageBuilder: (context, state) => _page(
                      context,
                      state,
                      ProgramPage(id: state.pathParameters['id']!),
                    ),
                  ),
                  GoRoute(
                    path: 'pick',
                    parentNavigatorKey: root,
                    pageBuilder: (context, state) =>
                        _page(context, state, const ExercisePickerPage()),
                  ),
                  GoRoute(
                    path: 'custom',
                    parentNavigatorKey: root,
                    pageBuilder: (context, state) => _page(
                      context,
                      state,
                      CustomExercisePage(
                        exercise: state.extra is ExerciseSnapshot
                            ? state.extra as ExerciseSnapshot
                            : null,
                      ),
                    ),
                  ),
                  GoRoute(
                    path: 'catalog',
                    parentNavigatorKey: root,
                    pageBuilder: (context, state) =>
                        _page(context, state, const CatalogPage()),
                    routes: [
                      GoRoute(
                        path: ':id',
                        parentNavigatorKey: root,
                        pageBuilder: (context, state) {
                          final extra = state.extra;
                          final map = extra is Map<String, dynamic>
                              ? extra
                              : null;
                          return _page(
                            context,
                            state,
                            ExercisePage(
                              id: state.pathParameters['id']!,
                              picking: extra == true || map?['picking'] == true,
                              allowAdd: map?['allowAdd'] != false,
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                  GoRoute(
                    path: 'history/:id',
                    parentNavigatorKey: root,
                    pageBuilder: (context, state) => _page(
                      context,
                      state,
                      WorkoutSummaryPage(id: state.pathParameters['id']!),
                    ),
                  ),
                  GoRoute(
                    path: 'active',
                    parentNavigatorKey: root,
                    pageBuilder: (context, state) =>
                        _page(context, state, const ActiveWorkoutPage()),
                  ),
                  GoRoute(
                    path: 'finish',
                    parentNavigatorKey: root,
                    pageBuilder: (context, state) {
                      final args = state.extra;
                      if (args is! FinishWorkoutArgs) {
                        return _page(
                          context,
                          state,
                          StandalonePage(
                            title: 'Summary',
                            message: 'Open an active workout.',
                            action: FormaButton(
                              label: 'Back to workouts',
                              secondary: true,
                              onPressed: () => context.go('/workouts'),
                            ),
                          ),
                        );
                      }
                      return _page(
                        context,
                        state,
                        FinishWorkoutPage(args: args),
                      );
                    },
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/nutrition',
                pageBuilder: (context, state) => NoTransitionPage(
                  key: state.pageKey,
                  child: const NutritionPage(),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/progress',
                pageBuilder: (context, state) => NoTransitionPage(
                  key: state.pageKey,
                  child: const ProgressPage(),
                ),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/nutrition/products',
        pageBuilder: (context, state) {
          final extra = state.extra is Map<String, dynamic>
              ? state.extra! as Map<String, dynamic>
              : null;
          return _page(
            context,
            state,
            FoodLibraryPage(
              targetMeal: extra?['targetMeal'] is MealType
                  ? extra!['targetMeal'] as MealType
                  : null,
              targetDate: extra?['targetDate'] is DateTime
                  ? extra!['targetDate'] as DateTime
                  : null,
            ),
          );
        },
      ),
      GoRoute(
        path: '/nutrition/goals',
        pageBuilder: (context, state) =>
            _page(context, state, const NutritionGoalsPage()),
      ),
      GoRoute(
        path: '/nutrition/search-add',
        pageBuilder: (context, state) {
          final extra = state.extra is Map<String, dynamic>
              ? state.extra! as Map<String, dynamic>
              : null;
          return _page(
            context,
            state,
            FoodLibraryPage(
              targetMeal: extra?['targetMeal'] is MealType
                  ? extra!['targetMeal'] as MealType
                  : MealType.lunch,
              targetDate: extra?['targetDate'] is DateTime
                  ? extra!['targetDate'] as DateTime
                  : DateTime.now(),
            ),
          );
        },
      ),
      GoRoute(
        path: '/nutrition/portion-add',
        pageBuilder: (context, state) {
          final extra = state.extra is Map<String, dynamic>
              ? state.extra! as Map<String, dynamic>
              : null;
          final product = extra?['product'];
          if (product is! FoodProduct) {
            return _page(
              context,
              state,
              StandalonePage(
                title: 'No food selected',
                message: 'Choose a food item from your nutrition library.',
                action: FormaButton(
                  label: 'Back to nutrition',
                  secondary: true,
                  onPressed: () => context.go('/nutrition'),
                ),
              ),
            );
          }
          return _page(
            context,
            state,
            FoodPortionAddPage(
              product: product,
              initialMeal: extra?['targetMeal'] is MealType
                  ? extra!['targetMeal'] as MealType
                  : MealType.lunch,
              targetDate: extra?['targetDate'] is DateTime
                  ? extra!['targetDate'] as DateTime
                  : DateTime.now(),
              initialGrams: extra?['initialGrams'] is double
                  ? extra!['initialGrams'] as double
                  : null,
            ),
          );
        },
      ),
      GoRoute(
        path: '/nutrition/product-editor',
        pageBuilder: (context, state) {
          final extra = state.extra;
          final map = extra is Map<String, dynamic> ? extra : null;
          return _page(
            context,
            state,
            FoodEditorPage(
              food: extra is SavedFood
                  ? extra
                  : map?['food'] is SavedFood
                  ? map!['food'] as SavedFood
                  : null,
              initialName: extra is String
                  ? extra
                  : map?['initialName'] is String
                  ? map!['initialName'] as String
                  : null,
              startWithPhoto: map?['startWithPhoto'] == true,
            ),
          );
        },
      ),
      GoRoute(
        path: '/nutrition/products/:id',
        pageBuilder: (context, state) => _page(
          context,
          state,
          FoodProductPage(id: state.pathParameters['id']!),
        ),
      ),
      GoRoute(
        path: '/setup',
        pageBuilder: (context, state) =>
            _page(context, state, const ProfileEditorPage()),
      ),
      GoRoute(
        path: '/onboarding',
        pageBuilder: (context, state) => _entryPage(
          context,
          state.pageKey,
          const OnboardingPage(initialStep: 0),
        ),
      ),
      GoRoute(
        path: '/welcome',
        pageBuilder: (context, state) => _entryPage(
          context,
          state.pageKey,
          const OnboardingPage(initialStep: 0),
        ),
      ),
      GoRoute(
        path: '/progress/measurements',
        pageBuilder: (context, state) =>
            _page(context, state, const MeasurementsPage()),
      ),
      GoRoute(
        path: '/progress/add-weight',
        parentNavigatorKey: root,
        pageBuilder: (context, state) => _sheetPage(
          context,
          state,
          AddWeightSheet(
            entry: state.extra is ProgressEntry
                ? state.extra as ProgressEntry
                : null,
          ),
        ),
      ),
      GoRoute(
        path: '/progress/records',
        pageBuilder: (context, state) =>
            _page(context, state, const PersonalRecordsPage()),
      ),
      GoRoute(
        path: '/progress/radar',
        pageBuilder: (context, state) =>
            _page(context, state, const RecordRadarPage()),
      ),
      GoRoute(
        path: '/progress/muscle',
        pageBuilder: (context, state) =>
            _page(context, state, const MuscleMapPage()),
      ),
      GoRoute(
        path: '/settings',
        parentNavigatorKey: root,
        pageBuilder: (context, state) =>
            _page(context, state, const SettingsPage()),
      ),
      GoRoute(
        path: '/settings/ai',
        parentNavigatorKey: root,
        pageBuilder: (context, state) =>
            _page(context, state, const AiSettingsPage()),
      ),
      GoRoute(
        path: '/settings/rest',
        parentNavigatorKey: root,
        pageBuilder: (context, state) =>
            _page(context, state, const ProfileSettingsPage()),
      ),
      GoRoute(
        path: '/profile',
        parentNavigatorKey: root,
        pageBuilder: (context, state) =>
            _page(context, state, const ProfilePage()),
      ),
    ],
    errorBuilder: (context, state) => StandalonePage(
      title: 'Page not found',
      message: 'Return to the home screen.',
      action: FormaButton(
        label: 'Go to Today',
        secondary: true,
        onPressed: () => context.go('/today'),
      ),
    ),
  );
}

Page<void> _entryPage(
  BuildContext context,
  LocalKey key,
  Widget child, {
  bool animateRoute = true,
}) {
  return CustomTransitionPage<void>(
    key: key,
    transitionDuration: animateRoute
        ? FormaMotion.duration(context, FormaMotion.screen)
        : Duration.zero,
    reverseTransitionDuration: Duration.zero,
    child: FormaEntryScope(epoch: 0, reveal: false, child: child),
    transitionsBuilder: (context, animation, _, child) => animateRoute
        ? FormaEntryFade(animation: animation, lift: 14, child: child)
        : child,
  );
}

Page<void> _page(BuildContext context, GoRouterState state, Widget child) {
  return CustomTransitionPage<void>(
    key: state.pageKey,
    child: FormaEntryScope(epoch: 0, reveal: false, child: child),
    transitionDuration: FormaMotion.duration(context, FormaMotion.screen),
    reverseTransitionDuration: FormaMotion.duration(
      context,
      FormaMotion.screenBack,
    ),
    opaque: true,
    transitionsBuilder: (context, animation, secondary, child) =>
        FormaPageMotion(
          animation: animation,
          secondaryAnimation: secondary,
          surface: true,
          child: child,
        ),
  );
}

Page<void> _sheetPage(BuildContext context, GoRouterState state, Widget child) {
  return _ModalSheetPage<void>(key: state.pageKey, builder: (_) => child);
}

class _ModalSheetPage<T> extends Page<T> {
  const _ModalSheetPage({required this.builder, super.key});
  final WidgetBuilder builder;

  @override
  Route<T> createRoute(BuildContext context) => ModalBottomSheetRoute<T>(
    settings: this,
    builder: builder,
    isScrollControlled: true,
    useSafeArea: true,
    sheetAnimationStyle: FormaMotion.overlayStyle(context),
  );
}

class StandalonePage extends StatelessWidget {
  const StandalonePage({
    required this.title,
    required this.message,
    this.action,
    super.key,
  });
  final Widget? action;
  final String title;
  final String message;
  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.transparent,
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(FormaTokens.screenPadding),
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: IconButton(
              tooltip: 'Back',
              onPressed: () =>
                  context.canPop() ? context.pop() : context.go('/today'),
              icon: const FormaIcon(FormaSymbol.back),
            ),
          ),
          const SizedBox(height: FormaTokens.islandGap),
          FormaReveal(
            order: 0,
            child: Semantics(
              header: true,
              child: Text(
                title,
                key: ValueKey('standalone-title-$title'),
                style: Theme.of(context).textTheme.headlineLarge,
              ),
            ),
          ),
          const SizedBox(height: FormaTokens.groupGap),
          FormaReveal(
            order: 1,
            child: FormaStatus(kind: FormaStatusKind.empty, message: message),
          ),
          if (action != null) ...[const SizedBox(height: 16), action!],
        ],
      ),
    ),
  );
}
