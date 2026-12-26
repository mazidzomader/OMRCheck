import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:xml/xml.dart';

/// A small Excel (.xlsx) reader and writer: plain tables only, which is all the
/// app needs for exports and class lists (FEATURES.md §3.6, §3.7).

/// One worksheet. Cells are [String], [num] or null.
class XlsxSheet {
  const XlsxSheet(this.name, this.rows, {this.columnWidths = const {}});
  final String name;
  final List<List<Object?>> rows;

  /// Column index → width in characters; others use Excel's default.
  final Map<int, double> columnWidths;
}

/// The file isn't a readable .xlsx workbook.
class XlsxException implements Exception {
  const XlsxException();
}

/// Writes [sheets] to an .xlsx file. The first row of each sheet is a bold,
/// frozen header.
Uint8List encodeXlsx(List<XlsxSheet> sheets) {
  final archive = Archive();
  void add(String path, String xml) => archive.addFile(
    ArchiveFile.bytes(path, utf8.encode('<?xml version="1.0" encoding="UTF-8" standalone="yes"?>$xml')),
  );

  const main = 'http://schemas.openxmlformats.org/spreadsheetml/2006/main';
  const rel = 'http://schemas.openxmlformats.org/officeDocument/2006/relationships';
  const pkgRel = 'http://schemas.openxmlformats.org/package/2006/relationships';
  const ct = 'application/vnd.openxmlformats-officedocument.spreadsheetml';

  add(
    '[Content_Types].xml',
    '<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">'
        '<Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>'
        '<Default Extension="xml" ContentType="application/xml"/>'
        '<Override PartName="/xl/workbook.xml" ContentType="$ct.sheet.main+xml"/>'
        '<Override PartName="/xl/styles.xml" ContentType="$ct.styles+xml"/>'
        '${[for (var i = 1; i <= sheets.length; i++) '<Override PartName="/xl/worksheets/sheet$i.xml" ContentType="$ct.worksheet+xml"/>'].join()}'
        '</Types>',
  );
  add(
    '_rels/.rels',
    '<Relationships xmlns="$pkgRel"><Relationship Id="rId1" Type="$rel/officeDocument" Target="xl/workbook.xml"/>'
        '</Relationships>',
  );
  add(
    'xl/workbook.xml',
    '<workbook xmlns="$main" xmlns:r="$rel"><sheets>'
        '${[for (var i = 0; i < sheets.length; i++) '<sheet name="${_attr(_sheetName(sheets[i].name))}" sheetId="${i + 1}" r:id="rId${i + 1}"/>'].join()}'
        '</sheets></workbook>',
  );
  add(
    'xl/_rels/workbook.xml.rels',
    '<Relationships xmlns="$pkgRel">'
        '${[for (var i = 1; i <= sheets.length; i++) '<Relationship Id="rId$i" Type="$rel/worksheet" Target="worksheets/sheet$i.xml"/>'].join()}'
        '<Relationship Id="rId${sheets.length + 1}" Type="$rel/styles" Target="styles.xml"/>'
        '</Relationships>',
  );
  // Style 0 is plain, style 1 is the bold header.
  add(
    'xl/styles.xml',
    '<styleSheet xmlns="$main">'
        '<fonts count="2"><font><sz val="11"/><name val="Calibri"/></font>'
        '<font><b/><sz val="11"/><name val="Calibri"/></font></fonts>'
        '<fills count="2"><fill><patternFill patternType="none"/></fill>'
        '<fill><patternFill patternType="gray125"/></fill></fills>'
        '<borders count="1"><border><left/><right/><top/><bottom/><diagonal/></border></borders>'
        '<cellStyleXfs count="1"><xf numFmtId="0" fontId="0" fillId="0" borderId="0"/></cellStyleXfs>'
        '<cellXfs count="2"><xf numFmtId="0" fontId="0" fillId="0" borderId="0" xfId="0"/>'
        '<xf numFmtId="0" fontId="1" fillId="0" borderId="0" xfId="0" applyFont="1"/></cellXfs>'
        '<cellStyles count="1"><cellStyle name="Normal" xfId="0" builtinId="0"/></cellStyles>'
        '</styleSheet>',
  );
  for (var i = 0; i < sheets.length; i++) {
    final s = sheets[i];
    final b = StringBuffer(
      '<worksheet xmlns="$main"><sheetViews><sheetView workbookViewId="0">'
      '<pane ySplit="1" topLeftCell="A2" activePane="bottomLeft" state="frozen"/></sheetView></sheetViews>',
    );
    if (s.columnWidths.isNotEmpty) {
      final cols = s.columnWidths.keys.toList()..sort();
      b.write('<cols>');
      for (final c in cols) {
        b.write('<col min="${c + 1}" max="${c + 1}" width="${s.columnWidths[c]}" customWidth="1"/>');
      }
      b.write('</cols>');
    }
    b.write('<sheetData>');
    for (var r = 0; r < s.rows.length; r++) {
      b.write('<row r="${r + 1}">');
      for (var c = 0; c < s.rows[r].length; c++) {
        final v = s.rows[r][c];
        if (v == null || v == '') continue;
        final ref = '${columnName(c)}${r + 1}';
        final style = r == 0 ? ' s="1"' : '';
        if (v is num) {
          b.write('<c r="$ref"$style><v>$v</v></c>');
        } else {
          b.write('<c r="$ref"$style t="inlineStr"><is><t xml:space="preserve">${_text('$v')}</t></is></c>');
        }
      }
      b.write('</row>');
    }
    b.write('</sheetData></worksheet>');
    add('xl/worksheets/sheet${i + 1}.xml', b.toString());
  }
  return ZipEncoder().encodeBytes(archive);
}

