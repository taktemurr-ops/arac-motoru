/// Cihaz araçları: dosya yöneticisi (yalnızca kullanıcının seçtiği
/// dosyalar), pil ve cihaz bilgisi, ekran/ölü piksel testi, dokunmatik ve
/// tuş testi.
library;

import 'dart:async';

import 'package:battery_plus/battery_plus.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:studio_core/app/studio_ui.dart';
import 'package:studio_core/apps/apps.dart';

import '../common.dart';
import '../platform/files.dart';

String bytes(int b) {
  if (b < 1024) return '$b B';
  const u = ['KB', 'MB', 'GB', 'TB'];
  var v = b / 1024;
  var i = 0;
  while (v >= 1024 && i < u.length - 1) {
    v /= 1024;
    i++;
  }
  return '${v.toStringAsFixed(v < 10 ? 1 : 0).dec} ${u[i]}';
}

// ---------------------------------------------------------- dosya yöneticisi


/// Cihaz bilgisi alan adlarının görünen karşılıkları (33 dil; sıra tx.dart ile aynı).
const Map<String, List<String>> _kDevL = {
  'manufacturer': ['Üretici', 'Manufacturer', 'Hersteller', 'Fabricante', 'Fabricant', 'الشركة المصنعة', 'سازنده', 'יצרן', 'مینوفیکچرر', 'Производитель', 'Виробник', 'Producent', 'Výrobce', 'Producător', 'Gyártó', 'Κατασκευαστής', 'Produttore', 'Fabricante', 'Fabrikant', 'Tillverkare', 'Producent', 'Produsent', 'Valmistaja', 'メーカー', '제조사', '制造商', 'निर्माता', 'নির্মাতা', 'Produsen', 'Pengilang', 'ผู้ผลิต', 'Nhà sản xuất', 'Gumawa'],
  'brand': ['Marka', 'Brand', 'Marke', 'Marca', 'Marque', 'العلامة التجارية', 'برند', 'מותג', 'برانڈ', 'Бренд', 'Бренд', 'Marka', 'Značka', 'Marcă', 'Márka', 'Μάρκα', 'Marca', 'Marca', 'Merk', 'Märke', 'Mærke', 'Merke', 'Merkki', 'ブランド', '브랜드', '品牌', 'ब्रांड', 'ব্র্যান্ড', 'Merek', 'Jenama', 'แบรนด์', 'Thương hiệu', 'Brand'],
  'model': ['Model', 'Model', 'Modell', 'Modelo', 'Modèle', 'الطراز', 'مدل', 'דגם', 'ماڈل', 'Модель', 'Модель', 'Model', 'Model', 'Model', 'Modell', 'Μοντέλο', 'Modello', 'Modelo', 'Model', 'Modell', 'Model', 'Modell', 'Malli', 'モデル', '모델', '型号', 'मॉडल', 'মডেল', 'Model', 'Model', 'รุ่น', 'Mẫu máy', 'Modelo'],
  'name': ['Ad', 'Name', 'Name', 'Nombre', 'Nom', 'الاسم', 'نام', 'שם', 'نام', 'Название', 'Назва', 'Nazwa', 'Název', 'Nume', 'Név', 'Όνομα', 'Nome', 'Nome', 'Naam', 'Namn', 'Navn', 'Navn', 'Nimi', '名前', '이름', '名称', 'नाम', 'নাম', 'Nama', 'Nama', 'ชื่อ', 'Tên', 'Pangalan'],
  'device': ['Cihaz', 'Device', 'Gerät', 'Dispositivo', 'Appareil', 'الجهاز', 'دستگاه', 'מכשיר', 'ڈیوائس', 'Устройство', 'Пристрій', 'Urządzenie', 'Zařízení', 'Dispozitiv', 'Eszköz', 'Συσκευή', 'Dispositivo', 'Dispositivo', 'Apparaat', 'Enhet', 'Enhed', 'Enhet', 'Laite', '端末', '기기', '设备', 'डिवाइस', 'ডিভাইস', 'Perangkat', 'Peranti', 'อุปกรณ์', 'Thiết bị', 'Device'],
  'product': ['Ürün', 'Product', 'Produkt', 'Producto', 'Produit', 'المنتج', 'محصول', 'מוצר', 'پروڈکٹ', 'Продукт', 'Продукт', 'Produkt', 'Produkt', 'Produs', 'Termék', 'Προϊόν', 'Prodotto', 'Produto', 'Product', 'Produkt', 'Produkt', 'Produkt', 'Tuote', '製品', '제품', '产品', 'उत्पाद', 'পণ্য', 'Produk', 'Produk', 'ผลิตภัณฑ์', 'Sản phẩm', 'Produkto'],
  'systemName': ['Sistem adı', 'System name', 'Systemname', 'Nombre del sistema', 'Nom du système', 'اسم النظام', 'نام سیستم', 'שם המערכת', 'سسٹم کا نام', 'Название системы', 'Назва системи', 'Nazwa systemu', 'Název systému', 'Numele sistemului', 'Rendszer neve', 'Όνομα συστήματος', 'Nome del sistema', 'Nome do sistema', 'Systeemnaam', 'Systemnamn', 'Systemnavn', 'Systemnavn', 'Järjestelmän nimi', 'システム名', '시스템 이름', '系统名称', 'सिस्टम का नाम', 'সিস্টেমের নাম', 'Nama sistem', 'Nama sistem', 'ชื่อระบบ', 'Tên hệ thống', 'Pangalan ng system'],
  'systemVersion': ['Sistem sürümü', 'System version', 'Systemversion', 'Versión del sistema', 'Version du système', 'إصدار النظام', 'نسخهٔ سیستم', 'גרסת המערכת', 'سسٹم ورژن', 'Версия системы', 'Версія системи', 'Wersja systemu', 'Verze systému', 'Versiunea sistemului', 'Rendszerverzió', 'Έκδοση συστήματος', 'Versione del sistema', 'Versão do sistema', 'Systeemversie', 'Systemversion', 'Systemversion', 'Systemversjon', 'Järjestelmäversio', 'システムバージョン', '시스템 버전', '系统版本', 'सिस्टम वर्शन', 'সিস্টেম সংস্করণ', 'Versi sistem', 'Versi sistem', 'เวอร์ชันระบบ', 'Phiên bản hệ thống', 'Bersyon ng system'],
  'browserName': ['Tarayıcı', 'Browser', 'Browser', 'Navegador', 'Navigateur', 'المتصفح', 'مرورگر', 'דפדפן', 'براؤزر', 'Браузер', 'Браузер', 'Przeglądarka', 'Prohlížeč', 'Browser', 'Böngésző', 'Πρόγραμμα περιήγησης', 'Browser', 'Navegador', 'Browser', 'Webbläsare', 'Browser', 'Nettleser', 'Selain', 'ブラウザ', '브라우저', '浏览器', 'ब्राउज़र', 'ব্রাউজার', 'Peramban', 'Pelayar', 'เบราว์เซอร์', 'Trình duyệt', 'Browser'],
  'platform': ['Platform', 'Platform', 'Plattform', 'Plataforma', 'Plateforme', 'المنصة', 'پلتفرم', 'פלטפורמה', 'پلیٹ فارم', 'Платформа', 'Платформа', 'Platforma', 'Platforma', 'Platformă', 'Platform', 'Πλατφόρμα', 'Piattaforma', 'Plataforma', 'Platform', 'Plattform', 'Platform', 'Plattform', 'Alusta', 'プラットフォーム', '플랫폼', '平台', 'प्लेटफ़ॉर्म', 'প্ল্যাটফর্ম', 'Platform', 'Platform', 'แพลตฟอร์ม', 'Nền tảng', 'Platform'],
  'hardware': ['Donanım', 'Hardware', 'Hardware', 'Hardware', 'Matériel', 'العتاد', 'سخت‌افزار', 'חומרה', 'ہارڈویئر', 'Оборудование', 'Апаратне забезпечення', 'Sprzęt', 'Hardware', 'Hardware', 'Hardver', 'Υλικό', 'Hardware', 'Hardware', 'Hardware', 'Hårdvara', 'Hardware', 'Maskinvare', 'Laitteisto', 'ハードウェア', '하드웨어', '硬件', 'हार्डवेयर', 'হার্ডওয়্যার', 'Perangkat keras', 'Perkakasan', 'ฮาร์ดแวร์', 'Phần cứng', 'Hardware'],
  'isPhysicalDevice': ['Fiziksel cihaz', 'Physical device', 'Physisches Gerät', 'Dispositivo físico', 'Appareil physique', 'جهاز فعلي', 'دستگاه فیزیکی', 'מכשיר פיזי', 'فزیکل ڈیوائس', 'Физическое устройство', 'Фізичний пристрій', 'Urządzenie fizyczne', 'Fyzické zařízení', 'Dispozitiv fizic', 'Fizikai eszköz', 'Φυσική συσκευή', 'Dispositivo fisico', 'Dispositivo físico', 'Fysiek apparaat', 'Fysisk enhet', 'Fysisk enhed', 'Fysisk enhet', 'Fyysinen laite', '実機', '실제 기기', '实体设备', 'भौतिक डिवाइस', 'ভৌত ডিভাইস', 'Perangkat fisik', 'Peranti fizikal', 'อุปกรณ์จริง', 'Thiết bị thật', 'Pisikal na device'],
  'numberOfCores': ['Çekirdek sayısı', 'CPU cores', 'CPU-Kerne', 'Núcleos de CPU', 'Cœurs du processeur', 'أنوية المعالج', 'هسته‌های پردازنده', 'ליבות מעבד', 'سی پی یو کورز', 'Ядра ЦП', 'Ядра ЦП', 'Rdzenie CPU', 'Jádra CPU', 'Nuclee CPU', 'CPU-magok', 'Πυρήνες CPU', 'Core CPU', 'Núcleos de CPU', 'CPU-kernen', 'CPU-kärnor', 'CPU-kerner', 'CPU-kjerner', 'Suoritinytimet', 'CPUコア数', 'CPU 코어', 'CPU 核心数', 'सीपीयू कोर', 'সিপিইউ কোর', 'Inti CPU', 'Teras CPU', 'คอร์ CPU', 'Số nhân CPU', 'Mga core ng CPU'],
  'computerName': ['Bilgisayar adı', 'Computer name', 'Computername', 'Nombre del equipo', 'Nom de l\'ordinateur', 'اسم الحاسوب', 'نام رایانه', 'שם המחשב', 'کمپیوٹر کا نام', 'Имя компьютера', 'Ім\'я комп\'ютера', 'Nazwa komputera', 'Název počítače', 'Numele computerului', 'Számítógép neve', 'Όνομα υπολογιστή', 'Nome del computer', 'Nome do computador', 'Computernaam', 'Datornamn', 'Computernavn', 'Datamaskinnavn', 'Tietokoneen nimi', 'コンピューター名', '컴퓨터 이름', '计算机名', 'कंप्यूटर का नाम', 'কম্পিউটারের নাম', 'Nama komputer', 'Nama komputer', 'ชื่อคอมพิวเตอร์', 'Tên máy tính', 'Pangalan ng computer'],
  'osRelease': ['İşletim sistemi sürümü', 'OS release', 'OS-Version', 'Versión del SO', 'Version de l\'OS', 'إصدار نظام التشغيل', 'نسخهٔ سیستم‌عامل', 'גרסת מערכת ההפעלה', 'او ایس ورژن', 'Версия ОС', 'Версія ОС', 'Wersja systemu', 'Verze OS', 'Versiune SO', 'OS-kiadás', 'Έκδοση ΛΣ', 'Versione del SO', 'Versão do SO', 'OS-versie', 'OS-version', 'OS-version', 'OS-versjon', 'Käyttöjärjestelmän versio', 'OSリリース', 'OS 릴리스', '系统发行版', 'ओएस रिलीज़', 'ওএস রিলিজ', 'Rilis OS', 'Keluaran OS', 'รุ่น OS', 'Bản phát hành HĐH', 'Release ng OS'],
  'majorVersion': ['Ana sürüm', 'Major version', 'Hauptversion', 'Versión principal', 'Version majeure', 'الإصدار الرئيسي', 'نسخهٔ اصلی', 'גרסה ראשית', 'مرکزی ورژن', 'Основная версия', 'Основна версія', 'Wersja główna', 'Hlavní verze', 'Versiune majoră', 'Főverzió', 'Κύρια έκδοση', 'Versione principale', 'Versão principal', 'Hoofdversie', 'Huvudversion', 'Hovedversion', 'Hovedversjon', 'Pääversio', 'メジャーバージョン', '주 버전', '主版本', 'मुख्य वर्शन', 'প্রধান সংস্করণ', 'Versi utama', 'Versi utama', 'เวอร์ชันหลัก', 'Phiên bản chính', 'Pangunahing bersyon'],
  'yes': ['Evet', 'Yes', 'Ja', 'Sí', 'Oui', 'نعم', 'بله', 'כן', 'ہاں', 'Да', 'Так', 'Tak', 'Ano', 'Da', 'Igen', 'Ναι', 'Sì', 'Sim', 'Ja', 'Ja', 'Ja', 'Ja', 'Kyllä', 'はい', '예', '是', 'हाँ', 'হ্যাঁ', 'Ya', 'Ya', 'ใช่', 'Có', 'Oo'],
  'no': ['Hayır', 'No', 'Nein', 'No', 'Non', 'لا', 'خیر', 'לא', 'نہیں', 'Нет', 'Ні', 'Nie', 'Ne', 'Nu', 'Nem', 'Όχι', 'No', 'Não', 'Nee', 'Nej', 'Nej', 'Nei', 'Ei', 'いいえ', '아니요', '否', 'नहीं', 'না', 'Tidak', 'Tidak', 'ไม่ใช่', 'Không', 'Hindi'],
};

