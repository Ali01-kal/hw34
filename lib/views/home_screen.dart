import 'package:flutter/material.dart';
import 'package:mvc_project_datagroup/controller/auth_controller.dart';

class HomeScreen extends StatelessWidget {
  final AuthController controller;
  const HomeScreen({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.blue,
        title: const Text('Home'),
        centerTitle: true,
        actions: [
          AnimatedBuilder(
            animation: controller,
            builder: (context, _) => IconButton(
              onPressed: controller.isLoading ? null : controller.logout,
              icon: const Icon(Icons.logout),
            ),
          ),
        ],
      ),
      body: Center(
        child: Text("HomeScreen"),
      ),
    );
  }
}