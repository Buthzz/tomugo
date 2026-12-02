import 'package:flutter/material.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'data/datasources/local/auth_local_datasource.dart';
import 'presentation/pages/splash/splash_page.dart';
import 'presentation/widgets/cart_feedback_snackbar.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  AuthLocalDataSource().enable();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  final Widget? home;

  const MyApp({super.key, this.home});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'TOMUGO - Belanja Dekat dari Rumah',
      theme: AppTheme.lightTheme,
      scaffoldMessengerKey: CartFeedbackSnackBar.messengerKey,
      navigatorObservers: [SnackBarRouteDismissObserver()],
      home: home ?? const SplashPage(),
      onGenerateRoute: AppRouter.generateRoute,
    );
  }
}