/// Platform adlarının doğru yazılışı.
const Map<String, String> _kPlatformNames = {
  'android': 'Android', 'ios': 'iOS', 'macos': 'macOS', 'windows': 'Windows', 'linux': 'Linux', 'fuchsia': 'Fuchsia',
};

/// Ham değeri gösterime hazırlar: true/false → Evet/Hayır, platform adları doğru yazılır,
/// küçük harfle başlayan değerin ilk harfi büyütülür ("iPhone" gibi bilinçli yazımlar korunur).
String _devValue(ToolContext t, String v) {
  if (v == 'true') return t.t(_kDevL['yes']!);
  if (v == 'false') return t.t(_kDevL['no']!);
  final p = _kPlatformNames[v.toLowerCase()];
  if (p != null) return p;
  if (v.isEmpty) return v;
  final c = v[0];
  if (c != c.toLowerCase() || c == c.toUpperCase()) return v;
  if (v.length > 1 && v[1] != v[1].toLowerCase()) return v;
  return '${c.toUpperCase()}${v.substring(1)}';
}

class FilesTool extends StatefulWidget {
  final ToolContext t;
  const FilesTool(this.t, {super.key});

  @override
  State<FilesTool> createState() => _FilesToolState();
}

class _FilesToolState extends State<FilesTool> {
  List<PlatformFile> _picked = [];
  List<AppFile> _mine = [];

