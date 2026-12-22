// P-7.3 – E-04 Panel
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../core/di.dart';
import '../../core/theme.dart';
import '../../domain/models/enums.dart';
import '../../domain/models/records.dart';
import '../../domain/models/shift.dart';
import '../../domain/models/team.dart';
import '../../domain/policies/access_policy.dart';
import '../../domain/policies/next_task.dart';
import '../../domain/repositories/handover_repository.dart';
import '../../domain/repositories/incident_repository.dart';
import '../../domain/repositories/shift_repository.dart';
import '../incidents/incident_card.dart';
import '../session/session_cubit.dart';
import '../shared/actions.dart';
import '../shared/app_page.dart';
import '../shared/labels.dart';
import '../shared/load_cubit.dart';
import '../shared/views.dart';
import 'dashboard_cubit.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final me = context.me;
    return AppPage(
      title: 'Panel',
      floating: me.standsWatch
          ? FloatingActionButton.extended(
              onPressed: () => context.push(Screens.newIncident),
              icon: const Icon(Icons.add),
              label: const Text('Olay aç'),
            )
          : null,
      body: me.standsWatch
          ? BlocProvider(
              create: (_) => DashboardCubit(
                  me,
                  getIt<ShiftRepository>(),
                  getIt<HandoverRepository>(),
                  getIt<IncidentRepository>(),
                  getIt<EscalationRepository>()),
              child: const _WatchBoard(),
            )
          : const _TeamsBoard(),
    );
  }
}

class _WatchBoard extends StatelessWidget {
  const _WatchBoard();

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<DashboardCubit, DashboardState>(builder: (context, state) {
        if (state.error != null) {
          return MessageView(
            icon: Icons.cloud_off_outlined,
            title: state.error!,
            actionLabel: 'Yeniden dene',
            onAction: context.read<DashboardCubit>().retry,
          );
        }
        if (!state.ready) return const SkeletonList();
        final me = context.me;
        final directory = context.directory;
        final stranded = state.strandedFor(
            me, (uid) => directory.people[uid]?.isSenior ?? false);
        return PageList(children: [
          _TaskCard(state),
          CurrentShiftCard(shift: state.current),
          if (state.next != null && state.next!.id != state.current?.id)
            Padding(
              padding: const EdgeInsets.only(bottom: Gap.s),
              child: Muted('Sonraki: ${state.next!.name}, '
                  '${directory.nameOf(state.next!.ownerId)}, '
                  '${Dates.range(state.next!.startsAt, state.next!.endsAt)}'),
            ),
          if (stranded.isNotEmpty) ...[
            const SectionTitle('Nöbette olmayan kişide açık olay var'),
            const Muted('Bu olayları kendi üstüne al ya da yürürlükteki '
                'nöbetçiye ata.'),
            const SizedBox(height: Gap.m),
            for (final i in stranded) IncidentCard(i),
          ],
          const SectionTitle('Üstündeki açık olaylar'),
          if (state.mine.isEmpty) const Muted('Üstünde açık olay yok.'),
          for (final i in state.mine) IncidentCard(i),
          const SizedBox(height: Gap.s),
          Wrap(spacing: Gap.s, children: [
            TextButton.icon(
                onPressed: () => context.push(Screens.shifts),
                icon: const Icon(Icons.schedule),
                label: const Text('Vardiyalar')),
            TextButton.icon(
                onPressed: () => context.push(Screens.playbooks),
                icon: const Icon(Icons.checklist),
                label: const Text('Playbooklar')),
            if (me.isSenior)
              TextButton.icon(
                  onPressed: () => context.push(Screens.reports),
                  icon: const Icon(Icons.bar_chart),
                  label: const Text('Raporlar')),
          ]),
        ]);
      });
}

/// Panelin en üstünde tek iş durur: kullanıcının şimdi yapması gereken.
class _TaskCard extends StatelessWidget {
  const _TaskCard(this.state);

  final DashboardState state;

