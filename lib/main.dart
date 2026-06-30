import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:foodocia/theme/app_theme.dart';
import 'firebase_options.dart';
import 'screens/splash_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await EasyLocalization.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  runApp(
    EasyLocalization(
      supportedLocales: const [
        Locale('tr'),
        Locale('en'),
        Locale('ko'),
        Locale('zh'),
        Locale('ja'),
        Locale('es'),
      ],
      path: 'assets/translations',
      fallbackLocale: const Locale('tr'),
      startLocale: const Locale('tr'),
      child: const FoodociaApp(),
    ),
  );
}

class FoodociaApp extends StatelessWidget {
  const FoodociaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Foodocia',
      debugShowCheckedModeBanner: false,
      localizationsDelegates: context.localizationDelegates,
      supportedLocales: context.supportedLocales,
      locale: context.locale,
      key: ValueKey(context.locale),
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: AppTheme.coral),
        useMaterial3: true,
      ),
      home: const SplashScreen(),
    );
  }
}