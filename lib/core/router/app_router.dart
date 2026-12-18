import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/achievements/presentation/achievements_page.dart';
import '../../features/auth/presentation/auth_controller.dart';
import '../../features/auth/presentation/forgot_password_page.dart';
import '../../features/auth/presentation/lock_page.dart';
import '../../features/auth/presentation/login_page.dart';
import '../../features/auth/presentation/reset_password_page.dart';
import '../../features/auth/presentation/signup_page.dart';
import '../../features/auth/presentation/splash_page.dart';
import '../../features/body/presentation/body_page.dart';
import '../../features/exercises/presentation/exercise_detail_page.dart';
import '../../features/exercises/presentation/exercises_page.dart';
import '../../features/home/presentation/home_page.dart';
import '../../features/home/presentation/more_page.dart';
import '../../features/nutrition/presentation/nutrition_page.dart';
import '../../features/progress/presentation/progress_page.dart';
import '../../features/settings/presentation/settings_page.dart';
import '../../features/tools/presentation/tools_page.dart';
import '../../features/vulkan/presentation/vulkan_page.dart';
import '../../features/workouts/presentation/active_session_page.dart';
import '../../features/workouts/presentation/history_page.dart';
import '../../features/workouts/presentation/routine_editor_page.dart';
import '../../features/workouts/presentation/session_detail_page.dart';
import '../../features/workouts/presentation/workouts_page.dart';
import '../widgets/app_shell.dart';

abstract final class Routes {
  static const splash = '/splash';
  static const login = '/login';
  static const signup = '/signup';
  static const forgot = '/forgot';
  static const resetPassword = '/reset-password';
  static const lock = '/lock';
  static const home = '/home';
  static const workouts = '/workouts';
  static const progress = '/progress';
  static const vulkan = '/vulkan';
  static const more = '/more';
  static const exercises = '/exercises';
  static const body = '/body';
  static const nutrition = '/nutrition';
  static const tools = '/tools';
  static const achievements = '/achievements';
  static const settings = '/settings';
  static const history = '/history';
  static const session = '/session';

  static String routine(String id) => '/workouts/routine/$id';
  static String exercise(String id) => '/exercises/$id';
  static String sessionDetail(String id) => '/history/$id';
}

const _authRoutes = {Routes.login, Routes.signup, Routes.forgot};

/// Ponte entre o estado de auth (Riverpod) e o refresh do go_router.
class _AuthRefresh extends ChangeNotifier {
  void ping() => notifyListeners();
}

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = _AuthRefresh();
  ref.listen(authControllerProvider, (_, _) => refresh.ping());
  ref.onDispose(refresh.dispose);

  CustomTransitionPage<void> fade(GoRouterState state, Widget child) => CustomTransitionPage(
        key: state.pageKey,
        child: child,
        transitionDuration: const Duration(milliseconds: 260),
        transitionsBuilder: (context, animation, _, child) => FadeTransition(
          opacity: CurvedAnimation(parent: animation, curve: Curves.easeOutCubic),
          child: child,
        ),
      );

  // Abas do app trocam na hora, sem animação. Com fade, o Navigator mantém a
  // tela anterior embaixo até a nova terminar de aparecer, e a aba antiga
  // ficava visível por um instante (além de desenhar duas telas por quadro).
  NoTransitionPage<void> tab(GoRouterState state, Widget child) =>
      NoTransitionPage(key: state.pageKey, child: child);

  return GoRouter(
    initialLocation: Routes.splash,
    refreshListenable: refresh,
    redirect: (context, state) {
      final auth = ref.read(authControllerProvider);
      final loc = state.matchedLocation;
      switch (auth.status) {
        case AuthStatus.unknown:
          return loc == Routes.splash ? null : Routes.splash;
        case AuthStatus.unauthenticated:
          return _authRoutes.contains(loc) ? null : Routes.login;
        case AuthStatus.locked:
          return loc == Routes.lock ? null : Routes.lock;
        case AuthStatus.passwordRecovery:
          return loc == Routes.resetPassword ? null : Routes.resetPassword;
        case AuthStatus.authenticated:
          if (loc == Routes.splash || loc == Routes.lock || loc == Routes.resetPassword || _authRoutes.contains(loc)) {
            return Routes.home;
          }
          return null;
      }
    },
    routes: [
      GoRoute(path: Routes.splash, pageBuilder: (c, s) => fade(s, const SplashPage())),
      GoRoute(path: Routes.login, pageBuilder: (c, s) => fade(s, const LoginPage())),
      GoRoute(path: Routes.signup, pageBuilder: (c, s) => fade(s, const SignUpPage())),
      GoRoute(path: Routes.forgot, pageBuilder: (c, s) => fade(s, const ForgotPasswordPage())),
      GoRoute(path: Routes.resetPassword, pageBuilder: (c, s) => fade(s, const ResetPasswordPage())),
      GoRoute(path: Routes.lock, pageBuilder: (c, s) => fade(s, const LockPage())),
      GoRoute(path: Routes.session, pageBuilder: (c, s) => fade(s, const ActiveSessionPage())),
      ShellRoute(
        builder: (context, state, child) => AppShell(location: state.matchedLocation, child: child),
        routes: [
          GoRoute(path: Routes.home, pageBuilder: (c, s) => tab(s, const HomePage())),
          GoRoute(
            path: Routes.workouts,
            pageBuilder: (c, s) => tab(s, const WorkoutsPage()),
            routes: [
              GoRoute(
                path: 'routine/:id',
                pageBuilder: (c, s) => tab(s, RoutineEditorPage(routineId: s.pathParameters['id']!)),
              ),
            ],
          ),
          GoRoute(path: Routes.progress, pageBuilder: (c, s) => tab(s, const ProgressPage())),
          GoRoute(path: Routes.vulkan, pageBuilder: (c, s) => tab(s, const VulkanPage())),
          GoRoute(path: Routes.more, pageBuilder: (c, s) => tab(s, const MorePage())),
          GoRoute(
            path: Routes.exercises,
            pageBuilder: (c, s) => tab(s, const ExercisesPage()),
            routes: [
              GoRoute(
                path: ':id',
                pageBuilder: (c, s) => tab(s, ExerciseDetailPage(exerciseId: s.pathParameters['id']!)),
              ),
            ],
          ),
          GoRoute(path: Routes.body, pageBuilder: (c, s) => tab(s, const BodyPage())),
          GoRoute(path: Routes.nutrition, pageBuilder: (c, s) => tab(s, const NutritionPage())),
          GoRoute(path: Routes.tools, pageBuilder: (c, s) => tab(s, const ToolsPage())),
          GoRoute(path: Routes.achievements, pageBuilder: (c, s) => tab(s, const AchievementsPage())),
          GoRoute(path: Routes.settings, pageBuilder: (c, s) => tab(s, const SettingsPage())),
          GoRoute(
            path: Routes.history,
            pageBuilder: (c, s) => tab(s, const HistoryPage()),
            routes: [
              GoRoute(
                path: ':id',
                pageBuilder: (c, s) => tab(s, SessionDetailPage(sessionId: s.pathParameters['id']!)),
              ),
            ],
          ),
        ],
      ),
    ],
  );
});
