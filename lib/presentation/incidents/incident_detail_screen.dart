// P-7.5 – E-11 Olay detayı
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../core/di.dart';
import '../../core/theme.dart';
import '../../domain/models/app_user.dart';
import '../../domain/models/enums.dart';
import '../../domain/models/handover_item.dart';
import '../../domain/models/incident.dart';
import '../../domain/policies/access_policy.dart';
import '../../domain/repositories/handover_repository.dart';
import '../../domain/repositories/incident_repository.dart';
import '../../domain/validation/limits.dart' as limits;
import '../handover/item_card.dart';
import '../handover/note_editor.dart';
import '../session/session_cubit.dart';
import '../shared/actions.dart';
import '../shared/app_page.dart';
import '../shared/labels.dart';
import '../shared/load_cubit.dart';
import '../shared/views.dart';
import 'incident_actions.dart';
import 'incident_records.dart';

class IncidentDetailScreen extends StatelessWidget {
  const IncidentDetailScreen(this.id, {super.key});

  final String id;

  @override
  Widget build(BuildContext context) =>
      AppPage(title: 'Olay', body: IncidentDetail(id));
}

class IncidentDetail extends StatelessWidget {
  const IncidentDetail(this.id, {super.key});

  final String id;

  @override
  Widget build(BuildContext context) => BlocProvider(
        create: (_) => StreamCubit<Incident?>(
            () => getIt<IncidentRepository>().watchIncident(id)),
        child: LoadView<StreamCubit<Incident?>, Incident?>(
          isEmpty: (i) => i == null,
          empty: const MessageView(
              icon: Icons.report_gmailerrorred, title: 'Olay bulunamadı'),
          builder: (context, incident) => _Body(incident!),
        ),
      );
}

class _Body extends StatelessWidget {
  const _Body(this.incident);

  final Incident incident;

  @override
  Widget build(BuildContext context) {
    final me = context.me;
    final names = context.directory;
    final isOwner = incident.ownerId == me.uid && incident.status.isOpen;
    final now = DateTime.now();
    return PageList(children: [
      Tags([
        SeverityTag(incident.severity),
        Tag(incident.status.label),
        if (incident.activeItemId != null)
          Tag('Devrediliyor',
              icon: Icons.swap_horiz, color: context.scheme.primary),
      ]),
      const SizedBox(height: Gap.s),
      Semantics(
        header: true,
        child: Text(incident.title, style: context.text.headlineSmall),
      ),
      const SizedBox(height: Gap.xs),
      Muted('${incident.code}, ${names.teamName(incident.teamId)}, '
          'açılış ${Dates.full(incident.openedAt)}'),
      Labeled('Sorumlu', names.nameOf(incident.ownerId)),
      if (incident.handoverCount > 0)
        Labeled('Devir', '${incident.handoverCount} kez el değiştirdi, '
            'sonuncusu ${Dates.ago(incident.lastHandoverAt, now)}'),
      const SizedBox(height: Gap.l),
      IncidentActions(incident),

      SectionTitle('Devir notu',
          trailing: isOwner
              ? TextButton(
                  onPressed: () => editNote(context,
                      incidentId: incident.id,
                      title: incident.title,
                      severity: incident.severity,
                      note: incident.note),
                  child: Text(
                      incident.noteUpdatedAt == null ? 'Not yaz' : 'Güncelle'))
              : null),
      AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Tags([
              if (incident.status.isOpen && incident.isNoteStale)
                const StaleNoteTag(),
              if (incident.noteUpdatedAt != null)
                Muted('Yazıldı: ${Dates.ago(incident.noteUpdatedAt, now)}'),
            ]),
            if (incident.noteUpdatedAt == null)
              const Muted('Henüz not yok. Notu şimdiden yazarsan vardiya '
                  'sonunda devir hazır olur.')
            else
              NoteView(incident.note),
          ],
        ),
      ),

      SectionTitle('Açıklama',
          trailing: isOwner
              ? TextButton(
                  onPressed: () => _editText(context, me),
                  child: const Text('Düzenle'))
              : null),
      Text(incident.description),

