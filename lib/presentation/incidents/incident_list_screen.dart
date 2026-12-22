// P-7.5 – E-10 Olay listesi, E-12 Olay formu
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../core/di.dart';
import '../../core/theme.dart';
import '../../domain/models/enums.dart';
import '../../domain/models/incident.dart';
import '../../domain/policies/access_policy.dart';
import '../../domain/repositories/incident_repository.dart';
import '../../domain/validation/limits.dart' as limits;
import '../session/session_cubit.dart';
import '../shared/actions.dart';
import '../shared/app_page.dart';
import '../shared/filters.dart';
import '../shared/labels.dart';
import '../shared/load_cubit.dart';
import '../shared/views.dart';
import 'incident_card.dart';
import 'incident_detail_screen.dart';

class IncidentListScreen extends StatefulWidget {
  const IncidentListScreen({super.key});

  @override
  State<IncidentListScreen> createState() => _IncidentListScreenState();
}

class _IncidentListScreenState extends State<IncidentListScreen> {
  final _search = TextEditingController();
  Timer? _debounce;
  String? _teamId;
  IncidentStatus? _status;
  Severity? _severity;
  String? _ownerId;

  /// Geniş ekranda sağda açık olan olay.
  String? _selected;
  late final PagedCubit<Incident> _cubit = PagedCubit(_source());

  Stream<List<Incident>> Function(int) _source() {
    final me = context.me;
    final filter = IncidentFilter(
      teamId: me.standsWatch ? me.teamId : _teamId,
      status: _status,
      severity: _severity,
      ownerId: _ownerId,
      query: _search.text,
    );
    return (limit) =>
        getIt<IncidentRepository>().watchIncidents(filter, limit: limit);
  }

  void _change(VoidCallback update) {
    setState(update);
    _cubit.changePaged(_source());
  }

  void _clear() => _change(() {
        _search.clear();
        _teamId = null;
        _status = null;
        _severity = null;
        _ownerId = null;
      });

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    _cubit.close();
    super.dispose();
  }

  bool get _filtered =>
      _search.text.trim().isNotEmpty ||
      _teamId != null ||
      _status != null ||
      _severity != null ||
      _ownerId != null;

  @override
  Widget build(BuildContext context) {
    final me = context.me;
    final directory = context.directory;
    return AppPage(
      title: 'Olaylar',
      floating: me.standsWatch
          ? FloatingActionButton.extended(
              onPressed: () => context.push(Screens.newIncident),
              icon: const Icon(Icons.add),
              label: const Text('Olay aç'),
            )
          : null,
      body: BlocProvider.value(
        value: _cubit,
        child: Builder(builder: (context) {
          final twoPane =
              MediaQuery.sizeOf(context).width >= AppTheme.twoPaneWidth;
          final list = Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(Gap.l, Gap.s, Gap.l, Gap.xs),
              child: TextField(
                controller: _search,
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  labelText: 'Başlık ya da numara ara',
                  prefixIcon: const Icon(Icons.search),
                  isDense: true,
                  suffixIcon: _search.text.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Aramayı temizle',
                          icon: const Icon(Icons.close),
                          onPressed: () => _change(_search.clear)),
                ),
                onChanged: (_) {
                  _debounce?.cancel();
                  _debounce = Timer(const Duration(milliseconds: 350),
                      () => _change(() {}));
                },
              ),
            ),
            FilterBar(children: [
              if (!me.standsWatch)
                FilterMenu<String>(
                  label: 'Ekip',
                  value: _teamId,
                  options: {for (final t in directory.teams) t.id: t.name},
                  onChanged: (v) => _change(() => _teamId = v),
                ),
              FilterMenu<IncidentStatus>(
                label: 'Durum',
                value: _status,
                options: {for (final s in IncidentStatus.values) s: s.label},
                onChanged: (v) => _change(() => _status = v),
              ),
              FilterMenu<Severity>(
                label: 'Önem',
                value: _severity,
                options: {
                  for (final s in Severity.values.reversed) s: s.label
                },
                onChanged: (v) => _change(() => _severity = v),
              ),
              FilterMenu<String>(
                label: 'Sorumlu',
                value: _ownerId,
                options: {
                  for (final p in directory.people.values)
                    if (p.standsWatch &&
                        (_teamId == null || p.teamId == _teamId))
                      p.uid: p.displayName,
                },
                onChanged: (v) => _change(() => _ownerId = v),
              ),
            ]),
            Expanded(
              child: LoadView<PagedCubit<Incident>, List<Incident>>(
                isEmpty: (l) => l.isEmpty,
                empty: _filtered
                    ? MessageView(
                        icon: Icons.search_off,
                        title: _search.text.trim().isEmpty
                            ? 'Bu süzgece uyan olay yok'
                            : '"${_search.text.trim()}" için olay bulunamadı',
                        actionLabel: 'Aramayı ve süzgeci temizle',
                        onAction: _clear,
                      )
                    : MessageView(
                        icon: Icons.verified_user_outlined,
                        title: 'Kayıtlı olay yok',
                        body: me.standsWatch
                            ? 'Yeni bir olay fark edersen "Olay aç" ile ekle.'
                            : 'Ekiplerin açtığı olaylar burada görünür.',
                      ),
                builder: (context, incidents) => PageList(children: [
                  for (final i in incidents)
                    IncidentCard(
                      i,
                      selected: twoPane && i.id == _selected,
                      onTap: twoPane
                          ? () => setState(() => _selected = i.id)
                          : null,
                    ),
                  LoadMore(_cubit),
                ]),
              ),
            ),
          ]);
          if (!twoPane) return list;
          return Row(children: [
            SizedBox(width: 340, child: list),
            const VerticalDivider(width: 1),
            Expanded(
              child: _selected == null
                  ? const MessageView(
                      icon: Icons.touch_app_outlined,
                      title: 'Ayrıntısını görmek için bir olay seç')
                  : IncidentDetail(_selected!, key: ValueKey(_selected)),
            ),
          ]);
        }),
      ),
    );
  }
}

