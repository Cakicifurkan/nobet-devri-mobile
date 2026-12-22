// P-7.1 – Ortak görünümler: docs/05, bölüm 7 ve 8
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/theme.dart';
import '../../domain/models/enums.dart';
import 'labels.dart';
import 'load_cubit.dart';

/// Yükleniyor, hata, boş ve veri görünümlerini tek yerden seçer (SD-22).
class LoadView<C extends StreamCubit<T>, T> extends StatelessWidget {
  const LoadView({super.key, required this.builder, this.isEmpty, this.empty});

  final Widget Function(BuildContext context, T value) builder;
  final bool Function(T value)? isEmpty;
  final Widget? empty;

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<C, LoadState<T>>(builder: (context, state) {
        return switch (state) {
          Loading<T>() => const SkeletonList(),
          LoadFailed<T>(:final message) => MessageView(
              icon: Icons.cloud_off_outlined,
              title: message,
              actionLabel: 'Yeniden dene',
              onAction: () => context.read<C>().retry(),
            ),
          Loaded<T>(:final value) =>
            (isEmpty?.call(value) ?? false) && empty != null
                ? empty!
                : builder(context, value),
        };
      });
}

/// KG-04: 300 ms'den kısa süren yüklemede hiçbir şey yanıp sönmez.
class SkeletonList extends StatefulWidget {
  const SkeletonList({super.key});

  @override
  State<SkeletonList> createState() => _SkeletonListState();
}

class _SkeletonListState extends State<SkeletonList> {
  bool _visible = false;
  late final Timer _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(const Duration(milliseconds: 300),
        () => setState(() => _visible = true));
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_visible) return const SizedBox.shrink();
    return Semantics(
      label: 'Yükleniyor',
      child: ListView(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.all(Gap.l),
        children: [
          for (var i = 0; i < 5; i++)
            Container(
              height: 76,
              margin: const EdgeInsets.only(bottom: Gap.m),
              decoration: BoxDecoration(
                color: context.scheme.surfaceContainerHigh,
                borderRadius: BorderRadius.circular(12),
              ),
            ),
        ],
      ),
    );
  }
}

/// Boş liste, hata ve yetkisiz ekranlarının ortak düzeni: ne oldu, ne yapılır.
class MessageView extends StatelessWidget {
  const MessageView({
    super.key,
    required this.icon,
    required this.title,
    this.body,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String? body;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(Gap.xxl),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 40, color: context.colors.muted),
                const SizedBox(height: Gap.l),
                Text(title,
                    style: context.text.titleMedium,
                    textAlign: TextAlign.center),
                if (body != null) ...[
                  const SizedBox(height: Gap.s),
                  Text(body!,
                      textAlign: TextAlign.center,
                      style: TextStyle(color: context.colors.muted)),
                ],
                if (actionLabel != null) ...[
                  const SizedBox(height: Gap.xl),
                  FilledButton(onPressed: onAction, child: Text(actionLabel!)),
                ],
              ],
            ),
          ),
        ),
      );
}

/// Kaydırılan sayfa gövdesi; geniş ekranda satırlar uzamaz.
class PageList extends StatelessWidget {
  const PageList({super.key, required this.children, this.maxWidth = 720});

  final List<Widget> children;
  final double maxWidth;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, box) {
          final side = box.maxWidth > maxWidth + 2 * Gap.l
              ? (box.maxWidth - maxWidth) / 2
              : Gap.l;
          return ListView(
            padding: EdgeInsets.fromLTRB(side, Gap.s, side, 96),
            children: children,
          );
        },
      );
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key, this.trailing});

  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: Gap.xl, bottom: Gap.s),
        child: Row(
          children: [
            Expanded(
              child: Semantics(
                header: true,
                child: Text(text, style: context.text.titleMedium),
              ),
            ),
            ?trailing,
          ],
        ),
      );
}

class AppCard extends StatelessWidget {
  const AppCard({super.key, required this.child, this.onTap, this.selected = false});

  final Widget child;
  final VoidCallback? onTap;
  final bool selected;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: Gap.m),
        child: Card(
          color: selected ? context.scheme.secondaryContainer : null,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(padding: const EdgeInsets.all(Gap.l), child: child),
          ),
        ),
      );
}

/// Simge ve yazıdan oluşan küçük etiket.
class Tag extends StatelessWidget {
  const Tag(this.label, {super.key, this.icon, this.color});

  final String label;
  final IconData? icon;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final tone = color ?? context.colors.muted;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: Gap.s, vertical: 3),
      decoration: BoxDecoration(
        border: Border.all(color: tone.withValues(alpha: 0.6)),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: tone),
            const SizedBox(width: Gap.xs),
          ],
          Flexible(
            child: Text(label,
                style: context.text.labelMedium?.copyWith(color: tone)),
          ),
        ],
      ),
    );
  }
}

class SeverityTag extends StatelessWidget {
  const SeverityTag(this.severity, {super.key});

  final Severity severity;

  @override
  Widget build(BuildContext context) => Tag(severity.label,
      icon: severity.icon, color: context.colors.of(severity));
}

class StaleNoteTag extends StatelessWidget {
  const StaleNoteTag({super.key});

  @override
  Widget build(BuildContext context) => Tag('Not güncel değil',
      icon: Icons.edit_note, color: context.colors.high);
}

/// Etiketlerin satıra sığmayınca alta geçtiği dizi.
class Tags extends StatelessWidget {
  const Tags(this.children, {super.key});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) =>
      Wrap(spacing: Gap.s, runSpacing: Gap.xs, children: children);
}

class Muted extends StatelessWidget {
  const Muted(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Text(text,
      style:
          context.text.bodyMedium?.copyWith(color: context.colors.muted));
}

/// "Sıradaki adım: ..." gibi başlıklı metin.
class Labeled extends StatelessWidget {
  const Labeled(this.label, this.value, {super.key, this.copyable = false});

  final String label;
  final String value;

  /// Özet gibi elle yazılamayacak değerlerin yanına kopyalama düğmesi koyar.
  final bool copyable;

  @override
  Widget build(BuildContext context) {
    final text = MergeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: context.text.labelMedium
                  ?.copyWith(color: context.colors.muted)),
          const SizedBox(height: 2),
          Text(value.isEmpty ? '—' : value),
        ],
      ),
    );
    return Padding(
      padding: const EdgeInsets.only(top: Gap.s),
      child: copyable
          ? Row(children: [
              Expanded(child: text),
              IconButton(
                tooltip: '$label değerini kopyala',
                icon: const Icon(Icons.copy, size: 20),
                onPressed: () =>
                    Clipboard.setData(ClipboardData(text: value)),
              ),
            ])
          : text,
    );
  }
}

class LoadMore<T> extends StatelessWidget {
  const LoadMore(this.cubit, {super.key});

  final PagedCubit<T> cubit;

  @override
  Widget build(BuildContext context) => cubit.hasMore
      ? Center(
          child: TextButton(
              onPressed: cubit.loadMore, child: const Text('Daha fazla göster')))
      : const SizedBox.shrink();
}
