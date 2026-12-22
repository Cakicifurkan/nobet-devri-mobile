// P-7.7 – E-18 Yönetim (FR-08 – FR-11, FR-15 – FR-17)
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/di.dart';
import '../../core/theme.dart';
import '../../domain/models/app_user.dart';
import '../../domain/models/enums.dart';
import '../../domain/models/team.dart';
import '../../domain/repositories/account_repository.dart';
import '../../domain/validation/limits.dart' as limits;
import '../session/session_cubit.dart';
import '../shared/actions.dart';
import '../shared/app_page.dart';
import '../shared/labels.dart';
import '../shared/views.dart';

DirectoryRepository get _repository => getIt<DirectoryRepository>();

class ManagementScreen extends StatelessWidget {
  const ManagementScreen({super.key});

  @override
  Widget build(BuildContext context) => DefaultTabController(
        length: 3,
        child: AppPage(
          title: 'Yönetim',
          body: Column(children: [
            Builder(builder: (context) {
              final waiting = context.directory.people.values
                  .where((p) => p.status == UserStatus.pendingApproval)
                  .length;
              return TabBar(
                  labelPadding: const EdgeInsets.symmetric(horizontal: Gap.xs),
                  tabs: [
                Tab(text: waiting == 0 ? 'Başvurular' : 'Başvurular ($waiting)'),
                const Tab(text: 'Kullanıcılar'),
                const Tab(text: 'Ekipler'),
              ]);
            }),
            const Expanded(
              child: TabBarView(children: [_Applications(), _Users(), _Teams()]),
            ),
          ]),
        ),
      );
}

class _Applications extends StatelessWidget {
  const _Applications();

  @override
  Widget build(BuildContext context) {
    final me = context.me;
    final waiting = context.directory.people.values
        .where((p) => p.status == UserStatus.pendingApproval)
        .toList();
    if (waiting.isEmpty) {
      return const MessageView(
        icon: Icons.how_to_reg_outlined,
        title: 'Bekleyen başvuru yok',
        body: 'Uygulamadan kayıt olan kişiler burada onayını bekler.',
      );
    }
    return PageList(children: [
      for (final p in waiting)
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(p.displayName, style: context.text.titleMedium),
              Muted(p.email),
              const SizedBox(height: Gap.m),
              Wrap(spacing: Gap.s, children: [
                FilledButton(
                  onPressed: () => _askAccess(context, p,
                      title: '${p.displayName} için rol seç',
                      submitLabel: 'Onayla',
                      success: 'Hesap onaylandı.',
                      save: (role, team) =>
                          _repository.approve(me, p, role, team)),
                  child: const Text('Onayla'),
                ),
                ActionButton(
                  label: 'Reddet',
                  kind: ButtonKind.text,
                  onPressed: () async {
                    final yes = await confirm(context,
                        title: 'Başvuru reddedilsin mi?',
                        body: '${p.displayName} uygulamaya giremez. '
                            'Hesabı sonradan etkinleştirebilirsin.',
                        yes: 'Reddet');
                    if (yes) {
                      await _repository.changeStatus(
                          me, p, UserStatus.disabled);
                    }
                  },
                ),
              ]),
            ],
          ),
        ),
    ]);
  }
}

Future<void> _askAccess(
  BuildContext context,
  AppUser person, {
  required String title,
  required String submitLabel,
  required String success,
  required Future<void> Function(UserRole role, String? teamId) save,
}) async {
  final directory = context.read<DirectoryCubit>().state;
  final teams = directory.teams.where((t) => !t.archived).toList();
  var role = person.role;
  var teamId =
      person.teamId ?? (teams.length == 1 ? teams.first.id : null);
  await showFormSheet(
    context,
    title: title,
    submitLabel: submitLabel,
    success: success,
    fields: (context, setState) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ChoiceField<UserRole>(
          label: 'Rol',
          values: UserRole.values,
          labelOf: (r) => directory.role(r).label,
          value: role,
          error: 'Rol seç.',
          onChanged: (v) => setState(() => role = v),
        ),
        if (role != null)
          Padding(
            padding: const EdgeInsets.only(bottom: Gap.l),
            child: Muted(directory.role(role!).description),
          ),
        if (role?.standsWatch ?? false)
          teams.isEmpty
              ? const Padding(
                  padding: EdgeInsets.only(bottom: Gap.l),
                  child: ErrorNote('Önce "Ekipler" sekmesinden bir ekip oluştur.'),
                )
              : ChoiceField<String>(
                  label: 'Ekip',
                  values: [for (final t in teams) t.id],
                  labelOf: directory.teamName,
                  value: teamId,
                  error: 'Ekip seç.',
                  onChanged: (v) => teamId = v,
                ),
      ],
    ),
    onSubmit: () => save(role!, role!.standsWatch ? teamId : null),
  );
}

