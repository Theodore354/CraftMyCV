import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'screens/craft_ios_shell.dart';
import 'widgets/craft_brand.dart';
import 'widgets/craft_launch_reveal.dart';

void main() {
  if (!kDebugMode || !const bool.fromEnvironment('CRAFTMYCV_OFFLINE_PREVIEW')) {
    throw StateError('This entry point is only for the local debug preview.');
  }
  runApp(const CraftMyCVPreviewApp());
}

class CraftMyCVPreviewApp extends StatelessWidget {
  const CraftMyCVPreviewApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'CraftMyCV Offline Preview',
      theme: craftLightTheme,
      darkTheme: craftTheme,
      themeMode: ThemeMode.system,
      home: const CraftIosShell(),
      debugShowCheckedModeBanner: false,
      builder: (context, child) => Banner(
        message: 'OFFLINE PREVIEW',
        location: BannerLocation.topEnd,
        child: CraftLaunchReveal(
          child: child ?? const SizedBox.shrink(),
          firstFrameReady:
              WidgetsBinding.instance.waitUntilFirstFrameRasterized,
        ),
      ),
    );
  }
}
