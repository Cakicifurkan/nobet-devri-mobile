// P-7.6 – E-14 Kararlar (FR-37, FR-60 – FR-63)
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../core/di.dart';
import '../../core/theme.dart';
import '../../domain/models/enums.dart';
import '../../domain/models/handover.dart';
import '../../domain/models/handover_item.dart';
import '../../domain/models/incident.dart';
import '../../domain/models/records.dart';
import '../../domain/policies/access_policy.dart';
import '../../domain/policies/escalation_policy.dart';
import '../../domain/repositories/handover_repository.dart';
import '../../domain/repositories/incident_repository.dart';
import '../../domain/validation/limits.dart' as limits;
import '../handover/handover_cubit.dart';
import '../handover/item_card.dart';
import '../session/session_cubit.dart';
import '../shared/actions.dart';
import '../shared/app_page.dart';
import '../shared/labels.dart';
import '../shared/load_cubit.dart';
import '../shared/views.dart';

class DecisionsScreen extends StatelessWidget {
  const DecisionsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final me = context.me;
    final teamId = me.isAdmin ? null : me.teamId;
    return BlocProvider(
      create: (_) => StreamCubit<List<Escalation>>(
          () => getIt<EscalationRepository>().watchOpen(teamId: teamId)),
      child: AppPage(
        title: 'Kararlar',
        body: LoadView<StreamCubit<List<Escalation>>, List<Escalation>>(
          isEmpty: (l) => l.isEmpty,
          empty: const MessageView(
            icon: Icons.gavel_outlined,
            title: 'Bekleyen karar yok',
            body: 'Bir kalem reddedildiğinde ya da karar istendiğinde '
                'burada görünür.',
          ),
          builder: (context, list) => PageList(children: [
            const Muted('Önce en önemlisi, sonra en uzun bekleyen.'),
            const SizedBox(height: Gap.m),
            for (final e in list) _EscalationCard(e, key: ValueKey(e.id)),
          ]),
        ),
      ),
    );
  }
}

class _EscalationCard extends StatelessWidget {
  const _EscalationCard(this.escalation, {super.key});

  final Escalation escalation;

  @override
  Widget build(BuildContext context) {
    final e = escalation;
    final me = context.me;
    final names = context.directory;
    final rejection = e.kind == EscalationKind.handoverRejection;
    final severity =
        Severity.values.firstWhere((s) => s.rank == e.severityRank);
    final canDecide = EscalationPolicy.canDecide(me, e);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Tags([
                SeverityTag(severity),
                Tag(rejection ? 'Reddedilen kalem' : 'Karar isteği'),
                if (me.isAdmin) Tag(names.teamName(e.teamId)),
              ]),
              const SizedBox(height: Gap.s),
              if (!rejection) _IncidentTitle(e.incidentId),
              Text('${names.nameOf(e.openedBy)}: ${e.reason}'),
              Muted(Dates.ago(e.openedAt, DateTime.now())),
              const SizedBox(height: Gap.s),
              Wrap(spacing: Gap.s, runSpacing: Gap.s, children: [
                if (!rejection && canDecide)
                  FilledButton(
                    onPressed: () => askReason(
                      context,
                      title: 'Karar ver',
                      label: 'Kararın ve nedeni',
                      submitLabel: 'Kararı kaydet',
                      success: 'Karar iletildi.',
                      onSubmit: (text) =>
                          getIt<EscalationRepository>().decide(me, e, text),
                    ),
                    child: const Text('Karar ver'),
                  ),
                if (!rejection && e.openedBy == me.uid)
                  ActionButton(
                    label: 'Geri çek',
                    kind: ButtonKind.outlined,
                    success: 'Karar isteği geri çekildi.',
                    onPressed: () =>
                        getIt<EscalationRepository>().withdraw(me, e),
                  ),
                TextButton(
                    onPressed: () =>
                        context.push(Screens.incident(e.incidentId)),
                    child: const Text('Olayı aç')),
              ]),
              if (rejection) _RejectedItem(e),
            ],
          ),
        ),
      ],
    );
  }
}

class _IncidentTitle extends StatelessWidget {
  const _IncidentTitle(this.incidentId);

