import 'package:flutter/material.dart';
import 'Views/login_screen.dart';
import 'Views/register_screen.dart';
import 'Views/notes_list_screen.dart';
import 'Views/create_note_screen.dart';
import 'services/api_service.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'SQLite/local_db.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  if (!kIsWeb) {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  }

  await LocalDB.initDB();

  final apiService = ApiService();
  final isLoggedIn = await apiService.hasToken();

  runApp(MyApp(isLoggedIn: isLoggedIn));
}

class MyApp extends StatelessWidget {
  final bool isLoggedIn;

  const MyApp({super.key, required this.isLoggedIn});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Notas App',
      theme: ThemeData(
        primarySwatch: Colors.lightBlue,
      ),
      debugShowCheckedModeBanner: false,
      initialRoute: isLoggedIn ? "/notes" : "/login",
      routes: {
        "/login": (context) => const LoginScreen(),
        "/register": (context) => const RegisterScreen(),
        "/notes": (context) => const NotesListScreen(),
        "/create_note": (context) => const CreateNoteScreen(),
      },
    );
  }
}