class _Users extends StatelessWidget {
  const _Users();

  @override
  Widget build(BuildContext context) {
    final me = context.me;
    final directory = context.directory;
    final people = directory.people.values
        .where((p) => p.status != UserStatus.pendingApproval)
        .toList()
      ..sort((a, b) => a.displayName.compareTo(b.displayName));
    return PageList(children: [
      for (final p in people)
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Tags([
                if (p.role != null) Tag(directory.role(p.role!).label),
                if (p.teamId != null) Tag(directory.teamName(p.teamId)),
                if (!p.isActive)
                  Tag(p.status.label,
                      icon: Icons.block, color: context.colors.high),
              ]),
              const SizedBox(height: Gap.s),
              Text(p.displayName, style: context.text.titleMedium),
              Muted(p.email),
              const SizedBox(height: Gap.s),
              // IK-26, SD-20: kendi satırında düzenleme yoktur.
              if (p.uid == me.uid)
                const Muted('Kendi yetkini değiştiremezsin.')
              else
                Wrap(spacing: Gap.s, children: [
                  if (p.isActive)
                    OutlinedButton(
                      onPressed: () => _askAccess(context, p,
                          title: 'Rol ve ekip',
                          submitLabel: 'Kaydet',
                          success: 'Yetki güncellendi.',
                          save: (role, team) =>
                              _repository.changeAccess(me, p, role, team)),
                      child: const Text('Rolü ve ekibi değiştir'),
                    ),
                  if (p.isActive)
                    ActionButton(
                      label: 'Pasifleştir',
                      kind: ButtonKind.text,
                      onPressed: () async {
                        final yes = await confirm(context,
                            title: 'Hesap pasifleştirilsin mi?',
                            body: '${p.displayName} uygulamaya giremez. '
                                'Geçmiş kayıtları silinmez.',
                            yes: 'Pasifleştir');
                        if (yes) {
                          await _repository.changeStatus(
                              me, p, UserStatus.disabled);
                        }
                      },
                    )
                  else if (p.role != null)
                    ActionButton(
                      label: 'Etkinleştir',
                      kind: ButtonKind.outlined,
                      success: 'Hesap etkinleştirildi.',
                      onPressed: () => _repository.changeStatus(
                          me, p, UserStatus.active),
                    )
                  else
                    const Muted('Reddedilen başvuru.'),
                ]),
            ],
          ),
        ),
    ]);
  }
}

class _Teams extends StatelessWidget {
  const _Teams();

  Future<void> _edit(BuildContext context, [Team? team]) async {
    final me = context.me;
    final name = TextEditingController(text: team?.name);
    await showFormSheet(
      context,
      title: team == null ? 'Ekip oluştur' : 'Ekibin adını değiştir',
      submitLabel: 'Kaydet',
      success: 'Ekip kaydedildi.',
      fields: (context, setState) => AppTextField(
          controller: name,
          label: 'Ekip adı',
          helper: 'Örnek: SOC',
          range: limits.Limits.teamName,
          autofocus: true),
      onSubmit: () => team == null
          ? _repository.createTeam(me, name.text)
          : _repository.updateTeam(team, name: name.text),
    );
  }

  @override
  Widget build(BuildContext context) {
    final directory = context.directory;
    return PageList(children: [
      Padding(
        padding: const EdgeInsets.symmetric(vertical: Gap.m),
        child: FilledButton.icon(
            onPressed: () => _edit(context),
            icon: const Icon(Icons.add),
            label: const Text('Ekip oluştur')),
      ),
      if (directory.teams.isEmpty)
        const Muted('Henüz ekip yok. Vardiya ve olaylar bir ekibe bağlıdır.'),
      for (final t in directory.teams)
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(t.name, style: context.text.titleMedium),
              Muted([
                '${directory.watchersOf(t.id).length} etkin analist',
                if (t.currentShiftId != null) 'yürürlükte vardiyası var',
                if (t.archived) 'arşivde',
              ].join(', ')),
              const SizedBox(height: Gap.s),
              Wrap(spacing: Gap.s, children: [
                OutlinedButton(
                    onPressed: () => _edit(context, t),
                    child: const Text('Adını değiştir')),
                ActionButton(
                  label: t.archived ? 'Arşivden çıkar' : 'Arşivle',
                  kind: ButtonKind.text,
                  onPressed: () async => _repository.updateTeam(t,
                      archived: !t.archived),
                ),
              ]),
            ],
          ),
        ),
    ]);
  }
}
