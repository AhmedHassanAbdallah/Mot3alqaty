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
import 'services/appearance.dart';
import 'services/items_store.dart';
import 'services/photo_store.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('ar');
  final prefs = await SharedPreferences.getInstance();
  final store = ItemsStore(prefs);
  final photos = await PhotoStore.open();
  final account = AccountService(prefs, store, photos);
  final appearance = Appearance(prefs);
  runApp(
    Mot3alqatyApp(
      store: store,
      account: account,
      photos: photos,
      appearance: appearance,
    ),
  );
  unawaited(account.init());
  unawaited(photos.cleanUp(store.usedPhotos));
}

class Mot3alqatyApp extends StatelessWidget {
  const Mot3alqatyApp({
    super.key,
    required this.store,
    required this.account,
    required this.photos,
    required this.appearance,
  });

  final ItemsStore store;
  final AccountService account;
  final PhotoStore photos;
  final Appearance appearance;

  @override
  Widget build(BuildContext context) {
    return AppScope(
      store: store,
      account: account,
      photos: photos,
      appearance: appearance,
      child: ListenableBuilder(
        listenable: appearance,
        builder: (context, _) => MaterialApp(
          title: 'متعلقاتي',
          debugShowCheckedModeBanner: false,
          locale: const Locale('ar'),
          supportedLocales: const [Locale('ar')],
          localizationsDelegates: [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
          ],
          theme: buildTheme(Brightness.light, font: appearance.font.family),
          darkTheme: buildTheme(Brightness.dark, font: appearance.font.family),
          // حجم الكلام: بنحترم إعداد الموبايل بس في حدود، عشان الكلام ما يتقصش.
          builder: (context, child) {
            final mq = MediaQuery.of(context);
            final system = mq.textScaler.scale(1).clamp(0.85, 1.15);
            return MediaQuery(
              data: mq.copyWith(
                textScaler: TextScaler.linear(system * appearance.size.scale),
              ),
              child: child!,
            );
          },
          home: const RootGate(),
        ),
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
        child: const Icon(
          Icons.backpack_rounded,
          size: 72,
          color: Colors.white,
        ),
      ),
    );
  }
}