  ToolContext get t => widget.t;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  Future<void> _reload() async {
    final l = await AppFiles.list();
    if (mounted) setState(() => _mine = l);
  }

  Future<void> _pick() async {
    try {
      // Sistem dosya seçicisi (Android'de SAF): tüm depolama izni gerekmez.
      final r = await FilePicker.platform.pickFiles(allowMultiple: true, withData: false);
      if (r != null && mounted) setState(() => _picked = r.files);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(SnackBar(content: Text(t.tx('not_available'))));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final total = _picked.fold<int>(0, (a, f) => a + f.size);
    return ToolList(children: [
      AppInfoCard(L(t, 'saf_note'), icon: Icons.lock_rounded),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: AppButton(label: L(t, 'pick_files'), icon: Icons.folder_open_rounded, onPressed: _pick),
      ),
      if (_picked.isNotEmpty) ...[
        AppHeading('${_picked.length} · ${bytes(total)}', icon: Icons.description_rounded),
        for (final f in _picked)
          ListTile(
            leading: Icon(_iconFor(f.extension)),
            title: Text(f.name, maxLines: 1, overflow: TextOverflow.ellipsis),
            subtitle: Text('${bytes(f.size)} · ${(f.extension ?? '?').toUpperCase()}'),
            trailing: AppFiles.supported && f.path != null
                ? IconButton(
                    tooltip: L(t, 'save_copy'),
                    icon: const Icon(Icons.save_alt_rounded),
                    onPressed: () async {
                      final ok = await AppFiles.copyIn(f.path, f.name);
                      if (!mounted) return;
                      ScaffoldMessenger.maybeOf(context)
                          ?.showSnackBar(SnackBar(content: Text(ok ? '✓ ${f.name}' : t.tx('not_available'))));
                      await _reload();
                    },
                  )
                : null,
          ),
      ],
      if (AppFiles.supported) ...[
        AppHeading('${L(t, 'app_files')} · ${_mine.length}', icon: Icons.folder_special_rounded),
        if (_mine.isEmpty) AppInfoCard(L(t, 'empty')),
        for (final f in _mine)
          ListTile(
            leading: Icon(_iconFor(f.name.contains('.') ? f.name.split('.').last : null)),
            title: Text(f.name, maxLines: 1, overflow: TextOverflow.ellipsis),
            subtitle: Text(bytes(f.size)),
            trailing: IconButton(
              tooltip: L(t, 'delete'),
              icon: const Icon(Icons.delete_outline_rounded),
              onPressed: () async {
                final ok = await showDialog<bool>(
                  context: context,
                  builder: (c) => AlertDialog(
                    icon: const Icon(Icons.delete_forever_rounded, color: StudioLook.bad, size: 40),
                    title: Text(L(t, 'delete')),
                    content: Text(f.name),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(c, false), child: Text(t.core('cancel'))),
                      FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(t.core('delete'))),
                    ],
                  ),
                );
                if (ok == true) {
                  await AppFiles.delete(f.path);
                  await _reload();
                }
              },
            ),
          ),
      ],
    ]);
  }

  IconData _iconFor(String? ext) {
    switch ((ext ?? '').toLowerCase()) {
      case 'jpg':
      case 'jpeg':
      case 'png':
      case 'gif':
      case 'webp':
      case 'heic':
        return Icons.image_rounded;
      case 'mp4':
      case 'mov':
      case 'mkv':
      case 'webm':
        return Icons.movie_rounded;
      case 'mp3':
      case 'm4a':
      case 'wav':
      case 'ogg':
      case 'flac':
        return Icons.audiotrack_rounded;
      case 'pdf':
        return Icons.picture_as_pdf_rounded;
      case 'zip':
      case 'rar':
      case '7z':
        return Icons.folder_zip_rounded;
      case 'txt':
      case 'md':
      case 'doc':
      case 'docx':
        return Icons.article_rounded;
      default:
        return Icons.insert_drive_file_rounded;
    }
  }
}

