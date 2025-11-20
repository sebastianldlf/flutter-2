import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cunapay_flutter/providers/auth_provider.dart';
import 'package:cunapay_flutter/providers/theme_provider.dart';
import 'package:cunapay_flutter/routes/app_router.dart';
import 'package:cunapay_flutter/theme/app_theme.dart';

void main() {
  runApp(const CunaPayApp());
}

class CunaPayApp extends StatelessWidget {
  const CunaPayApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
      ],
      child: Consumer<ThemeProvider>(
        builder: (context, themeProvider, child) {
          return MaterialApp.router(
            title: 'CuñaPay',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            themeMode: themeProvider.themeMode,
            routerConfig: AppRouter.router,
          );
        },
      ),
    );
  }
}

