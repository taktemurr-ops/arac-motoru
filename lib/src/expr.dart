/// Küçük ifade çözücü: + − × ÷ ^ % !, parantez, sin cos tan asin acos
/// atan sqrt cbrt ln log abs exp, π ve e, x değişkeni. Gizli çarpma
/// (2π, 3(4+1), 2x) desteklenir.
library;

import 'dart:math' as math;

class ExprError implements Exception {
  final String message;
  const ExprError(this.message);
  @override
  String toString() => message;
}

class Expr {
  final String src;
  final bool degrees;
  int _i = 0;
  double _x = 0;

  /// Son okunan çarpan bir yüzde ile mi bitti ("10%")?
  bool _lastPct = false;

  /// Son okunan terim tek başına bir yüzde mi? (200 + 10% = 220 için)
  bool _termPct = false;
  late final List<_Tok> _t = _lex(src);

  Expr(this.src, {this.degrees = false});

  /// İfadeyi [x] için hesaplar.
  double eval([double x = 0]) {
    _i = 0;
    _x = x;
    final v = _expr();
    if (_i < _t.length) throw const ExprError('syntax');
    return v;
  }

  static double? tryEval(String s, {bool degrees = false, double x = 0}) {
    try {
      final v = Expr(s, degrees: degrees).eval(x);
      return v.isNaN ? null : v;
    } catch (_) {
      return null;
    }
  }

  _Tok? get _peek => _i < _t.length ? _t[_i] : null;

  bool _is(String op) => _peek?.op == op;

  double _expr() {
    var v = _term();
    while (_is('+') || _is('-')) {
      final op = _t[_i++].op;
      var r = _term();
      // Hesap makinesi alışkanlığı: "200 + 10%" = 220, "200 − 10%" = 180.
      if (_termPct) r = v * r;
      final sum = op == '+' ? v + r : v - r;
      // Kayan nokta artığı: 0,1 + 0,2 − 0,3 = 5,55e-17 yerine 0.
      v = sum != 0 && sum.abs() <= 1e-13 * math.max(v.abs(), r.abs()) ? 0.0 : sum;
    }
    return v;
  }

  double _term() {
    var v = _unary();
    var single = true;
    while (true) {
      if (_is('*') || _is('/')) {
        final op = _t[_i++].op;
        final r = _unary();
        v = op == '*' ? v * r : v / r;
        single = false;
      } else if (_peek != null && (_peek!.num != null || _peek!.id != null || _is('('))) {
        v = v * _unary();
        single = false;
      } else {
        _termPct = single && _lastPct;
        return v;
      }
    }
  }

  double _unary() {
    if (_is('-')) {
      _i++;
      return -_unary();
    }
    if (_is('+')) {
      _i++;
      return _unary();
    }
    return _power();
  }

  double _power() {
    final b = _postfix();
    if (_is('^')) {
      _i++;
      final v = math.pow(b, _unary()).toDouble();
      _lastPct = false;
      return v;
    }
    return b;
  }

  double _postfix() {
    var v = _primary();
    var pct = false;
    while (_is('!') || _is('%')) {
      final op = _t[_i++].op;
      v = op == '!' ? _fact(v) : v / 100;
      pct = op == '%';
    }
    _lastPct = pct;
    return v;
  }

  double _primary() {
    final t = _peek;
    if (t == null) throw const ExprError('end');
    if (t.num != null) {
      _i++;
      return t.num!;
    }
    if (t.op == '(') return _paren();
    if (t.id != null) {
      _i++;
      final id = t.id!;
      switch (id) {
        case 'pi':
        case 'π':
          return math.pi;
        case 'e':
          return math.e;
        case 'x':
          return _x;
      }
      // "sin(30)^2" = (sin 30)²: parantezli bağımsız değişken yalnız parantezi alır.
      final arg = _is('(') ? _paren() : _unary();
      final k = degrees ? math.pi / 180 : 1.0;
      switch (id) {
        case 'sin':
          return _trig(arg, 0);
        case 'cos':
          return _trig(arg, 1);
        case 'tan':
          return _trig(arg, 2);
        case 'asin':
          return math.asin(arg) / k;
        case 'acos':
          return math.acos(arg) / k;
        case 'atan':
          return math.atan(arg) / k;
        case 'sqrt':
        case '√':
          return math.sqrt(arg);
        case 'cbrt':
          return arg < 0 ? -math.pow(-arg, 1 / 3).toDouble() : math.pow(arg, 1 / 3).toDouble();
        case 'ln':
          return math.log(arg);
        case 'log':
          return math.log(arg) / math.ln10;
        case 'abs':
          return arg.abs();
        case 'exp':
          return math.exp(arg);
      }
      throw ExprError(id);
    }
    throw ExprError(t.op ?? '?');
  }

