// P-7.6 – E-13 Kanıt ve zinciri
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/di.dart';
import '../../core/theme.dart';
import '../../domain/models/enums.dart';
import '../../domain/models/evidence.dart';
import '../../domain/models/incident.dart';
import '../../domain/policies/evidence_policy.dart';
import '../../domain/repositories/incident_repository.dart';
import '../../domain/validation/limits.dart' as limits;
import '../session/session_cubit.dart';
import '../shared/actions.dart';
import '../shared/incident_page.dart';
import '../shared/labels.dart';
import '../shared/load_cubit.dart';
import '../shared/views.dart';

String? _checkHash(String? v) =>
    EvidencePolicy.isHash(v ?? '') ? null : EvidencePolicy.hashMessage;

class EvidenceScreen extends StatelessWidget {
  const EvidenceScreen(this.incidentId, {super.key});

  final String incidentId;

  @override
  Widget build(BuildContext context) => IncidentPage(
        id: incidentId,
        title: 'Kanıtlar',
        floating: (context, incident) =>
            incident.status.isOpen && incident.ownerId == context.me.uid
                ? FloatingActionButton.extended(
                    onPressed: () => _add(context, incident),
                    icon: const Icon(Icons.add),
                    label: const Text('Kanıt ekle'))
                : null,
        builder: (context, incident) => MultiBlocProvider(
          providers: [
            BlocProvider(
                create: (_) => StreamCubit<List<Evidence>>(() =>
                    getIt<EvidenceRepository>().watchEvidence(incident))),
            BlocProvider(
                create: (_) => StreamCubit<List<CustodyEvent>>(() =>
                    getIt<EvidenceRepository>().watchCustody(incident))),
          ],
          child: LoadView<StreamCubit<List<Evidence>>, List<Evidence>>(
            isEmpty: (list) => list.isEmpty,
            empty: MessageView(
              icon: Icons.inventory_2_outlined,
              title: 'Kanıt eklenmedi',
              body: 'Uygulama dosyayı saklamaz; kanıtın kimliğini, özetini ve '
                  'kimin elinde olduğunu izler.',
              actionLabel: incident.status.isOpen &&
                      incident.ownerId == context.me.uid
                  ? 'Kanıt ekle'
                  : null,
              onAction: () => _add(context, incident),
            ),
            builder: (context, list) => PageList(children: [
              Muted('Şu an elinde bulunduran: '
                  '${context.directory.nameOf(incident.ownerId)}'),
              const SizedBox(height: Gap.m),
              for (final e in list)
                _EvidenceCard(e, incident, key: ValueKey(e.id)),
            ]),
          ),
        ),
      );

  Future<void> _add(BuildContext context, Incident incident) async {
    final me = context.me;
    final name = TextEditingController();
    final hash = TextEditingController();
    final place = TextEditingController();
    final description = TextEditingController();
    EvidenceType? type;
    var collectedAt = DateTime.now();
    await showFormSheet(
      context,
      title: 'Kanıt ekle',
      intro: 'Kaydedilen kanıt değiştirilemez ve silinemez.',
      submitLabel: 'Kaydet',
      success: 'Kanıt zincire eklendi.',
      fields: (context, setState) => Column(children: [
        AppTextField(
            controller: name,
            label: 'Kanıt adı',
            helper: 'Örnek: auth.log',
            range: limits.Limits.evidenceName),
        ChoiceField<EvidenceType>(
            label: 'Tür',
            values: EvidenceType.values,
            labelOf: (v) => v.label,
            value: type,
            error: 'Kanıt türünü seç.',
            onChanged: (v) => type = v),
        AppTextField(
            controller: hash,
            label: 'SHA-256 özeti',
            helper: 'Windows: certutil -hashfile dosya SHA256',
            validator: _checkHash,
            lines: 2),
        AppTextField(
            controller: place,
            label: 'Alındığı yer',
            helper: 'Örnek: srv-web-01:/var/log',
            range: limits.Limits.sourceLocation),
        AppTextField(
            controller: description,
            label: 'Açıklama (isteğe bağlı)',
            range: const limits.TextRange(
                0, 1000, 'Açıklama 1000 karakteri geçemez.'),
            lines: 2),
        ListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Alınma anı'),
          subtitle: Text(Dates.full(collectedAt)),
          trailing: const Icon(Icons.edit_calendar),
          onTap: () async {
            final day = await showDatePicker(
                context: context,
                initialDate: collectedAt,
                firstDate: DateTime(collectedAt.year - 2),
                lastDate: DateTime.now());
            if (day == null || !context.mounted) return;
            final time = await showTimePicker(
                context: context,
                initialTime: TimeOfDay.fromDateTime(collectedAt));
            if (time == null) return;
            setState(() => collectedAt = DateTime(
                day.year, day.month, day.day, time.hour, time.minute));
          },
        ),
        const SizedBox(height: Gap.l),
      ]),
      onSubmit: () => getIt<EvidenceRepository>().add(
          me,
          incident.id,
          Evidence(
              id: '',
              incidentId: incident.id,
              name: name.text,
              type: type!,
              sha256: hash.text,
              sourceLocation: place.text,
              description: description.text,
              collectedAt: collectedAt,
              collectedBy: me.uid)),
    );
  }
}

