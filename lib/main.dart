import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:work_orders1/auth/auth_gate.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: 'https://grgvtjwpoarbuhfztjfr.supabase.co',
    anonKey:
        'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImdyZ3Z0andwb2FyYnVoZnp0amZyIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NDQwOTMzMjIsImV4cCI6MjA1OTY2OTMyMn0.g8q-rNq8de0Tsv0CsMzsfcAShMgF5e65WxRPEa0F7IY',
  );

  runApp(const MainApp());
}

final supabase = Supabase.instance.client;

class MainApp extends StatelessWidget {
  const MainApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: AuthGate(),
    );
  }
}
