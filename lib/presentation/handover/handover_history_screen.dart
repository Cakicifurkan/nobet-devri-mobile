// P-7.4 – E-09 Devir geçmişi (FR-40)
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../core/di.dart';
import '../../core/theme.dart';
import '../../domain/models/handover.dart';
import '../../domain/policies/access_policy.dart';
import '../../domain/repositories/handover_repository.dart';
import '../session/session_cubit.dart';
import '../shared/app_page.dart';
import '../shared/filters.dart';
import '../shared/labels.dart';
import '../shared/load_cubit.dart';
import '../shared/views.dart';
import 'handover_cubit.dart';
import 'item_card.dart';

class HandoverHistoryScreen extends StatefulWidget {
  const HandoverHistoryScreen({super.key});

  @override
  State<HandoverHistoryScreen> createState() => _HandoverHistoryScreenState();
}

class _HandoverHistoryScreenState extends State<HandoverHistoryScreen> {
  String? _teamId;
  late final PagedCubit<Handover> _cubit = PagedCubit(_source());

  Stream<List<Handover>> Function(int) _source() {
    final me = context.me;
    final teamId = me.standsWatch ? me.teamId : _teamId;
    return (limit) => getIt<HandoverRepository>()
        .watchHandovers(teamId: teamId, limit: limit);
  }

  @override
  void dispose() {
    _cubit.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final names = context.directory;
    return AppPage(
      title: 'Devirler',
      body: BlocProvider.value(
        value: _cubit,
        child: Column(children: [
          if (!context.me.standsWatch)
            FilterBar(children: [
              FilterMenu<String>(
                label: 'Ekip',
                value: _teamId,
                options: {for (final t in names.teams) t.id: t.name},
                onChanged: (v) {
                  setState(() => _teamId = v);
                  _cubit.changePaged(_source());
                },
              ),
            ]),
          Expanded(
            child: LoadView<PagedCubit<Handover>, List<Handover>>(
              isEmpty: (list) => list.isEmpty,
              empty: const MessageView(
                icon: Icons.swap_horiz,
                title: 'Henüz devir yapılmadı',
                body: 'Nöbetçi, vardiyasının sonunda panelden devri başlatır.',
              ),
              builder: (context, list) => PageList(children: [
                for (final h in list)
                  AppCard(
                    onTap: () => context.push(Screens.handover(h.id)),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Tags([
                          Tag(h.status.label),
                          Tag('${h.itemCount} kalem'),
                        ]),
                        const SizedBox(height: Gap.s),
                        Text(
                            '${names.nameOf(h.fromUserId)} → '
                            '${names.nameOf(h.toUserId)}',
                            style: context.text.titleMedium),
                        Muted(Dates.full(h.createdAt)),
                      ],
                    ),
                  ),
                LoadMore(_cubit),
              ]),
            ),
          ),
        ]),
      ),
    );
  }
}

class HandoverDetailScreen extends StatelessWidget {
  const HandoverDetailScreen(this.id, {super.key});

  final String id;

  @override
  Widget build(BuildContext context) => BlocProvider(
        create: (_) => HandoverCubit(getIt<HandoverRepository>(), id),
        child: AppPage(
          title: 'Devir',
          body: BlocBuilder<HandoverCubit, LoadState<HandoverView?>>(
            builder: (context, state) => switch (state) {
              Loading<HandoverView?>() => const SkeletonList(),
              LoadFailed<HandoverView?>(:final message) => MessageView(
                  icon: Icons.cloud_off_outlined,
                  title: message,
                  actionLabel: 'Yeniden dene',
                  onAction: context.read<HandoverCubit>().retry),
              Loaded<HandoverView?>(:final value?) => _Detail(value),
              Loaded<HandoverView?>() => const MessageView(
                  icon: Icons.swap_horiz, title: 'Devir bulunamadı'),
            },
          ),
        ),
      );
}

class _Detail extends StatelessWidget {
  const _Detail(this.view);

  final HandoverView view;

  @override
  Widget build(BuildContext context) {
    final h = view.handover;
    final me = context.me;
    final names = context.directory;
    final open = !h.status.isFinal;
    return PageList(children: [
      AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Tag(h.status.label),
            const SizedBox(height: Gap.s),
            Text('${names.nameOf(h.fromUserId)} → ${names.nameOf(h.toUserId)}',
                style: context.text.titleLarge),
            Labeled('Başlatıldı', Dates.full(h.createdAt)),
            Labeled('Gönderildi', Dates.full(h.submittedAt)),
            Labeled('Tamamlandı', Dates.full(h.completedAt)),
            if (h.submittedAt != null && h.completedAt != null)
              Labeled('Teslim süresi',
                  Dates.duration(h.completedAt!.difference(h.submittedAt!))),
            if (h.generalNote.isNotEmpty)
              Labeled('Genel vardiya notu', h.generalNote),
            if (h.emptyConfirmed)
              const Labeled('Onay', 'Açık olay olmadığı onaylandı.'),
          ],
        ),
      ),
      if (open && me.uid == h.fromUserId)
        FilledButton(
            onPressed: () => context.push(Screens.prepareHandover(h.id)),
            child: const Text('Devir hazırlama ekranı')),
      if (open && me.uid == h.toUserId)
        FilledButton(
            onPressed: () => context.push(Screens.receiveHandover(h.id)),
            child: const Text('Devir teslim alma ekranı')),
      SectionTitle('Kalemler (${view.items.length})'),
      if (view.items.isEmpty) const Muted('Bu devirde kalem yok.'),
      for (final item in view.items) ItemCard(item, compact: true),
    ]);
  }
}
