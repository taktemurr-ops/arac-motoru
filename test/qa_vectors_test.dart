// Bağımsız QA test vektörleri (28.11.2026). Beklenen değerler elle/Python
// ile ya da resmî kaynaklardan hesaplandı; kod çıktısından KOPYALANMADI.
import 'dart:convert';
import 'dart:typed_data';

import 'package:arac_motoru/arac_motoru.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:studio_core/apps/apps.dart';

// Python zipfile/tarfile/gzip/bz2/lzma ve `zip -P` ile üretilmiş gerçek örnek arşivler.
const _zip = 'UEsDBBQAAAgIAGq4fF3d+3tlEAAAAA4AAAAcAAAAa2xhc8O2ci/Fn2Fya8SxIMSfw7zEsMSxLnR4dPNNLcpITEpUSDm8J68yEQBQSwMEFAAAAAgAarh8XYMW3IwDAAAAAQAAAAsAAAAuLi9ldmlsLnR4dKsAAFBLAwQUAAAACABquHxdFSbb+wMAAAABAAAADQAAAC9hYnMvcGF0aC50eHSrBABQSwMEFAAAAAgAarh8Xa930mIDAAAAAQAAAAoAAABDOi93aW4udHh0qwIAUEsDBBQAAAAIAGq4fF0AAAAAAgAAAAAAAAAKAAAAZW1wdHlfZGlyLwMAUEsBAhQDFAAACAgAarh8Xd37e2UQAAAADgAAABwAAAAAAAAAAAAAAIABAAAAAGtsYXPDtnIvxZ9hcmvEsSDEn8O8xLDEsS50eHRQSwECFAMUAAAACABquHxdgxbcjAMAAAABAAAACwAAAAAAAAAAAAAAgAFKAAAALi4vZXZpbC50eHRQSwECFAMUAAAACABquHxdFSbb+wMAAAABAAAADQAAAAAAAAAAAAAAgAF2AAAAL2Ficy9wYXRoLnR4dFBLAQIUAxQAAAAIAGq4fF2vd9JiAwAAAAEAAAAKAAAAAAAAAAAAAACAAaQAAABDOi93aW4udHh0UEsBAhQDFAAAAAgAarh8XQAAAAACAAAAAAAAAAoAAAAAAAAAAAAQAP1BzwAAAGVtcHR5X2Rpci9QSwUGAAAAAAUABQAuAQAA+QAAAAAA';
const _tgz = 'H4sIAIkzC2sC/+3UMQqAMAyF4RylJ6ipVD2PioO4iLbg8Q0ugouTgvh/FBK6hAwvbdH5tCV5kpo6xqOaa1UN5dkf/02IKk7lBXlN7WIj5Z9seTf2wzJOgh/yvrCX5yePwG3+NVzzX8WG/L+yPhEAAAAAAAAAAAAAAAD4tB0pO5WrACgAAA==';
const _tbz2 = 'QlpoOTFBWSZTWc/maowAAIx7gMuAAAJAAfeABCB6KF5ACAggAHQSiKaPQgaeo8j9UT1PUEkoAAPUAGg+gVkTDcsAHkqSESZQHKQd7icoEIYBm6XnMtvDd6GJ3cYyHBhKIxErWekh0LlIwkQBJvVvvmkV7a0C5cWo+dzseBmD+LuSKcKEhn8zVGA=';
const _txz = '/Td6WFoAAATm1rRGAgAhARYAAAB0L+Wj4Cf/AHtdADCLyEMN8WP3aTfuyzd/GXIVqY2SENBJWcwCGcl7G4CeOkk8n1C/UOt1a2PjEvQMlTY6hSssVftRDy8AXbK8Y7MU6VhmP7O0zD72gPVXimRbqUJkkaLzm3cT4qyGyGvkTFWwXSeT2dFOhupUpgaU0A2EXWGyU7BkWFDmAAAARG9MQAcLMuMAAZcBgFAAAB1Ds3+xxGf7AgAAAAAEWVo=';
const _gz = 'H4sIAIkzC2sC/ytJzVZIyS+uTCzBYAAAD6KizBsAAAA=';
const _pzip = 'UEsDBAoACQAAAG24fF2GjhiTGAAAAAwAAAAFABwAZy50eHRVVAkAA40zC2uNMwtrdXgLAAEEAAAAAAQAAAAAB4NBs1TH+wEenkApHowjpjIucoH2WgcnUEsHCIaOGJMYAAAADAAAAFBLAQIeAwoACQAAAG24fF2GjhiTGAAAAAwAAAAFABgAAAAAAAEAAACkgQAAAABnLnR4dFVUBQADjTMLa3V4CwABBAAAAAAEAAAAAFBLBQYAAAAAAQABAEsAAABnAAAAAAA=';
const _bombBz2 = 'QlpoOTFBWSZTWegs7hwAoKDIAMAAAAIACCAAMMwFKaaBIE2EEgTxdyRThQkOgs7hwA==';
const _bombZip = 'UEsDBBQAAAAIAEG9fF2GphA2BwAAAP///38FAAAAYS50eHTLSM3JyQcAUEsBAhQDFAAAAAgAQb18XYamEDYHAAAA////fwUAAAAAAAAAAAAAAIABAAAAAGEudHh0UEsFBgAAAAABAAEAMwAAACoAAAAAAA==';

