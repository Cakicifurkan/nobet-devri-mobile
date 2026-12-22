// P-7.5
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme.dart';
import '../../domain/models/incident.dart';
import '../../domain/policies/access_policy.dart';
import '../session/session_cubit.dart';
import '../shared/labels.dart';
import '../shared/views.dart';

class IncidentCard extends StatelessWidget {
  const IncidentCard(this.incident,
      {super.key, this.onTap, this.selected = false});

  final Incident incident;
  final VoidCallback? onTap;
  final bool selected;

  @override
  Widget build(BuildContext context) => AppCard(
        selected: selected,
        onTap: onTap ?? () => context.push(Screens.incident(incident.id)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Tags([
              SeverityTag(incident.severity),
              Tag(incident.status.label),
              if (incident.status.isOpen && incident.isNoteStale)
                const StaleNoteTag(),
            ]),
            const SizedBox(height: Gap.s),
            Text(incident.title, style: context.text.titleMedium),
            const SizedBox(height: 2),
            Muted('${incident.code}, '
                '${context.directory.nameOf(incident.ownerId)}, '
                '${Dates.ago(incident.lastActivityAt, DateTime.now())}'),
          ],
        ),
      );
}
