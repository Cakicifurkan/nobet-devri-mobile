// P-7.5
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../core/di.dart';
import '../../domain/models/shift.dart';
import '../../domain/policies/access_policy.dart';
import '../../domain/repositories/shift_repository.dart';
import '../session/session_cubit.dart';
import '../shared/load_cubit.dart';

/// Yalnızca yürürlükteki nöbetçiye görünür (IK-03). Başkası formu boşuna
/// doldurup sonunda ret almasın.
class NewIncidentButton extends StatelessWidget {
  const NewIncidentButton({super.key});

  @override
  Widget build(BuildContext context) {
    final me = context.me;
    return BlocProvider(
      create: (_) => StreamCubit<Shift?>(
          () => getIt<ShiftRepository>().watchCurrent(me.teamId!)),
      child: BlocBuilder<StreamCubit<Shift?>, LoadState<Shift?>>(
        builder: (context, state) => state.valueOrNull?.ownerId == me.uid
            ? FloatingActionButton.extended(
                onPressed: () => context.push(Screens.newIncident),
                icon: const Icon(Icons.add),
                label: const Text('Olay aç'),
              )
            : const SizedBox.shrink(),
      ),
    );
  }
}