// --------------------------------------------------- pil ve cihaz bilgisi

class DeviceInfoTool extends StatefulWidget {
  final ToolContext t;
  const DeviceInfoTool(this.t, {super.key});

  @override
  State<DeviceInfoTool> createState() => _DeviceInfoToolState();
}

class _DeviceInfoToolState extends State<DeviceInfoTool> {
  final _battery = Battery();
  int? _level;
  BatteryState? _state;
  StreamSubscription<BatteryState>? _sub;
  Map<String, Object?> _info = {};

  ToolContext get t => widget.t;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      _level = await _battery.batteryLevel;
      _state = await _battery.batteryState;
      _sub = _battery.onBatteryStateChanged.listen((s) async {
        final l = await _battery.batteryLevel;
        if (mounted) {
          setState(() {
            _state = s;
            _level = l;
          });
        }
      });
    } catch (_) {/* pil bilgisi yok */}
    try {
      final d = await DeviceInfoPlugin().deviceInfo;
      _info = d.data;
    } catch (_) {}
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  /// Platformlar arası anlamlı alanlar.
  List<(String, String)> _rows() {
    const keys = [
      'manufacturer', 'brand', 'model', 'name', 'device', 'product', 'systemName', 'systemVersion', 'browserName',
      'platform', 'hardware', 'isPhysicalDevice', 'numberOfCores', 'computerName', 'osRelease', 'majorVersion',
    ];
    final out = <(String, String)>[];
    for (final k in keys) {
      final v = _info[k];
      if (v == null || '$v'.isEmpty) continue;
      out.add((t.t(_kDevL[k] ?? [k]), _devValue(t, '$v'.split('.').last)));
    }
    final ver = _info['version'];
    if (ver is Map) {
      if (ver['release'] != null) out.add(('Android', '${ver['release']}'));
      if (ver['sdkInt'] != null) out.add(('SDK', '${ver['sdkInt']}'));
    }
    return out;
  }

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final s = AppLook.of(context);
    final size = mq.size;
    final dpr = mq.devicePixelRatio;
    final charging = _state == BatteryState.charging || _state == BatteryState.full;
    return ToolList(children: [
      if (_level != null && _level! >= 0) ...[
        BigReadout('$_level', unit: '%', caption: L(t, 'battery')),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: LinearProgressIndicator(
            value: _level! / 100,
            minHeight: 14,
            borderRadius: BorderRadius.circular(8),
            color: _level! < 20 ? Colors.redAccent : s.accent,
            backgroundColor: Colors.white12,
          ),
        ),
        if (charging)
          Padding(
            padding: const EdgeInsets.all(8),
            child: Center(child: Text('⚡ ${L(t, 'charging')}', style: const TextStyle(fontSize: 17))),
          ),
      ] else
        notAvailable(t),
      AppHeading(L(t, 'screen'), icon: Icons.smartphone_rounded),
      AppPanel(
        child: Column(children: [
          AppResult(label: 'dp', value: '${size.width.round()} × ${size.height.round()}', lang: t.lang),
          AppResult(
              label: 'px', value: '${(size.width * dpr).round()} × ${(size.height * dpr).round()}', lang: t.lang),
          AppResult(label: 'DPR', value: dpr.toStringAsFixed(2).dec, lang: t.lang),
          AppResult(label: 'Aa', value: mq.textScaler.scale(1).toStringAsFixed(2).dec, lang: t.lang),
        ]),
      ),
      AppHeading(L(t, 'device'), icon: Icons.memory_rounded),
      AppPanel(
        child: Column(children: [
          AppResult(label: L(t, 'system'), value: kIsWeb ? 'Web' : _devValue(t, defaultTargetPlatform.name), lang: t.lang),
          for (final (k, v) in _rows()) AppResult(label: k, value: v, lang: t.lang),
        ]),
      ),
    ]);
  }
}

