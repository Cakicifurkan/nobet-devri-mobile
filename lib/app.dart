// P-7.2 – Uygulamanın kökü
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:go_router/go_router.dart';

import 'core/di.dart';
import 'core/router.dart';
import 'core/theme.dart';
import 'domain/models/enums.dart';
import 'domain/repositories/account_repository.dart';
import 'domain/repositories/record_repository.dart';
import 'presentation/session/session_cubit.dart';
import 'presentation/session/status_cubits.dart';
import 'presentation/shared/labels.dart';

class NobetDevriApp extends StatefulWidget {
  const NobetDevriApp({super.key});

  @override
  State<NobetDevriApp> createState() => _NobetDevriAppState();
}

class _NobetDevriAppState extends State<NobetDevriApp> {
  final _session = SessionCubit(getIt<AuthRepository>());
  late final GoRouter _router = createRouter(_session);

  @override
  void dispose() {
    _router.dispose();
    _session.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MultiBlocProvider(
        providers: [
          BlocProvider.value(value: _session),
          BlocProvider(
              create: (_) =>
                  DirectoryCubit(getIt<DirectoryRepository>(), _session)),
          BlocProvider(create: (_) => OnlineCubit(getIt<AuthRepository>())),
          BlocProvider(
              create: (_) => NotificationsCubit(
                  getIt<NotificationRepository>(), _session)),
        ],
        child: BlocBuilder<SessionCubit, Session>(
          buildWhen: (a, b) => b is SignedIn || b is SignedOut,
          builder: (context, session) => MaterialApp.router(
            title: 'NöbetDevri',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light(),
            darkTheme: AppTheme.dark(),
            themeMode: (session is SignedIn
                    ? session.user.theme
                    : ThemePreference.system)
                .mode,
            locale: const Locale('tr'),
            supportedLocales: const [Locale('tr')],
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            routerConfig: _router,
          ),
        ),
      );
}
