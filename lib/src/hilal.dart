/// Hicri ay başları: Ay-Güneş konumundan (Meeus) hilal görünürlüğüyle hesap.
///
/// Türkiye Diyanet İşleri Başkanlığı'nın 2016 İstanbul Uluslararası Hicri
/// Takvim Birliği Kongresi'nde benimsenen ölçütü uygulanır: kavuşumdan sonra
/// dünyanın herhangi bir yerinde, 24:00 UT'den önce güneş battığında Ay'ın
/// ufuktan yüksekliği ≥ 5° ve Güneş'e uzanımı ≥ 8° ise ertesi gün ayın ilk
/// günüdür. Bu şart 24:00 UT'den sonra yalnızca Amerika anakarasında
/// sağlanıyorsa, kavuşum Yeni Zelanda'da fecirden önce olmuşsa yine ertesi gün
/// ayın ilk günüdür. 2022–2027 arasındaki 28 resmî Diyanet ay başıyla test edilir.
/// Bu dosya dini hüküm vermez; resmî ilan esastır.
library;

import 'dart:math' as math;

double _r(double d) => d * math.pi / 180;
double _d(double r) => r * 180 / math.pi;
double _n360(double a) => a - 360 * (a / 360).floorToDouble();

/// Meeus 49: k. kavuşumun (yeni ay) JDE'si (TT; birkaç dk duyarlık).
double hilalNewMoonJde(int k) {
  final t = k / 1236.85;
  final t2 = t * t;
  var jde = 2451550.09766 + 29.530588861 * k + 0.00015437 * t2 - 0.00000015 * t2 * t;
  final e = 1 - 0.002516 * t - 0.0000074 * t2;
  final m = _r(_n360(2.5534 + 29.10535670 * k - 0.0000014 * t2));
  final mp = _r(_n360(201.5643 + 385.81693528 * k + 0.0107582 * t2));
  final f = _r(_n360(160.7108 + 390.67050284 * k - 0.0016118 * t2));
  final om = _r(_n360(124.7746 - 1.56375588 * k + 0.0020672 * t2));
  jde += -0.40720 * math.sin(mp) + 0.17241 * e * math.sin(m) + 0.01608 * math.sin(2 * mp) + 0.01039 * math.sin(2 * f) +
      0.00739 * e * math.sin(mp - m) - 0.00514 * e * math.sin(mp + m) + 0.00208 * e * e * math.sin(2 * m) -
      0.00111 * math.sin(mp - 2 * f) - 0.00057 * math.sin(mp + 2 * f) + 0.00056 * e * math.sin(2 * mp + m) -
      0.00042 * math.sin(3 * mp) + 0.00042 * e * math.sin(m + 2 * f) + 0.00038 * e * math.sin(m - 2 * f) -
      0.00024 * e * math.sin(2 * mp - m) - 0.00017 * math.sin(om) - 0.00007 * math.sin(mp + 2 * m) +
      0.00004 * math.sin(2 * mp - 2 * f) + 0.00004 * math.sin(3 * m) + 0.00003 * math.sin(mp + m - 2 * f) +
      0.00003 * math.sin(2 * mp + 2 * f) - 0.00003 * math.sin(mp + m + 2 * f) + 0.00003 * math.sin(mp - m + 2 * f) -
      0.00002 * math.sin(mp - m - 2 * f) - 0.00002 * math.sin(3 * mp + m) + 0.00002 * math.sin(4 * mp);
  return jde;
}

/// Ay'ın yer merkezli ekliptik boylamı, enlemi (derece) ve uzaklığı (km).
(double, double, double) _moonEcl(double jd) {
  final t = (jd - 2451545.0) / 36525;
  final lp = 218.3164477 + 481267.88123421 * t;
  final d = _r(297.8501921 + 445267.1114034 * t);
  final m = _r(357.5291092 + 35999.0502909 * t);
  final mp = _r(134.9633964 + 477198.8675055 * t);
  final f = _r(93.2720950 + 483202.0175233 * t);
  final lon = lp + 6.288774 * math.sin(mp) + 1.274027 * math.sin(2 * d - mp) + 0.658314 * math.sin(2 * d) +
      0.213618 * math.sin(2 * mp) - 0.185116 * math.sin(m) - 0.114332 * math.sin(2 * f) + 0.058793 * math.sin(2 * d - 2 * mp) +
      0.057066 * math.sin(2 * d - m - mp) + 0.053322 * math.sin(2 * d + mp) + 0.045758 * math.sin(2 * d - m) -
      0.040923 * math.sin(m - mp) - 0.034720 * math.sin(d) - 0.030383 * math.sin(m + mp);
  final lat = 5.128122 * math.sin(f) + 0.280602 * math.sin(mp + f) + 0.277693 * math.sin(mp - f) +
      0.173237 * math.sin(2 * d - f) + 0.055413 * math.sin(2 * d - f + mp) + 0.046271 * math.sin(2 * d - f - mp) +
      0.032573 * math.sin(2 * d + f);
  final dist = 385000.56 - 20905.355 * math.cos(mp) - 3699.111 * math.cos(2 * d - mp) - 2955.968 * math.cos(2 * d) -
      569.925 * math.cos(2 * mp);
  return (_n360(lon), lat, dist);
}

double _sunLon(double jd) {
  final d = jd - 2451545.0;
  final g = _r(357.529 + 0.98560028 * d);
  final q = 280.459 + 0.98564736 * d;
  return _n360(q + 1.915 * math.sin(g) + 0.020 * math.sin(2 * g));
}

