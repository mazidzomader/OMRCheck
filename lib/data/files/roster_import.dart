import 'dart:convert';
import 'dart:typed_data';

import '../models/class_list.dart';
import 'xlsx.dart';

/// Why a class list file couldn't be used.
enum RosterProblem { unreadable, oldExcel, empty }

class RosterException implements Exception {
  const RosterException(this.problem);
  final RosterProblem problem;
}

/// A table read from a CSV or Excel file, with a guess at which columns hold
/// the roll and the name. The teacher can change the guess before importing.
class RosterTable {
  const RosterTable({required this.rows, required this.hasHeader, required this.rollColumn, required this.nameColumn});

  final List<List<String>> rows;
  final bool hasHeader;
  final int rollColumn;

  /// Null when the file has no name column.
  final int? nameColumn;

  int get columnCount => rows.fold(0, (m, r) => r.length > m ? r.length : m);

  Iterable<List<String>> get dataRows => hasHeader ? rows.skip(1) : rows;

  /// The header text, or null when the file has no header.
  String? headerOf(int column) => hasHeader && column < rows.first.length ? rows.first[column] : null;

  String sampleOf(int column) =>
      dataRows.map((r) => _cell(r, column)).firstWhere((v) => v.isNotEmpty, orElse: () => '');

  RosterTable withColumns({required int roll, required int? name}) =>
      RosterTable(rows: rows, hasHeader: hasHeader, rollColumn: roll, nameColumn: name);

  List<Student> get students => ClassList.sortedUnique([
    for (final r in dataRows)
      Student(roll: toWesternDigits(_cell(r, rollColumn)), name: nameColumn == null ? '' : _cell(r, nameColumn!)),
  ]);
}

String _cell(List<String> row, int c) => c < row.length ? row[c].trim() : '';

/// Rolls typed with Bangla digits (০১২) must match the 0–9 printed on the sheet.
String toWesternDigits(String s) =>
    String.fromCharCodes([for (final r in s.runes) r >= 0x09E6 && r <= 0x09EF ? r - 0x09E6 + 0x30 : r]);

RosterTable readRoster(Uint8List bytes) {
  final List<List<String>> rows;
  if (bytes.length > 4 && bytes[0] == 0x50 && bytes[1] == 0x4B) {
    try {
      rows = decodeXlsx(bytes);
    } on XlsxException {
      throw const RosterException(RosterProblem.unreadable);
    }
  } else if (bytes.length > 4 && bytes[0] == 0xD0 && bytes[1] == 0xCF) {
    // Excel 97–2003 (.xls).
    throw const RosterException(RosterProblem.oldExcel);
  } else {
    rows = parseCsv(_decodeText(bytes));
  }
  final filled = [
    for (final r in rows)
      if (r.any((c) => c.trim().isNotEmpty)) r,
  ];
  if (filled.isEmpty) throw const RosterException(RosterProblem.empty);
  return _guessColumns(filled);
}

String _decodeText(Uint8List b) {
  if (b.length >= 2 && b[0] == 0xFF && b[1] == 0xFE) return _utf16(b, Endian.little);
  if (b.length >= 2 && b[0] == 0xFE && b[1] == 0xFF) return _utf16(b, Endian.big);
  if (b.contains(0)) throw const RosterException(RosterProblem.unreadable);
  String text;
  try {
    text = utf8.decode(b);
  } on FormatException {
    text = latin1.decode(b);
  }
  return text.startsWith('\uFEFF') ? text.substring(1) : text;
}

String _utf16(Uint8List b, Endian e) {
  final d = ByteData.sublistView(b);
  return String.fromCharCodes([for (var i = 2; i + 1 < b.length; i += 2) d.getUint16(i, e)]);
}

/// CSV with quoted fields. The separator (comma, semicolon or tab) is the one
/// used most in the first line.
List<List<String>> parseCsv(String text) {
  final firstLine = text.split(RegExp(r'[\r\n]')).firstWhere((l) => l.trim().isNotEmpty, orElse: () => '');
  var sep = ',';
  var best = 0;
  for (final s in [',', ';', '\t']) {
    final n = s.allMatches(firstLine).length;
    if (n > best) {
      best = n;
      sep = s;
    }
  }
  final rows = <List<String>>[];
  var row = <String>[];
  final cell = StringBuffer();
  var quoted = false;
  void endCell() {
    row.add(cell.toString());
    cell.clear();
  }

  void endRow() {
    endCell();
    rows.add(row);
    row = [];
  }

  for (var i = 0; i < text.length; i++) {
    final ch = text[i];
    if (quoted) {
      if (ch == '"') {
        if (i + 1 < text.length && text[i + 1] == '"') {
          cell.write('"');
          i++;
        } else {
          quoted = false;
        }
      } else {
        cell.write(ch);
      }
    } else if (ch == '"' && cell.isEmpty) {
      quoted = true;
    } else if (ch == sep) {
      endCell();
    } else if (ch == '\n') {
      endRow();
    } else if (ch != '\r') {
      cell.write(ch);
    }
  }
  if (cell.isNotEmpty || row.isNotEmpty) endRow();
  return rows;
}

final _rollWords = RegExp(r'\b(roll|id|reg|registration|student id|student no)\b|রোল|আইডি', caseSensitive: false);
final _nameWords = RegExp(r'name|নাম', caseSensitive: false);
final _number = RegExp(r'^[0-9০-৯]+$');

RosterTable _guessColumns(List<List<String>> rows) {
  final columns = rows.fold(0, (m, r) => r.length > m ? r.length : m);
  int? headerColumn(RegExp words) {
    for (var c = 0; c < rows.first.length; c++) {
      if (words.hasMatch(rows.first[c])) return c;
    }
    return null;
  }

  final nameHeader = headerColumn(_nameWords);
  final rollHeader = headerColumn(_rollWords);
  // A first row with no number in it, above rows that have some, is a header.
  bool hasNumber(List<String> r) => r.any((c) => _number.hasMatch(c.trim()));
  final hasHeader =
      nameHeader != null || rollHeader != null || (rows.length > 1 && !hasNumber(rows.first) && hasNumber(rows[1]));
  final data = hasHeader ? rows.skip(1).toList() : rows;

  // Without a header, the roll column has the most distinct numbers. Distinct,
  // because a column such as "Class 9" repeats the same one.
  var roll = rollHeader;
  if (roll == null) {
    var best = -1;
    for (var c = 0; c < columns; c++) {
      if (c == nameHeader) continue;
      final distinct = {
        for (final r in data)
          if (_number.hasMatch(_cell(r, c))) _cell(r, c),
      }.length;
      if (distinct > best) {
        best = distinct;
        roll = c;
      }
    }
  }
  var name = nameHeader;
  if (name == null) {
    var best = 0;
    for (var c = 0; c < columns; c++) {
      if (c == roll) continue;
      final distinct = {
        for (final r in data)
          if (_cell(r, c).isNotEmpty && !_number.hasMatch(_cell(r, c))) _cell(r, c),
      }.length;
      if (distinct > best) {
        best = distinct;
        name = c;
      }
    }
  }
  return RosterTable(rows: rows, hasHeader: hasHeader, rollColumn: roll ?? 0, nameColumn: name);
}