class _EvidenceCard extends StatelessWidget {
  const _EvidenceCard(this.evidence, this.incident, {super.key});

  final Evidence evidence;
  final Incident incident;

  @override
  Widget build(BuildContext context) {
    final names = context.directory;
    final canAct = incident.status.isOpen &&
        incident.ownerId == context.me.uid &&
        !evidence.voided;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Tags([
            Tag(evidence.type.label),
            if (evidence.voided)
              Tag('Geçersiz', icon: Icons.block, color: context.colors.high),
          ]),
          const SizedBox(height: Gap.s),
          Text(evidence.name,
              style: context.text.titleMedium?.copyWith(
                  decoration: evidence.voided
                      ? TextDecoration.lineThrough
                      : null)),
          Labeled('SHA-256', evidence.sha256, copyable: true),
          Labeled('Alındığı yer', evidence.sourceLocation),
          Labeled('Alan kişi', '${names.nameOf(evidence.collectedBy)}, '
              '${Dates.full(evidence.collectedAt)}'),
          if (evidence.description.isNotEmpty)
            Labeled('Açıklama', evidence.description),
          if (evidence.voided)
            Labeled('Geçersiz sayma gerekçesi', evidence.voidReason ?? ''),
          if (canAct) ...[
            const SizedBox(height: Gap.m),
            Wrap(spacing: Gap.s, runSpacing: Gap.s, children: [
              OutlinedButton(
                  onPressed: () => _verify(context),
                  child: const Text('Özeti doğrula')),
              TextButton(
                onPressed: () => askReason(
                  context,
                  title: 'Kanıtı geçersiz say',
                  intro: 'Kayıt silinmez, gerekçesiyle birlikte işaretlenir. '
                      'Geri alınamaz.',
                  submitLabel: 'Geçersiz say',
                  success: 'Kanıt geçersiz sayıldı.',
                  onSubmit: (reason) => getIt<EvidenceRepository>()
                      .voidEvidence(context.me, evidence, reason),
                ),
                child: const Text('Geçersiz say'),
              ),
            ]),
          ],
          const SizedBox(height: Gap.m),
          Text('Zincir', style: context.text.titleSmall),
          _Chain(evidence),
        ],
      ),
    );
  }

  Future<void> _verify(BuildContext context) async {
    final me = context.me;
    final hash = TextEditingController();
    var matched = false;
    final done = await showFormSheet(
      context,
      title: 'Özeti doğrula',
      intro: 'Elindeki dosyanın özetini yeniden hesaplayıp yaz. Sonuç ne '
          'olursa olsun zincire eklenir.',
      submitLabel: 'Karşılaştır',
      fields: (context, setState) => AppTextField(
          controller: hash,
          label: 'Yeniden hesaplanan SHA-256',
          validator: _checkHash,
          lines: 2),
      onSubmit: () async => matched = await getIt<EvidenceRepository>()
          .verify(me, evidence, hash.text),
    );
    if (done && context.mounted) {
      showMessage(
          context,
          matched
              ? 'Özet eşleşti. Kanıt değişmemiş.'
              : 'Özet eşleşmedi. Dosya değişmiş olabilir.');
    }
  }
}

/// FR-57
class _Chain extends StatelessWidget {
  const _Chain(this.evidence);

  final Evidence evidence;

  @override
  Widget build(BuildContext context) => BlocBuilder<
          StreamCubit<List<CustodyEvent>>, LoadState<List<CustodyEvent>>>(
        builder: (context, state) => switch (state) {
          Loading<List<CustodyEvent>>() => const SizedBox(height: 48),
          LoadFailed<List<CustodyEvent>>(:final message) => Muted(message),
          Loaded<List<CustodyEvent>>(:final value) => Column(children: [
              for (final link in value.where((l) => l.covers(evidence)))
                _Link(link),
            ]),
        },
      );
}

class _Link extends StatelessWidget {
  const _Link(this.link);

  final CustodyEvent link;

  @override
  Widget build(BuildContext context) {
    final names = context.directory;
    final moved = link.type == CustodyType.transferred;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Gap.s),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(link.type.icon,
              size: 20,
              color: link.type == CustodyType.hashMismatch
                  ? context.colors.critical
                  : context.colors.muted),
          const SizedBox(width: Gap.m),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(moved
                    ? '${names.nameOf(link.fromUserId)} → '
                        '${names.nameOf(link.toUserId)}'
                    : link.type.label),
                Text(link.reason),
                Muted('${names.nameOf(link.actorId)}, ${Dates.full(link.at)}'),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
