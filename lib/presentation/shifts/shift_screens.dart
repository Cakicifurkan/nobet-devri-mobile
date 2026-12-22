// P-7.4 – E-05 Vardiya listesi, E-06 Vardiya detayı
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../core/di.dart';
import '../../core/theme.dart';
import '../../domain/models/app_user.dart';
import '../../domain/models/enums.dart';
import '../../domain/models/shift.dart';
import '../../domain/policies/access_policy.dart';
import '../../domain/repositories/handover_repository.dart';
import '../../domain/repositories/shift_repository.dart';
import '../../domain/validation/limits.dart' as limits;
import '../dashboard/dashboard_screen.dart';
import '../session/session_cubit.dart';
import '../shared/actions.dart';
import '../shared/app_page.dart';
import '../shared/filters.dart';
import '../shared/labels.dart';
import '../shared/load_cubit.dart';
import '../shared/views.dart';

class ShiftListScreen extends StatefulWidget {
  const ShiftListScreen({super.key});

  @override
  State<ShiftListScreen> createState() => _ShiftListScreenState();
}

class _ShiftListScreenState extends State<ShiftListScreen> {
  String? _teamId;
  ShiftStatus? _status;
  DateTimeRange? _range;
  late final PagedCubit<Shift> _cubit = PagedCubit(_source());

  Stream<List<Shift>> Function(int) _source() {
    final me = context.me;
    final teamId = me.standsWatch ? me.teamId : _teamId;
    final status = _status;
    return (limit) => getIt<ShiftRepository>()
        .watchShifts(teamId: teamId, status: status, limit: limit);
  }

  void _change(VoidCallback update) {
    setState(update);
    _cubit.changePaged(_source());
  }

  @override
  void dispose() {
    _cubit.close();
    super.dispose();
  }

  bool _inRange(Shift s) {
    final r = _range;
    return r == null ||
        (s.startsAt.isBefore(r.end.add(const Duration(days: 1))) &&
            s.endsAt.isAfter(r.start));
  }

