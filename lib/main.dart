import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'providers/ui_state_provider.dart';
import 'router/app_router.dart';
import 'theme/app_theme.dart';

void main() {
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => UIStateProvider()),
      ],
      child: const GwenApp(),
    ),
  );
}

class GwenApp extends StatelessWidget {
  const GwenApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Gwen',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      routerConfig: appRouter,
    );
  }
}
