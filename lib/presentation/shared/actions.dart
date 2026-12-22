// P-7.1 – Yazma işlemlerinin ortak davranışı: kilit, bekleme, hata mesajı (SD-14)
import 'package:flutter/material.dart';

import '../../core/failures.dart';
import '../../core/theme.dart';
import '../../domain/validation/limits.dart' as limits;

void showMessage(BuildContext context, String message) =>
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));

/// İşlemi çalıştırır; hata olursa kullanıcının anlayacağı metni gösterir.
/// Başarılıysa true döner.
Future<bool> attempt(BuildContext context, Future<void> Function() action,
    {String? success}) async {
  final messenger = ScaffoldMessenger.of(context);
  void show(String text) => messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));
  try {
    await action();
    if (success != null) show(success);
    return true;
  } catch (error) {
    show(Failure.messageOf(error));
    return false;
  }
}

enum ButtonKind { filled, outlined, text }

/// İşlem sürerken kilitlenir; art arda basış tek istek üretir.
class ActionButton extends StatefulWidget {
  const ActionButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.success,
    this.onDone,
    this.icon,
    this.kind = ButtonKind.filled,
  });

  final String label;

  /// Boşsa düğme kapalıdır.
  final Future<void> Function()? onPressed;
  final String? success;
  final VoidCallback? onDone;
  final IconData? icon;
  final ButtonKind kind;

  @override
  State<ActionButton> createState() => _ActionButtonState();
}

class _ActionButtonState extends State<ActionButton> {
  bool _busy = false;

  Future<void> _run() async {
    setState(() => _busy = true);
    final ok =
        await attempt(context, widget.onPressed!, success: widget.success);
    if (mounted) setState(() => _busy = false);
    if (ok) widget.onDone?.call();
  }

  @override
  Widget build(BuildContext context) {
    final onPressed = _busy || widget.onPressed == null ? null : _run;
    final child = Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (_busy) ...[
          const SizedBox.square(
              dimension: 18, child: CircularProgressIndicator(strokeWidth: 2)),
          const SizedBox(width: Gap.s),
        ] else if (widget.icon != null) ...[
          Icon(widget.icon, size: 18),
          const SizedBox(width: Gap.s),
        ],
        Flexible(child: Text(widget.label, textAlign: TextAlign.center)),
      ],
    );
    return switch (widget.kind) {
      ButtonKind.filled => FilledButton(onPressed: onPressed, child: child),
      ButtonKind.outlined => OutlinedButton(onPressed: onPressed, child: child),
      ButtonKind.text => TextButton(onPressed: onPressed, child: child),
    };
  }
}

/// Alttan açılan form. Kaydetme başarısızsa yazılanlar korunur ve neden
/// kaydedilmediği formun içinde yazar.
Future<bool> showFormSheet(
  BuildContext context, {
  required String title,
  required String submitLabel,
  required Widget Function(BuildContext context, StateSetter setState) fields,
  required Future<void> Function() onSubmit,
  String? intro,
  String? success,
}) async {
  final result = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    constraints: const BoxConstraints(maxWidth: 640),
    builder: (_) => _FormSheet(
      title: title,
      intro: intro,
      submitLabel: submitLabel,
      fields: fields,
      onSubmit: onSubmit,
    ),
  );
  if (result == true && success != null && context.mounted) {
    showMessage(context, success);
  }
  return result ?? false;
}

class _FormSheet extends StatefulWidget {
  const _FormSheet({
    required this.title,
    required this.submitLabel,
    required this.fields,
    required this.onSubmit,
    this.intro,
  });

  final String title;
  final String? intro;
  final String submitLabel;
  final Widget Function(BuildContext context, StateSetter setState) fields;
  final Future<void> Function() onSubmit;

  @override
  State<_FormSheet> createState() => _FormSheetState();
}

class _FormSheetState extends State<_FormSheet> {
  final _form = GlobalKey<FormState>();
  bool _busy = false;
  String? _error;

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.onSubmit();
      if (mounted) Navigator.pop(context, true);
    } catch (error) {
      if (mounted) setState(() => _error = Failure.messageOf(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Padding(
        padding:
            EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
        child: Form(
          key: _form,
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.fromLTRB(Gap.l, 0, Gap.l, Gap.xl),
            children: [
              Text(widget.title, style: context.text.titleLarge),
              if (widget.intro != null) ...[
                const SizedBox(height: Gap.s),
                Text(widget.intro!),
              ],
              const SizedBox(height: Gap.l),
              widget.fields(context, setState),
              if (_error != null) ErrorNote(_error!),
              SubmitButton(
                  label: widget.submitLabel, busy: _busy, onPressed: _submit),
            ],
          ),
        ),
      );
}

/// Formun içindeki hata satırı; ekran okuyucu kendiliğinden okur.
class ErrorNote extends StatelessWidget {
  const ErrorNote(this.message, {super.key});

  final String message;

  @override
  Widget build(BuildContext context) => Semantics(
        liveRegion: true,
        child: Padding(
          padding: const EdgeInsets.only(bottom: Gap.l),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.error_outline, color: context.scheme.error, size: 20),
              const SizedBox(width: Gap.s),
              Expanded(
                  child: Text(message,
                      style: TextStyle(color: context.scheme.error))),
            ],
          ),
        ),
      );
}

