// Giriş noktası. Firebase ayarı android/app/google-services.json dosyasından gelir.
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/widgets.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'app.dart';
import 'core/di.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('tr');
  await Firebase.initializeApp();
  registerRepositories(FirebaseAuth.instance, FirebaseFirestore.instance);
  runApp(const NobetDevriApp());
}
