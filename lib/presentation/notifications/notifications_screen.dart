// P-7.7 – E-17 Bildirimler (FR-76 – FR-78)
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../core/di.dart';
import '../../domain/models/enums.dart';
import '../../domain/models/records.dart';
import '../../domain/repositories/record_repository.dart';
import '../session/session_cubit.dart';
import '../session/status_cubits.dart';
import '../shared/actions.dart';
import '../shared/app_page.dart';
import '../shared/labels.dart';
import '../shared/views.dart';

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) => AppPage(
        title: 'Bildirimler',
        body: LoadView<NotificationsCubit, List<AppNotification>>(
          isEmpty: (l) => l.isEmpty,
          empty: const MessageView(
            icon: Icons.notifications_none,
            title: 'Bildirim yok',
            body: 'Sana devir geldiğinde ya da bir karar verildiğinde '
                'burada görünür.',
          ),
          builder: (context, list) => PageList(children: [
            for (final n in list) _Row(n, key: ValueKey(n.id)),
            LoadMore(context.read<NotificationsCubit>()),
          ]),
        ),
      );
}

class _Row extends StatelessWidget {
  const _Row(this.notification, {super.key});

  final AppNotification notification;

  IconData get _icon => switch (notification.type) {
        NotificationType.handoverSubmitted => Icons.swap_horiz,
        NotificationType.itemRejected => Icons.thumb_down_outlined,
        NotificationType.decisionMade => Icons.gavel_outlined,
        NotificationType.escalationOpened => Icons.priority_high,
        NotificationType.incidentAssigned => Icons.report_gmailerrorred,
        NotificationType.shiftAssigned => Icons.schedule,
        NotificationType.accountApproved => Icons.how_to_reg_outlined,
        NotificationType.nextShiftMissing => Icons.event_busy_outlined,
      };

  @override
  Widget build(BuildContext context) {
    final n = notification;
    final repository = getIt<NotificationRepository>();
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(_icon, semanticLabel: n.read ? null : 'Okunmadı'),
      title: Text(n.title,
          style: n.read
              ? null
              : const TextStyle(fontWeight: FontWeight.w700)),
      subtitle: Text('${context.directory.nameOf(n.actorId)}, '
          '${Dates.ago(n.createdAt, DateTime.now())}'),
      trailing: IconButton(
        tooltip: 'Bildirimi sil',
        icon: const Icon(Icons.close),
        onPressed: () => attempt(context, () => repository.delete(n.id)),
      ),
      onTap: () {
        if (!n.read) attempt(context, () => repository.markRead(n.id));
        context.push(n.route);
      },
    );
  }
}
