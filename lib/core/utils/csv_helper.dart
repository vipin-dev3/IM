class CsvHelper {
  static String escapeField(dynamic value) {
    final text = (value ?? '').toString();
    if (text.contains(',') || text.contains('"') || text.contains('\n')) {
      return '"${text.replaceAll('"', '""')}"';
    }
    return text;
  }

  static String toCsv(List<String> headers, List<List<dynamic>> rows) {
    final buffer = StringBuffer();
    buffer.writeln(headers.map(escapeField).join(','));
    for (final row in rows) {
      buffer.writeln(row.map(escapeField).join(','));
    }
    return buffer.toString();
  }

  static List<Map<String, String>> parseCsv(String rawCsv) {
    final lines = rawCsv
        .replaceAll('\r\n', '\n')
        .replaceAll('\r', '\n')
        .split('\n')
        .where((l) => l.trim().isNotEmpty)
        .toList();

    if (lines.length < 2) return [];

    final headers = _splitLine(lines.first).map((h) => h.trim().toLowerCase()).toList();
    final results = <Map<String, String>>[];

    for (int i = 1; i < lines.length; i++) {
      final values = _splitLine(lines[i]);
      final map = <String, String>{};
      for (int c = 0; c < headers.length && c < values.length; c++) {
        map[headers[c]] = values[c].trim();
      }
      if (map.isNotEmpty) results.add(map);
    }

    return results;
  }

  static List<String> _splitLine(String line) {
    final cols = <String>[];
    final current = StringBuffer();
    bool inQuotes = false;

    for (int i = 0; i < line.length; i++) {
      final ch = line[i];
      if (ch == '"') {
        if (inQuotes && i + 1 < line.length && line[i + 1] == '"') {
          current.write('"');
          i++;
        } else {
          inQuotes = !inQuotes;
        }
      } else if (ch == ',' && !inQuotes) {
        cols.add(current.toString());
        current.clear();
      } else {
        current.write(ch);
      }
    }
    cols.add(current.toString());
    return cols;
  }
}
