import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

const String kFirebaseApiKey = 'AIzaSyAcwQtvhJB_LbS1Inzkaoh9IzV_vPC9YgE';
const String kFirebaseProjectId = 'non-hisob-f5f7a';

void main() {
  runApp(const NonHisobApp());
}

class NonHisobApp extends StatelessWidget {
  const NonHisobApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'НОН ҲИСОБ',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF256852)),
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFFF3F5F1),
      ),
      home: const Scaffold(
        body: Center(child: Text('НОН ҲИСОБ')),
      ),
    );
  }
}

