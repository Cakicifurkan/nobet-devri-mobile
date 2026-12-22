// P-7.7 – E-19 Rapor ve denetim (FR-79 – FR-82)
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/di.dart';
import '../../core/theme.dart';
import '../../domain/models/enums.dart';
import '../../domain/models/records.dart';
import '../../domain/policies/report_policy.dart';
import '../../domain/repositories/record_repository.dart';
import '../session/session_cubit.dart';
import '../shared/app_page.dart';
import '../shared/filters.dart';
import '../shared/labels.dart';
import '../shared/load_cubit.dart';
import '../shared/views.dart';

class ReportsScreen extends StatelessWidget {
  const ReportsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final me = context.me;
    final seesAudit = me.isAdmin || me.role == UserRole.auditor;
    if (!seesAudit) {
      return const AppPage(title: 'Raporlar', body: _Report());
    }
    return const DefaultTabController(
      length: 2,
      child: AppPage(
        title: 'Raporlar',
        body: Column(children: [
          TabBar(tabs: [Tab(text: 'Rapor'), Tab(text: 'Denetim kaydı')]),
          Expanded(child: TabBarView(children: [_Report(), _Audit()])),
        ]),
      ),
    );
  }
}

DateTimeRange _lastDays(int days) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  return DateTimeRange(
      start: today.subtract(Duration(days: days - 1)), end: today);
}

Future<DateTimeRange?> _pickRange(BuildContext context, DateTimeRange? value) =>
    showDateRangePicker(
      context: context,
      initialDateRange: value,
      firstDate: DateTime(DateTime.now().year - 2),
      lastDate: DateTime.now(),
    );

class _Report extends StatefulWidget {
  const _Report();

  @override
  State<_Report> createState() => _ReportState();
}

class _ReportState extends State<_Report> {
  DateTimeRange _range = _lastDays(30);
  String? _teamId;
  late final StreamCubit<ReportSummary> _cubit = StreamCubit(_source());

  Stream<ReportSummary> Function() _source() {
    final me = context.me;
    final teamId = _teamId, range = _range;
    return () => Stream.fromFuture(getIt<ReportRepository>().summarize(me,
        teamId: teamId,
        from: range.start,
        to: range.end.add(const Duration(days: 1))));
  }

  void _change(VoidCallback update) {
    setState(update);
    _cubit.changeSource(_source());
  }

  @override
  void dispose() {
    _cubit.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final me = context.me;
    return BlocProvider.value(
      value: _cubit,
      child: Column(children: [
        FilterBar(children: [
          for (final days in const [7, 30])
            ChoiceChip(
              label: Text('Son $days gün'),
              selected: _range == _lastDays(days),
              onSelected: (_) => _change(() => _range = _lastDays(days)),
            ),
          ActionChip(
            avatar: const Icon(Icons.date_range, size: 18),
            label: Text(
                '${Dates.day(_range.start)} – ${Dates.day(_range.end)}'),
            onPressed: () async {
              final picked = await _pickRange(context, _range);
              if (picked != null) _change(() => _range = picked);
            },
          ),
          if (!me.isSenior)
            FilterMenu<String>(
              label: 'Ekip',
              value: _teamId,
              options: {
                for (final t in context.directory.teams) t.id: t.name
              },
              onChanged: (v) => _change(() => _teamId = v),
            ),
        ]),
        Expanded(
          child: LoadView<StreamCubit<ReportSummary>, ReportSummary>(
            isEmpty: (s) =>
                s.total == 0 &&
                s.averageHandover == null &&
                s.rejectionRate == null,
            empty: const MessageView(
              icon: Icons.bar_chart,
              title: 'Bu aralıkta kayıt yok',
              body: 'Daha geniş bir tarih aralığı seç.',
            ),
            builder: (context, s) => PageList(children: [
              Text('${s.total} olay açıldı', style: context.text.headlineSmall),
              const SectionTitle('Devir kalitesi'),
              _Figure('Gönderilen devrin ortalama tamamlanma süresi',
                  Dates.duration(s.averageHandover)),
              _Figure(
                  'En az bir kez reddedilen kalem oranı',
                  s.rejectionRate == null
                      ? '—'
                      : '%${(s.rejectionRate! * 100).round()}'),
              _Figure('Olayların ortalama kapanma süresi',
                  Dates.duration(s.averageClosing)),
              const SectionTitle('Öneme göre olaylar'),
              for (final v in Severity.values.reversed)
                _Bar(v.label, s.bySeverity[v]!, s.total,
                    icon: v.icon, color: context.colors.of(v)),
              const SectionTitle('Duruma göre olaylar'),
              for (final v in IncidentStatus.values)
                _Bar(v.label, s.byStatus[v]!, s.total),
            ]),
          ),
        ),
      ]),
    );
  }
}

