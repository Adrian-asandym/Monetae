import 'dart:convert';
import 'dart:math' as math;

// Rates are millionths of a unit (5% = 50000). Money uses account minor units.
enum LoanMode { none, amount, percent, daily, weekly, monthly }

int scaleFor(int decimals) => math.pow(10, decimals).toInt();
int minor(double value, int decimals) =>
    (value.abs() * scaleFor(decimals)).round();
String decimal(int value, int digits) {
  if (digits == 0) return value.toString();
  final s = value.toString().padLeft(digits + 1, '0');
  return '${s.substring(0, s.length - digits)}.${s.substring(s.length - digits)}';
}

int? parseAmount(String input, int digits) {
  final parts = input.trim().replaceAll(',', '.').split('.');
  if (parts.length > 2 ||
      (parts.length == 2 && parts.last.length > digits) ||
      parts.any((x) => !RegExp(r'^[0-9]+$').hasMatch(x))) return null;
  final n = int.tryParse(parts.first +
      (parts.length == 2 ? parts.last : '').padRight(digits, '0'));
  if (n == null || n <= 0 || n > 9007199254740991) return null;
  return n;
}

DateTime loanDay(DateTime d) => DateTime.utc(d.year, d.month, d.day);

class LoanTerms {
  final LoanMode mode;
  final int value;
  const LoanTerms([this.mode = LoanMode.none, this.value = 0]);
  String? encode() => mode == LoanMode.none
      ? null
      : jsonEncode({'mode': mode.name, 'value': value});
  factory LoanTerms.read(String? raw) {
    if (raw == null) return const LoanTerms();
    final map = jsonDecode(raw);
    return LoanTerms(LoanMode.values.byName(map['mode']), map['value']);
  }

  // Anniversaries stay anchored to the disbursement, including month ends.
  int periods(DateTime start, DateTime end) {
    final a = loanDay(start), b = loanDay(end);
    if (b.isBefore(a) || mode == LoanMode.none) return 0;
    if (mode == LoanMode.daily) return b.difference(a).inDays;
    if (mode == LoanMode.weekly) return b.difference(a).inDays ~/ 7;
    if (mode == LoanMode.monthly) {
      final n = (b.year - a.year) * 12 + b.month - a.month;
      final due = math.min(a.day, DateTime.utc(b.year, b.month + 1, 0).day);
      return n - (b.day < due ? 1 : 0);
    }
    return 1;
  }
}

class LoanPart {
  final DateTime date;
  final int principal, interest;
  const LoanPart(this.date, this.principal, this.interest);
  int get total => principal + interest;
}

class LoanBalance {
  final int principal, interest;
  final DateTime last;
  const LoanBalance(this.principal, this.interest, this.last);
  int get total => principal + interest;
  LoanPart allocate(int amount, DateTime when) {
    if (amount <= 0 ||
        amount > total ||
        loanDay(when).isBefore(loanDay(last))) {
      throw ArgumentError('Invalid loan payment');
    }
    final paidInterest = math.min(amount, interest);
    return LoanPart(when, amount - paidInterest, paidInterest);
  }

  // Accrue simple interest on outstanding principal at each completed period.
  // Round cumulative interest once, so splitting a receipt cannot change it.
  factory LoanBalance.at(int original, DateTime start, LoanTerms terms,
      Iterable<LoanPart> payments, DateTime asOf) {
    int principal = original, paid = 0, periods = 0;
    var accrued = BigInt.zero;
    var last = start;
    void accrue(DateTime date) {
      final count = terms.periods(start, date);
      if (count <= periods || principal == 0) return;
      final units = terms.mode == LoanMode.amount
          ? BigInt.from(1000000)
          : BigInt.from(principal);
      accrued +=
          units * BigInt.from(terms.value) * BigInt.from(count - periods);
      periods = count;
    }

    for (final p in payments.toList()
      ..sort((a, b) => a.date.compareTo(b.date))) {
      if (loanDay(p.date).isAfter(loanDay(asOf))) continue;
      accrue(p.date);
      principal -= p.principal;
      paid += p.interest;
      last = p.date;
    }
    accrue(asOf);
    final due =
        ((accrued + BigInt.from(500000)) ~/ BigInt.from(1000000)).toInt();
    return LoanBalance(principal, due - paid, last);
  }
}
