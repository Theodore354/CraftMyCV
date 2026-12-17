import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cv_helper_app/screens/login_screen.dart';
import 'package:cv_helper_app/screens/main_screen.dart';
import 'package:cv_helper_app/firebase_options.dart';
import 'package:cv_helper_app/cv_storage.dart';
import 'package:cv_helper_app/widgets/craft_brand.dart';
import 'widgets/craft_launch_reveal.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS) {
      // Apple platforms read the Firebase configuration from the app bundle.
      await Firebase.initializeApp();
    } else {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
    }
  } on FirebaseException catch (error) {
    debugPrint('Firebase startup failed: ${error.code}');
    runApp(const CvHelperApp(accountServiceAvailable: false));
    return;
  }

  // Load cached CV drafts (for anonymous or last user)
  await CvStorage.load();

  runApp(const CvHelperApp());
}

class CvHelperApp extends StatelessWidget {
  const CvHelperApp({super.key, this.accountServiceAvailable = true});

  final bool accountServiceAvailable;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'CraftMyCV',
      debugShowCheckedModeBanner: false,

      theme: craftLightTheme,
      darkTheme: craftTheme,
      themeMode: ThemeMode.system,
      builder: (_, child) => CraftLaunchReveal(
        child: child ?? const SizedBox.shrink(),
        firstFrameReady: WidgetsBinding.instance.waitUntilFirstFrameRasterized,
      ),

      home: accountServiceAvailable
          ? const AuthWrapper()
          : const LoginScreen(accountServiceAvailable: false),
    );
  }
}

class AuthWrapper extends StatelessWidget {
  const AuthWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        // Still loading user state
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        // Auth error fallback
        if (snapshot.hasError) {
          return const LoginScreen(accountServiceAvailable: false);
        }

        // Logged in → show main app
        if (snapshot.hasData && snapshot.data != null) {
          final user = snapshot.data!;
          // Load per-user drafts
          CvStorage.load(uid: user.uid);
          return const MainScreen();
        }

        // Signed out: drop only the in-memory account view, not guest drafts.
        return const LoginScreen();
      },
    );
  }
}
