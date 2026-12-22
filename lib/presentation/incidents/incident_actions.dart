// P-7.5 – Olay üzerindeki işlemler; yalnızca yapılabilecek olanlar görünür
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/di.dart';
import '../../core/theme.dart';
import '../../domain/models/enums.dart';
import '../../domain/models/incident.dart';
import '../../domain/models/shift.dart';
import '../../domain/policies/incident_policy.dart';
import '../../domain/repositories/incident_repository.dart';
import '../../domain/repositories/shift_repository.dart';
import '../../domain/validation/limits.dart' as limits;
import '../session/session_cubit.dart';
import '../shared/actions.dart';
import '../shared/labels.dart';

class IncidentActions extends StatelessWidget {
  const IncidentActions(this.incident, {super.key});

  final Incident incident;

  IncidentRepository get _repository => getIt<IncidentRepository>();

  @override
  Widget build(BuildContext context) {
    final me = context.me;
    final open = incident.status.isOpen;
    final isOwner = open && incident.ownerId == me.uid;
    final isSenior = me.isSenior && me.teamId == incident.teamId;
    final resolved = incident.status == IncidentStatus.resolved;
    final mayClose = resolved && (isSenior || me.isAdmin);
    // IK-18: düğme gizlenmez, neden kapalı olduğu yazılır.
    final fourEyes =
        incident.severity == Severity.critical && incident.ownerId == me.uid;

    return Wrap(spacing: Gap.s, runSpacing: Gap.s, children: [
      if (isOwner)
        for (final next in IncidentPolicy.transitions[incident.status]!)
          ActionButton(
            label: next == IncidentStatus.investigating && resolved
                ? 'İncelemeye geri al'
                : next.action,
            kind: ButtonKind.outlined,
            onPressed: () => _repository.changeStatus(me, incident.id, next),
          ),
      if (mayClose && !fourEyes)
        FilledButton(
            onPressed: () => _close(context), child: const Text('Olayı kapat')),
      if (mayClose && fourEyes)
        const Text('Kritik olayı kendi sorumlusu kapatamaz. '
            'Başka bir yetkili kapatmalı.'),
      if (isOwner && incident.severity != Severity.critical ||
          open && isSenior && incident.severity != Severity.low)
        OutlinedButton(
            onPressed: () => _severity(context, isOwner, isSenior),
            child: const Text('Önemi değiştir')),
      if (isOwner)
        OutlinedButton(
          onPressed: () => askReason(
            context,
            title: 'Karar iste',
            intro: 'Kıdemli analistlere bildirim gider. Olay sende kalır.',
            label: 'Hangi konuda karara ihtiyacın var?',
            submitLabel: 'Gönder',
            success: 'Eskalasyon açıldı.',
            onSubmit: (reason) =>
                getIt<EscalationRepository>().open(me, incident.id, reason),
          ),
          child: const Text('Karar iste'),
        ),
      if (open && isSenior && incident.activeItemId == null)
        OutlinedButton(
            onPressed: () => _assign(context), child: const Text('Olayı ata')),
      if (!open && isSenior)
        OutlinedButton(
          onPressed: () => askReason(
            context,
            title: 'Olayı yeniden aç',
            intro: 'Olayın sorumlusu sen olursun.',
            submitLabel: 'Yeniden aç',
            success: 'Olay yeniden açıldı.',
            onSubmit: (reason) =>
                _repository.reopen(me, incident.id, reason),
          ),
          child: const Text('Yeniden aç'),
        ),
    ]);
  }

  Future<void> _severity(
      BuildContext context, bool isOwner, bool isSenior) async {
    final me = context.me;
    // IK-19: yükseltme sorumluya, düşürme kıdemli analiste aittir.
    final options = [
      for (final s in Severity.values)
        if (s.rank > incident.severity.rank && isOwner ||
            s.rank < incident.severity.rank && isSenior)
          s,
    ];
    var selected = options.length == 1 ? options.first : null;
    final reason = TextEditingController();
    await showFormSheet(
      context,
      title: 'Önemi değiştir',
      intro: 'Şu an: ${incident.severity.label}',
      submitLabel: 'Değiştir',
      success: 'Önem değişti.',
      fields: (context, setState) => Column(children: [
        ChoiceField<Severity>(
          label: 'Yeni önem',
          values: options,
          labelOf: (s) => s.label,
          value: selected,
          error: 'Yeni önemi seç.',
          onChanged: (v) => selected = v,
        ),
        AppTextField(
            controller: reason,
            label: 'Gerekçe',
            range: limits.Limits.reason,
            lines: 3),
      ]),
      onSubmit: () => _repository.changeSeverity(
          me, incident.id, selected!, reason.text),
    );
  }