// ------------------------------------------------------ ekran testi

class ScreenTestTool extends StatelessWidget {
  final ToolContext t;
  const ScreenTestTool(this.t, {super.key});

  @override
  Widget build(BuildContext context) {
    return ToolList(children: [
      AppInfoCard(L(t, 'tap_next'), icon: Icons.touch_app_rounded),
      Padding(
        padding: const EdgeInsets.all(16),
        child: AppButton(
          label: L(t, 'start'),
          icon: Icons.fullscreen_rounded,
          onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const _ColorCycle())),
        ),
      ),
    ]);
  }
}

class _ColorCycle extends StatefulWidget {
  const _ColorCycle();

  @override
  State<_ColorCycle> createState() => _ColorCycleState();
}

class _ColorCycleState extends State<_ColorCycle> {
  static const _colors = [
    Colors.black, Colors.white, Color(0xFFFF0000), Color(0xFF00FF00), Color(0xFF0000FF),
    Color(0xFF808080), Color(0xFFFFFF00), Color(0xFF00FFFF), Color(0xFFFF00FF),
  ];
  int _i = 0;

  @override
  void initState() {
    super.initState();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  }

  @override
  void dispose() {
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => setState(() => _i = (_i + 1) % (_colors.length + 1)),
      onLongPress: () => Navigator.of(context).pop(),
      child: _i < _colors.length
          ? Container(color: _colors[_i])
          : CustomPaint(painter: _GradientPainter(), child: const SizedBox.expand()),
    );
  }
}

