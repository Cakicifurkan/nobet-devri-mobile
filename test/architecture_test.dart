// P-3.4
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('AC-3.18 domain katmanı Flutter ve Firebase içe aktarmaz (KG-13)', () {
    final forbidden = RegExp(
        r'''^import\s+['"]package:(flutter|firebase|cloud_firestore)''',
        multiLine: true);
    final files = Directory('lib/domain')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'))
        .toList();

    expect(files, isNotEmpty);
    final offenders = [
      for (final f in files)
        if (forbidden.hasMatch(f.readAsStringSync())) f.path,
    ];
    expect(offenders, isEmpty);
  });

  test('AC-6.8 katmanlar birbirini doğru yönde içe aktarır (docs/03, 3)', () {
    List<String> offenders(String folder, RegExp forbidden) => [
          for (final f in Directory(folder)
              .listSync(recursive: true)
              .whereType<File>()
              .where((f) => f.path.endsWith('.dart')))
            if (forbidden.hasMatch(f.readAsStringSync())) f.path,
        ];

    expect(
        offenders('lib/presentation',
            RegExp(r"import '(package:(firebase|cloud_firestore)|.*\.\./data/)")),
        isEmpty,
        reason: 'ekranlar Firestore\'a doğrudan erişmez');
    expect(offenders('lib/data', RegExp(r"import '.*presentation/")), isEmpty);
    expect(
        offenders('lib/domain', RegExp(r"import '.*(data|presentation|core)/")),
        isEmpty);
  });
}
