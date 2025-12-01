import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'techstore_screen.dart';
import 'greenmarket_screen.dart';
import 'finanplus_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  // Sign in anonymously so Firestore security rules that require auth allow writes.
  try {
    await FirebaseAuth.instance.signInAnonymously();
    } catch (e) {
      // If anonymous sign-in fails, continue — Firestore may still be limited by rules.
      // Consider checking Firebase console security rules if errors persist.
      // For debugging, use debugPrint (better for production logging).
      // ignore: avoid_print
      debugPrint('Firebase anonymous sign-in failed: $e');
    }
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Proyecto HUBITA',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        primarySwatch: Colors.teal,
        inputDecorationTheme: const InputDecorationTheme(
          border: OutlineInputBorder(),
        ),
      ),
      home: const HomePage(),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _paginaSeleccionada = 1;
  final List<Widget> _paginas = const [
    TechStoreScreen(),
    GreenMarketScreen(),
    FinanPlusScreen(),
  ];

  final List<String> _titulos = const [
    'TechStore',
    'GreenMarket',
    'FinanPlus',
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_titulos[_paginaSeleccionada]),
        centerTitle: true,
        backgroundColor: Colors.teal,
      ),
      body: _paginas[_paginaSeleccionada],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _paginaSeleccionada,
        selectedItemColor: Colors.teal,
        unselectedItemColor: Colors.grey,
        onTap: (index) {
          setState(() {
            _paginaSeleccionada = index;
          });
        },
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.computer),
            label: 'TechStore',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.eco),
            label: 'GreenMarket',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.attach_money),
            label: 'FinanPlus',
          ),
        ],
      ),
    );
  }
}
