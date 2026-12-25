String pad2(int n) => n.toString().padLeft(2, '0');

String formatInt(int value) {
  final neg = value < 0;
  final s = value.abs().toString();
  final buf = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) {
      buf.write('.');
    }
    buf.write(s[i]);
  }
  return neg ? '-$buf' : buf.toString();
}

String formatCurrency(double value, {bool showSymbol = true}) {
  final neg = value < 0;
  final absVal = value.abs();
  final fixed = absVal.toStringAsFixed(2);
  final parts = fixed.split('.');
  final intPart = formatInt(int.parse(parts[0]));
  final decPart = parts[1];
  final prefix = showSymbol ? 'R\$ ' : '';
  return '${neg ? '-' : ''}$prefix$intPart,$decPart';
}

String formatCompactCurrency(double value) {
  final abs = value.abs();
  if (abs >= 1e9) {
    final v = (value / 1e9).toStringAsFixed(2).replaceAll('.', ',');
    return 'R\$ $v bi';
  }
  if (abs >= 1e6) {
    final v = (value / 1e6).toStringAsFixed(1).replaceAll('.', ',');
    return 'R\$ $v mi';
  }
  if (abs >= 1e3) {
    final v = (value / 1e3).toStringAsFixed(1).replaceAll('.', ',');
    return 'R\$ $v mil';
  }
  return formatCurrency(value);
}

String formatOdds(double odds) {
  if (odds <= 0) return '-';
  final rounded = odds.round();
  return '1 em ${formatInt(rounded)}';
}

DateTime? parseBrDate(String raw) {
  final trimmed = raw.trim();
  final parts = trimmed.split('/');
  if (parts.length != 3) return null;
  final day = int.tryParse(parts[0]);
  final month = int.tryParse(parts[1]);
  final year = int.tryParse(parts[2]);
  if (day == null || month == null || year == null) return null;
  if (year < 1900 || month < 1 || month > 12 || day < 1 || day > 31) return null;
  return DateTime(year, month, day);
}

String formatDateTimeShort(DateTime dt) {
  return '${pad2(dt.day)}/${pad2(dt.month)}/${dt.year} às ${pad2(dt.hour)}:${pad2(dt.minute)}';
}

String formatNumbersLine(List<int> numbers) {
  return numbers.map(pad2).join(' - ');
}

int parseYearFromBrDate(String raw) {
  final parts = raw.trim().split('/');
  if (parts.length == 3) {
    return int.tryParse(parts[2]) ?? 0;
  }
  return 0;
}

/// Exact binomial coefficient C(n, k) using integer math.
int binomial(int n, int k) {
  if (k < 0 || k > n) return 0;
  if (k == 0 || k == n) return 1;
  final r = k > n - k ? n - k : k;
  var result = 1;
  for (var i = 1; i <= r; i++) {
    result = (result * (n - r + i)) ~/ i;
  }
  return result;
}