class _GradientPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    const bands = [Colors.white, Colors.red, Colors.green, Colors.blue];
    final h = size.height / bands.length;
    for (var i = 0; i < bands.length; i++) {
      final r = Rect.fromLTWH(0, i * h, size.width, h);
      canvas.drawRect(r, Paint()..shader = LinearGradient(colors: [Colors.black, bands[i]]).createShader(r));
    }
  }

  @override
  bool shouldRepaint(_GradientPainter old) => false;
}

// ----------------------------------------------------- dokunmatik ve tuş

class TouchTestTool extends StatefulWidget {
  final ToolContext t;
  const TouchTestTool(this.t, {super.key});

  @override
  State<TouchTestTool> createState() => _TouchTestToolState();
}

class _TouchTestToolState extends State<TouchTestTool> {
  static const _cols = 10, _rows = 18;
  final Set<int> _hit = {};
  final List<String> _keys = [];
  final _focus = FocusNode();
  int _pointers = 0;

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  void _mark(Offset p, Size size) {
    final c = (p.dx / size.width * _cols).floor(), r = (p.dy / size.height * _rows).floor();
    if (c < 0 || r < 0 || c >= _cols || r >= _rows) return;
    if (_hit.add(r * _cols + c)) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.t;
    final s = AppLook.of(context);
    return Focus(
      focusNode: _focus,
      autofocus: true,
      onKeyEvent: (node, e) {
        if (e is KeyDownEvent) {
          setState(() {
            _keys.insert(0, e.logicalKey.keyLabel.isEmpty ? e.logicalKey.debugName ?? '?' : e.logicalKey.keyLabel);
            if (_keys.length > 12) _keys.removeLast();
          });
        }
        return KeyEventResult.ignored;
      },
      child: Column(children: [
        Padding(
          padding: const EdgeInsets.all(8),
          child: Text('${(_hit.length * 100 / (_cols * _rows)).round()}% · ✋ $_pointers',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
        ),
        Expanded(
          child: LayoutBuilder(builder: (context, c) {
            final size = Size(c.maxWidth, c.maxHeight);
            return Listener(
              onPointerDown: (e) {
                setState(() => _pointers++);
                _mark(e.localPosition, size);
              },
              onPointerMove: (e) => _mark(e.localPosition, size),
              onPointerUp: (_) => setState(() => _pointers = (_pointers - 1).clamp(0, 99)),
              onPointerCancel: (_) => setState(() => _pointers = (_pointers - 1).clamp(0, 99)),
              child: CustomPaint(size: size, painter: _GridPainter(_hit, _cols, _rows, s.accent)),
            );
          }),
        ),
        Padding(
          padding: const EdgeInsets.all(8),
          child: Text(_keys.isEmpty ? L(t, 'keys_hint') : _keys.join('  '),
              maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white70)),
        ),
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          Flexible(child: Text(L(t, 'touch_hint'), style: const TextStyle(color: Colors.white60, fontSize: 12))),
          TextButton(
            onPressed: () => setState(() {
              _hit.clear();
              _keys.clear();
            }),
            child: Text(L(t, 'reset')),
          ),
        ]),
      ]),
    );
  }
}

class _GridPainter extends CustomPainter {
  final Set<int> hit;
  final int cols, rows;
  final Color color;
  _GridPainter(this.hit, this.cols, this.rows, this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width / cols, h = size.height / rows;
    final line = Paint()
      ..color = Colors.white12
      ..style = PaintingStyle.stroke;
    final fill = Paint()..color = color.withValues(alpha: 0.6);
    for (var r = 0; r < rows; r++) {
      for (var c = 0; c < cols; c++) {
        final rect = Rect.fromLTWH(c * w, r * h, w, h);
        if (hit.contains(r * cols + c)) canvas.drawRect(rect, fill);
        canvas.drawRect(rect, line);
      }
    }
  }

  @override
  bool shouldRepaint(_GridPainter old) => true;
}
