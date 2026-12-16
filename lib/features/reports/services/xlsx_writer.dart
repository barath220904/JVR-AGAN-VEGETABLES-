import 'dart:convert';
import 'dart:typed_data';

/// A percentage cell. [value] is a fraction, 0.0 - 1.0.
class Percent {
  const Percent(this.value);
  final double value;
}

/// One worksheet: its name, column widths and rows.
class Sheet {
  const Sheet({required this.name, required this.widths, required this.rows});

  final String name;
  final List<int> widths;

  /// The first row is the bold heading. Cells are [num], [Percent] or text.
  final List<List<Object>> rows;
}

/// A small .xlsx writer: an .xlsx file is a zip of XML parts, stored here without compression.
abstract final class XlsxWriter {
  static const mimeType = 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet';

  /// XML header and namespaces required by the file format.
  static const _head = '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>';
  static const _main = 'http://schemas.openxmlformats.org/spreadsheetml/2006/main';
  static const _rel = 'http://schemas.openxmlformats.org/officeDocument/2006/relationships';
  static const _pkg = 'http://schemas.openxmlformats.org/package/2006';
  static const _type = 'application/vnd.openxmlformats-officedocument.spreadsheetml';

  /// Makes text safe to put inside XML.
  static String _escape(String v) =>
      v.replaceAll('&', '&amp;').replaceAll('<', '&lt;').replaceAll('>', '&gt;').replaceAll('"', '&quot;');

  // Style 1 = bold heading, style 2 = percentage.
  static String _cell(Object v, bool heading) => switch (v) {
        num n => '<c><v>$n</v></c>',
        Percent p => '<c s="2"><v>${p.value}</v></c>',
        _ => '<c t="inlineStr"${heading ? ' s="1"' : ''}><is><t>${_escape('$v')}</t></is></c>',
      };

  /// The XML of one worksheet.
  static String _sheet(Sheet s) {
    final cols = [
      for (var i = 0; i < s.widths.length; i++)
        '<col min="${i + 1}" max="${i + 1}" width="${s.widths[i]}" customWidth="1"/>',
    ].join();
    final rows = [
      for (var n = 0; n < s.rows.length; n++) '<row>${s.rows[n].map((v) => _cell(v, n == 0)).join()}</row>',
    ].join();
    return '$_head<worksheet xmlns="$_main"><cols>$cols</cols><sheetData>$rows</sheetData></worksheet>';
  }

  /// Builds the whole .xlsx file in memory from the sheets.
  static Uint8List build(List<Sheet> sheets) {
    String each(String Function(int n, Sheet s) f) => [for (var i = 0; i < sheets.length; i++) f(i + 1, sheets[i])].join();

    final files = <(String, String)>[
      (
        '[Content_Types].xml',
        '$_head<Types xmlns="$_pkg/content-types">'
            '<Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>'
            '<Default Extension="xml" ContentType="application/xml"/>'
            '<Override PartName="/xl/workbook.xml" ContentType="$_type.sheet.main+xml"/>'
            '<Override PartName="/xl/styles.xml" ContentType="$_type.styles+xml"/>'
            '${each((n, _) => '<Override PartName="/xl/worksheets/sheet$n.xml" ContentType="$_type.worksheet+xml"/>')}'
            '</Types>'
      ),
      (
        '_rels/.rels',
        '$_head<Relationships xmlns="$_pkg/relationships">'
            '<Relationship Id="rId1" Type="$_rel/officeDocument" Target="xl/workbook.xml"/></Relationships>'
      ),
      (
        'xl/workbook.xml',
        '$_head<workbook xmlns="$_main" xmlns:r="$_rel"><sheets>'
            '${each((n, s) => '<sheet name="${_escape(s.name)}" sheetId="$n" r:id="rId$n"/>')}'
            '</sheets></workbook>'
      ),
      (
        'xl/_rels/workbook.xml.rels',
        '$_head<Relationships xmlns="$_pkg/relationships">'
            '${each((n, _) => '<Relationship Id="rId$n" Type="$_rel/worksheet" Target="worksheets/sheet$n.xml"/>')}'
            '<Relationship Id="rId${sheets.length + 1}" Type="$_rel/styles" Target="styles.xml"/></Relationships>'
      ),
      (
        'xl/styles.xml',
        '$_head<styleSheet xmlns="$_main">'
            '<fonts count="2"><font><sz val="11"/><name val="Calibri"/></font>'
            '<font><b/><sz val="11"/><name val="Calibri"/></font></fonts>'
            '<fills count="2"><fill><patternFill patternType="none"/></fill><fill><patternFill patternType="gray125"/></fill></fills>'
            '<borders count="1"><border/></borders><cellStyleXfs count="1"><xf/></cellStyleXfs>'
            '<cellXfs count="3"><xf/><xf fontId="1" applyFont="1"/><xf numFmtId="9" applyNumberFormat="1"/></cellXfs>'
            '<cellStyles count="1"><cellStyle name="Normal" xfId="0" builtinId="0"/></cellStyles></styleSheet>'
      ),
      for (var i = 0; i < sheets.length; i++) ('xl/worksheets/sheet${i + 1}.xml', _sheet(sheets[i])),
    ];
    return _zip(files);
  }

  /// Lookup table for the CRC-32 checksum that zip requires.
  static final List<int> _crcTable = List.generate(256, (n) {
    var c = n;
    for (var k = 0; k < 8; k++) {
      c = c.isOdd ? 0xEDB88320 ^ (c >> 1) : c >> 1;
    }
    return c;
  });

  /// CRC-32 of the bytes.
  static int _crc(List<int> bytes) {
    var c = 0xFFFFFFFF;
    for (final b in bytes) {
      c = _crcTable[(c ^ b) & 0xFF] ^ (c >> 8);
    }
    return c ^ 0xFFFFFFFF;
  }

  /// Zip stores numbers low byte first.
  static List<int> _u16(int n) => [n & 255, (n >> 8) & 255];
  static List<int> _u32(int n) => [..._u16(n), ..._u16(n >> 16)];

  /// Packs the files into a zip: each file, then the central directory, then the end record.
  static Uint8List _zip(List<(String, String)> files) {
    final body = BytesBuilder();
    final index = BytesBuilder();
    for (final (path, text) in files) {
      final name = utf8.encode(path);
      final data = utf8.encode(text);
      final at = body.length;
      // Version, flags, method, time, date (1 Jan 1980), CRC, sizes, name and extra lengths.
      final common = [
        ..._u16(20), ..._u16(0), ..._u16(0), ..._u16(0), ..._u16(33), ..._u32(_crc(data)), //
        ..._u32(data.length), ..._u32(data.length), ..._u16(name.length), ..._u16(0),
      ];
      body
        ..add(_u32(0x04034b50))
        ..add(common)
        ..add(name)
        ..add(data);
      index
        ..add(_u32(0x02014b50))
        ..add(_u16(20))
        ..add(common)
        ..add([..._u16(0), ..._u16(0), ..._u16(0), ..._u32(0), ..._u32(at)])
        ..add(name);
    }
    final start = body.length;
    final size = index.length;
    body
      ..add(index.takeBytes())
      ..add(_u32(0x06054b50))
      ..add([..._u16(0), ..._u16(0), ..._u16(files.length), ..._u16(files.length)])
      ..add([..._u32(size), ..._u32(start), ..._u16(0)]);
    return body.takeBytes();
  }
}
