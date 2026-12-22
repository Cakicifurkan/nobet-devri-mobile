// P-7.7 – E-20 Profil ve ayarlar (FR-06, FR-14)
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/di.dart';
import '../../core/theme.dart';
import '../../domain/models/enums.dart';
import '../../domain/repositories/account_repository.dart';
import '../../domain/validation/limits.dart' as limits;
import '../shared/actions.dart';
import '../shared/app_page.dart';
import '../shared/labels.dart';
import '../shared/views.dart';
import 'session_cubit.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) => AppPage(
        title: 'Profil',
        body: BlocBuilder<SessionCubit, Session>(builder: (context, _) {
          final me = context.me;
          final directory = context.directory;
          final role = directory.role(me.role!);
          return PageList(children: [
            const SizedBox(height: Gap.s),
            Text(me.displayName, style: context.text.headlineSmall),
            Muted(me.email),
            Labeled('Rol', role.label),
            Muted(role.description),
            if (me.teamId != null)
              Labeled('Ekip', directory.teamName(me.teamId)),
            const SizedBox(height: Gap.l),
            Align(
              alignment: Alignment.centerLeft,
              child: OutlinedButton(
                onPressed: () async {
                  final name = TextEditingController(text: me.displayName);
                  await showFormSheet(
                    context,
                    title: 'Adını düzenle',
                    submitLabel: 'Kaydet',
                    success: 'Adın güncellendi.',
                    fields: (context, setState) => AppTextField(
                        controller: name,
                        label: 'Ad soyad',
                        range: limits.Limits.displayName),
                    onSubmit: () => getIt<DirectoryRepository>()
                        .updateProfile(me, name.text, me.theme),
                  );
                },
                child: const Text('Adını düzenle'),
              ),
            ),
            const SectionTitle('Tema'),
            Wrap(spacing: Gap.s, children: [
              for (final t in ThemePreference.values)
                ChoiceChip(
                  label: Text(t.label),
                  selected: me.theme == t,
                  onSelected: (_) => attempt(
                      context,
                      () => getIt<DirectoryRepository>()
                          .updateProfile(me, me.displayName, t)),
                ),
            ]),
            const SizedBox(height: Gap.xxl),
            ActionButton(
              label: 'Çıkış yap',
              icon: Icons.logout,
              kind: ButtonKind.outlined,
              onPressed: context.read<SessionCubit>().signOut,
            ),
            const SizedBox(height: Gap.s),
            const Muted('Çıkınca bu cihazda saklanan veriler silinir.'),
          ]);
        }),
      );
}
