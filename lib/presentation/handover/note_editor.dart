// P-7.4 – Canlı devir notu ve kalem notu aynı formla yazılır (FR-25, FR-29)
import 'package:flutter/material.dart';

import '../../core/di.dart';
import '../../domain/models/enums.dart';
import '../../domain/models/handover_note.dart';
import '../../domain/repositories/incident_repository.dart';
import '../../domain/validation/limits.dart' as limits;
import '../session/session_cubit.dart';
import '../shared/actions.dart';
import '../shared/views.dart';

Future<bool> editNote(
  BuildContext context, {
  required String incidentId,
  required String title,
  required Severity severity,
  required HandoverNote note,
}) {
  final me = context.me;
  final summary = TextEditingController(text: note.summary);
  final next = TextEditingController(text: note.nextStep);
  final risk = TextEditingController(text: note.riskAndCondition);
  return showFormSheet(
    context,
    title: 'Devir notu',
    intro: title,
    submitLabel: 'Notu kaydet',
    success: 'Not kaydedildi.',
    fields: (context, setState) => Column(children: [
      AppTextField(
          controller: summary,
          label: 'Durum özeti',
          helper: 'Şu ana kadar ne biliyoruz?',
          range: limits.Limits.summary,
          lines: 3),
      AppTextField(
          controller: next,
          label: 'Sıradaki adım',
          helper: 'Sonraki kişi ilk ne yapmalı?',
          range: limits.Limits.nextStep,
          lines: 2),
      AppTextField(
        controller: risk,
        label: severity.needsReadBack
            ? 'Beklenen risk ve koşul'
            : 'Beklenen risk ve koşul (isteğe bağlı)',
        helper: 'Ne olursa ne yapılmalı? '
            'Örnek: Deneme 100 olursa hesabı kilitle.',
        range: limits.Limits.riskAndCondition,
        validator: (v) => !severity.needsReadBack && (v ?? '').trim().isEmpty
            ? null
            : limits.Limits.riskAndCondition.check(v),
        lines: 2,
      ),
    ]),
    onSubmit: () => getIt<IncidentRepository>().saveNote(
      me,
      incidentId,
      HandoverNote(
          summary: summary.text,
          nextStep: next.text,
          riskAndCondition: risk.text),
    ),
  );
}

class NoteView extends StatelessWidget {
  const NoteView(this.note, {super.key});

  final HandoverNote note;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Labeled('Durum özeti', note.summary),
          Labeled('Sıradaki adım', note.nextStep),
          if (note.riskAndCondition.isNotEmpty)
            Labeled('Beklenen risk ve koşul', note.riskAndCondition),
        ],
      );
}
