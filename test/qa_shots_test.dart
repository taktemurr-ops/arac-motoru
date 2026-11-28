// QA ekran görüntüleri (yalnız --dart-define=SHOTS=true): gerçek yazı
// tipleriyle telefon (393×852) ve tablet (1280×800), tr + ar + ja.
// Görüntüler build/shots/*.png; iş akışı küçültüp günlüğe base64 basar.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:studio_core/app/services/ads.dart';
import 'package:studio_core/app/services/purchases.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:studio_core/apps/apps.dart';
import 'package:studio_core/core/save_store.dart';
import 'package:arac_motoru/arac_motoru.dart';

const _on = bool.fromEnvironment('SHOTS');

Future<void> _fonts() async {
  final root = Platform.environment['FLUTTER_ROOT'] ?? '';
  final dir = Directory('$root/bin/cache/artifacts/material_fonts');
  if (!dir.existsSync()) return;
  final files = dir.listSync().whereType<File>().toList();
  for (final fam in const ['Roboto', 'FlutterTest', 'Ahem']) {
    final l = FontLoader(fam);
    for (final f in files.where((f) => f.path.contains('Roboto') && f.path.endsWith('.ttf'))) {
      l.addFont(Future.value(f.readAsBytesSync().buffer.asByteData()));
    }
    await l.load();
  }
  const extra = {
    'NotoArabic': '/usr/share/fonts/truetype/noto/NotoSansArabic-Regular.ttf',
    'NotoCJK': '/usr/share/fonts/opentype/noto/NotoSansCJK-Regular.ttc',
  };
  for (final e in extra.entries) {
    final f = File(e.value);
    if (!f.existsSync()) continue;
    for (final fam in [e.key, 'FlutterTest', 'Roboto']) {
      final l = FontLoader(fam)..addFont(Future.value(f.readAsBytesSync().buffer.asByteData()));
      await l.load();
    }
  }
  final icons = FontLoader('MaterialIcons');
  for (final f in files.where((f) => f.path.contains('MaterialIcons'))) {
    icons.addFont(Future.value(f.readAsBytesSync().buffer.asByteData()));
  }
  await icons.load();
}

final _key = GlobalKey();

Future<void> _snap(WidgetTester t, String name) async {
  await t.runAsync(() async {
    final b = _key.currentContext!.findRenderObject() as RenderRepaintBoundary;
    final img = await b.toImage(pixelRatio: 1);
    final data = await img.toByteData(format: ui.ImageByteFormat.png);
    File('build/shots/$name.png')
      ..createSync(recursive: true)
      ..writeAsBytesSync(data!.buffer.asUint8List());
  });
}

Future<AppServices> _open(WidgetTester t, AppTool tool, String lang, Size size, {Map<String, Map<String, Object?>> maps = const {}}) async {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  final s = AppServices(hubId: 'm', backend: MemoryBackend(), ads: NoAdsService(), purchases: NoPurchaseService());
  for (final e in maps.entries) {
    await s.storeFor(tool.id).writeMap(e.key, e.value);
  }
  await t.pumpWidget(RepaintBoundary(
    key: _key,
    child: MaterialApp(
      key: UniqueKey(),
      debugShowCheckedModeBanner: false,
      locale: Locale(lang),
      supportedLocales: const [Locale('tr'), Locale('ar'), Locale('ja'), Locale('en')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: ThemeData(brightness: Brightness.dark, fontFamily: 'Roboto', fontFamilyFallback: const ['NotoArabic', 'NotoCJK']),
      home: AppLook(
        style: aracHubStyle,
        child: AppToolPage(config: _config, tool: tool, services: s, lang: lang),
      ),
    ),
  ));
  for (var i = 0; i < 6; i++) {
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await t.pump(const Duration(milliseconds: 100));
  }
  return s;
}

Future<void> _tapText(WidgetTester t, String s) async {
  final f = find.text(s);
  if (f.evaluate().isEmpty) return;
  await t.tap(f.first, warnIfMissed: false);
  await t.pump(const Duration(milliseconds: 50));
}

const _sizes = [('p', Size(393, 852)), ('t', Size(1280, 800))];
const _langs = ['tr', 'ar', 'ja'];

final _config = AppHubConfig(
    hubId: 'merkez-arac-kutusu', title: aracHubTitle, tagline: aracHubTagline, icon: Icons.handyman_rounded,
    style: aracHubStyle, categories: aracCategories, tools: aracTools);

void main() {
  if (!_on) return;
  testWidgets('qa shots arac', (t) async {
    await _fonts();
    for (final (dev, size) in _sizes) {
      for (final lang in dev == 't' ? const ['tr'] : _langs) {
        await _open(t, aracTool('uyg-hesap-makinesi'), lang, size);
        for (final k in ['1', '2', '.', '5', '×', '3', '+', '1', '0', '%']) {
          await _tapText(t, k == '.' ? NumberLocale.decimal : k);
        }
        await t.pump(const Duration(milliseconds: 200));
        await _snap(t, 'hesap_${lang}_${dev}_0yaz');
        await _tapText(t, '=');
        await t.pump(const Duration(milliseconds: 200));
        await _snap(t, 'hesap_${lang}_${dev}_1sonuc');
        await _open(t, aracTool('uyg-bilimsel-hesap-makinesi'), lang, size);
        for (final k in ['sin', '1', '8', '0', ')', '+', '2', '÷', '3']) {
          await _tapText(t, k);
        }
        await t.pump(const Duration(milliseconds: 200));
        await _snap(t, 'bilimsel_${lang}_${dev}');
        await _open(t, aracTool('uyg-takvim-cevirici'), lang, size);
        await _snap(t, 'takvim_${lang}_${dev}');
      }
    }
    t.view.reset();
  });
}
