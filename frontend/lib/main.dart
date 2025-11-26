import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'screens/login_screen.dart';
import 'screens/group_list_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Check for token
  const storage = FlutterSecureStorage();
  await storage.deleteAll(); 
  print("Storage Cleared!");
  String? token = await storage.read(key: 'token');

  runApp(ProviderScope(child: MyApp(startScreen: token != null ? const GroupListScreen() : const LoginScreen())));
}

class MyApp extends StatelessWidget {
  final Widget startScreen;
  const MyApp({super.key, required this.startScreen});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Expense Splitter',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
        useMaterial3: true,
      ),
      home: startScreen,
    );
  }
}