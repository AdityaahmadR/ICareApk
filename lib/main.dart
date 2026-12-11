import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'core/theme/app_colors.dart';
import 'routes/app_pages.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'data/services/local_prefs_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  await LocalPrefsService.init();

  // Jika FirebaseAuth masih menyimpan user & SharedPreferences menandai sudah login,
  // langsung masuk ke '/home' tanpa melewati halaman login
  final currentUser = FirebaseAuth.instance.currentUser;
  if (currentUser != null && !LocalPrefsService.isLoggedIn) {
    // Sinkronkan sesi jika user baru pertama kali pakai update ini
    await LocalPrefsService.saveLoginSession(
      uid: currentUser.uid,
      name: currentUser.displayName ??
          (currentUser.email?.split('@').first ?? 'User'),
      email: currentUser.email ?? 'user@gmail.com',
    );
  }

  final String initialRoute =
      (currentUser != null && LocalPrefsService.isLoggedIn)
          ? '/home'
          : '/login';

  runApp(ICareApp(initialRoute: initialRoute));
}

class ICareApp extends StatelessWidget {
  const ICareApp({super.key, required this.initialRoute});

  final String initialRoute;

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      title: 'I Care',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        scaffoldBackgroundColor: AppColors.backgroundCream,
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppColors.primaryGreen,
        ),
        textTheme: GoogleFonts.interTextTheme(),
        useMaterial3: true,
      ),
      initialRoute: initialRoute,
      getPages: AppPages.routes,
    );
  }
}