  Future<void> _close(BuildContext context) async {
    final me = context.me;
    IncidentOutcome? outcome;
    Incident? original;
    final cause = TextEditingController();
    final lessons = TextEditingController();
    final candidates = <Incident>[];
    await showFormSheet(
      context,
      title: 'Olayı kapat',
      intro: 'Kök neden ve ders, aynı olay tekrar yaşanırsa ilk bakılacak '
          'yerdir.',
      submitLabel: 'Olayı kapat',
      success: 'Olay kapatıldı.',
      fields: (context, setState) => Column(children: [
        ChoiceField<IncidentOutcome>(
          label: 'Sonuç',
          values: IncidentOutcome.values,
          labelOf: (o) => o.label,
          value: outcome,
          error: 'Olayın sonucunu seç.',
          onChanged: (v) async {
            setState(() => outcome = v);
            if (v == IncidentOutcome.duplicate && candidates.isEmpty) {
              final list = await _repository
                  .watchIncidents(IncidentFilter(teamId: incident.teamId),
                      limit: 40)
                  .first;
              if (!context.mounted) return;
              setState(() => candidates.addAll(list.where((c) =>
                  IncidentPolicy.canBeOriginal(
                      of: incident, candidate: c))));
            }
          },
        ),
        if (outcome == IncidentOutcome.duplicate)
          ChoiceField<Incident>(
            key: ValueKey(candidates.length),
            label: 'Asıl olay',
            values: candidates,
            labelOf: (i) => '${i.code} ${i.title}',
            value: original,
            error: 'Asıl olayı seç. Tekrar olarak kapatılmış bir olay '
                'seçilemez.',
            onChanged: (v) => original = v,
          ),
        AppTextField(
            controller: cause,
            label: 'Kök neden',
            range: limits.Limits.rootCause,
            lines: 3),
        AppTextField(
            controller: lessons,
            label: 'Çıkarılan ders',
            range: limits.Limits.lessons,
            lines: 3),
      ]),
      onSubmit: () => _repository.close(me, incident.id,
          outcome: outcome!,
          rootCause: cause.text,
          lessons: lessons.text,
          duplicateOfId: outcome == IncidentOutcome.duplicate
              ? original!.id
              : null),
    );
  }

  /// IK-20
  Future<void> _assign(BuildContext context) async {
    final me = context.me;
    final directory = context.read<DirectoryCubit>().state;
    final Shift? duty;
    try {
      duty = await getIt<ShiftRepository>()
          .watchCurrent(incident.teamId)
          .first
          .timeout(const Duration(seconds: 10));
    } catch (_) {
      if (context.mounted) {
        showMessage(context, 'Nöbetçi bilgisi alınamadı. Yeniden dene.');
      }
      return;
    }
    if (!context.mounted) return;
    final options = {
      if (incident.ownerId != me.uid) me.uid,
      if (duty != null &&
          duty.status == ShiftStatus.active &&
          duty.ownerId != incident.ownerId)
        duty.ownerId,
    }.toList();
    if (options.isEmpty) {
      showMessage(context, 'Olay zaten yürürlükteki nöbetçide.');
      return;
    }
    String? selected = options.length == 1 ? options.first : null;
    final reason = TextEditingController();
    await showFormSheet(
      context,
      title: 'Olayı ata',
      intro: 'Olay yalnızca sana ya da yürürlükteki nöbetçiye geçebilir.',
      submitLabel: 'Ata',
      success: 'Olayın sorumlusu değişti.',
      fields: (context, setState) => Column(children: [
        ChoiceField<String>(
          label: 'Yeni sorumlu',
          values: options,
          labelOf: (uid) => uid == me.uid
              ? '${directory.nameOf(uid)} (sen)'
              : '${directory.nameOf(uid)} (nöbetçi)',
          value: selected,
          error: 'Yeni sorumluyu seç.',
          onChanged: (v) => selected = v,
        ),
        AppTextField(
            controller: reason,
            label: 'Gerekçe',
            range: limits.Limits.reason,
            lines: 3),
      ]),
      onSubmit: () =>
          _repository.assign(me, incident.id, selected!, reason.text),
    );
  }
}
