// P-7.6 – E-15 Playbook listesi, E-16 Playbook çalıştırma
import 'package:flutter/material.dart' hide StepState;
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/di.dart';
import '../../core/theme.dart';
import '../../domain/models/enums.dart';
import '../../domain/models/incident.dart';
import '../../domain/models/playbook.dart';
import '../../domain/policies/playbook_policy.dart';
import '../../domain/repositories/incident_repository.dart';
import '../../domain/validation/limits.dart' as limits;
import '../session/session_cubit.dart';
import '../shared/actions.dart';
import '../shared/app_page.dart';
import '../shared/incident_page.dart';
import '../shared/labels.dart';
import '../shared/load_cubit.dart';
import '../shared/views.dart';

typedef _PlaybooksCubit = StreamCubit<List<Playbook>>;

class PlaybookListScreen extends StatelessWidget {
  const PlaybookListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final canManage = PlaybookPolicy.canManage(context.me);
    return BlocProvider(
      create: (_) => _PlaybooksCubit(
          () => getIt<PlaybookRepository>().watchPlaybooks()),
      child: AppPage(
        title: 'Playbooklar',
        floating: canManage
            ? FloatingActionButton.extended(
                onPressed: () => _edit(context),
                icon: const Icon(Icons.add),
                label: const Text('Playbook ekle'))
            : null,
        body: LoadView<_PlaybooksCubit, List<Playbook>>(
          isEmpty: (l) => l.isEmpty,
          empty: MessageView(
            icon: Icons.checklist,
            title: 'Henüz playbook yok',
            body: 'Playbook, belli bir olay türünde izlenecek adımların '
                'listesidir. ${canManage ? 'İlkini sen ekleyebilirsin.' : 'Kıdemli analist ekler.'}',
          ),
          builder: (context, list) {
            final active = list.where((p) => !p.archived);
            final archived = list.where((p) => p.archived);
            return PageList(children: [
              for (final p in active) _PlaybookCard(p, canManage),
              if (archived.isNotEmpty) const SectionTitle('Arşiv'),
              for (final p in archived) _PlaybookCard(p, canManage),
            ]);
          },
        ),
      ),
    );
  }
}

class _PlaybookCard extends StatelessWidget {
  const _PlaybookCard(this.playbook, this.canManage);

  final Playbook playbook;
  final bool canManage;

  @override
  Widget build(BuildContext context) {
    final me = context.me;
    final repository = getIt<PlaybookRepository>();
    return Padding(
      padding: const EdgeInsets.only(bottom: Gap.m),
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: ExpansionTile(
          shape: const Border(),
          title: Text(playbook.name),
          subtitle: Text('${playbook.steps.length} adım, '
              '${playbook.runCount} kez çalıştırıldı'),
          childrenPadding: const EdgeInsets.fromLTRB(Gap.l, 0, Gap.l, Gap.l),
          expandedCrossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (playbook.description.isNotEmpty) Muted(playbook.description),
            for (final (i, step) in playbook.steps.indexed)
              Padding(
                padding: const EdgeInsets.only(top: Gap.s),
                child: Text('${i + 1}. $step'),
              ),
            if (canManage) ...[
              const SizedBox(height: Gap.m),
              Wrap(spacing: Gap.s, children: [
                OutlinedButton(
                    onPressed: () => _edit(context, playbook),
                    child: const Text('Düzenle')),
                ActionButton(
                  label: playbook.archived ? 'Arşivden çıkar' : 'Arşivle',
                  kind: ButtonKind.text,
                  onPressed: () => repository.setArchived(
                      me, playbook, !playbook.archived),
                ),
                if (me.isAdmin && playbook.runCount == 0)
                  ActionButton(
                    label: 'Sil',
                    kind: ButtonKind.text,
                    onPressed: () async {
                      final yes = await confirm(context,
                          title: 'Playbook silinsin mi?',
                          body: '"${playbook.name}" hiç çalıştırılmamış. '
                              'Silinirse geri getirilemez.',
                          yes: 'Sil');
                      if (yes) await repository.delete(me, playbook);
                    },
                  ),
              ]),
            ],
          ],
        ),
      ),
    );
  }
}

