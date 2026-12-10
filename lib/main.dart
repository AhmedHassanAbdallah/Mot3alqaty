import 'dart:async';

import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_scope.dart';
import 'screens/home_screen.dart';
import 'screens/login_screen.dart';
import 'services/account_service.dart';
import 'services/items_store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('ar');
  final prefs = await SharedPreferences.getInstance();
  final store = ItemsStore(prefs);
  final account = AccountService(prefs, store);
  runApp(Mot3alqatyApp(store: store, account: account));
  unawaited(account.init());
}

class Mot3alqatyApp extends StatelessWidget {
  const Mot3alqatyApp({super.key, required this.store, required this.account});

  final ItemsStore store;
  final AccountService account;

  static const seed = Color(0xFF0F766E);

  @override
  Widget build(BuildContext context) {
    ThemeData theme(Brightness b) {
      final scheme = ColorScheme.fromSeed(seedColor: seed, brightness: b);
      return ThemeData(
        colorScheme: scheme,
        useMaterial3: true,
        appBarTheme: AppBarTheme(
          centerTitle: true,
          backgroundColor: scheme.surface,
          scrolledUnderElevation: 1,
        ),
        cardTheme: CardThemeData(
          elevation: 0,
          color: scheme.surfaceContainerLow,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        ),
        inputDecorationTheme: const InputDecorationTheme(
          border: OutlineInputBorder(
              borderRadius: BorderRadius.all(Radius.circular(12))),
        ),
      );
    }

    return AppScope(
      store: store,
      account: account,
      child: MaterialApp(
        title: 'متعلقاتي',
        debugShowCheckedModeBanner: false,
        locale: const Locale('ar'),
        supportedLocales: const [Locale('ar')],
        localizationsDelegates: [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
        ],
        theme: theme(Brightness.light),
        darkTheme: theme(Brightness.dark),
        home: const RootGate(),
      ),
    );
  }
}

/// بيقرر يعرض شاشة الدخول ولا الشاشة الرئيسية.
class RootGate extends StatelessWidget {
  const RootGate({super.key});

  @override
  Widget build(BuildContext context) {
    final account = AppScope.of(context).account;
    return ListenableBuilder(
      listenable: account,
      builder: (context, _) {
        if (!account.initialized) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        if (account.isSignedIn || account.loginSkipped) {
          return const HomeScreen();
        }
        return const LoginScreen();
      },
    );
  }
}
