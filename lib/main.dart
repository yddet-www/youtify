import 'package:youtify/utils/daily_quota_manager.dart';
import 'package:youtify/views/home.dart';
import 'package:flutter/material.dart';

void main() async {
  // Fixes the singleton initialization, not really sure why it needs this but its there now
  WidgetsFlutterBinding.ensureInitialized();
  await DailyQuotaManager().init();

  runApp(const YouTify());
}

class YouTify extends StatelessWidget {
  const YouTify({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: "YouTify",
      home: const Home(),
      theme: ThemeData(
        appBarTheme: const AppBarTheme(
          toolbarHeight: 80,
          backgroundColor: Color.fromARGB(255, 166, 58, 80),
          foregroundColor: Colors.white,
        ),
        iconTheme: IconThemeData(
          color: Colors.white, // Color of icons like back button, menu icon
          size: 24.0,
        ),
      ),
    );
  }
}
