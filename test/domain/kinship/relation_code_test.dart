import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:nasab/domain/kinship/relation_code.dart';

void main() {
  group('RelationCode', () {
    test('wire codes are unique snake_case identifiers', () {
      final RegExp pattern = RegExp(r'^[a-z][a-z0-9_]*$');
      final Set<String> codes = <String>{};
      for (final RelationCode code in RelationCode.values) {
        expect(pattern.hasMatch(code.code), isTrue, reason: code.code);
        expect(codes.add(code.code), isTrue, reason: 'duplicate ${code.code}');
      }
      expect(codes, contains('undetermined'));
    });

    test('covers every stable meaning code in the QA contract', () {
      final Map<String, Object?> contract = jsonDecode(
        utf8.decode(File('qa/contract.json').readAsBytesSync()),
      ) as Map<String, Object?>;
      final Map<String, Object?> dataset =
          contract['dataset']! as Map<String, Object?>;
      final List<Object?> contractCodes =
          dataset['meaningCodes']! as List<Object?>;
      final Set<String> implemented = <String>{
        for (final RelationCode code in RelationCode.values) code.code,
      };

      expect(
        implemented,
        containsAll(contractCodes.cast<String>()),
        reason: 'every contract meaning code must stay addressable',
      );
      expect(contractCodes, contains(RelationCode.undetermined.code));
    });
  });
}