      if (!incident.status.isOpen) ...[
        const SectionTitle('Kapanış'),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(incident.outcome?.label ?? '—',
                  style: context.text.titleMedium),
              Labeled('Kök neden', incident.rootCause ?? ''),
              Labeled('Çıkarılan ders', incident.lessons ?? ''),
              Labeled('Kapatan', '${names.nameOf(incident.closedBy)}, '
                  '${Dates.full(incident.closedAt)}'),
              if (incident.duplicateOfId != null)
                TextButton(
                    onPressed: () => context
                        .push(Screens.incident(incident.duplicateOfId!)),
                    child: const Text('Asıl olayı aç')),
            ],
          ),
        ),
      ],

      const SectionTitle('Kayıtlar'),
      _LinkRow(
          icon: Icons.inventory_2_outlined,
          label: 'Kanıtlar ve zinciri',
          count: incident.evidenceCount,
          route: Screens.evidence(incident.id)),
      _LinkRow(
          icon: Icons.checklist,
          label: 'Playbook',
          route: Screens.playbookRuns(incident.id)),
      AssetSection(incident, canEdit: isOwner),
      IndicatorSection(incident, canEdit: isOwner),
      if (incident.handoverCount > 0 || incident.activeItemId != null)
        _HandoverTrail(incident),
      Timeline(incident),
    ]);
  }

  Future<void> _editText(BuildContext context, AppUser me) async {
    final title = TextEditingController(text: incident.title);
    final text = TextEditingController(text: incident.description);
    await showFormSheet(
      context,
      title: 'Olayı düzenle',
      submitLabel: 'Kaydet',
      success: 'Olay güncellendi.',
      fields: (context, setState) => Column(children: [
        AppTextField(
            controller: title, label: 'Başlık', range: limits.Limits.title),
        AppTextField(
            controller: text,
            label: 'Açıklama',
            range: limits.Limits.description,
            lines: 5),
      ]),
      onSubmit: () => getIt<IncidentRepository>()
          .editText(me, incident.id, title.text, text.text),
    );
  }
}

class _LinkRow extends StatelessWidget {
  const _LinkRow(
      {required this.icon,
      required this.label,
      required this.route,
      this.count});

  final IconData icon;
  final String label;
  final String route;
  final int? count;

  @override
  Widget build(BuildContext context) => AppCard(
        onTap: () => context.push(route),
        child: Row(children: [
          Icon(icon),
          const SizedBox(width: Gap.m),
          Expanded(child: Text(label)),
          if (count != null) Text('$count'),
          const Icon(Icons.chevron_right),
        ]),
      );
}

/// FR-41: olay kimden kime geçti?
class _HandoverTrail extends StatelessWidget {
  const _HandoverTrail(this.incident);

  final Incident incident;

  @override
  Widget build(BuildContext context) => BlocProvider(
        create: (_) => StreamCubit<List<HandoverItem>>(() =>
            getIt<HandoverRepository>()
                .watchItemsOfIncident(incident.teamId, incident.id)),
        child: BlocBuilder<StreamCubit<List<HandoverItem>>,
            LoadState<List<HandoverItem>>>(
          builder: (context, state) {
            final items = state.valueOrNull ?? const [];
            if (items.isEmpty) return const SizedBox.shrink();
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SectionTitle('Devir geçmişi'),
                for (final item in items)
                  ItemCard(item, key: ValueKey(item.id), compact: true),
              ],
            );
          },
        ),
      );
}

/// Zaman çizelgesi ve yorum yazma (FR-42, FR-50, FR-51).
class Timeline extends StatefulWidget {
  const Timeline(this.incident, {super.key});

  final Incident incident;

  @override
  State<Timeline> createState() => _TimelineState();
}

class _TimelineState extends State<Timeline> {
  final _comment = TextEditingController();
  late final PagedCubit<IncidentEvent> _events = PagedCubit((limit) =>
      getIt<IncidentRepository>().watchEvents(widget.incident, limit: limit));

