import 'dart:async';

import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_scope.dart';
import 'screens/home_shell.dart';
import 'screens/login_screen.dart';
import 'services/account_service.dart';
import 'services/items_store.dart';
import 'theme.dart';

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

  @override
  Widget build(BuildContext context) {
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
        theme: buildTheme(Brightness.light),
        darkTheme: buildTheme(Brightness.dark),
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
        if (!account.initialized) return const _Splash();
        if (account.isSignedIn || account.loginSkipped) {
          return const HomeShell();
        }
        return const LoginScreen();
      },
    );
  }
}

class _Splash extends StatelessWidget {
  const _Splash();

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: colors.headerGradient,
            begin: Alignment.topRight,
            end: Alignment.bottomLeft,
          ),
        ),
        alignment: Alignment.center,
        child: const Icon(Icons.backpack_rounded, size: 72, color: Colors.white),
      ),
    );
  }
}
