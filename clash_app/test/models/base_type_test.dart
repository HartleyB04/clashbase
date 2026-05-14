import 'package:clash_app/models/base_type.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('BaseType.fromString', () {
    test('parses all valid type strings', () {
      expect(BaseType.fromString('war'), BaseType.war);
      expect(BaseType.fromString('cwl'), BaseType.cwl);
      expect(BaseType.fromString('ranked'), BaseType.ranked);
      expect(BaseType.fromString('farming'), BaseType.farming);
      expect(BaseType.fromString('fun'), BaseType.fun);
    });

    test('returns war as default for unknown string', () {
      expect(BaseType.fromString('unknown'), BaseType.war);
      expect(BaseType.fromString(''), BaseType.war);
    });
  });

  group('BaseType.label', () {
    test('returns correct display label for each type', () {
      expect(BaseType.war.label, 'War');
      expect(BaseType.cwl.label, 'CWL');
      expect(BaseType.ranked.label, 'Ranked');
      expect(BaseType.farming.label, 'Farming');
      expect(BaseType.fun.label, 'Fun');
    });
  });
}