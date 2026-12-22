// P-7.4 – E-07 Devir hazırlama, E-08 Devir teslim alma
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../core/di.dart';
import '../../core/theme.dart';
import '../../domain/models/enums.dart';
import '../../domain/models/handover.dart';
import '../../domain/models/handover_item.dart';
import '../../domain/policies/access_policy.dart';
import '../../domain/repositories/handover_repository.dart';
import '../../domain/validation/limits.dart' as limits;
import '../session/session_cubit.dart';
import '../shared/actions.dart';
import '../shared/app_page.dart';
import '../shared/load_cubit.dart';
import '../shared/views.dart';
import 'handover_cubit.dart';
import 'item_card.dart';
import 'note_editor.dart';

/// İki ekranın ortak kabuğu: devri yükler, bulunamazsa ya da hata olursa söyler.
class _HandoverPage extends StatelessWidget {
  const _HandoverPage(
      {required this.id, required this.title, required this.builder});

  final String id;
  final String title;
  final Widget Function(BuildContext context, HandoverView view) builder;

  @override
  Widget build(BuildContext context) => BlocProvider(
        create: (_) => HandoverCubit(getIt<HandoverRepository>(), id),
        child: BlocBuilder<HandoverCubit, LoadState<HandoverView?>>(
          builder: (context, state) => switch (state) {
            Loaded<HandoverView?>(:final value?) => builder(context, value),
            LoadFailed<HandoverView?>(:final message) => AppPage(
                title: title,
                body: MessageView(
                  icon: Icons.cloud_off_outlined,
                  title: message,
                  actionLabel: 'Yeniden dene',
                  onAction: context.read<HandoverCubit>().retry,
                ),
              ),
            Loading<HandoverView?>() =>
              AppPage(title: title, body: const SkeletonList()),
            Loaded<HandoverView?>() => AppPage(
                title: title,
                body: const MessageView(
                    icon: Icons.swap_horiz, title: 'Devir bulunamadı'),
              ),
          },
        ),
      );
}

class _Heading extends StatelessWidget {
  const _Heading(this.handover, this.progress);

  final Handover handover;

  /// Boşsa ilerleme alt çubukta yazıyordur.
  final String? progress;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: Gap.s, bottom: Gap.l),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Muted('${context.directory.nameOf(handover.fromUserId)} → '
                '${context.directory.nameOf(handover.toUserId)}'),
            if (progress != null) ...[
              const SizedBox(height: Gap.xs),
              Semantics(
                liveRegion: true,
                child: Text(progress!, style: context.text.headlineSmall),
              ),
            ],
          ],
        ),
      );
}

class PrepareHandoverScreen extends StatefulWidget {
  const PrepareHandoverScreen(this.id, {super.key});

  final String id;

  @override
  State<PrepareHandoverScreen> createState() => _PrepareHandoverScreenState();
}

class _PrepareHandoverScreenState extends State<PrepareHandoverScreen> {
  final _note = TextEditingController();
  final _keys = <String, GlobalKey>{};
  bool _noteLoaded = false;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  void _showMissing(HandoverItem item) {
    final target = _keys[item.id]?.currentContext;
    if (target != null) {
      Scrollable.ensureVisible(target,
          duration: const Duration(milliseconds: 250), alignment: 0.1);
    }
  }

