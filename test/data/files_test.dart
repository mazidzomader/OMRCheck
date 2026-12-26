import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:omr_check/data/app_lock.dart';
import 'package:omr_check/data/files/roster_import.dart';
import 'package:omr_check/data/files/xlsx.dart';
import 'package:omr_check/data/models/class_list.dart';

Uint8List _utf8(String s) => Uint8List.fromList(utf8.encode(s));
List<(String, String)> _pairs(RosterTable t) => [for (final s in t.students) (s.roll, s.name)];

void main() {
  group('class list import', () {
    test('Excel file made by another program: headers, Bangla names and digits', () {
      final t = readRoster(File('test/fixtures/roster_openpyxl.xlsx').readAsBytesSync());
      expect(t.hasHeader, isTrue);
      expect(t.headerOf(t.rollColumn), 'Roll No');
      expect(_pairs(t), [('7', 'Zoya'), ('101', 'রহিম উদ্দিন'), ('0102', 'Karim, Abdul'), ('103', 'Mina "M" Das')]);
    });

    test('CSV with a header, quotes and a byte-order mark', () {
      final t = readRoster(_utf8('\uFEFFName,Roll\r\n"Das, Mina",12\r\nRahim,3\r\n'));
      expect(_pairs(t), [('3', 'Rahim'), ('12', 'Das, Mina')]);
    });

    test('CSV without a header: numbers are the roll, text is the name', () {
      final t = readRoster(_utf8('Class 9;Rahim;21\nClass 9;Karim;22\n'));
      expect(t.hasHeader, isFalse);
      expect(_pairs(t), [('21', 'Rahim'), ('22', 'Karim')]);
    });

    test('the teacher can pick other columns', () {
      final t = readRoster(_utf8('Roll,Board no,Name\n1,900,Rahim\n2,901,Karim\n')).withColumns(roll: 1, name: 2);
      expect(_pairs(t), [('900', 'Rahim'), ('901', 'Karim')]);
    });

    test('Bangla headers, and UTF-16 text from Excel', () {
      const text = 'রোল\tনাম\n১২\tরহিম\n';
      final b = BytesBuilder()..add([0xFF, 0xFE]);
      for (final u in text.codeUnits) {
        b.add([u & 0xFF, u >> 8]);
      }
      expect(_pairs(readRoster(b.toBytes())), [('12', 'রহিম')]);
    });

    test('a repeated roll is kept once', () {
      expect(_pairs(readRoster(_utf8('roll,name\n5,Old\n005,New\n'))), [('005', 'New')]);
    });

    test('files that cannot be used say why', () {
      RosterProblem? problem(List<int> b) {
        try {
          readRoster(Uint8List.fromList(b));
          return null;
        } on RosterException catch (e) {
          return e.problem;
        }
      }

      expect(problem([0xD0, 0xCF, 0x11, 0xE0, 0, 0]), RosterProblem.oldExcel);
      expect(problem([0x50, 0x4B, 3, 4, 9, 9, 9]), RosterProblem.unreadable);
      expect(problem([1, 0, 0, 2, 0]), RosterProblem.unreadable);
      expect(problem(utf8.encode('\n , \n')), RosterProblem.empty);
    });
  });

  test('rolls compare without leading zeros and sort by number', () {
    expect(normalizeRoll('000012'), '12');
    expect(normalizeRoll('0'), '0');
    expect(['10', '9', 'B2', '007']..sort(compareRolls), ['007', '9', '10', 'B2']);
  });

  test('Excel export round trip keeps numbers as numbers and text as typed', () {
    final bytes = encodeXlsx([
      const XlsxSheet('Results: 9/A', [
        ['Roll', 'Name', 'Score'],
        ['00012', 'রহিম <&> "x"', -0.5],
        ['13', null, 7],
      ]),
      const XlsxSheet('Questions', [
        ['Question'],
        [1],
      ]),
    ]);
    expect(decodeXlsx(bytes), [
      ['Roll', 'Name', 'Score'],
      ['00012', 'রহিম <&> "x"', '-0.5'],
      ['13', '', '7'],
    ]);
    final out = Directory('build/test_out')..createSync(recursive: true);
    File('${out.path}/export.xlsx').writeAsBytesSync(bytes);
  });

  test('Excel column names', () {
    expect([0, 25, 26, 701, 702].map(columnName), ['A', 'Z', 'AA', 'ZZ', 'AAA']);
    for (final i in [0, 25, 26, 113, 701, 702]) {
      expect(columnIndex('${columnName(i)}9'), i);
    }
  });

  test('PIN: right one opens, wrong one does not, and the PIN is not stored', () {
    final stored = PinHash.create('2580').toString();
    expect(stored, isNot(contains('2580')));
    expect(PinHash.parse(stored).matches('2580'), isTrue);
    expect(PinHash.parse(stored).matches('2581'), isFalse);
    expect(PinHash.create('2580').toString(), isNot(stored), reason: 'salted');
  });
}
