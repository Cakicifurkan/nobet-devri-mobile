// P-6.7 – Veri katmanı ile ekranların buluştuğu tek yer
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:get_it/get_it.dart';

import '../data/auth_repository_impl.dart';
import '../data/directory_repository_impl.dart';
import '../data/escalation_playbook_repository_impl.dart';
import '../data/evidence_repository_impl.dart';
import '../data/handover_repository_impl.dart';
import '../data/incident_repository_impl.dart';
import '../data/record_repository_impl.dart';
import '../data/shift_repository_impl.dart';
import '../data/store.dart';
import '../domain/repositories/account_repository.dart';
import '../domain/repositories/handover_repository.dart';
import '../domain/repositories/incident_repository.dart';
import '../domain/repositories/record_repository.dart';
import '../domain/repositories/shift_repository.dart';

final getIt = GetIt.instance;

void registerRepositories(FirebaseAuth auth, FirebaseFirestore db) {
  final store = Store(db);
  getIt
    ..registerSingleton<AuthRepository>(FirebaseAuthRepository(auth, store))
    ..registerSingleton<DirectoryRepository>(
        FirestoreDirectoryRepository(store))
    ..registerSingleton<ShiftRepository>(FirestoreShiftRepository(store))
    ..registerSingleton<HandoverRepository>(FirestoreHandoverRepository(store))
    ..registerSingleton<IncidentRepository>(FirestoreIncidentRepository(store))
    ..registerSingleton<EvidenceRepository>(FirestoreEvidenceRepository(store))
    ..registerSingleton<EscalationRepository>(
        FirestoreEscalationRepository(store))
    ..registerSingleton<PlaybookRepository>(FirestorePlaybookRepository(store))
    ..registerSingleton<NotificationRepository>(
        FirestoreNotificationRepository(store))
    ..registerSingleton<ReportRepository>(FirestoreReportRepository(store));
}
