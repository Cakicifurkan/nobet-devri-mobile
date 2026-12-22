// P-7.6 – Olaya bağlı alt ekranların ortak yükleyicisi
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/di.dart';
import '../../domain/models/incident.dart';
import '../../domain/repositories/incident_repository.dart';
import 'app_page.dart';
import 'load_cubit.dart';
import 'views.dart';

class IncidentPage extends StatelessWidget {
  const IncidentPage({
    super.key,
    required this.id,
    required this.title,
    required this.builder,
    this.floating,
  });

  final String id;
  final String title;
  final Widget Function(BuildContext context, Incident incident) builder;
  final Widget? Function(BuildContext context, Incident incident)? floating;

  @override
  Widget build(BuildContext context) => BlocProvider(
        create: (_) => StreamCubit<Incident?>(
            () => getIt<IncidentRepository>().watchIncident(id)),
        child: BlocBuilder<StreamCubit<Incident?>, LoadState<Incident?>>(
          builder: (context, state) {
            final incident = state.valueOrNull;
            return AppPage(
              title: title,
              floating:
                  incident == null ? null : floating?.call(context, incident),
              body: LoadView<StreamCubit<Incident?>, Incident?>(
                isEmpty: (i) => i == null,
                empty: const MessageView(
                    icon: Icons.report_gmailerrorred,
                    title: 'Olay bulunamadı'),
                builder: (context, value) => builder(context, value!),
              ),
            );
          },
        ),
      );
}