  @override
  Widget build(BuildContext context) => _HandoverPage(
        id: widget.id,
        title: 'Devir hazırlama',
        builder: (context, view) {
          final me = context.me;
          final h = view.handover;
          final repository = getIt<HandoverRepository>();
          final mine = h.fromUserId == me.uid;
          final draft = h.status == HandoverStatus.draft && mine;
          if (!_noteLoaded) {
            _note.text = h.generalNote;
            _noteLoaded = true;
          }
          final total = view.items.length;
          final ready = total - view.incomplete.length;
          final progress = switch (h.status) {
            HandoverStatus.draft => total == 0
                ? 'Devredilecek açık olay yok'
                : 'Hazır: $ready / $total kalem',
            HandoverStatus.submitted => view.open.isEmpty
                ? 'Bütün kalemler sonuçlandı'
                : '${view.open.length} kalem sonuçlanmadı',
            HandoverStatus.completed => 'Devir tamamlandı',
            HandoverStatus.cancelled => 'Devir iptal edildi',
          };

          return AppPage(
            title: 'Devir hazırlama',
            bottom: draft
                ? Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(progress, textAlign: TextAlign.center),
                      const SizedBox(height: Gap.s),
                      ActionButton(
                        label: 'Devri gönder',
                        success: 'Devir gönderildi. '
                            '${context.directory.nameOf(h.toUserId)} '
                            'haberdar edildi.',
                        onPressed: () async {
                          if (view.incomplete.isNotEmpty) {
                            _showMissing(view.incomplete.first);
                          }
                          await repository.submit(me, h.id, _note.text);
                        },
                      ),
                    ],
                  )
                : null,
            body: PageList(children: [
              _Heading(h, draft ? null : progress),
              if (mine && h.status == HandoverStatus.submitted)
                const Padding(
                  padding: EdgeInsets.only(bottom: Gap.l),
                  child: Muted('Sonuçlanmayan kalemlerin sorumluluğu sende.'),
                ),
              for (final item in view.open)
                ItemCard(
                  item,
                  key: _keys.putIfAbsent(item.id, GlobalKey.new),
                  footer: _footer(context, item, mine),
                ),
              if (view.finished.isNotEmpty) ...[
                const SectionTitle('Sonuçlananlar'),
                for (final item in view.finished) ItemCard(item, compact: true),
              ],
              const SectionTitle('Genel vardiya notu'),
              if (draft)
                AppTextField(
                  controller: _note,
                  label: 'Olay dışı bilgiler (isteğe bağlı)',
                  helper: 'Örnek: Yedekleme 04.00\'te bitti.',
                  range: limits.Limits.generalNote,
                  lines: 3,
                )
              else
                Text(h.generalNote.isEmpty ? '—' : h.generalNote),
              if (draft)
                Wrap(spacing: Gap.s, children: [
                  ActionButton(
                    label: 'Notu kaydet',
                    kind: ButtonKind.outlined,
                    success: 'Genel not kaydedildi.',
                    onPressed: () =>
                        repository.saveGeneralNote(me, h.id, _note.text),
                  ),
                  ActionButton(
                    label: 'Devri iptal et',
                    kind: ButtonKind.text,
                    onPressed: () async {
                      final yes = await confirm(context,
                          title: 'Devir iptal edilsin mi?',
                          body: 'Vardiya sende kalır. Yazdığın olay notları '
                              'silinmez.',
                          yes: 'Devri iptal et');
                      if (!yes) return;
                      await repository.cancel(me, h.id);
                      if (context.mounted) context.go(Screens.dashboard);
                    },
                  ),
                ]),
            ]),
          );
        },
      );

  Widget? _footer(BuildContext context, HandoverItem item, bool mine) {
    if (!mine || item.status != HandoverItemStatus.draft) return null;
    final me = context.me;
    final submitted =
        (context.read<HandoverCubit>().state.valueOrNull)?.handover.status ==
            HandoverStatus.submitted;
    return Wrap(spacing: Gap.s, runSpacing: Gap.s, children: [
      OutlinedButton(
        onPressed: () => editNote(context,
            incidentId: item.incidentId,
            title: item.incidentTitle,
            severity: item.severity,
            note: item.note),
        child: Text(item.isComplete ? 'Notu düzenle' : 'Eksikleri tamamla'),
      ),
      if (submitted)
        ActionButton(
          label: 'Kalemi gönder',
          success: 'Kalem gönderildi.',
          onPressed: () => getIt<HandoverRepository>().submitItem(me, item),
        ),
    ]);
  }
}

class ReceiveHandoverScreen extends StatefulWidget {
  const ReceiveHandoverScreen(this.id, {super.key});

  final String id;

  @override
  State<ReceiveHandoverScreen> createState() => _ReceiveHandoverScreenState();
}

class _ReceiveHandoverScreenState extends State<ReceiveHandoverScreen> {
  bool _confirmed = false;