  /// sin/cos/tan. Derecede 90'ın katları tam değer verir (sin 180 = 0,
  /// cos 90 = 0); tan 90 tanımsızdır. Radyanda çok küçük artıklar 0 sayılır.
  double _trig(double arg, int f) {
    if (degrees && arg.isFinite) {
      final q = arg / 90;
      if (q == q.roundToDouble() && q.abs() < 1e15) {
        final n = (q.round() % 4 + 4) % 4; // 0: 0°, 1: 90°, 2: 180°, 3: 270°
        const sinT = [0.0, 1.0, 0.0, -1.0];
        const cosT = [1.0, 0.0, -1.0, 0.0];
        if (f == 0) return sinT[n];
        if (f == 1) return cosT[n];
        return n.isOdd ? double.infinity : 0.0;
      }
    }
    final x = degrees ? arg * math.pi / 180 : arg;
    final v = f == 0 ? math.sin(x) : (f == 1 ? math.cos(x) : math.tan(x));
    if (f == 2 && v.abs() > 1e15) return double.infinity;
    return v.abs() < 1e-15 ? 0.0 : v;
  }

  double _paren() {
    _i++;
    final v = _expr();
    if (!_is(')')) throw const ExprError(')');
    _i++;
    return v;
  }

  static double _fact(double v) {
    if (v < 0 || v != v.roundToDouble()) return double.nan;
    if (v > 170) return double.infinity;
    var r = 1.0;
    for (var i = 2; i <= v; i++) {
      r *= i;
    }
    return r;
  }

  static List<_Tok> _lex(String s) {
    final out = <_Tok>[];
    var i = 0;
    s = s
        .replaceAll('×', '*')
        .replaceAll('÷', '/')
        .replaceAll('−', '-')
        .replaceAll('·', '*')
        .replaceAll(',', '.')
        .toLowerCase();
    while (i < s.length) {
      final c = s[i];
      if (c == ' ') {
        i++;
        continue;
      }
      if ('0123456789.'.contains(c)) {
        var j = i;
        while (j < s.length && '0123456789.'.contains(s[j])) {
          j++;
        }
        if (j < s.length && s[j] == 'e' && j + 1 < s.length && '0123456789-+'.contains(s[j + 1])) {
          var k = j + 1;
          if ('+-'.contains(s[k])) k++;
          if (k < s.length && '0123456789'.contains(s[k])) {
            j = k;
            while (j < s.length && '0123456789'.contains(s[j])) {
              j++;
            }
          }
        }
        final v = double.tryParse(s.substring(i, j));
        if (v == null) throw const ExprError('number');
        out.add(_Tok(num: v));
        i = j;
        continue;
      }
      if (c == 'π' || c == '√') {
        out.add(_Tok(id: c));
        i++;
        continue;
      }
      if (RegExp(r'[a-z]').hasMatch(c)) {
        var j = i;
        while (j < s.length && RegExp(r'[a-z]').hasMatch(s[j])) {
          j++;
        }
        var word = s.substring(i, j);
        // "2x" ya da "xsin" gibi bitişik yazımları ayır.
        while (word.isNotEmpty) {
          final m = _ids.firstWhere((id) => word.startsWith(id), orElse: () => '');
          if (m.isEmpty) throw ExprError(word);
          out.add(_Tok(id: m));
          word = word.substring(m.length);
        }
        i = j;
        continue;
      }
      if ('+-*/^()!%'.contains(c)) {
        out.add(_Tok(op: c));
        i++;
        continue;
      }
      throw ExprError(c);
    }
    return out;
  }

  static const _ids = ['asin', 'acos', 'atan', 'sqrt', 'cbrt', 'sin', 'cos', 'tan', 'abs', 'exp', 'log', 'ln', 'pi', 'e', 'x'];
}

/// Hesap makinesi gösterimi: 10¹⁵'e kadar tam sayılar tam yazılır
/// (123456789×10000 = 1234567890000); çok büyük/küçük sayılar 10 anlamlı
/// basamaklı bilimsel gösterimle (1.234567891e+20) yazılır, böylece sonuçla
/// devam edildiğinde duyarlık kaybolmaz.
String calcFormat(double v) {
  if (v.isNaN || v.isInfinite) return '—';
  if (v == 0) return '0';
  final a = v.abs();
  if (a < 1e15 && v == v.roundToDouble()) return v.toStringAsFixed(0);
  if (a >= 1e15 || a < 1e-6) {
    var s = v.toStringAsExponential(9);
    final e = s.indexOf('e');
    var m = s.substring(0, e).replaceFirst(RegExp(r'0+$'), '');
    if (m.endsWith('.')) m = m.substring(0, m.length - 1);
    return '$m${s.substring(e)}';
  }
  // 10 anlamlı basamak, sondaki sıfırlar atılır.
  final digits = (10 - (a >= 1 ? a.toStringAsFixed(0).length : 0)).clamp(0, 15);
  var s = v.toStringAsFixed(a >= 1 ? digits : 10);
  if (s.contains('.')) {
    s = s.replaceFirst(RegExp(r'0+$'), '');
    if (s.endsWith('.')) s = s.substring(0, s.length - 1);
  }
  return s == '-0' ? '0' : s;
}

class _Tok {
  final double? num;
  final String? id;
  final String? op;
  const _Tok({this.num, this.id, this.op});
}
