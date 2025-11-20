import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../screens/auth/login_screen.dart';
import '../screens/auth/register_screen.dart';
import '../screens/home/home_screen.dart';
import '../screens/wallet/dashboard_screen.dart';
import '../screens/wallet/send_screen.dart';
import '../screens/staking/staking_screen.dart';
import '../screens/transactions/transactions_screen.dart';
import '../screens/news/news_list_screen.dart';
import '../screens/news/news_detail_screen.dart';
import '../screens/news/news_create_screen.dart';

class AppRouter {
  static final GoRouter router = GoRouter(
    initialLocation: '/login',
    redirect: (context, state) {
      try {
        final authProvider = Provider.of<AuthProvider>(context, listen: false);
        final isAuthenticated = authProvider.isAuthenticated;
        final isLoginRoute = state.matchedLocation == '/login' || 
                            state.matchedLocation == '/register';
        
        if (!isAuthenticated && !isLoginRoute) {
          return '/login';
        }
        
        if (isAuthenticated && isLoginRoute) {
          return '/home';
        }
      } catch (e) {
        // Si hay error accediendo al provider, redirigir al login
        return '/login';
      }
      
      return null;
    },
    routes: [
      GoRoute(
        path: '/login',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: '/register',
        builder: (context, state) => const RegisterScreen(),
      ),
      GoRoute(
        path: '/home',
        builder: (context, state) => const HomeScreen(),
        routes: [
          GoRoute(
            path: 'dashboard',
            builder: (context, state) => const DashboardScreen(),
          ),
          GoRoute(
            path: 'send',
            builder: (context, state) => const SendScreen(),
          ),
          GoRoute(
            path: 'staking',
            builder: (context, state) => const StakingScreen(),
          ),
          GoRoute(
            path: 'transactions',
            builder: (context, state) => const TransactionsScreen(),
          ),
          GoRoute(
            path: 'news',
            builder: (context, state) => const NewsListScreen(),
            routes: [
              GoRoute(
                path: 'detail/:id',
                builder: (context, state) {
                  final id = state.pathParameters['id']!;
                  return NewsDetailScreen(newsId: id);
                },
              ),
              GoRoute(
                path: 'create',
                builder: (context, state) => const NewsCreateScreen(),
              ),
            ],
          ),
        ],
      ),
    ],
  );
}