Uint8List _b(String s) => base64Decode(s);

String calc(String s, {bool deg = true}) {
  final v = Expr.tryEval(s, degrees: deg);
  return v == null ? 'ERR' : calcFormat(v);
}

void main() {
  test('hesap makinesi: işlem önceliği, yüzde, üs', () {
    expect(calc('2+3×4'), '14');
    expect(calc('(2+3)×4'), '20');
    expect(calc('10−2−3'), '5');
    expect(calc('8÷2÷2'), '2');
    expect(calc('−2^2'), '-4');
    expect(calc('2^3^2'), '512');
    expect(calc('2^−1'), '0.5');
    expect(calc('2(3+4)'), '14');
    expect(calc('100+5%+5%'), '110.25');
    expect(calc('1,5+1'), '2.5'); // ondalık virgül
    expect(calc('1e3+1'), '1001');
    expect(calc('3!!'), '720');
  });

  test('hesap makinesi: trigonometri derecede tam değer, tan 90 tanımsız', () {
    expect(calc('sin(180)'), '0');
    expect(calc('sin(360)'), '0');
    expect(calc('cos(90)'), '0');
    expect(calc('cos(270)'), '0');
    expect(calc('cos(60)'), '0.5');
    expect(calc('tan(45)'), '1');
    expect(calc('tan(135)'), '-1');
    expect(calc('tan(90)'), '—');
    expect(calc('tan(−90)'), '—');
    expect(calc('asin(1)'), '90');
    expect(calc('sin(π)', deg: false), '0');
    expect(calc('cos(π)', deg: false), '-1');
  });

  test('hesap makinesi: kayan nokta artığı ve büyük sayılar', () {
    expect(calc('0.1+0.2'), '0.3');
    expect(calc('0.1+0.2−0.3'), '0');
    expect(calc('1÷3×3'), '1');
    expect(calc('1÷3'), '0.3333333333');
    expect(calc('123456789×10000'), '1234567890000');
    expect(calc('999999999999999'), '999999999999999');
    expect(calc('2^60'), '1.152921505e+18');
    expect(calc('1÷7×1e-9'), '1.428571429e-10');
    expect(calc('1÷0'), '—');
    // Sonuçla devam edince duyarlık korunur.
    final r = calc('123456789×10000');
    expect(calc('$r+1'), '1234567890001');
  });

  test('Rumi takvim: 1918den itibaren yıl Ocakta başlar', () {
    expect(rumiOf(1918, 1, 1), (1334, 1, 1));
    expect(rumiOf(1917, 12, 31), (1333, 12, 31));
    expect(rumiOf(1917, 3, 1), (1333, 3, 1));
    expect(gregorianOfRumi(1334, 1, 1), (1918, 1, 1));
    expect(rumiOf(1926, 2, 15), (1342, 2, 15));
    // Reform öncesi: Jülyen gün/ay, yıl Martta başlar (1 Mart 1900 G = 16 Şubat 1315 R).
    expect(rumiOf(1900, 3, 14), (1316, 3, 1));
  });

  test('Hicri: Diyanet ilan tarihleriyle aynı (hilal ölçütü)', () {
    expect(hijriOf(2026, 2, 19), (1447, 9, 1)); // Ramazan 2026 (tablo usulü 2 diyordu)
    expect(hijriOf(2026, 3, 20), (1447, 10, 1)); // Ramazan Bayramı 2026
    expect(hijriOf(2026, 5, 27), (1447, 12, 10)); // Kurban Bayramı 2026
    expect(hijriOf(2026, 6, 16), (1448, 1, 1)); // Hicri yılbaşı (tablo usulü 30 Zilhicce diyordu)
    expect(hijriOf(2027, 3, 9), (1448, 10, 1)); // Ramazan Bayramı 2027
    expect(hijriOf(2027, 5, 16), (1448, 12, 10)); // Kurban Bayramı 2027
  });

  test('tarih farkı: artık yıl ve ay sonu', () {
    expect(dateDiff(DateTime(2024, 2, 29), DateTime(2025, 2, 28)), (1, 0, 0));
    expect(dateDiff(DateTime(2023, 2, 28), DateTime(2024, 2, 29)), (1, 0, 1));
    expect(dateDiff(DateTime(2026, 3, 29), DateTime(2026, 3, 30)), (0, 0, 1)); // yaz saati günü
    expect(dateDiff(DateTime(2026, 10, 25), DateTime(2026, 10, 26)), (0, 0, 1));
  });

  test('alt ağ hesabı', () {
    final s = Subnet.parse('192.168.1.130/26')!;
    expect(ipv4(s.network), '192.168.1.128');
    expect(ipv4(s.broadcast), '192.168.1.191');
    expect(s.hosts, 62);
    final m = Subnet.parse('10.0.0.1 255.255.255.0')!;
    expect(m.prefix, 24);
    expect(Subnet.parse('10.0.0.1 255.0.255.0'), isNull);
    expect(Subnet.parse('256.0.0.1/8'), isNull);
    expect(Subnet.parse('10.0.0.1/31')!.hosts, 2);
  });

  test('bordro 2026: asgari ücret neti', () {
    // 33.030 brüt: SGK %14 + işsizlik %1 = 4.954,50; GV ve DV asgari ücret
    // istisnasıyla sıfır → net 28.075,50 ₺ (resmî 2026 asgari ücret neti).
    final y = TrPayroll().year(33030);
    for (final m in y) {
      expect(m.net, closeTo(28075.50, 0.01));
    }
  });

  test('arşiv açıcı: gerçek örnek dosyalar, Türkçe ad, yol kaçışı engeli', () {
    final z = openArchive(_b(_zip), 'ornek.zip');
    final names = z.map((e) => e.path).toSet();
    expect(names, containsAll(['klasör/şarkı ğüİı.txt', 'evil.txt', 'abs/path.txt', 'win.txt']));
    expect(names.any((n) => n.contains('..') || n.startsWith('/')), isFalse);
    expect(utf8.decode(z.firstWhere((e) => e.path.startsWith('klasör')).read()), 'Merhaba dünya');
    for (final k in [('tgz', _tgz), ('tbz2', _tbz2), ('txz', _txz)]) {
      final t = openArchive(_b(k.$2), 'ornek.tar.${k.$1}');
      expect(t.map((e) => e.path).toSet(), {'a/b.txt', 'up.txt'}, reason: k.$1);
      expect(utf8.decode(t.firstWhere((e) => e.path == 'a/b.txt').read()), 'tar icerik');
    }
    final g = openArchive(_b(_gz), 'not.txt.gz');
    expect(g.single.path, 'not.txt');
    expect(utf8.decode(g.single.read()), 'tek dosya' * 3);
  });

  test('arşiv açıcı: parolalı ZIP', () {
    expect(() => openArchive(_b(_pzip), 'p.zip'), throwsA(isA<ArcPasswordNeeded>()));
    final p = openArchive(_b(_pzip), 'p.zip', password: 'sifre123');
    expect(utf8.decode(p.single.read()), 'gizli icerik');
  });

  test('ZIP oluştur → aç gidiş-dönüş', () {
    final bytes = makeZip([
      ('rapor.pdf', Uint8List.fromList([1, 2, 3])),
      ('rapor.pdf', Uint8List.fromList([4, 5])),
      ('../x.txt', Uint8List.fromList(utf8.encode('ğ'))),
    ]);
    final back = openArchive(bytes, 'yeni.zip');
    expect(back.map((e) => e.path).toList(), ['rapor.pdf', 'rapor (2).pdf', 'x.txt']);
    expect(back[1].read(), [4, 5]);
    expect(utf8.decode(back[2].read()), 'ğ');
  });

  test('sıkıştırma bombası: 49 baytlık bz2 → 20 MB ve yalan boyutlu ZIP reddedilir', () {
    expect(() => openArchive(_b(_bombBz2), 'bomba.bin.bz2'), throwsA(isA<ArcTooLarge>()));
    expect(() => openArchive(_b(_bombZip), 'bomba.zip'), throwsA(isA<ArcTooLarge>()));
    // Normal arşivler etkilenmez.
    expect(openArchive(_b(_gz), 'not.txt.gz').single.path, 'not.txt');
  });

  test('hesap makinesi yerel ondalık ayırıcı (tr: virgül), giriş virgül ve nokta', () {
    NumberLocale.lang = 'tr';
    addTearDown(() => NumberLocale.lang = 'en');
    expect(localizeDecimal(calc('1,5+1')), '2,5');
    expect(localizeDecimal(calc('1.5+1')), '2,5');
    expect(localizeDecimal(calc('1÷7×1e-9')), '1,428571429e-10');
    expect(formatNumber(0.25), '0,25');
    expect(parseNumber('1.250,75'), 1250.75);
  });
}