/// Adımlar satır satır yazılır: her satır bir adımdır.
Future<void> _edit(BuildContext context, [Playbook? existing]) async {
  final me = context.me;
  final name = TextEditingController(text: existing?.name);
  final description = TextEditingController(text: existing?.description);
  final steps = TextEditingController(text: existing?.steps.join('\n'));
  List<String> lines() => [
        for (final l in steps.text.split('\n'))
          if (l.trim().isNotEmpty) l.trim(),
      ];
  await showFormSheet(
    context,
    title: existing == null ? 'Playbook ekle' : 'Playbooku düzenle',
    intro: existing != null && existing.runCount > 0
        ? 'Değişiklik yalnızca yeni çalıştırmalara yansır; eskiler olduğu '
            'gibi kalır.'
        : null,
    submitLabel: 'Kaydet',
    success: 'Playbook kaydedildi.',
    fields: (context, setState) => Column(children: [
      AppTextField(
          controller: name,
          label: 'Ad',
          helper: 'Örnek: Oltalama e-postası',
          range: limits.Limits.playbookName),
      AppTextField(
          controller: description,
          label: 'Ne zaman kullanılır? (isteğe bağlı)',
          range: const limits.TextRange(
              0, 1000, 'Açıklama 1000 karakteri geçemez.'),
          lines: 2),
      AppTextField(
        controller: steps,
        label: 'Adımlar',
        helper: 'Her satıra bir adım yaz.',
        validator: (_) {
          final list = lines();
          if (list.isEmpty || list.length > limits.Limits.maxPlaybookSteps) {
            return 'Playbook en az 1, en çok 30 adım içermeli.';
          }
          return list.every(limits.Limits.playbookStep.accepts)
              ? null
              : limits.Limits.playbookStep.message;
        },
        lines: 8,
      ),
    ]),
    onSubmit: () => getIt<PlaybookRepository>().save(
        me,
        Playbook(
            id: existing?.id ?? '',
            name: name.text,
            description: description.text,
            steps: lines(),
            archived: existing?.archived ?? false)),
  );
}

class PlaybookRunsScreen extends StatelessWidget {
  const PlaybookRunsScreen(this.incidentId, {super.key});

  final String incidentId;

  @override
  Widget build(BuildContext context) => IncidentPage(
        id: incidentId,
        title: 'Playbook',
        floating: (context, incident) =>
            incident.status.isOpen && incident.ownerId == context.me.uid
                ? FloatingActionButton.extended(
                    onPressed: () => _start(context, incident),
                    icon: const Icon(Icons.play_arrow),
                    label: const Text('Playbook başlat'))
                : null,
        builder: (context, incident) => BlocProvider(
          create: (_) => StreamCubit<List<PlaybookRun>>(
              () => getIt<PlaybookRepository>().watchRuns(incident)),
          child: LoadView<StreamCubit<List<PlaybookRun>>, List<PlaybookRun>>(
            isEmpty: (l) => l.isEmpty,
            empty: const MessageView(
              icon: Icons.checklist,
              title: 'Bu olayda playbook çalıştırılmadı',
              body: 'Olayın sorumlusu, olay türüne uygun bir playbook '
                  'başlatabilir.',
            ),
            builder: (context, runs) => PageList(children: [
              for (final run in runs)
                _RunCard(run, incident, key: ValueKey(run.id)),
            ]),
          ),
        ),
      );