(double, double) _eq(double lon, double lat) {
  const e = 23.439;
  final l = _r(lon), b = _r(lat), ee = _r(e);
  final ra = math.atan2(math.sin(l) * math.cos(ee) - math.tan(b) * math.sin(ee), math.cos(l));
  final dec = math.asin(math.sin(b) * math.cos(ee) + math.cos(b) * math.sin(ee) * math.sin(l));
  return (ra, dec);
}

double _gmst(double jd) => _r(_n360(280.46061837 + 360.98564736629 * (jd - 2451545.0)));

double _alt(double ra, double dec, double jd, double lat, double lon) {
  final h = _gmst(jd) + _r(lon) - ra;
  final p = _r(lat);
  return math.asin(math.sin(p) * math.sin(dec) + math.cos(p) * math.cos(dec) * math.cos(h));
}

/// [jd0] (o günün 0h UT'si) gününde [lat],[lon] için gün batımı JD'si (yoksa null).
double? _sunsetJd(double jd0, double lat, double lon) {
  var jd = jd0 + 0.5 - lon / 360 + 0.25; // kaba kestirim
  for (var i = 0; i < 3; i++) {
    final (ra, dec) = _eq(_sunLon(jd), 0);
    final c = (math.sin(_r(-0.833)) - math.sin(_r(lat)) * math.sin(dec)) / (math.cos(_r(lat)) * math.cos(dec));
    if (c.abs() > 1) return null;
    final h0 = math.acos(c);
    // Güneşin öğle geçişi: H = 0 olduğu an.
    final noonH = _gmst(jd) + _r(lon) - ra; // şu anki saat açısı
    var diff = h0 - noonH;
    diff = diff - 2 * math.pi * ((diff + math.pi) / (2 * math.pi)).floorToDouble();
    jd += diff / (2 * math.pi) / 1.0027379;
  }
  return jd;
}

/// Gün batımında Ay yüksekliği (topoentrik, derece) ve uzanım (derece).
(double, double) _moonAtSunset(double jd, double lat, double lon) {
  final (ml, mb, dist) = _moonEcl(jd);
  final sl = _sunLon(jd);
  final (ra, dec) = _eq(ml, mb);
  final altGeo = _alt(ra, dec, jd, lat, lon);
  final par = math.asin(6378.14 / dist);
  final alt = _d(altGeo - par * math.cos(altGeo));
  final elong = _d(math.acos(math.cos(_r(mb)) * math.cos(_r(ml - sl))));
  return (alt, elong);
}

/// Amerika anakarasının kaba sınırları (adalar ve okyanus hariç): 5°'lik
/// enlem kuşaklarında batı/doğu boylam sınırı.
const List<(double, double, double)> _americas = [
  (55, -165, -60), (50, -130, -56), (45, -125, -53), (40, -124, -65), (35, -122, -75), (30, -117, -77),
  (25, -112, -80), (20, -106, -87), (15, -105, -88), (10, -92, -83), (5, -83, -60), (0, -80, -50),
  (-5, -81, -35), (-10, -80, -35), (-15, -77, -37), (-20, -75, -39), (-25, -70, -41), (-30, -71, -48),
  (-35, -72, -52), (-40, -73, -57), (-45, -74, -63), (-50, -75, -66), (-56, -75, -68),
];

bool _americasLand(double lat, double lon) {
  if (lat >= 60 || lat < -56) return false;
  for (final (lo, w, e) in _americas) {
    if (lat >= lo) return lon >= w && lon <= e;
  }
  return false;
}

bool _visibleSomewhere(double jd0, {required bool americas, required double before}) {
  for (var lat = -60.0; lat <= 60.0; lat += 2) {
    for (var lon = americas ? -170.0 : -180.0; lon <= (americas ? -35.0 : 180.0); lon += 2) {
      if (americas && !_americasLand(lat, lon)) continue;
      final ss = _sunsetJd(jd0, lat, lon);
      if (ss == null || ss >= before) continue;
      if (ss < jd0 - 0.5) continue;
      final (alt, el) = _moonAtSunset(ss, lat, lon);
      if (alt >= 5 && el >= 8) return true;
    }
  }
  return false;
}

/// k. kavuşumdan sonra başlayan Hicri ayın ilk günü (UTC tarih, 0h JD).
double _monthStartJd0(int k) {
  final conj = hilalNewMoonJde(k) - 69.0 / 86400;
  var d0 = (conj - 0.5).floorToDouble() + 0.5; // kavuşum gününün 0h UT'si
  for (var i = 0; i < 3; i++, d0 += 1) {
    if (_visibleSomewhere(d0, americas: false, before: d0 + 1)) return d0 + 1;
    // Amerika istisnası: kavuşum Yeni Zelanda'da fecirden önce ve görünürlük Amerika anakarasında.
    if (conj < d0 + 0.6 /* ~ Yeni Zelanda'da fecir, 14:24 UT */ && _visibleSomewhere(d0, americas: true, before: d0 + 1.25)) return d0 + 1;
  }
  return d0;
}

final Map<int, int> _startCache = {};

/// k. kavuşumdan sonraki Hicri ayın ilk gününün Jülyen gün numarası.
int hilalMonthStartJdn(int k) => _startCache.putIfAbsent(k, () => (_monthStartJd0(k) + 0.5).round());

/// [jdn] gününü içeren ayın kavuşum sırası.
int hilalLunationOf(int jdn) {
  var k = ((jdn - 2451550.1) / 29.530588861).floor();
  while (hilalMonthStartJdn(k) > jdn) {
    k--;
  }
  while (hilalMonthStartJdn(k + 1) <= jdn) {
    k++;
  }
  return k;
}
