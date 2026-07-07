import 'package:flutter/material.dart';

import 'recorder_screen.dart';

void main() {
  // Flutter エンジンとネイティブ側のバインディングを確実に初期化する。
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const SctLightRecApp());
}

class SctLightRecApp extends StatelessWidget {
  const SctLightRecApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'sct-light-rec',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: Colors.black,
      ),
      home: const RecorderScreen(),
    );
  }
}