class _Figure extends StatelessWidget {
  const _Figure(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => MergeSemantics(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: Gap.s),
          child: Row(children: [
            Expanded(child: Text(label)),
            const SizedBox(width: Gap.l),
            Text(value, style: context.text.titleMedium),
          ]),
        ),
      );
}

class _Bar extends StatelessWidget {
  const _Bar(this.label, this.count, this.total, {this.icon, this.color});

  final String label;
  final int count;
  final int total;
  final IconData? icon;
  final Color? color;

  @override
  Widget build(BuildContext context) => MergeSemantics(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Column(children: [
            Row(children: [
              if (icon != null) ...[
                Icon(icon, size: 18, color: color),
                const SizedBox(width: Gap.s),
              ],
              Expanded(child: Text(label)),
              Text('$count'),
            ]),
            const SizedBox(height: Gap.xs),
            ExcludeSemantics(
              child: LinearProgressIndicator(
                value: total == 0 ? 0 : count / total,
                color: color,
                minHeight: 6,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          ]),
        ),
      );
}

/// FR-80
class _Audit extends StatefulWidget {
  const _Audit();

  @override
  State<_Audit> createState() => _AuditState();
}

class _AuditState extends State<_Audit> {
  String? _actorId;
  AuditAction? _action;
  DateTimeRange? _range;
  late final PagedCubit<AuditLog> _cubit = PagedCubit(_source());

  Stream<List<AuditLog>> Function(int) _source() {
    final filter = AuditFilter(
      actorId: _actorId,
      action: _action,
      from: _range?.start,
      to: _range?.end.add(const Duration(days: 1)),
    );
    return (limit) =>
        getIt<ReportRepository>().watchAudit(filter, limit: limit);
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

  @override
  Widget build(BuildContext context) {
    final names = context.directory;
    return BlocProvider.value(
      value: _cubit,
      child: Column(children: [
        FilterBar(children: [
          FilterMenu<String>(
            label: 'Kişi',
            value: _actorId,
            options: {
              for (final p in names.people.values) p.uid: p.displayName
            },
            onChanged: (v) => _change(() => _actorId = v),
          ),
          FilterMenu<AuditAction>(
            label: 'İşlem',
            value: _action,
            options: {for (final a in AuditAction.values) a: a.label},
            onChanged: (v) => _change(() => _action = v),
          ),
          FilterChip(
            label: Text(_range == null
                ? 'Tarih'
                : '${Dates.day(_range!.start)} – ${Dates.day(_range!.end)}'),
            selected: _range != null,
            onSelected: (_) async {
              if (_range != null) return _change(() => _range = null);
              final picked = await _pickRange(context, null);
              if (picked != null) _change(() => _range = picked);
            },
          ),
        ]),
        Expanded(
          child: LoadView<PagedCubit<AuditLog>, List<AuditLog>>(
            isEmpty: (l) => l.isEmpty,
            empty: const MessageView(
              icon: Icons.fact_check_outlined,
              title: 'Kayıt bulunamadı',
              body: 'Süzgeci değiştir. Kayıtlar hiçbir rol tarafından '
                  'silinemez.',
            ),
            builder: (context, logs) => PageList(children: [
              for (final log in logs)
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(log.action.label, style: context.text.titleMedium),
                      Muted('${names.nameOf(log.actorId)}, '
                          '${Dates.full(log.at)}'),
                      if (log.reason.isNotEmpty)
                        Labeled('Gerekçe', log.reason),
                    ],
                  ),
                ),
              LoadMore(_cubit),
            ]),
          ),
        ),
      ]),
    );
  }
}