  Future<void> _start(BuildContext context, Incident incident) async {
    final me = context.me;
    List<Playbook> list = const [];
    final ok = await attempt(context, () async {
      list = (await getIt<PlaybookRepository>()
              .watchPlaybooks()
              .first
              .timeout(const Duration(seconds: 10)))
          .where((p) => !p.archived)
          .toList();
    });
    if (!ok || !context.mounted) return;
    if (list.isEmpty) {
      showMessage(context, 'Önce bir playbook eklenmeli.');
      return;
    }
    Playbook? selected = list.length == 1 ? list.first : null;
    await showFormSheet(
      context,
      title: 'Playbook başlat',
      intro: 'Adımlar olaya kopyalanır; şablon sonradan değişse de bu '
          'çalıştırma değişmez.',
      submitLabel: 'Başlat',
      fields: (context, setState) => ChoiceField<Playbook>(
          label: 'Playbook',
          values: list,
          labelOf: (p) => '${p.name} (${p.steps.length} adım)',
          value: selected,
          error: 'Playbook seç.',
          onChanged: (v) => selected = v),
      onSubmit: () =>
          getIt<PlaybookRepository>().start(me, incident.id, selected!),
    );
  }
}

class _RunCard extends StatelessWidget {
  const _RunCard(this.run, this.incident, {super.key});

  final PlaybookRun run;
  final Incident incident;

  @override
  Widget build(BuildContext context) {
    final me = context.me;
    final names = context.directory;
    final repository = getIt<PlaybookRepository>();
    final canAct = run.status == RunStatus.running &&
        incident.status.isOpen &&
        incident.ownerId == me.uid;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Tag(run.status.label),
          const SizedBox(height: Gap.s),
          Text(run.playbookName, style: context.text.titleMedium),
          Muted('${run.finishedSteps} / ${run.steps.length} adım, '
              'başlangıç ${Dates.full(run.startedAt)}'),
          if (run.abortReason != null)
            Labeled('İptal gerekçesi', run.abortReason!),
          const SizedBox(height: Gap.s),
          LinearProgressIndicator(
            value: run.finishedSteps / run.steps.length,
            semanticsLabel: 'Tamamlanan adımlar',
            borderRadius: BorderRadius.circular(4),
          ),
          const SizedBox(height: Gap.s),
          for (final (i, step) in run.steps.indexed)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: Gap.s),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    switch (step.state) {
                      StepState.todo => Icons.radio_button_unchecked,
                      StepState.done => Icons.check_circle_outline,
                      StepState.skipped => Icons.redo,
                    },
                    size: 20,
                    semanticLabel: switch (step.state) {
                      StepState.todo => 'Yapılmadı',
                      StepState.done => 'Yapıldı',
                      StepState.skipped => 'Atlandı',
                    },
                  ),
                  const SizedBox(width: Gap.m),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('${i + 1}. ${step.text}'),
                        if (step.by != null)
                          Muted('${names.nameOf(step.by)}, '
                              '${Dates.full(step.at)}'),
                        if (step.note.isNotEmpty)
                          Muted('Atlandı: ${step.note}'),
                        if (canAct && step.state == StepState.todo)
                          Wrap(spacing: Gap.s, children: [
                            ActionButton(
                              label: 'Yapıldı',
                              kind: ButtonKind.outlined,
                              onPressed: () =>
                                  repository.finishStep(me, run, i),
                            ),
                            TextButton(
                              onPressed: () => askReason(
                                context,
                                title: 'Adımı atla',
                                intro: step.text,
                                submitLabel: 'Atla',
                                onSubmit: (reason) => repository.finishStep(
                                    me, run, i,
                                    skipReason: reason),
                              ),
                              child: const Text('Atla'),
                            ),
                          ]),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          if (canAct)
            TextButton(
              onPressed: () => askReason(
                context,
                title: 'Çalıştırmayı iptal et',
                submitLabel: 'İptal et',
                success: 'Çalıştırma iptal edildi.',
                onSubmit: (reason) => repository.abort(me, run, reason),
              ),
              child: const Text('Çalıştırmayı iptal et'),
            ),
        ],
      ),
    );
  }
}
