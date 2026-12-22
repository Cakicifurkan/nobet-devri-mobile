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
}