/// Reads the first worksheet of an .xlsx file as text cells.
List<List<String>> decodeXlsx(Uint8List bytes) {
  try {
    final zip = ZipDecoder().decodeBytes(bytes);
    XmlDocument? doc(String path) {
      final f = zip.findFile(path);
      return f == null ? null : XmlDocument.parse(utf8.decode(f.readBytes()!));
    }

    final shared = <String>[
      for (final si
          in doc('xl/sharedStrings.xml')?.rootElement.findElements('si', namespaceUri: '*') ?? const <XmlElement>[])
        _runs(si),
    ];
    final sheet = doc(_firstSheetPath(doc) ?? 'xl/worksheets/sheet1.xml');
    if (sheet == null) throw const XlsxException();

    final rows = <List<String>>[];
    for (final row in sheet.findAllElements('row', namespaceUri: '*')) {
      final cells = <String>[];
      for (final c in row.findElements('c', namespaceUri: '*')) {
        final ref = c.getAttribute('r');
        final col = ref == null ? cells.length : columnIndex(ref);
        while (cells.length < col) {
          cells.add('');
        }
        final v = c.getElement('v', namespaceUri: '*')?.innerText ?? '';
        cells.add(switch (c.getAttribute('t')) {
          's' => shared[int.parse(v)],
          'inlineStr' => _runs(c.getElement('is', namespaceUri: '*')!),
          'str' => v,
          _ => _plainNumber(v),
        });
      }
      rows.add(cells);
    }
    return rows;
  } on XlsxException {
    rethrow;
  } catch (_) {
    throw const XlsxException();
  }
}

String? _firstSheetPath(XmlDocument? Function(String) doc) {
  final id = doc('xl/workbook.xml')
      ?.findAllElements('sheet', namespaceUri: '*')
      .firstOrNull
      ?.attributes
      .where((a) => a.name.local == 'id' && a.name.prefix != null)
      .firstOrNull
      ?.value;
  if (id == null) return null;
  for (final r in doc('xl/_rels/workbook.xml.rels')?.rootElement.childElements ?? const <XmlElement>[]) {
    if (r.getAttribute('Id') != id) continue;
    final target = r.getAttribute('Target');
    if (target == null) return null;
    return target.startsWith('/') ? target.substring(1) : 'xl/$target';
  }
  return null;
}

/// Text of a (possibly rich) string, without phonetic hints.
String _runs(XmlElement e) => e
    .findAllElements('t', namespaceUri: '*')
    .where((t) => t.parentElement?.name.local != 'rPh')
    .map((t) => t.innerText)
    .join();

/// Excel stores roll 12 as "12" or "12.0", and long rolls as "2.0261E+9".
String _plainNumber(String v) {
  final d = double.tryParse(v);
  if (d != null && d == d.roundToDouble() && d.abs() < 1e15) return d.toStringAsFixed(0);
  return v;
}

/// 0 → A, 25 → Z, 26 → AA.
String columnName(int index) {
  var i = index, s = '';
  do {
    s = String.fromCharCode(65 + i % 26) + s;
    i = i ~/ 26 - 1;
  } while (i >= 0);
  return s;
}

/// "C7" → 2.
int columnIndex(String ref) {
  var i = 0;
  for (final u in ref.codeUnits) {
    if (u < 65 || u > 90) break;
    i = i * 26 + (u - 64);
  }
  return i - 1;
}

/// Sheet names are limited to 31 characters without []:*?/\.
String _sheetName(String s) {
  final t = s.replaceAll(RegExp(r'[\[\]:*?/\\]'), ' ').trim();
  return t.isEmpty ? 'Sheet' : (t.length > 31 ? t.substring(0, 31) : t);
}

String _text(String s) => s
    .replaceAll(RegExp('[\u0000-\u0008\u000B\u000C\u000E-\u001F]'), '')
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;');

String _attr(String s) => _text(s).replaceAll('"', '&quot;');
