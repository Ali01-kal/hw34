import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:mvc_project_datagroup/controller/auth_controller.dart';
import 'package:mvc_project_datagroup/views/splash_screen.dart';

import 'firebase_options.dart';
import 'services/auth_service.dart';


Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  final controller = AuthController(AuthService());

  runApp(MyApp(controller: controller));
}

class MyApp extends StatelessWidget {
  final AuthController controller;
  const MyApp({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: SplashScreen(controller: controller),
    );
  }
}