import 'dart:convert';
import 'dart:typed_data';

/// Minimal, dependency-free PDF writer for care reports.
///
/// Justification: the `pdf`/`printing` packages would add a large
/// dependency (plus platform print/share plumbing) just to render a
/// plain-text report. A valid multi-page PDF with a built-in Helvetica
/// font needs only a few dozen lines, so we generate the bytes manually.
/// Trade-off: no images/rich layout, and non-Latin characters are
/// transliterated to '?' (the full Unicode text is always kept alongside
/// the PDF, e.g. in Firestore `sharedReports.reportText`).
class ReportPdf {
  ReportPdf._();

  static const int _linesPerPage = 46;
  static const int _maxLineChars = 92;

  /// Builds PDF bytes from [title] + plain-text [body] (word-wrapped).
  static Uint8List build({required String title, required String body}) {
    final lines = <String>[
      ..._wrap(title, 60),
      '',
      for (final paragraph in body.split('\n')) ..._wrap(paragraph),
    ];
    final pages = <List<String>>[];
    for (var i = 0; i < lines.length; i += _linesPerPage) {
      pages.add(
        lines.sublist(
          i,
          i + _linesPerPage > lines.length ? lines.length : i + _linesPerPage,
        ),
      );
    }
    if (pages.isEmpty) pages.add(const []);

    // Object layout: 1 catalog, 2 pages, 3 font, then per page:
    // page object + content stream.
    final objects = <int, List<int>>{};
    final pageIds = [for (var i = 0; i < pages.length; i++) 4 + i * 2];
    objects[1] = _ascii('<< /Type /Catalog /Pages 2 0 R >>');
    objects[2] = _ascii(
      '<< /Type /Pages /Kids [${pageIds.map((id) => '$id 0 R').join(' ')}] '
      '/Count ${pages.length} >>',
    );
    objects[3] = _ascii(
      '<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica '
      '/Encoding /WinAnsiEncoding >>',
    );
    for (var i = 0; i < pages.length; i++) {
      final pageId = pageIds[i];
      final contentId = pageId + 1;
      objects[pageId] = _ascii(
        '<< /Type /Page /Parent 2 0 R /MediaBox [0 0 595 842] '
        '/Resources << /Font << /F1 3 0 R >> >> '
        '/Contents $contentId 0 R >>',
      );
      final stream = StringBuffer('BT /F1 11 Tf 48 794 Td 15 TL\n');
      for (final line in pages[i]) {
        stream.write('(${_escape(line)}) Tj T*\n');
      }
      stream.write('ET');
      final streamBytes = _ascii(stream.toString());
      objects[contentId] = [
        ..._ascii('<< /Length ${streamBytes.length} >>\nstream\n'),
        ...streamBytes,
        ..._ascii('\nendstream'),
      ];
    }

    final out = BytesBuilder();
    out.add(_ascii('%PDF-1.4\n'));
    final offsets = <int, int>{};
    final ids = objects.keys.toList()..sort();
    for (final id in ids) {
      offsets[id] = out.length;
      out.add(_ascii('$id 0 obj\n'));
      out.add(objects[id]!);
      out.add(_ascii('\nendobj\n'));
    }
    final xrefStart = out.length;
    final count = ids.last + 1;
    final xref = StringBuffer('xref\n0 $count\n0000000000 65535 f \n');
    for (var id = 1; id < count; id++) {
      xref.write(
        '${(offsets[id] ?? 0).toString().padLeft(10, '0')} 00000 n \n',
      );
    }
    xref.write(
      'trailer\n<< /Size $count /Root 1 0 R >>\n'
      'startxref\n$xrefStart\n%%EOF',
    );
    out.add(_ascii(xref.toString()));
    return out.toBytes();
  }

  static String buildBase64({required String title, required String body}) =>
      base64Encode(build(title: title, body: body));

  static List<String> _wrap(String text, [int width = _maxLineChars]) {
    if (text.trim().isEmpty) return [''];
    final lines = <String>[];
    var current = '';
    for (final word in text.split(RegExp(r'\s+'))) {
      if (word.isEmpty) continue;
      if (current.isEmpty) {
        current = word;
      } else if (current.length + 1 + word.length <= width) {
        current = '$current $word';
      } else {
        lines.add(current);
        current = word;
      }
      while (current.length > width) {
        lines.add(current.substring(0, width));
        current = current.substring(width);
      }
    }
    if (current.isNotEmpty) lines.add(current);
    return lines.isEmpty ? [''] : lines;
  }

  static String _escape(String line) {
    final buffer = StringBuffer();
    for (final rune in line.runes) {
      final char = String.fromCharCode(rune);
      if (char == '\\' || char == '(' || char == ')') {
        buffer.write('\\$char');
      } else if (rune >= 32 && rune <= 126) {
        buffer.write(char);
      } else if (char == '—' || char == '–') {
        buffer.write('-');
      } else if (char == '•') {
        buffer.write('-');
      } else if (char == '’' || char == '‘') {
        buffer.write("'");
      } else if (char == '“' || char == '”') {
        buffer.write('"');
      } else {
        buffer.write('?');
      }
    }
    return buffer.toString();
  }

  static List<int> _ascii(String text) => ascii.encode(text);
}
