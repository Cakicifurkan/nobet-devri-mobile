// P-7.8 – Uygulamanın kendisi, emülatöre bağlı. Ekran denemelerinde kullanılır.
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/widgets.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:nobet_devri/app.dart';
import 'package:nobet_devri/core/di.dart';

Future<void> main() async {
  final binding = WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('tr');
  await Firebase.initializeApp(
    options: const FirebaseOptions(
      apiKey: 'demo',
      appId: '1:1:web:1',
      messagingSenderId: '1',
      projectId: 'demo-nobet',
      authDomain: 'localhost',
    ),
  );
  await FirebaseAuth.instance.useAuthEmulator('127.0.0.1', 9099);
  FirebaseFirestore.instance.useFirestoreEmulator('127.0.0.1', 8080);
  registerRepositories(FirebaseAuth.instance, FirebaseFirestore.instance);
  runApp(const NobetDevriApp());
  // Deneme betiği ekrandaki yazıları ve düğmeleri erişilebilirlik ağacından okur.
  binding.ensureSemantics();
}