  @override
  Widget build(BuildContext context) {
    final me = context.me;
    final directory = context.directory;
    return AppPage(
      title: 'Vardiyalar',
      floating: me.isAdmin
          ? FloatingActionButton.extended(
              onPressed: () => editShift(context),
              icon: const Icon(Icons.add),
              label: const Text('Vardiya planla'),
            )
          : null,
      body: BlocProvider.value(
        value: _cubit,
        child: Column(
          children: [
            FilterBar(children: [
              if (!me.standsWatch)
                FilterMenu<String>(
                  label: 'Ekip',
                  value: _teamId,
                  options: {for (final t in directory.teams) t.id: t.name},
                  onChanged: (v) => _change(() => _teamId = v),
                ),
              FilterMenu<ShiftStatus>(
                label: 'Durum',
                value: _status,
                options: {for (final s in ShiftStatus.values) s: s.label},
                onChanged: (v) => _change(() => _status = v),
              ),
              FilterChip(
                label: Text(_range == null
                    ? 'Tarih'
                    : '${Dates.day(_range!.start)} – ${Dates.day(_range!.end)}'),
                selected: _range != null,
                onSelected: (_) async {
                  if (_range != null) {
                    setState(() => _range = null);
                    return;
                  }
                  final now = DateTime.now();
                  final picked = await showDateRangePicker(
                    context: context,
                    firstDate: DateTime(now.year - 2),
                    lastDate: DateTime(now.year + 2),
                  );
                  if (picked != null) setState(() => _range = picked);
                },
              ),
            ]),
            Expanded(
              child: LoadView<PagedCubit<Shift>, List<Shift>>(
                isEmpty: (list) => list.where(_inRange).isEmpty,
                empty: MessageView(
                  icon: Icons.event_busy_outlined,
                  title: 'Vardiya bulunamadı',
                  body: me.isAdmin
                      ? 'Süzgeci değiştir ya da yeni bir vardiya planla.'
                      : 'Vardiyaları yöneticin planlar.',
                ),
                builder: (context, list) => PageList(children: [
                  for (final s in list.where(_inRange)) _ShiftCard(s),
                  LoadMore(_cubit),
                ]),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ShiftCard extends StatelessWidget {
  const _ShiftCard(this.shift);

  final Shift shift;

  @override
  Widget build(BuildContext context) => AppCard(
        onTap: () => context.push(Screens.shift(shift.id)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Tags([
              Tag(shift.status.label,
                  color: shift.isCurrent ? context.scheme.primary : null),
              if (!context.me.standsWatch)
                Tag(context.directory.teamName(shift.teamId)),
            ]),
            const SizedBox(height: Gap.s),
            Text('${shift.name}, ${context.directory.nameOf(shift.ownerId)}',
                style: context.text.titleMedium),
            Muted(Dates.range(shift.startsAt, shift.endsAt)),
          ],
        ),
      );
}

/// FR-18, FR-19
Future<void> editShift(BuildContext context, [Shift? existing]) async {
  final me = context.me;
  final directory = context.read<DirectoryCubit>().state;
  final teams = directory.teams.where((t) => !t.archived).toList();
  final name = TextEditingController(text: existing?.name);
  var teamId =
      existing?.teamId ?? (teams.length == 1 ? teams.first.id : null);
  var ownerId = existing?.ownerId;
  final now = DateTime.now();
  var start = existing?.startsAt.toLocal() ??
      DateTime(now.year, now.month, now.day, now.hour + 1);
  var end =
      existing?.endsAt.toLocal() ?? start.add(const Duration(hours: 8));

  await showFormSheet(
    context,
    title: existing == null ? 'Vardiya planla' : 'Vardiyayı düzenle',
    submitLabel: 'Kaydet',
    success: 'Vardiya kaydedildi.',
    fields: (context, setState) => Column(children: [
      AppTextField(
          controller: name,
          label: 'Vardiya adı',
          range: limits.Limits.shiftName,
          helper: 'Örnek: Gece'),
      if (existing == null)
        ChoiceField<String>(
          label: 'Ekip',
          values: [for (final t in teams) t.id],
          labelOf: directory.teamName,
          value: teamId,
          error: 'Ekip seç.',
          onChanged: (v) => setState(() {
            teamId = v;
            ownerId = null;
          }),
        ),
      ChoiceField<String>(
        key: ValueKey(teamId),
        label: 'Nöbetçi',
        values: [for (final p in directory.watchersOf(teamId)) p.uid],
        labelOf: directory.nameOf,
        value: ownerId,
        error: 'Nöbetçi seç.',
        onChanged: (v) => ownerId = v,
      ),
      _DateTimeField(
          label: 'Başlangıç',
          value: start,
          onChanged: (v) => setState(() {
                final length = end.difference(start);
                start = v;
                end = v.add(length);
              })),
      _DateTimeField(
          label: 'Bitiş',
          value: end,
          onChanged: (v) => setState(() => end = v)),
      Align(
        alignment: Alignment.centerLeft,
        child: Muted(end.isAfter(start)
            ? 'Süre: ${Dates.duration(end.difference(start))}'
            : 'Bitiş, başlangıçtan sonra olmalı.'),
      ),
      const SizedBox(height: Gap.l),
    ]),
    onSubmit: () {
      final plan = Shift(
        id: existing?.id ?? '',
        teamId: teamId!,
        name: name.text,
        ownerId: ownerId!,
        startsAt: start,
        endsAt: end,
        status: ShiftStatus.planned,
      );
      final repository = getIt<ShiftRepository>();
      return existing == null
          ? repository.plan(me, plan)
          : repository.edit(me, plan);
    },
  );
}

class _DateTimeField extends StatelessWidget {
  const _DateTimeField(
      {required this.label, required this.value, required this.onChanged});

  final String label;
  final DateTime value;
  final ValueChanged<DateTime> onChanged;

  Future<void> _pick(BuildContext context) async {
    final day = await showDatePicker(
      context: context,
      initialDate: value,
      firstDate: DateTime(value.year - 1),
      lastDate: DateTime(value.year + 2),
    );
    if (day == null || !context.mounted) return;
    final time = await showTimePicker(
        context: context, initialTime: TimeOfDay.fromDateTime(value));
    if (time == null) return;
    onChanged(DateTime(day.year, day.month, day.day, time.hour, time.minute));
  }

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: Gap.l),
        child: InkWell(
          onTap: () => _pick(context),
          borderRadius: BorderRadius.circular(8),
          child: InputDecorator(
            decoration: InputDecoration(
                labelText: label, suffixIcon: const Icon(Icons.edit_calendar)),
            child: Text(Dates.full(value)),
          ),
        ),
      );
}

class ShiftDetailScreen extends StatelessWidget {
  const ShiftDetailScreen(this.id, {super.key});

  final String id;

  @override
  Widget build(BuildContext context) => BlocProvider(
        create: (_) => StreamCubit<Shift?>(
            () => getIt<ShiftRepository>().watchShift(id)),
        child: AppPage(
          title: 'Vardiya',
          body: LoadView<StreamCubit<Shift?>, Shift?>(
            isEmpty: (s) => s == null,
            empty: const MessageView(
                icon: Icons.event_busy_outlined, title: 'Vardiya bulunamadı'),
            builder: (context, shift) => _ShiftDetail(shift!),
          ),
        ),
      );
}

class _ShiftDetail extends StatelessWidget {
  const _ShiftDetail(this.shift);

  final Shift shift;

  @override
  Widget build(BuildContext context) {
    final me = context.me;
    final directory = context.directory;
    final team =
        directory.teams.where((t) => t.id == shift.teamId).firstOrNull;
    final repository = getIt<ShiftRepository>();
    final planned = shift.status == ShiftStatus.planned;
    final incoming = shift.incomingHandoverId;
    final canStart = planned &&
        incoming == null &&
        shift.ownerId == me.uid &&
        team != null &&
        team.currentShiftId == null;

    return PageList(children: [
      if (shift.isCurrent)
        CurrentShiftCard(shift: shift)
      else
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Tag(shift.status.label),
              const SizedBox(height: Gap.s),
              Text(shift.name, style: context.text.titleLarge),
              Labeled('Nöbetçi', directory.nameOf(shift.ownerId)),
              Labeled('Zaman', Dates.range(shift.startsAt, shift.endsAt)),
              Labeled('Süre',
                  Dates.duration(shift.endsAt.difference(shift.startsAt))),
            ],
          ),
        ),
      Muted('Ekip: ${directory.teamName(shift.teamId)}'),
      if (shift.isCurrent)
        Muted('Nöbetçinin üstünde ${shift.openIncidentIds.length} açık olay var.'),
      const SizedBox(height: Gap.l),
      if (incoming != null)
        _LinkedHandover(id: incoming, label: 'Bu vardiyaya yapılan devir'),
      if (shift.handoverId != null)
        _LinkedHandover(
            id: shift.handoverId!, label: 'Bu vardiyadan yapılan devir'),
      if (canStart)
        ActionButton(
          label: 'Vardiyayı başlat',
          success: 'Vardiya başladı.',
          onPressed: () => repository.startFirst(me, shift),
        ),
      if (me.isAdmin && planned && incoming != null)
        ActionButton(
          label: 'Gelen nöbetçiyi değiştir',
          kind: ButtonKind.outlined,
          onPressed: () => _changeIncoming(context, incoming),
        ),
      if (me.isAdmin && planned && incoming == null)
        Wrap(spacing: Gap.s, runSpacing: Gap.s, children: [
          OutlinedButton(
              onPressed: () => editShift(context, shift),
              child: const Text('Düzenle')),
          ActionButton(
            label: 'Vardiyayı sil',
            kind: ButtonKind.text,
            onPressed: () async {
              final yes = await confirm(context,
                  title: 'Vardiya silinsin mi?',
                  body: '${shift.name}, '
                      '${Dates.range(shift.startsAt, shift.endsAt)}. '
                      'Bu işlem geri alınamaz.',
                  yes: 'Sil');
              if (!yes) return;
              await repository.remove(me, shift);
              if (context.mounted) context.pop();
            },
          ),
        ]),
    ]);
  }

  /// SD-04
  Future<void> _changeIncoming(BuildContext context, String handoverId) async {
    final me = context.me;
    final people = context
        .read<DirectoryCubit>()
        .state
        .watchersOf(shift.teamId)
        .where((p) => p.uid != shift.ownerId)
        .toList();
    AppUser? selected;
    final reason = TextEditingController();
    await showFormSheet(
      context,
      title: 'Gelen nöbetçiyi değiştir',
      intro: 'Önceki kişinin kabul ettiği olaylar onda kalır; kıdemli analist '
          'yeni nöbetçiye atayabilir.',
      submitLabel: 'Değiştir',
      success: 'Gelen nöbetçi değişti.',
      fields: (context, setState) => Column(children: [
        ChoiceField<AppUser>(
          label: 'Yeni nöbetçi',
          values: people,
          labelOf: (p) => p.displayName,
          value: selected,
          error: 'Nöbetçi seç.',
          onChanged: (v) => selected = v,
        ),
        AppTextField(
            controller: reason,
            label: 'Gerekçe',
            range: limits.Limits.reason,
            lines: 3),
      ]),
      onSubmit: () => getIt<HandoverRepository>()
          .changeIncoming(me, handoverId, selected!, reason.text),
    );
  }
}

class _LinkedHandover extends StatelessWidget {
  const _LinkedHandover({required this.id, required this.label});

  final String id;
  final String label;

  @override
  Widget build(BuildContext context) => AppCard(
        onTap: () => context.push(Screens.handover(id)),
        child: Row(children: [
          const Icon(Icons.swap_horiz),
          const SizedBox(width: Gap.m),
          Expanded(child: Text(label)),
          const Icon(Icons.chevron_right),
        ]),
      );
}