  @override
  void dispose() {
    _comment.dispose();
    _events.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final me = context.me;
    final incident = widget.incident;
    final canComment = me.standsWatch && me.teamId == incident.teamId;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionTitle('Zaman çizelgesi'),
        if (canComment)
          Padding(
            padding: const EdgeInsets.only(bottom: Gap.m),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: TextField(
                    controller: _comment,
                    minLines: 1,
                    maxLines: 4,
                    maxLength: limits.Limits.comment.max,
                    buildCounter: (_,
                            {required currentLength,
                            required isFocused,
                            maxLength}) =>
                        null,
                    decoration:
                        const InputDecoration(labelText: 'Yorum yaz'),
                  ),
                ),
                const SizedBox(width: Gap.s),
                Padding(
                  padding: const EdgeInsets.only(top: Gap.xs),
                  child: ActionButton(
                    label: 'Ekle',
                    kind: ButtonKind.outlined,
                    onPressed: () async {
                      await getIt<IncidentRepository>()
                          .comment(me, incident, _comment.text);
                      _comment.clear();
                    },
                  ),
                ),
              ],
            ),
          ),
        BlocBuilder<PagedCubit<IncidentEvent>, LoadState<List<IncidentEvent>>>(
          bloc: _events,
          builder: (context, state) => switch (state) {
            Loading<List<IncidentEvent>>() => const SizedBox(height: 80),
            LoadFailed<List<IncidentEvent>>(:final message) =>
              Row(children: [
                Expanded(child: Muted(message)),
                TextButton(
                    onPressed: _events.retry,
                    child: const Text('Yeniden dene')),
              ]),
            Loaded<List<IncidentEvent>>(:final value) =>
              _EventList(value, incident.lastHandoverAt, _events),
          },
        ),
      ],
    );
  }
}

class _EventList extends StatelessWidget {
  const _EventList(this.events, this.lastHandoverAt, this.cubit);

  final List<IncidentEvent> events;
  final DateTime? lastHandoverAt;
  final PagedCubit<IncidentEvent> cubit;

  @override
  Widget build(BuildContext context) {
    final split = lastHandoverAt;
    final recent = split == null
        ? events
        : events.where((e) => e.at.isAfter(split)).toList();
    final older = events.skip(recent.length).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // FR-42: devralan kişi önce kendinden sonra olanı görür.
        if (split != null)
          Padding(
            padding: const EdgeInsets.only(bottom: Gap.s),
            child: Text('Son devirden beri (${recent.length})',
                style: context.text.titleSmall),
          ),
        if (split != null && recent.isEmpty) const Muted('Hareket yok.'),
        for (final e in recent) _EventRow(e),
        if (older.isNotEmpty && split != null)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: Gap.s),
            child: Text('Daha önce', style: context.text.titleSmall),
          ),
        for (final e in older) _EventRow(e),
        LoadMore(cubit),
      ],
    );
  }
}

class _EventRow extends StatelessWidget {
  const _EventRow(this.event);

  final IncidentEvent event;

  String _describe(Directory names) {
    String severity(String? c) =>
        c == null ? '—' : fromCode(Severity.values, c).label;
    String status(String? c) =>
        c == null ? '—' : fromCode(IncidentStatus.values, c).label;
    return switch (event.type) {
      IncidentEventType.comment => event.text,
      IncidentEventType.opened =>
        'Olay açıldı, önem: ${severity(event.toValue)}',
      IncidentEventType.statusChanged =>
        'Durum: ${status(event.fromValue)} → ${status(event.toValue)}',
      IncidentEventType.severityChanged =>
        'Önem: ${severity(event.fromValue)} → ${severity(event.toValue)}. '
            '${event.text}',
      IncidentEventType.ownerChanged =>
        'Sorumlu: ${names.nameOf(event.fromValue)} → '
            '${names.nameOf(event.toValue)}. ${event.text}',
      IncidentEventType.evidenceAdded => 'Kanıt eklendi: ${event.text}',
      IncidentEventType.evidenceVoided =>
        'Kanıt geçersiz sayıldı: ${event.text}',
      IncidentEventType.closed => 'Olay kapatıldı',
      IncidentEventType.reopened => 'Olay yeniden açıldı. ${event.text}',
    };
  }

  IconData get _icon => switch (event.type) {
        IncidentEventType.comment => Icons.chat_bubble_outline,
        IncidentEventType.opened => Icons.flag_outlined,
        IncidentEventType.statusChanged => Icons.sync_alt,
        IncidentEventType.severityChanged => Icons.priority_high,
        IncidentEventType.ownerChanged => Icons.swap_horiz,
        IncidentEventType.evidenceAdded ||
        IncidentEventType.evidenceVoided =>
          Icons.inventory_2_outlined,
        IncidentEventType.closed => Icons.lock_outline,
        IncidentEventType.reopened => Icons.lock_open,
      };

  @override
  Widget build(BuildContext context) {
    final names = context.directory;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Gap.s),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(_icon, size: 20, color: context.colors.muted),
          const SizedBox(width: Gap.m),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(_describe(names)),
                Muted('${names.nameOf(event.actorId)}, '
                    '${Dates.full(event.at)}'),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