  @override
  Widget build(BuildContext context) => _HandoverPage(
        id: widget.id,
        title: 'Devir teslim alma',
        builder: (context, view) {
          final me = context.me;
          final h = view.handover;
          final mine = h.toUserId == me.uid;
          final submitted = h.status == HandoverStatus.submitted;
          final canFinish = mine && submitted && h.pendingItemIds.isEmpty;
          final empty = h.itemCount == 0;
          final progress = switch (h.status) {
            HandoverStatus.draft => 'Hazırlanıyor, henüz gönderilmedi',
            HandoverStatus.submitted => h.pendingItemIds.isEmpty
                ? (empty
                    ? 'Devredilecek açık olay yok'
                    : 'Bütün kalemler sonuçlandı')
                : '${h.pendingItemIds.length} kalem kaldı',
            HandoverStatus.completed => 'Vardiya devralındı',
            HandoverStatus.cancelled => 'Devir iptal edildi',
          };
          return AppPage(
            title: 'Devir teslim alma',
            bottom: canFinish
                ? ActionButton(
                    label: 'Vardiyayı devral',
                    success: 'Vardiya artık sende. İyi nöbetler.',
                    onPressed: empty && !_confirmed
                        ? null
                        : () => getIt<HandoverRepository>()
                            .complete(me, h.id, confirmEmpty: _confirmed),
                    onDone: () => context.go(Screens.dashboard),
                  )
                : null,
            body: PageList(children: [
              _Heading(h, progress),
              if (h.generalNote.isNotEmpty)
                AppCard(child: Labeled('Genel vardiya notu', h.generalNote)),
              // SD-01
              if (canFinish && empty)
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  value: _confirmed,
                  onChanged: (v) => setState(() => _confirmed = v ?? false),
                  title: const Text('Devredilecek açık olay yok. '
                      'Vardiyayı bu bilgiyle devralıyorum.'),
                ),
              for (final item in view.open)
                ItemCard(
                  item,
                  key: ValueKey(item.id),
                  footer: mine &&
                          submitted &&
                          item.status == HandoverItemStatus.pending
                      ? _Answer(item)
                      : null,
                ),
              if (view.finished.isNotEmpty) ...[
                const SectionTitle('Sonuçlananlar'),
                for (final item in view.finished)
                  ItemCard(item, key: ValueKey(item.id), compact: true),
              ],
            ]),
          );
        },
      );
}

/// IK-07: her kalem ayrı yanıtlanır. "Tümünü kabul et" bilerek yoktur.
class _Answer extends StatefulWidget {
  const _Answer(this.item);

  final HandoverItem item;

  @override
  State<_Answer> createState() => _AnswerState();
}

class _AnswerState extends State<_Answer> {
  final _readBack = TextEditingController();
  final _form = GlobalKey<FormState>();

  @override
  void dispose() {
    _readBack.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final me = context.me;
    final item = widget.item;
    final repository = getIt<HandoverRepository>();
    return Form(
      key: _form,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (item.severity.needsReadBack)
            AppTextField(
              controller: _readBack,
              label: 'Sıradaki adımı kendi cümlenle yaz',
              helper: 'Doğru anladığını böylece ikiniz de görürsünüz.',
              range: limits.Limits.readBack,
              lines: 2,
            ),
          Wrap(spacing: Gap.s, runSpacing: Gap.s, children: [
            ActionButton(
              label: 'Kabul et',
              success: 'Olay artık senin sorumluluğunda.',
              onPressed: () async {
                _form.currentState!.validate();
                await repository.accept(me, item, _readBack.text);
              },
            ),
            OutlinedButton(
              onPressed: () => askReason(
                context,
                title: 'Kalemi reddet',
                intro: 'Sorumluluk giden nöbetçide kalır. Kararı kıdemli '
                    'analist verir.',
                submitLabel: 'Reddet',
                success: 'Kalem reddedildi, karar bekleniyor.',
                onSubmit: (reason) => repository.reject(me, item, reason),
              ),
              child: const Text('Reddet'),
            ),
          ]),
        ],
      ),
    );
  }
}