  final String incidentId;

  @override
  Widget build(BuildContext context) => BlocProvider(
        create: (_) => StreamCubit<Incident?>(
            () => getIt<IncidentRepository>().watchIncident(incidentId)),
        child: BlocBuilder<StreamCubit<Incident?>, LoadState<Incident?>>(
          builder: (context, state) => Text(
              state.valueOrNull?.title ?? '...',
              style: context.text.titleMedium),
        ),
      );
}

/// Reddedilen kalemin içeriği ve üç karar (IK-10).
class _RejectedItem extends StatelessWidget {
  const _RejectedItem(this.escalation);

  final Escalation escalation;

  @override
  Widget build(BuildContext context) {
    final itemId = escalation.handoverItemId!;
    // Kalem kimliği "{devir}_{olay}" biçimindedir.
    final handoverId = itemId.split('_').first;
    return BlocProvider(
      create: (_) => HandoverCubit(getIt<HandoverRepository>(), handoverId),
      child: BlocBuilder<HandoverCubit, LoadState<HandoverView?>>(
        builder: (context, state) {
          if (state is LoadFailed<HandoverView?>) return Muted(state.message);
          final view = state.valueOrNull;
          final item =
              view?.items.where((i) => i.id == itemId).firstOrNull;
          if (view == null || item == null) return const SizedBox(height: 60);
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: Gap.s),
              ItemCard(item, compact: true),
              _DecisionButtons(view.handover, item),
            ],
          );
        },
      ),
    );
  }
}

class _DecisionButtons extends StatelessWidget {
  const _DecisionButtons(this.handover, this.item);

  final Handover handover;
  final HandoverItem item;

  @override
  Widget build(BuildContext context) {
    final me = context.me;
    if (!me.isAdmin && !me.isSenior) {
      return const Muted('Kararı kıdemli analist ya da yönetici verir.');
    }
    // IK-12: taraf olan karar veremez; nedeni yazılır.
    final party = {handover.fromUserId, handover.toUserId, item.rejectedBy};
    if (party.contains(me.uid)) {
      return const Muted('Bu devrin tarafısın. Kararı başka bir kıdemli '
          'analist ya da yönetici vermeli.');
    }
    final incoming = context.directory.nameOf(handover.toUserId);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(spacing: Gap.s, runSpacing: Gap.s, children: [
          OutlinedButton(
              onPressed: () => _decide(context,
                  HandoverDecision.assignToIncoming, 'Olay $incoming üzerine geçer.'),
              child: const Text('Gelene ata')),
          if (me.isSenior)
            OutlinedButton(
                onPressed: () => _decide(context, HandoverDecision.takeOver,
                    'Olayın sorumlusu sen olursun.'),
                child: const Text('Üstüme al')),
          if (item.correctionCount == 0)
            OutlinedButton(
                onPressed: () => _decide(context, HandoverDecision.sendBack,
                    'Giden nöbetçi kalemi düzeltip yeniden gönderir. '
                    'Bu yalnızca bir kez yapılabilir.'),
                child: const Text('Düzeltmeye gönder')),
        ]),
        // SD-08
        if (item.correctionCount > 0)
          const Padding(
            padding: EdgeInsets.only(top: Gap.s),
            child: Muted('Bu kalem bir kez düzeltmeye gönderildi; '
                'artık kesin karar gerekiyor.'),
          ),
        // SD-07
        if (me.isAdmin)
          const Padding(
            padding: EdgeInsets.only(top: Gap.s),
            child: Muted('Yönetici olay üstlenemez.'),
          ),
      ],
    );
  }

  Future<void> _decide(
      BuildContext context, HandoverDecision decision, String intro) async {
    final me = context.me;
    final reason = TextEditingController();
    await showFormSheet(
      context,
      title: decision.label,
      intro: intro,
      submitLabel: 'Kararı kaydet',
      success: 'Karar kaydedildi.',
      fields: (context, setState) => AppTextField(
          controller: reason,
          label: 'Gerekçe',
          range: limits.Limits.reason,
          lines: 4),
      onSubmit: () => getIt<HandoverRepository>()
          .decide(me, item, decision, reason.text),
    );
  }
}
