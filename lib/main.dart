import 'package:flutter/material.dart';
import 'modules/camera/camera_screen.dart';

void main() {
  runApp(const TailorAIMeasureApp());
}

///
/// TailorAI Measure App
/// Developed by SK Developers
/// Author: Mian Salman (Senior AI & DevOps Engineer)
///
class TailorAIMeasureApp extends StatelessWidget {
  const TailorAIMeasureApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'TailorAI Measure - SK Developers',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark(),
      home: const CameraScreen(),
    );
  }
}