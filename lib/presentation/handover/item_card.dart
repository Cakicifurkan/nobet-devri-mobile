// P-7.4 – Devir kalemi; hazırlama, teslim alma, karar ve geçmiş ekranlarında aynı
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme.dart';
import '../../domain/models/enums.dart';
import '../../domain/models/handover_item.dart';
import '../../domain/policies/access_policy.dart';
import '../session/session_cubit.dart';
import '../shared/labels.dart';
import '../shared/views.dart';
import 'note_editor.dart';

class ItemCard extends StatelessWidget {
  const ItemCard(this.item, {super.key, this.footer, this.compact = false});

  final HandoverItem item;
  final Widget? footer;

  /// Yalnızca sonucu gösterir; not dokununca açılır.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final missing =
        item.status == HandoverItemStatus.draft && !item.isComplete;
    final header = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Tags([
          SeverityTag(item.severity),
          Tag(item.status == HandoverItemStatus.rejected
              ? 'Kıdemli analist kararı bekleniyor'
              : item.status.label),
          if (missing)
            Tag('Eksik alan var',
                icon: Icons.error_outline, color: context.colors.high),
        ]),
        const SizedBox(height: Gap.s),
        Text(item.incidentTitle, style: context.text.titleMedium),
      ],
    );
    final details = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        NoteView(item.note),
        ..._outcome(context),
        TextButton.icon(
          onPressed: () => context.push(Screens.incident(item.incidentId)),
          icon: const Icon(Icons.open_in_new, size: 18),
          label: const Text('Olayı aç'),
        ),
        ?footer,
      ],
    );
    if (compact) {
      return Padding(
        padding: const EdgeInsets.only(bottom: Gap.m),
        child: Card(
          clipBehavior: Clip.antiAlias,
          child: ExpansionTile(
            shape: const Border(),
            title: header,
            childrenPadding: const EdgeInsets.fromLTRB(Gap.l, 0, Gap.l, Gap.l),
            expandedCrossAxisAlignment: CrossAxisAlignment.start,
            children: [details],
          ),
        ),
      );
    }
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [header, details],
      ),
    );
  }

  List<Widget> _outcome(BuildContext context) {
    final names = context.directory;
    return [
      if (item.readBack != null) Labeled('Geri okuma', item.readBack!),
      if (item.rejectReason != null)
        Labeled('Ret gerekçesi, ${names.nameOf(item.rejectedBy)}',
            item.rejectReason!),
      if (item.decision != null)
        Labeled('${item.decision!.label}, ${names.nameOf(item.decidedBy)}',
            item.decisionReason ?? ''),
    ];
  }
}
