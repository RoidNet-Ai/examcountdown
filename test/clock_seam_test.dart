import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// A screen that reads DateTime.now() directly cannot be frozen by a test, so
/// any frame of it asserts the day it was shot: a countdown moves one day per
/// day, a "today" line moves with it, and the diff looks like drift with no
/// commit to blame. Every read of the wall clock goes through the one seam in
/// lib/core/clock.dart instead, which the capture tests pin.
void main() {
  const seam = 'lib/core/clock.dart';
  test('lib/ reads the clock through the seam, never DateTime.now()', () {
    final offenders = <String>[];
    for (final entity in Directory('lib').listSync(recursive: true)) {
      if (entity is! File || !entity.path.endsWith('.dart')) continue;
      if (entity.path.replaceAll(r'\', '/').endsWith(seam)) continue;
      if (entity.readAsStringSync().contains('DateTime.now()')) offenders.add(entity.path);
    }
    expect(offenders, isEmpty,
        reason: 'these files read the wall clock directly: ${offenders.join(', ')}. Use the seam in $seam.');
  });
}
