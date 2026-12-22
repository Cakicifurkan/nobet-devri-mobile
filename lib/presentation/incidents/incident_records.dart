// P-7.5 – Etkilenen varlıklar ve tehlike göstergeleri (FR-64 – FR-68)
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/di.dart';
import '../../core/theme.dart';
import '../../domain/models/enums.dart';
import '../../domain/models/incident.dart';
import '../../domain/repositories/incident_repository.dart';
import '../../domain/rule_violation.dart';
import '../../domain/validation/indicator_parser.dart';
import '../../domain/validation/limits.dart' as limits;
import '../session/session_cubit.dart';
import '../shared/actions.dart';
import '../shared/labels.dart';
import '../shared/load_cubit.dart';
import '../shared/views.dart';
import 'incident_card.dart';

/// Başlık, "Ekle" düğmesi ve satırlardan oluşan ortak bölüm.
class _Records<T> extends StatelessWidget {
  const _Records({
    required this.title,
    required this.emptyText,
    required this.source,
    required this.row,
    required this.onAdd,
  });

  final String title;
  final String emptyText;
  final Stream<List<T>> Function() source;
  final Widget Function(BuildContext context, T value) row;
  final VoidCallback? onAdd;

  @override
  Widget build(BuildContext context) => BlocProvider(
        create: (_) => StreamCubit<List<T>>(source),
        child: BlocBuilder<StreamCubit<List<T>>, LoadState<List<T>>>(
          builder: (context, state) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SectionTitle(title,
                  trailing: onAdd == null
                      ? null
                      : TextButton(onPressed: onAdd, child: const Text('Ekle'))),
              ...switch (state) {
                Loading<List<T>>() => const [SizedBox(height: 48)],
                LoadFailed<List<T>>(:final message) => [Muted(message)],
                Loaded<List<T>>(:final value) when value.isEmpty => [
                    Muted(emptyText)
                  ],
                Loaded<List<T>>(:final value) => [
                    for (final v in value) row(context, v)
                  ],
              },
            ],
          ),
        ),
      );
}

class AssetSection extends StatelessWidget {
  const AssetSection(this.incident, {super.key, required this.canEdit});

  final Incident incident;
  final bool canEdit;

  @override
  Widget build(BuildContext context) {
    final repository = getIt<IncidentRepository>();
    return _Records<Asset>(
      title: 'Etkilenen varlıklar',
      emptyText: 'Varlık eklenmedi.',
      source: () => repository.watchAssets(incident),
      onAdd: canEdit ? () => _edit(context) : null,
      row: (context, asset) => ListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(asset.name),
        subtitle: Text('${asset.type.label}, ${asset.criticality.label}'),
        onTap: canEdit ? () => _edit(context, asset) : null,
        trailing: canEdit
            ? IconButton(
                tooltip: '${asset.name} varlığını sil',
                icon: const Icon(Icons.delete_outline),
                onPressed: () => attempt(context,
                    () => repository.deleteAsset(context.me, incident, asset),
                    success: 'Varlık silindi.'),
              )
            : null,
      ),
    );
  }

  Future<void> _edit(BuildContext context, [Asset? existing]) async {
    final me = context.me;
    final name = TextEditingController(text: existing?.name);
    var type = existing?.type;
    var criticality = existing?.criticality;
    await showFormSheet(
      context,
      title: existing == null ? 'Varlık ekle' : 'Varlığı düzenle',
      submitLabel: 'Kaydet',
      fields: (context, setState) => Column(children: [
        AppTextField(
            controller: name,
            label: 'Varlık adı',
            helper: 'Örnek: srv-web-01',
            range: limits.Limits.assetName),
        ChoiceField<AssetType>(
            label: 'Tür',
            values: AssetType.values,
            labelOf: (v) => v.label,
            value: type,
            error: 'Varlık türünü seç.',
            onChanged: (v) => type = v),
        ChoiceField<Criticality>(
            label: 'Kritiklik',
            values: Criticality.values,
            labelOf: (v) => v.label,
            value: criticality,
            error: 'Varlığın kritikliğini seç.',
            onChanged: (v) => criticality = v),
      ]),
      onSubmit: () => getIt<IncidentRepository>().saveAsset(
          me,
          incident,
          Asset(
              id: existing?.id ?? '',
              name: name.text,
              type: type!,
              criticality: criticality!)),
    );
  }
}

class IndicatorSection extends StatelessWidget {
  const IndicatorSection(this.incident, {super.key, required this.canEdit});

  final Incident incident;
  final bool canEdit;

  @override
  Widget build(BuildContext context) {
    final repository = getIt<IncidentRepository>();
    return _Records<Indicator>(
      title: 'Tehlike göstergeleri (IOC)',
      emptyText: 'Gösterge eklenmedi.',
      source: () => repository.watchIndicators(incident),
      onAdd: canEdit ? () => _add(context) : null,
      row: (context, ioc) => ListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(ioc.value, maxLines: 2, overflow: TextOverflow.ellipsis),
        subtitle: Text(ioc.type.label),
        onTap: () => _sightings(context, ioc),
        trailing: canEdit
            ? IconButton(
                tooltip: '${ioc.value} göstergesini sil',
                icon: const Icon(Icons.delete_outline),
                onPressed: () => attempt(context,
                    () => repository.deleteIndicator(context.me, incident, ioc),
                    success: 'Gösterge silindi.'),
              )
            : const Icon(Icons.chevron_right),
      ),
    );
  }

  Future<void> _add(BuildContext context) async {
    final me = context.me;
    final value = TextEditingController();
    IndicatorType? type;
    await showFormSheet(
      context,
      title: 'Gösterge ekle',
      submitLabel: 'Ekle',
      fields: (context, setState) => Column(children: [
        ChoiceField<IndicatorType>(
            label: 'Tür',
            values: IndicatorType.values,
            labelOf: (v) => v.label,
            value: type,
            error: 'Gösterge türünü seç.',
            onChanged: (v) => type = v),
        AppTextField(
          controller: value,
          label: 'Değer',
          helper: '"hxxp" ve "[.]" ile yazılmış değer kendiliğinden düzelir.',
          validator: (v) {
            if (type == null) return null;
            try {
              IndicatorParser.parse(type!, v ?? '');
              return null;
            } on RuleViolation catch (e) {
              return e.message;
            }
          },
        ),
      ]),
      onSubmit: () => getIt<IncidentRepository>()
          .addIndicator(me, incident, type!, value.text),
    );
  }

  /// FR-67
  void _sightings(BuildContext context, Indicator ioc) {
    final future = getIt<IncidentRepository>().sightings(incident, ioc);
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      useSafeArea: true,
      constraints: const BoxConstraints(maxWidth: 640),
      builder: (context) => FutureBuilder(
        future: future,
        builder: (context, snapshot) => ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(Gap.l, 0, Gap.l, Gap.xl),
          children: [
            Labeled(ioc.type.label, ioc.value, copyable: true),
            const SectionTitle('Aynı göstergenin görüldüğü diğer olaylar'),
            if (snapshot.hasError)
              const Muted('Liste alınamadı. Yeniden dene.')
            else if (!snapshot.hasData)
              const LinearProgressIndicator()
            else if (snapshot.data!.isEmpty)
              const Muted('Ekipte başka bir olayda görülmedi.')
            else
              for (final i in snapshot.data!) IncidentCard(i),
          ],
        ),
      ),
    );
  }
}