  @override
  Widget build(BuildContext context) {
    final me = context.me;
    final names = context.directory;
    final h = state.handover;
    final waiting = h?.pendingItemIds.length ?? 0;

    void open(String route) => context.push(route);
    final (String title, String body, Widget? action) =
        switch (state.taskFor(me)) {
      NextTask.receiveHandover => (
          '$waiting kalem seni bekliyor',
          '${names.nameOf(h!.fromUserId)} vardiyayı sana devrediyor. '
              'Kabul etmediğin olayın sorumluluğu sana geçmez.',
          FilledButton(
              onPressed: () => open(Screens.receiveHandover(h.id)),
              child: const Text('Devri incele'))
        ),
      NextTask.finishReceiving => (
          'Vardiyayı devralabilirsin',
          'Bütün kalemler sonuçlandı.',
          FilledButton(
              onPressed: () => open(Screens.receiveHandover(h!.id)),
              child: const Text('Vardiyayı devral'))
        ),
      NextTask.waitForDraft => (
          'Sana bir devir hazırlanıyor',
          '${names.nameOf(h!.fromUserId)} henüz göndermedi. '
              'Taslağı şimdiden okuyabilirsin.',
          OutlinedButton(
              onPressed: () => open(Screens.receiveHandover(h.id)),
              child: const Text('Taslağa bak'))
        ),
      NextTask.prepareHandover => (
          'Devri tamamla ve gönder',
          '${state.draftItems} kalem hazırlanıyor.',
          FilledButton(
              onPressed: () => open(Screens.prepareHandover(h!.id)),
              child: const Text('Devri hazırla'))
        ),
      NextTask.fixItems => (
          '${state.draftItems} kalem senden bilgi bekliyor',
          'Bu kalemler gönderilmeden vardiyan kapanmaz.',
          FilledButton(
              onPressed: () => open(Screens.prepareHandover(h!.id)),
              child: const Text('Kalemleri tamamla'))
        ),
      NextTask.waitForAnswers => (
          'Devir ${names.nameOf(h!.toUserId)} tarafında',
          waiting == 0
              ? 'Bütün kalemler sonuçlandı, vardiyayı devralması bekleniyor.'
              : '$waiting kalem yanıt bekliyor. Gönderileli '
                  '${Dates.duration(DateTime.now().difference(h.submittedAt ?? DateTime.now()))} oldu.',
          OutlinedButton(
              onPressed: () => open(Screens.prepareHandover(h.id)),
              child: const Text('Durumu gör'))
        ),
      NextTask.decide => (
          '${state.escalations.length} karar seni bekliyor',
          'En önemlisi ${Dates.duration(DateTime.now().difference(state.escalations.first.openedAt))} '
              'önce açıldı.',
          FilledButton(
              onPressed: () => context.go(Screens.decisions),
              child: const Text('Kararlara git'))
        ),
      NextTask.startFirstShift => (
          'Vardiyanı başlat',
          'Ekibin yürürlükte vardiyası yok. ${state.next!.name} vardiyası senin.',
          ActionButton(
            label: 'Vardiyayı başlat',
            success: 'Vardiya başladı.',
            onPressed: () =>
                getIt<ShiftRepository>().startFirst(me, state.next!),
          )
        ),
      NextTask.startHandover => (
          'Nöbet sende',
          state.next == null
              ? 'Sonraki vardiya henüz planlanmamış.'
              : 'Bitince ${names.nameOf(state.next!.ownerId)} devralacak.',
          ActionButton(
            label: 'Devri başlat',
            onPressed: () async {
              final id = await getIt<HandoverRepository>().start(me);
              if (context.mounted) open(Screens.prepareHandover(id));
            },
          )
        ),
      NextTask.none => (
          'Şu an senden beklenen bir iş yok',
          state.current == null
              ? 'Ekibin yürürlükte vardiyası yok.'
              : 'Nöbet ${names.nameOf(state.current!.ownerId)} üzerinde.',
          null
        ),
    };

    return Padding(
      padding: const EdgeInsets.only(bottom: Gap.m),
      child: Card(
        color: action == null
            ? null
            : context.scheme.primaryContainer,
        child: Padding(
          padding: const EdgeInsets.all(Gap.l),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: context.text.titleLarge),
              const SizedBox(height: Gap.xs),
              Text(body),
              if (action != null) ...[
                const SizedBox(height: Gap.l),
                action,
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// FR-23: yürürlükteki vardiya, nöbetçisi ve kalan süre.
class CurrentShiftCard extends StatefulWidget {
  const CurrentShiftCard({super.key, required this.shift, this.teamName});

  final Shift? shift;
  final String? teamName;

  @override
  State<CurrentShiftCard> createState() => _CurrentShiftCardState();
}

class _CurrentShiftCardState extends State<CurrentShiftCard> {
  late final Timer _tick;

  @override
  void initState() {
    super.initState();
    _tick = Timer.periodic(
        const Duration(seconds: 30), (_) => setState(() {}));
  }

  @override
  void dispose() {
    _tick.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final shift = widget.shift;
    if (shift == null) {
      return AppCard(
          child: Text(widget.teamName == null
              ? 'Yürürlükte vardiya yok.'
              : '${widget.teamName}: yürürlükte vardiya yok.'));
    }
    final now = DateTime.now();
    final left = shift.endsAt.difference(now);
    final total = shift.endsAt.difference(shift.startsAt).inMinutes;
    final late = left.isNegative;
    return AppCard(
      onTap: () => context.push(Screens.shift(shift.id)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Tags([
            if (widget.teamName != null) Tag(widget.teamName!),
            Tag(shift.status.label),
          ]),
          const SizedBox(height: Gap.s),
          Text(context.directory.nameOf(shift.ownerId),
              style: context.text.titleMedium),
          Muted('${shift.name}, ${Dates.range(shift.startsAt, shift.endsAt)}'),
          const SizedBox(height: Gap.m),
          // SD-09: süre dolsa da sorumluluk düşmez.
          Text(
            late
                ? 'Süresi ${Dates.duration(left)} geçti'
                : '${Dates.duration(left)} kaldı',
            style: late
                ? TextStyle(
                    color: context.colors.high, fontWeight: FontWeight.w600)
                : null,
          ),
          const SizedBox(height: Gap.s),
          LinearProgressIndicator(
            value: late || total <= 0
                ? 1
                : (1 - left.inMinutes / total).clamp(0.0, 1.0),
            color: late ? context.colors.high : null,
            borderRadius: BorderRadius.circular(4),
          ),
        ],
      ),
    );
  }
}

/// Yönetici ve denetçi: bütün ekiplerin durumu.
class _TeamsBoard extends StatelessWidget {
  const _TeamsBoard();

  @override
  Widget build(BuildContext context) {
    final me = context.me;
    final directory = context.directory;
    final teams = directory.teams.where((t) => !t.archived).toList();
    final waiting = directory.people.values
        .where((p) => p.status == UserStatus.pendingApproval)
        .length;
    return PageList(children: [
      if (me.isAdmin && teams.isEmpty)
        MessageView(
          icon: Icons.groups_outlined,
          title: 'Önce bir ekip oluştur',
          body: 'Sonra başvuruları onaylayıp vardiyaları planlayabilirsin.',
          actionLabel: 'Yönetime git',
          onAction: () => context.go(Screens.management),
        ),
      if (me.isAdmin && waiting > 0)
        AppCard(
          onTap: () => context.go(Screens.management),
          child: Row(children: [
            const Icon(Icons.how_to_reg_outlined),
            const SizedBox(width: Gap.m),
            Expanded(
                child: Text('$waiting başvuru onay bekliyor',
                    style: context.text.titleMedium)),
            const Icon(Icons.chevron_right),
          ]),
        ),
      if (me.isAdmin) const _PendingDecisions(),
      if (teams.isNotEmpty) const SectionTitle('Ekipler'),
      for (final team in teams) _TeamStatus(team, key: ValueKey(team.id)),
      Wrap(spacing: Gap.s, children: [
        TextButton.icon(
            onPressed: () => context.push(Screens.incidents),
            icon: const Icon(Icons.report_gmailerrorred),
            label: const Text('Olaylar')),
        TextButton.icon(
            onPressed: () => context.push(Screens.handovers),
            icon: const Icon(Icons.swap_horiz),
            label: const Text('Devirler')),
        TextButton.icon(
            onPressed: () => context.push(Screens.playbooks),
            icon: const Icon(Icons.checklist),
            label: const Text('Playbooklar')),
        TextButton.icon(
            onPressed: () => context.push(Screens.shifts),
            icon: const Icon(Icons.schedule),
            label: const Text('Vardiyalar')),
        TextButton.icon(
            onPressed: () => context.push(Screens.reports),
            icon: const Icon(Icons.bar_chart),
            label: const Text('Raporlar')),
      ]),
    ]);
  }
}

class _PendingDecisions extends StatelessWidget {
  const _PendingDecisions();

  @override
  Widget build(BuildContext context) => BlocProvider(
        create: (_) => StreamCubit<List<Escalation>>(
            () => getIt<EscalationRepository>().watchOpen()),
        child: BlocBuilder<StreamCubit<List<Escalation>>,
            LoadState<List<Escalation>>>(builder: (context, state) {
          final count = state.valueOrNull?.length ?? 0;
          if (count == 0) return const SizedBox.shrink();
          return AppCard(
            onTap: () => context.go(Screens.decisions),
            child: Row(children: [
              const Icon(Icons.gavel_outlined),
              const SizedBox(width: Gap.m),
              Expanded(
                  child: Text('$count karar bekliyor',
                      style: context.text.titleMedium)),
              const Icon(Icons.chevron_right),
            ]),
          );
        }),
      );
}

class _TeamStatus extends StatelessWidget {
  const _TeamStatus(this.team, {super.key});

  final Team team;

  @override
  Widget build(BuildContext context) => BlocProvider(
        create: (_) => StreamCubit<Shift?>(
            () => getIt<ShiftRepository>().watchCurrent(team.id)),
        child: BlocBuilder<StreamCubit<Shift?>, LoadState<Shift?>>(
          builder: (context, state) => switch (state) {
            Loaded<Shift?>(:final value) =>
              CurrentShiftCard(shift: value, teamName: team.name),
            LoadFailed<Shift?>(:final message) => Muted(message),
            Loading<Shift?>() => const SizedBox(height: 76),
          },
        ),
      );
}