class NewIncidentScreen extends StatefulWidget {
  const NewIncidentScreen({super.key});

  @override
  State<NewIncidentScreen> createState() => _NewIncidentScreenState();
}

class _NewIncidentScreenState extends State<NewIncidentScreen> {
  final _form = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _description = TextEditingController();
  Severity? _severity;
  bool _severityMissing = false;

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final me = context.me;
    final valid = _form.currentState!.validate();
    setState(() => _severityMissing = _severity == null);
    if (!valid || _severity == null) return;
    final id = await getIt<IncidentRepository>().open(me,
        title: _title.text,
        description: _description.text,
        severity: _severity!);
    if (mounted) context.pushReplacement(Screens.incident(id));
  }

  @override
  Widget build(BuildContext context) => AppPage(
        title: 'Olay aç',
        bottom: ActionButton(label: 'Olayı kaydet', onPressed: _save),
        body: Form(
          key: _form,
          child: PageList(children: [
            const SizedBox(height: Gap.s),
            AppTextField(
                controller: _title,
                label: 'Başlık',
                helper: 'Örnek: srv-web-01 üzerinde şüpheli oturum',
                range: limits.Limits.title),
            Text('Önem', style: context.text.titleSmall),
            const SizedBox(height: Gap.s),
            Wrap(spacing: Gap.s, runSpacing: Gap.s, children: [
              for (final s in Severity.values)
                ChoiceChip(
                  avatar: Icon(s.icon, size: 18, color: context.colors.of(s)),
                  label: Text(s.label),
                  selected: _severity == s,
                  showCheckmark: false,
                  onSelected: (_) => setState(() {
                    _severity = s;
                    _severityMissing = false;
                  }),
                ),
            ]),
            if (_severityMissing)
              const Padding(
                padding: EdgeInsets.only(top: Gap.s),
                child: ErrorNote('Olayın önemini seç.'),
              ),
            const SizedBox(height: Gap.xl),
            AppTextField(
                controller: _description,
                label: 'Açıklama',
                helper: 'Ne oldu, nerede görüldü, nasıl fark edildi?',
                range: limits.Limits.description,
                lines: 5),
            const Muted('Olayın sorumlusu sen olursun. Kapanana ya da '
                'devredilene kadar sende kalır.'),
          ]),
        ),
      );
}
