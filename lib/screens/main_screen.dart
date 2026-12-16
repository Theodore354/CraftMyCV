import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'craft_ios_shell.dart';

class MainScreen extends StatelessWidget {
  const MainScreen({super.key, this.initialIndex = 0});
  final int initialIndex;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      initialData: FirebaseAuth.instance.currentUser,
      builder: (context, snapshot) {
        final user = snapshot.data;
        if (user == null) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        return CraftIosShell(
          key: ValueKey(user.uid),
          uid: user.uid,
          initialIndex: initialIndex,
        );
      },
    );
  }
}