class SubmitButton extends StatelessWidget {
  const SubmitButton(
      {super.key,
      required this.label,
      required this.busy,
      required this.onPressed});

  final String label;
  final bool busy;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => FilledButton(
        onPressed: busy ? null : onPressed,
        child: busy
            ? const SizedBox.square(
                dimension: 20,
                child: CircularProgressIndicator(
                    strokeWidth: 2, semanticsLabel: 'Kaydediliyor'))
            : Text(label),
      );
}

/// Tek gerekçe alanı olan form; ret, karar, atama gibi işlemler kullanır.
Future<bool> askReason(
  BuildContext context, {
  required String title,
  required String submitLabel,
  required Future<void> Function(String reason) onSubmit,
  String label = 'Gerekçe',
  String? intro,
  String? success,
}) async {
  final controller = TextEditingController();
  final done = await showFormSheet(
    context,
    title: title,
    intro: intro,
    submitLabel: submitLabel,
    success: success,
    fields: (context, setState) => AppTextField(
      controller: controller,
      label: label,
      range: limits.Limits.reason,
      lines: 4,
      autofocus: true,
    ),
    onSubmit: () => onSubmit(controller.text),
  );
  return done;
}

Future<bool> confirm(BuildContext context,
    {required String title, required String body, required String yes}) async {
  final answer = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: Text(body),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Vazgeç')),
        FilledButton(
            onPressed: () => Navigator.pop(context, true), child: Text(yes)),
      ],
    ),
  );
  return answer ?? false;
}

/// Sınırı ve hata metni docs/02 bölüm 4'ten gelen alan.
class AppTextField extends StatelessWidget {
  const AppTextField({
    super.key,
    required this.controller,
    required this.label,
    this.range,
    this.validator,
    this.helper,
    this.lines = 1,
    this.obscure = false,
    this.autofocus = false,
    this.keyboard,
    this.autofill,
    this.onChanged,
  });

  final TextEditingController controller;
  final String label;
  final limits.TextRange? range;
  final String? Function(String?)? validator;
  final String? helper;
  final int lines;
  final bool obscure;
  final bool autofocus;
  final TextInputType? keyboard;
  final Iterable<String>? autofill;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: Gap.l),
        child: TextFormField(
          controller: controller,
          validator: validator ?? range?.check,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          minLines: lines > 1 ? 2 : 1,
          maxLines: obscure ? 1 : (lines > 1 ? lines + 2 : 1),
          maxLength: lines > 1 ? range?.max : null,
          obscureText: obscure,
          autofocus: autofocus,
          keyboardType:
              keyboard ?? (lines > 1 ? TextInputType.multiline : null),
          textInputAction:
              lines > 1 ? TextInputAction.newline : TextInputAction.next,
          autofillHints: autofill,
          onChanged: onChanged,
          decoration: InputDecoration(
              labelText: label, helperText: helper, alignLabelWithHint: true),
        ),
      );
}

/// Kod listesinden seçim.
class ChoiceField<T> extends StatelessWidget {
  const ChoiceField({
    super.key,
    required this.label,
    required this.values,
    required this.labelOf,
    required this.value,
    required this.onChanged,
    this.error = 'Bir seçenek seç.',
  });

  final String label;
  final List<T> values;
  final String Function(T) labelOf;
  final T? value;
  final ValueChanged<T?> onChanged;
  final String error;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: Gap.l),
        child: DropdownButtonFormField<T>(
          initialValue: values.contains(value) ? value : null,
          isExpanded: true,
          decoration: InputDecoration(labelText: label),
          items: [
            for (final v in values)
              DropdownMenuItem(
                  value: v,
                  child: Text(labelOf(v), overflow: TextOverflow.ellipsis)),
          ],
          validator: (v) => v == null ? error : null,
          onChanged: onChanged,
        ),
      );
}
