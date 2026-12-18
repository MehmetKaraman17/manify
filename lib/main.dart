import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter_chrome_cast/flutter_chrome_cast.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:just_audio/just_audio.dart';
import 'package:just_audio_background/just_audio_background.dart';
import 'package:just_waveform/just_waveform.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:typed_data';
import 'package:permission_handler/permission_handler.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:network_info_plus/network_info_plus.dart';
import 'package:flutter/services.dart';
import 'tv_server.dart';
Future<void> googleCastHazirla() async {
  if (!Platform.isAndroid && !Platform.isIOS) {
    return;
  }

  const appId = GoogleCastDiscoveryCriteria.kDefaultApplicationId;

  final GoogleCastOptions options;

  if (Platform.isAndroid) {
    options = GoogleCastOptionsAndroid(
      appId: appId,
      stopCastingOnAppTerminated: false,
    );
  } else {
    options = IOSGoogleCastOptions(
      GoogleCastDiscoveryCriteriaInitialize.initWithApplicationID(appId),
      stopCastingOnAppTerminated: false,
    );
  }

  await GoogleCastContext.instance.setSharedInstanceWithOptions(options);
}
final TvServer tvServer = TvServer();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await JustAudioBackground.init(
    androidNotificationChannelId:
        'com.example.muzik_uygulamasi.audio',
    androidNotificationChannelName:
        'Manify müzik oynatma',
    androidNotificationOngoing: true,
  );

  // Önce TV sunucusunu başlat.
  try {
    final String tvAdresi = await tvServer.baslat();
    debugPrint('MANIFY TV ADRESİ: $tvAdresi');
  } catch (hata, stackTrace) {
    debugPrint('MANIFY TV SUNUCUSU AÇILAMADI: $hata');
    debugPrintStack(stackTrace: stackTrace);
  }

  // Cast sunucuyu engellemesin.
 /* try {
    await googleCastHazirla().timeout(
      const Duration(seconds: 5),
    );
    debugPrint('GOOGLE CAST HAZIRLANDI');
  } catch (hata, stackTrace) {
    debugPrint('GOOGLE CAST HATASI: $hata');
    debugPrintStack(stackTrace: stackTrace);
  }*/ 

  runApp(const MuzikUygulamasi());
}

class MuzikUygulamasi extends StatelessWidget {
  const MuzikUygulamasi({super.key});

  static const Color turuncu = Color(0xFFFF7A00);
  static const Color siyah = Color(0xFF0B0B0B);
  
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Manify',
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: siyah,
        colorScheme: const ColorScheme.dark(
          primary: turuncu,
          secondary: turuncu,
          surface: Color(0xFF181818),
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: siyah,
          foregroundColor: Colors.white,
          elevation: 0,
          centerTitle: false,
        ),
        sliderTheme: const SliderThemeData(
          activeTrackColor: turuncu,
          inactiveTrackColor: Color(0xFF3A3A3A),
          thumbColor: turuncu,
          overlayColor: Color(0x33FF7A00),
        ),
        bottomNavigationBarTheme: const BottomNavigationBarThemeData(
          backgroundColor: Color(0xFF151515),
          selectedItemColor: turuncu,
          unselectedItemColor: Colors.white54,
          type: BottomNavigationBarType.fixed,
        ),
      ),
      home: const Anasayfa(),
    );
  }
}

class Sarki {
  String ad;
  String sanatci;
  final String dosyaYolu;
  final String gorselYolu;
  final bool cihazdanMi;
  final int? cihazSarkiId;
  String? ozelKapakYolu;

  Sarki({
    required this.ad,
    required this.sanatci,
    required this.dosyaYolu,
    required this.gorselYolu,
    this.cihazdanMi = false,
    this.cihazSarkiId,
    this.ozelKapakYolu,
  });
}


class ChartSarki {
  final int sira;
  final String ad;
  final String sanatci;
  final String kapakUrl;
  final String spotifyUrl;
  final int? gunlukDinlenme;
  final int? gunlukDegisim;
  final int? toplamDinlenme;
  final String chartTarihi;

  const ChartSarki({
    required this.sira,
    required this.ad,
    required this.sanatci,
    required this.kapakUrl,
    required this.spotifyUrl,
    required this.gunlukDinlenme,
    required this.gunlukDegisim,
    required this.toplamDinlenme,
    required this.chartTarihi,
  });

  factory ChartSarki.fromJson(Map<String, dynamic> json) {
    return ChartSarki(
      sira: (json['rank'] as num?)?.toInt() ?? 0,
      ad: json['title']?.toString() ?? 'Bilinmeyen şarkı',
      sanatci: json['artist']?.toString() ?? 'Bilinmeyen sanatçı',
      kapakUrl: json['imageUrl']?.toString() ?? '',
      spotifyUrl: json['spotifyUrl']?.toString() ?? '',
      gunlukDinlenme: (json['dailyStreams'] as num?)?.toInt(),
      gunlukDegisim: (json['dailyChange'] as num?)?.toInt(),
      toplamDinlenme: (json['totalStreams'] as num?)?.toInt(),
      chartTarihi: json['chartDate']?.toString() ?? '',
    );
  }
}

enum GorselKisilik { otomatik, inferno, neon, cosmos, ocean, ozel }

class _TozNoktasi {
  final String id;
  final int daireIndexi;
  final Offset merkez;
  final double boyut;
  final Color renk;
  final double opaklik;

  const _TozNoktasi({
    required this.id,
    required this.daireIndexi,
    required this.merkez,
    required this.boyut,
    required this.renk,
    required this.opaklik,
  });
}

class _AktifAlev {
  final String id;
  final Offset konum;
  final int baslangicMs;

  const _AktifAlev({
    required this.id,
    required this.konum,
    required this.baslangicMs,
  });
}



class _KisilikSekliPainter extends CustomPainter {
  final GorselKisilik kisilik;
  final Color renk;
  final double enerji;

  const _KisilikSekliPainter({
    required this.kisilik,
    required this.renk,
    required this.enerji,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final merkez = Offset(size.width / 2, size.height / 2);
    final kisa = math.min(size.width, size.height);
    final dolgu = Paint()
      ..style = PaintingStyle.fill
      ..shader = RadialGradient(
        colors: [
          renk.withOpacity(0.10 + enerji * 0.34),
          renk.withOpacity(0.03 + enerji * 0.12),
          Colors.transparent,
        ],
      ).createShader(Offset.zero & size);
    final cizgi = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5 + enerji * 3.0
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = renk.withOpacity(0.28 + enerji * 0.58)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, 5 + enerji * 12);

    switch (kisilik) {
      case GorselKisilik.inferno:
        final yol = Path()
          ..moveTo(merkez.dx, size.height * 0.06)
          ..cubicTo(
            size.width * 0.78,
            size.height * 0.28,
            size.width * 0.84,
            size.height * 0.62,
            merkez.dx,
            size.height * 0.94,
          )
          ..cubicTo(
            size.width * 0.13,
            size.height * 0.68,
            size.width * 0.24,
            size.height * 0.38,
            merkez.dx,
            size.height * 0.06,
          )
          ..close();
        canvas.drawPath(yol, dolgu);
        canvas.drawPath(yol, cizgi);
        final icAlev = Path()
          ..moveTo(merkez.dx, size.height * 0.34)
          ..quadraticBezierTo(
            size.width * 0.72,
            size.height * 0.58,
            merkez.dx,
            size.height * 0.82,
          )
          ..quadraticBezierTo(
            size.width * 0.31,
            size.height * 0.62,
            merkez.dx,
            size.height * 0.34,
          );
        canvas.drawPath(icAlev, cizgi..strokeWidth *= 0.75);
        break;
      case GorselKisilik.neon:
        final yol = Path();
        for (int i = 0; i < 6; i++) {
          final aci = (-math.pi / 2) + (i * math.pi / 3);
          final nokta = merkez + Offset(math.cos(aci), math.sin(aci)) * (kisa * 0.43);
          if (i == 0) yol.moveTo(nokta.dx, nokta.dy); else yol.lineTo(nokta.dx, nokta.dy);
        }
        yol.close();
        canvas.drawPath(yol, dolgu);
        canvas.drawPath(yol, cizgi);
        canvas.drawLine(
          Offset(size.width * 0.25, size.height * 0.66),
          Offset(size.width * 0.72, size.height * 0.28),
          cizgi..strokeWidth *= 0.78,
        );
        canvas.drawLine(
          Offset(size.width * 0.32, size.height * 0.78),
          Offset(size.width * 0.80, size.height * 0.40),
          cizgi,
        );
        break;
      case GorselKisilik.cosmos:
        final yol = Path();
        for (int i = 0; i < 10; i++) {
          final yaricap = i.isEven ? kisa * 0.44 : kisa * 0.20;
          final aci = (-math.pi / 2) + (i * math.pi / 5);
          final nokta = merkez + Offset(math.cos(aci), math.sin(aci)) * yaricap;
          if (i == 0) yol.moveTo(nokta.dx, nokta.dy); else yol.lineTo(nokta.dx, nokta.dy);
        }
        yol.close();
        canvas.drawPath(yol, dolgu);
        canvas.drawPath(yol, cizgi);
        canvas.drawCircle(merkez, kisa * 0.11, cizgi..strokeWidth *= 0.72);
        break;
      case GorselKisilik.ocean:
        final damla = Path()
          ..moveTo(merkez.dx, size.height * 0.06)
          ..cubicTo(
            size.width * 0.80,
            size.height * 0.42,
            size.width * 0.82,
            size.height * 0.72,
            merkez.dx,
            size.height * 0.94,
          )
          ..cubicTo(
            size.width * 0.18,
            size.height * 0.72,
            size.width * 0.20,
            size.height * 0.42,
            merkez.dx,
            size.height * 0.06,
          )
          ..close();
        canvas.drawPath(damla, dolgu);
        canvas.drawPath(damla, cizgi);
        final dalga = Path()
          ..moveTo(size.width * 0.24, size.height * 0.62)
          ..quadraticBezierTo(
            size.width * 0.39,
            size.height * 0.50,
            size.width * 0.54,
            size.height * 0.62,
          )
          ..quadraticBezierTo(
            size.width * 0.68,
            size.height * 0.73,
            size.width * 0.78,
            size.height * 0.60,
          );
        canvas.drawPath(dalga, cizgi..strokeWidth *= 0.72);
        break;
      case GorselKisilik.otomatik:
      case GorselKisilik.ozel:
        canvas.drawCircle(merkez, kisa * 0.43, dolgu);
        canvas.drawCircle(merkez, kisa * 0.43, cizgi);
        break;
    }
  }

  @override
  bool shouldRepaint(covariant _KisilikSekliPainter oldDelegate) {
    return oldDelegate.kisilik != kisilik ||
        oldDelegate.renk != renk ||
        (oldDelegate.enerji - enerji).abs() > 0.01;
  }
}


class _AltigenCercevePainter extends CustomPainter {
  final Color renk;
  final double enerji;

  const _AltigenCercevePainter({
    required this.renk,
    required this.enerji,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final yol = const _AltigenClipper().getClip(size);
    final boya = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5 + (enerji * 2.5)
      ..strokeJoin = StrokeJoin.round
      ..color = renk.withOpacity(0.10 + (enerji * 0.55));
    canvas.drawPath(yol, boya);
  }

  @override
  bool shouldRepaint(covariant _AltigenCercevePainter oldDelegate) {
    return oldDelegate.renk != renk || oldDelegate.enerji != enerji;
  }
}

class _AltigenClipper extends CustomClipper<Path> {
  const _AltigenClipper();

  @override
  Path getClip(Size size) {
    final path = Path();
    final merkez = Offset(size.width / 2, size.height / 2);
    final yaricap = math.min(size.width, size.height) / 2;

    for (int i = 0; i < 6; i++) {
      final aci = (-math.pi / 2) + (i * math.pi / 3);
      final nokta = Offset(
        merkez.dx + math.cos(aci) * yaricap,
        merkez.dy + math.sin(aci) * yaricap,
      );
      if (i == 0) {
        path.moveTo(nokta.dx, nokta.dy);
      } else {
        path.lineTo(nokta.dx, nokta.dy);
      }
    }
    path.close();
    return path;
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}



class _UcgenClipper extends CustomClipper<Path> {
  const _UcgenClipper();

  @override
  Path getClip(Size size) {
    final path = Path()
      ..moveTo(size.width / 2, 0)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    return path;
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

class _UcgenCercevePainter extends CustomPainter {
  final Color renk;
  final double enerji;

  const _UcgenCercevePainter({
    required this.renk,
    required this.enerji,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final yol = const _UcgenClipper().getClip(size);
    final boya = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5 + (enerji * 2.5)
      ..strokeJoin = StrokeJoin.round
      ..color = renk.withOpacity(0.10 + (enerji * 0.55));
    canvas.drawPath(yol, boya);
  }

  @override
  bool shouldRepaint(covariant _UcgenCercevePainter oldDelegate) {
    return oldDelegate.renk != renk || oldDelegate.enerji != enerji;
  }
}

class _JoleClipper extends CustomClipper<Path> {
  final double faz;
  final double enerji;

  const _JoleClipper({required this.faz, required this.enerji});

  @override
  Path getClip(Size size) {
    final merkez = Offset(size.width / 2, size.height / 2);
    final temel = math.min(size.width, size.height) / 2;
    final path = Path();
    const noktaSayisi = 48;

    for (int i = 0; i <= noktaSayisi; i++) {
      final aci = (i / noktaSayisi) * math.pi * 2;
      final dalga1 = math.sin((aci * 3) + faz) * (0.025 + enerji * 0.055);
      final dalga2 = math.sin((aci * 5) - (faz * 0.7)) * (0.012 + enerji * 0.025);
      final yaricap = temel * (0.91 + dalga1 + dalga2);
      final nokta = Offset(
        merkez.dx + math.cos(aci) * yaricap,
        merkez.dy + math.sin(aci) * yaricap,
      );
      if (i == 0) {
        path.moveTo(nokta.dx, nokta.dy);
      } else {
        path.lineTo(nokta.dx, nokta.dy);
      }
    }
    path.close();
    return path;
  }

  @override
  bool shouldReclip(covariant _JoleClipper oldClipper) {
    return (oldClipper.faz - faz).abs() > 0.01 ||
        (oldClipper.enerji - enerji).abs() > 0.01;
  }
}

class _JoleCercevePainter extends CustomPainter {
  final Color renk;
  final double enerji;
  final double faz;

  const _JoleCercevePainter({
    required this.renk,
    required this.enerji,
    required this.faz,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final yol = _JoleClipper(faz: faz, enerji: enerji).getClip(size);
    final boya = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5 + (enerji * 2.4)
      ..color = renk.withOpacity(0.12 + (enerji * 0.58))
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, 2 + enerji * 5);
    canvas.drawPath(yol, boya);
  }

  @override
  bool shouldRepaint(covariant _JoleCercevePainter oldDelegate) {
    return oldDelegate.renk != renk ||
        (oldDelegate.enerji - enerji).abs() > 0.01 ||
        (oldDelegate.faz - faz).abs() > 0.01;
  }
}

class _OceanDalgaPainter extends CustomPainter {
  final double faz;
  final double enerji;
  final Color renk;

  const _OceanDalgaPainter({
    required this.faz,
    required this.enerji,
    required this.renk,
  });

  @override
  void paint(Canvas canvas, Size size) {
    for (int katman = 0; katman < 4; katman++) {
      final path = Path();
      final tabanY = size.height * (0.28 + katman * 0.17);
      final genlik = 10 + (enerji * 26) + katman * 3;
      final frekans = 1.15 + katman * 0.18;
      for (double x = -10; x <= size.width + 10; x += 6) {
        final y = tabanY +
            math.sin((x / size.width) * math.pi * 2 * frekans + faz + katman) *
                genlik;
        if (x <= -10) {
          path.moveTo(x, y);
        } else {
          path.lineTo(x, y);
        }
      }
      final boya = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2 + katman * 0.35 + enerji * 1.4
        ..color = renk.withOpacity(0.05 + enerji * 0.08 + katman * 0.015)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, 4 + enerji * 8);
      canvas.drawPath(path, boya);
    }
  }

  @override
  bool shouldRepaint(covariant _OceanDalgaPainter oldDelegate) {
    return (oldDelegate.faz - faz).abs() > 0.01 ||
        (oldDelegate.enerji - enerji).abs() > 0.01 ||
        oldDelegate.renk != renk;
  }
}

class Anasayfa extends StatefulWidget {
  const Anasayfa({super.key});

  @override
  State<Anasayfa> createState() => _AnasayfaState();
}

class _AnasayfaState extends State<Anasayfa> {
  String _tvAdresi = "Yükleniyor...";
  bool _tvSesiAcik = false;
  double _tvSesSeviyesi = 1.0;
  static const Color turuncu = Color(0xFFFF7A00);
  static const Color kartRengi = Color(0xE6181818);
  static const Color seciliKartRengi = Color(0xE63A210D);
  
  final List<Sarki> sarkilar = [
    Sarki(
      ad: 'Gece Ritmi',
      sanatci: 'Manify Demo',
      dosyaYolu: 'assets/audio/gece_ritmi.wav',
      gorselYolu: 'assets/images/gece_ritmi.jpg',
    ),
    Sarki(
      ad: 'Okyanus Akışı',
      sanatci: 'Manify Demo',
      dosyaYolu: 'assets/audio/okyanus_akisi.wav',
      gorselYolu: 'assets/images/okyanus_akisi.jpg',
    ),
    Sarki(
      ad: 'Kozmik Yankı',
      sanatci: 'Manify Demo',
      dosyaYolu: 'assets/audio/kozmik_yanki.wav',
      gorselYolu: 'assets/images/kozmik_yanki.jpg',
    ),
  ];

  final Set<String> favoriSarkilar = {};
  final Set<String> gizlenenSarkilar = {};
  final Map<String, Waveform> dalgaOnbellegi = {};
  final Map<String, Uint8List?> cihazKapaklari = {};
  final Map<String, Color> kapakTemaOnbellegi = {};
  final Map<String, Uri> bildirimKapakOnbellegi = {};
  final Map<String, String> duzenlenmisAdlar = {};
  final Map<String, String> duzenlenmisSanatcilar = {};
  final Map<String, String> ozelKapakYollari = {};
final Map<String, String> cihazYerelDosyalari = {};
final Map<String, Future<String?>> cihazHazirlamaGorevleri = {};
  final AudioPlayer oyuncu = AudioPlayer();
  final math.Random rastgeleSecici = math.Random();

  late final StreamSubscription<ProcessingState> oynaticiDinleyici;
  late final StreamSubscription<Duration> konumDinleyici;
  late final StreamSubscription<int?> kuyrukDinleyici;
  late final StreamSubscription<PlayerState> oynatmaDurumuDinleyici;
  Timer? bosSehirZamanlayici;
  Timer? tvSenkronZamanlayici;
  static const MethodChannel cihazMuzikKanali =
    MethodChannel('manify/device_music');

  int secilenSarkiIndex = -1;
  int analizKimligi = 0;
  int gorselSahne = 0;
  int sonSahneDegisimMs = -5000;
  int seciliSayfa = 0;
  int aktifBassTozu = 0;
  int oynatmaKonumuMs = 0;
  int bosSehirZamanMs = 0;
  int sonGorselKareMs = -1000;
  int sonAracKonumMs = -1;
  int sehirHavaEfekti = 0;
  int temaAnalizKimligi = 0;
  int enerjiSeviyesi = 0;
  GorselKisilik seciliKisilik = GorselKisilik.otomatik;
  GorselKisilik otomatikKisilik = GorselKisilik.cosmos;
  static const int maksimumBassTozu = 32;
  static const int maksimumAlevSayisi = 4;
  static const int alevSuresiMs = 2500;
  double sesSeviyesi = 1.0;
  double sesEnerjisi = 0.0;
  double sehirDonmusEnerjisi = 0.05;
  double aracYolFazi = 0.0;
  double tozFazi = 0.0;
  Color kapakTemaRengi = turuncu;
  Color ozelModRengi = const Color(0xFFFF7A00);
  final List<_AktifAlev> aktifAlevler = [];
  List<Sarki> aktifBildirimKuyrugu = [];
  String aramaMetni = '';
  bool calisiyorMu = false;
  bool bassModu = true;
  bool alevTetikBekliyor = false;
  bool dusukSesBolgesinde = false;
  bool tekrarAcik = false;
  bool karisikCalmaAcik = false;
  bool dalgaHazirlaniyor = false;
  bool bildirimKuyruguKuruluyor = false;
  bool sarkiYukleniyor = false;
  Waveform? aktifDalga;

  static const String kesfetApiAdresi =
         'https://manify-backend.onrender.com/api/charts';
  final List<ChartSarki> turkiyeChart = [];
  final List<ChartSarki> globalChart = [];
  bool kesfetYukleniyor = false;
  String? kesfetHatasi;
  String kesfetGuncellemeTarihi = '';

  GorselKisilik get aktifKisilik =>
      seciliKisilik == GorselKisilik.otomatik
          ? otomatikKisilik
          : seciliKisilik;

  String _kisilikAdi(GorselKisilik kisilik) {
    switch (kisilik) {
      case GorselKisilik.otomatik:
        return 'Otomatik';
      case GorselKisilik.inferno:
        return 'Inferno';
      case GorselKisilik.neon:
        return 'Neon';
      case GorselKisilik.cosmos:
        return 'Cosmos';
      case GorselKisilik.ocean:
        return 'Ocean';
      case GorselKisilik.ozel:
        return 'Özel';
    }
  }

  IconData _kisilikIkonu(GorselKisilik kisilik) {
    switch (kisilik) {
      case GorselKisilik.otomatik:
        return Icons.auto_awesome_rounded;
      case GorselKisilik.inferno:
        return Icons.local_fire_department_rounded;
      case GorselKisilik.neon:
        return Icons.bolt_rounded;
      case GorselKisilik.cosmos:
        return Icons.nights_stay_rounded;
      case GorselKisilik.ocean:
        return Icons.water_rounded;
      case GorselKisilik.ozel:
        return Icons.palette_rounded;
    }
  }

  List<Color> get _aktifKisilikPaleti {
    switch (aktifKisilik) {
      case GorselKisilik.inferno:
        return const [
          Color(0xFFFF2400), // kor ateş kırmızısı
          Color(0xFFFF8C00), // turuncu alev
          Color(0xFFFFD600), // sıcak sarı
          Color(0xFF8B0000), // koyu köz
        ];
      case GorselKisilik.neon:
        return const [
          Color(0xFF00FFEA), // elektrik camgöbeği
          Color(0xFFFF00C8), // neon pembe
          Color(0xFFB6FF00), // asit yeşili
          Color(0xFF7A00FF), // ultraviyole
        ];
      case GorselKisilik.cosmos:
        return const [
          Color(0xFF5A189A), // derin uzay moru
          Color(0xFF240046), // gece boşluğu
          Color(0xFFF72585), // galaksi pembesi
          Color(0xFFC8B6FF), // yıldız tozu
        ];
      case GorselKisilik.ocean:
        return const [
          Color(0xFF006DFF), // okyanus mavisi
          Color(0xFF00C2FF), // açık su
          Color(0xFF00FFD1), // deniz köpüğü
          Color(0xFF004E64), // derin deniz
        ];
      case GorselKisilik.ozel:
        final hsv = HSVColor.fromColor(ozelModRengi);
        return [
          ozelModRengi,
          hsv.withHue((hsv.hue + 24) % 360)
              .withSaturation((hsv.saturation * 0.88).clamp(0.0, 1.0))
              .withValue((hsv.value * 1.08).clamp(0.0, 1.0))
              .toColor(),
          hsv.withHue((hsv.hue + 342) % 360)
              .withSaturation((hsv.saturation * 0.70).clamp(0.0, 1.0))
              .withValue((hsv.value * 1.18).clamp(0.0, 1.0))
              .toColor(),
          hsv.withSaturation((hsv.saturation * 0.92).clamp(0.0, 1.0))
              .withValue((hsv.value * 0.48).clamp(0.0, 1.0))
              .toColor(),
        ];
      case GorselKisilik.otomatik:
        return const [
          Color(0xFFFF2400),
          Color(0xFF00FFEA),
          Color(0xFF5A189A),
          Color(0xFF006DFF),
        ];
    }
  }

  Color get _modVurguRengi {
    final palet = _aktifKisilikPaleti;
    if (seciliKisilik != GorselKisilik.otomatik) {
      return palet.first;
    }

    // Otomatik modda aktif kişiliğin iki ana rengini ritme göre harmanla.
    return Color.lerp(
          palet[0],
          palet[1],
          (0.20 + sesEnerjisi * 0.55).clamp(0.0, 1.0),
        ) ??
        palet.first;
  }

  double get _ritimParlamaDegeri {
    if (!calisiyorMu) {
      return 0.18;
    }

    final nefes = (math.sin(tozFazi * 1.75) + 1) / 2;
    return (0.24 + sesEnerjisi * 0.58 + nefes * 0.18)
        .clamp(0.0, 1.0)
        .toDouble();
  }

  Color get _senkronCerceveRengi {
    final parlama = _ritimParlamaDegeri;
    return Color.lerp(
      _modVurguRengi,
      Colors.white,
      0.08 + parlama * 0.18,
    )!;
  } 

  double get _kisilikEfektCarpani {
    switch (aktifKisilik) {
      case GorselKisilik.inferno:
        return 1.28;
      case GorselKisilik.neon:
        return 1.12;
      case GorselKisilik.cosmos:
        return 1.00;
      case GorselKisilik.ocean:
        return 0.84;
      case GorselKisilik.ozel:
        return 1.0;
      case GorselKisilik.otomatik:
        return 1.0;
    }
  }

  bool get sarkiSecildiMi => secilenSarkiIndex >= 0;

  Sarki? get secilenSarki {
    if (!sarkiSecildiMi) {
      return null;
    }
    return sarkilar[secilenSarkiIndex];
  }

  List<Sarki> get filtrelenmisSarkilar {
    List<Sarki> sonuc = sarkilar
    .where(
      (sarki) => !gizlenenSarkilar.contains(sarki.dosyaYolu),
    )
    .toList();

if (seciliSayfa == 1) {
  sonuc = sonuc
      .where((sarki) => favoriSarkilar.contains(sarki.ad))
      .toList();
}

    final aranan = aramaMetni.trim().toLowerCase();
    if (aranan.isEmpty) {
      return sonuc;
    }

    return sonuc.where((sarki) {
      return sarki.ad.toLowerCase().contains(aranan) ||
          sarki.sanatci.toLowerCase().contains(aranan);
    }).toList();
  }
  Future<void> tvAdresiniGetir() async {
  final info = NetworkInfo();

  try {
    final ip = await info.getWifiIP();

    setState(() {
      _tvAdresi =
          ip == null ? "Wi-Fi'ye bağlı değilsiniz" : "http://$ip:8080";
    });
  } catch (_) {
    setState(() {
      _tvAdresi = "IP alınamadı";
    });
  }
}

String? _tvSesYolunuGetir(Sarki? sarki) {
  if (sarki == null) {
    return null;
  }

  if (!sarki.cihazdanMi) {
    // Asset şarkıları tv_server.dart içindeki rootBundle üzerinden okunur.
    return sarki.dosyaYolu;
  }

  // content:// adresleri tarayıcıya doğrudan verilemez. Cihaz şarkısının
  // uygulama için hazırlanmış gerçek dosya yolunu gönderiyoruz.
  final yerelYol = cihazYerelDosyalari[sarki.dosyaYolu];
  if (yerelYol != null && File(yerelYol).existsSync()) {
    return yerelYol;
  }

  return null;
}

Future<void> _tvSesiniDegistir(bool yeniDeger) async {
  if (yeniDeger) {
    final sarki = secilenSarki;

    if (sarki != null && sarki.cihazdanMi) {
      final yerelYol = await cihazSarkisiniHazirla(sarki);

      if (yerelYol == null || !File(yerelYol).existsSync()) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Bu şarkı TV için hazırlanamadı. Başka bir şarkıyla tekrar dene.',
              ),
            ),
          );
        }
        return;
      }
    }
  }

  if (!mounted) {
    return;
  }

  setState(() {
    _tvSesiAcik = yeniDeger;
  });
}
 

 @override
void initState() {
  super.initState();

  tvAdresiniGetir();

  tvSenkronZamanlayici = Timer.periodic(
  const Duration(milliseconds: 250),  
  (_) {
    if (!mounted) {
      return;
    }

    final sarki = secilenSarki;
  
 tvServer.guncelle(
  bassModu: bassModu,
  mod: _kisilikAdi(aktifKisilik),
  sarki: sarki?.ad ?? 'Şarkı seçilmedi',
  sanatci: sarki?.sanatci ?? '',
  calisiyorMu: calisiyorMu,
  enerji: calisiyorMu ? sesEnerjisi : 0.0,
  kapakYolu: sarki?.ozelKapakYolu ??
      ((sarki?.cihazdanMi ?? false) ? null : sarki?.gorselYolu),
  kapakBaytlari: sarki != null && sarki.cihazdanMi
      ? cihazKapaklari[sarki.dosyaYolu]
      : null,
  sesYolu: _tvSesYolunuGetir(sarki),
  pozisyonMs: oyuncu.position.inMilliseconds,
  sureMs: oyuncu.duration?.inMilliseconds ?? 0,
  tvSesiAcik: _tvSesiAcik,
  tvSesSeviyesi: _tvSesSeviyesi,
);

  },
);
favorileriYukle();
unawaited(_duzenlemeleriVeCihazSarkilariniYukle());

    oynaticiDinleyici = oyuncu.processingStateStream.listen((durum) {
      if (durum == ProcessingState.completed && !tekrarAcik) {
        sonrakiSarki();
      }
    });

    oynatmaDurumuDinleyici = oyuncu.playerStateStream.listen((durum) {
      if (!mounted || calisiyorMu == durum.playing) {
        return;
      }
      setState(() {
        calisiyorMu = durum.playing;
        if (!durum.playing) {
          sehirDonmusEnerjisi = sesEnerjisi;
          sesEnerjisi = 0;
        }
      });
    });

    kuyrukDinleyici = oyuncu.currentIndexStream.listen((kuyrukIndexi) {
      if (!mounted ||
          bildirimKuyruguKuruluyor ||
          kuyrukIndexi == null ||
          kuyrukIndexi < 0 ||
          kuyrukIndexi >= aktifBildirimKuyrugu.length) {
        return;
      }

      final yeniSarki = aktifBildirimKuyrugu[kuyrukIndexi];
      if (secilenSarki?.dosyaYolu == yeniSarki.dosyaYolu) {
        return;
      }

      // Kilit ekranı veya bildirimden sonraki/önceki seçildiğinde
      // uygulamanın görselleri ve analizleri de yeni şarkıya geçirilir.
      unawaited(sarkiSec(yeniSarki));
    });

    konumDinleyici = oyuncu
        .createPositionStream(
          minPeriod: const Duration(milliseconds: 45),
          maxPeriod: const Duration(milliseconds: 65),
          steps: 4000,
        )
        .listen((konum) {
          _sesEnerjisiniGuncelle(konum);
        });

    bosSehirZamanlayici = Timer.periodic(
      const Duration(milliseconds: 50),
      (_) {
        if (!mounted || seciliSayfa != 2 || sarkiSecildiMi) {
          return;
        }
        setState(() {
          bosSehirZamanMs += 50;
        });
      },
    );
  }

  Future<void> _duzenlemeleriVeCihazSarkilariniYukle() async {
    final kayitAlani = await SharedPreferences.getInstance();

    Map<String, String> haritayiOku(String anahtar) {
      try {
        final ham = kayitAlani.getString(anahtar);
        if (ham == null || ham.isEmpty) {
          return {};
        }
        final cozulmus = Map<String, dynamic>.from(
          jsonDecode(ham) as Map,
        );
        return cozulmus.map(
          (anahtar, deger) => MapEntry(
            anahtar,
            deger.toString(),
          ),
        );
      } catch (_) {
        return {};
      }
    }

    duzenlenmisAdlar
      ..clear()
      ..addAll(haritayiOku('duzenlenmisSarkiAdlari'));
    duzenlenmisSanatcilar
      ..clear()
      ..addAll(haritayiOku('duzenlenmisSanatcilar'));
    ozelKapakYollari
      ..clear()
      ..addAll(haritayiOku('ozelKapakYollari'));

    await cihazSarkilariniYukle();
  }

Future<void> cihazSarkilariniYukle() async {
  debugPrint('CİHAZ MÜZİK TARAMASI BAŞLADI');

  try {
    PermissionStatus izinDurumu = await Permission.audio.request();

    if (!izinDurumu.isGranted) {
      izinDurumu = await Permission.storage.request();
    }

    if (!izinDurumu.isGranted) {
      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Cihazdaki müzikleri görmek için müzik izni gerekiyor.',
          ),
        ),
      );
      return;
    }

    final List<dynamic> bulunanSarkilar =
        await cihazMuzikKanali.invokeMethod<List<dynamic>>(
              'getDeviceSongs',
            ) ??
            [];

    debugPrint(
      'CİHAZDA BULUNAN ŞARKI SAYISI: ${bulunanSarkilar.length}',
    );

    final cihazdanGelenler = bulunanSarkilar.map((hamSarki) {
      final veri = Map<String, dynamic>.from(hamSarki as Map);

      String sanatci =
          veri['artist']?.toString() ?? 'Bilinmeyen sanatçı';

      if (sanatci.trim().isEmpty || sanatci == '<unknown>') {
        sanatci = 'Bilinmeyen sanatçı';
      }

      final dosyaYolu = veri['uri']?.toString() ?? '';
      return Sarki(
        ad: duzenlenmisAdlar[dosyaYolu] ??
            veri['title']?.toString() ??
            'Bilinmeyen şarkı',
        sanatci: duzenlenmisSanatcilar[dosyaYolu] ?? sanatci,
        dosyaYolu: dosyaYolu,
        gorselYolu: '',
        cihazdanMi: true,
        cihazSarkiId: (veri['id'] as num?)?.toInt(),
        ozelKapakYolu: ozelKapakYollari[dosyaYolu],
      );
    }).where((sarki) => sarki.dosyaYolu.isNotEmpty).toList();

    if (!mounted) {
      return;
    }

    setState(() {
      sarkilar.removeWhere((sarki) => sarki.cihazdanMi);
      sarkilar.addAll(cihazdanGelenler);
    });
  } catch (hata) {
    debugPrint(
      'Cihazdaki şarkılar taranırken hata oluştu: $hata',
    );
  }
}

Future<void> cihazSarkilariniYenile({
  bool bildirimGoster = true,
}) async {
  await cihazSarkilariniYukle();

  if (!mounted || !bildirimGoster) {
    return;
  }

  final cihazSarkiSayisi =
      sarkilar.where((sarki) => sarki.cihazdanMi).length;
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(
        '$cihazSarkiSayisi cihaz şarkısı bulundu.',
      ),
      duration: const Duration(seconds: 2),
    ),
  );
}

  Future<void> favorileriYukle() async {
  final kayitAlani = await SharedPreferences.getInstance();

  final kayitliFavoriler =
      kayitAlani.getStringList('favoriSarkilar') ?? [];

  final kayitliGizlenenler =
      kayitAlani.getStringList('gizlenenSarkilar') ?? [];

  if (!mounted) {
    return;
  }

  setState(() {
    favoriSarkilar
      ..clear()
      ..addAll(kayitliFavoriler);

    gizlenenSarkilar
      ..clear()
      ..addAll(kayitliGizlenenler);
  });
}

  Future<void> favoriDegistir(Sarki sarki) async {
    setState(() {
      if (favoriSarkilar.contains(sarki.ad)) {
        favoriSarkilar.remove(sarki.ad);
      } else {
        favoriSarkilar.add(sarki.ad);
      }
    });

    final kayitAlani = await SharedPreferences.getInstance();
    await kayitAlani.setStringList(
      'favoriSarkilar',
      favoriSarkilar.toList(),
    );
  }

  Future<void> _sarkiDuzenlemeleriniKaydet() async {
    final kayitAlani = await SharedPreferences.getInstance();
    await Future.wait([
      kayitAlani.setString(
        'duzenlenmisSarkiAdlari',
        jsonEncode(duzenlenmisAdlar),
      ),
      kayitAlani.setString(
        'duzenlenmisSanatcilar',
        jsonEncode(duzenlenmisSanatcilar),
      ),
      kayitAlani.setString(
        'ozelKapakYollari',
        jsonEncode(ozelKapakYollari),
      ),
      kayitAlani.setStringList(
        'favoriSarkilar',
        favoriSarkilar.toList(),
      ),
    ]);
  }

  Future<void> _aktifBildirimiYenile(Sarki sarki) async {
    if (secilenSarki?.dosyaYolu != sarki.dosyaYolu) {
      return;
    }

    final konum = oyuncu.position;
    final oynuyordu = oyuncu.playing;
    final kuyruk = await _bildirimKuyrugunuOlustur(sarki);
    final kuyrukIndexi = aktifBildirimKuyrugu.indexWhere(
      (eleman) => eleman.dosyaYolu == sarki.dosyaYolu,
    );
    if (kuyrukIndexi < 0) {
      return;
    }

    bildirimKuyruguKuruluyor = true;
    try {
      await oyuncu.setAudioSources(
        kuyruk,
        initialIndex: kuyrukIndexi,
        initialPosition: konum,
      );
      await oyuncu.setVolume(sesSeviyesi);
      await oyuncu.setLoopMode(
        tekrarAcik ? LoopMode.one : LoopMode.off,
      );
      if (oynuyordu) {
        await oyuncu.play();
      }
    } finally {
      bildirimKuyruguKuruluyor = false;
    }
  }

  Future<void> sarkiBilgileriniDuzenle(Sarki sarki) async {
    if (!sarki.cihazdanMi) {
      return;
    }

    final adKontrolcusu = TextEditingController(text: sarki.ad);
    final sanatciKontrolcusu =
        TextEditingController(text: sarki.sanatci);
    Uint8List? secilenYeniKapak;

    final kaydedilsin = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, dialogSetState) {
            return AlertDialog(
              title: const Text('Şarkı bilgilerini düzenle'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: secilenYeniKapak == null
                          ? _kapakGorseli(sarki, 86, 14)
                          : Image.memory(
                              secilenYeniKapak!,
                              width: 86,
                              height: 86,
                              fit: BoxFit.cover,
                            ),
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      onPressed: () async {
                        try {
                          final kapak =
                              await cihazMuzikKanali.invokeMethod<Uint8List>(
                            'pickArtwork',
                          );
                          if (kapak != null && context.mounted) {
                            dialogSetState(() {
                              secilenYeniKapak = kapak;
                            });
                          }
                        } catch (hata) {
                          debugPrint('Kapak seçilemedi: $hata');
                        }
                      },
                      icon: const Icon(Icons.image_outlined),
                      label: const Text('Kapak seç'),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: adKontrolcusu,
                      maxLength: 80,
                      decoration: const InputDecoration(
                        labelText: 'Şarkı adı',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: sanatciKontrolcusu,
                      maxLength: 80,
                      decoration: const InputDecoration(
                        labelText: 'Sanatçı',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext, false),
                  child: const Text('Vazgeç'),
                ),
                FilledButton(
                  onPressed: () {
                    if (adKontrolcusu.text.trim().isEmpty ||
                        sanatciKontrolcusu.text.trim().isEmpty) {
                      return;
                    }
                    Navigator.pop(dialogContext, true);
                  },
                  child: const Text('Kaydet'),
                ),
              ],
            );
          },
        );
      },
    );

    // showDialog sonucu, kapanış animasyonu tamamlanmadan dönebilir.
    // Ana sayfayı ve oynatıcı kuyruğunu animasyon sırasında yenilemek
    // InheritedWidget bağımlılıklarının erken kaldırılmasına yol açabiliyor.
    await Future<void>.delayed(const Duration(milliseconds: 300));

    if (kaydedilsin != true || !mounted) {
      adKontrolcusu.dispose();
      sanatciKontrolcusu.dispose();
      return;
    }

    final eskiAd = sarki.ad;
    final yeniAd = adKontrolcusu.text.trim();
    final yeniSanatci = sanatciKontrolcusu.text.trim();
    adKontrolcusu.dispose();
    sanatciKontrolcusu.dispose();

    String? yeniKapakYolu;
    if (secilenYeniKapak != null) {
      final klasor = await getApplicationSupportDirectory();
      final dosya = File(
        '${klasor.path}${Platform.pathSeparator}'
        'manify_ozel_kapak_${sarki.dosyaYolu.hashCode.abs()}.img',
      );
      await dosya.writeAsBytes(secilenYeniKapak!, flush: true);
      yeniKapakYolu = dosya.path;
      cihazKapaklari[sarki.dosyaYolu] = secilenYeniKapak;
    }

    setState(() {
      sarki.ad = yeniAd;
      sarki.sanatci = yeniSanatci;
      if (yeniKapakYolu != null) {
        sarki.ozelKapakYolu = yeniKapakYolu;
      }

      if (favoriSarkilar.remove(eskiAd)) {
        favoriSarkilar.add(yeniAd);
      }
    });

    duzenlenmisAdlar[sarki.dosyaYolu] = yeniAd;
    duzenlenmisSanatcilar[sarki.dosyaYolu] = yeniSanatci;
    if (yeniKapakYolu != null) {
      ozelKapakYollari[sarki.dosyaYolu] = yeniKapakYolu;
      kapakTemaOnbellegi.remove(sarki.dosyaYolu);
      bildirimKapakOnbellegi.remove(sarki.dosyaYolu);
      await _kapakTemaRenginiGuncelle(sarki);
    }

    await _sarkiDuzenlemeleriniKaydet();
    await _aktifBildirimiYenile(sarki);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Şarkı bilgileri kaydedildi.'),
          duration: Duration(seconds: 2),
        ),
      );
    }
  }

  Future<void> sarkiyiListedenKaldir(Sarki sarki) async {
    final onaylandi = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Şarkıyı kaldır'),
          content: Text(
            '${sarki.ad} Manify listesinden kaldırılsın mı?\n\n'
            'Müzik dosyası telefondan silinmeyecek.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Vazgeç'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Kaldır'),
            ),
          ],
        );
      },
    );

    if (onaylandi != true || !mounted) {
      return;
    }

    final seciliSarkiKaldiriliyor =
        secilenSarki?.dosyaYolu == sarki.dosyaYolu;

    if (seciliSarkiKaldiriliyor) {
      await oyuncu.stop();
    }

    setState(() {
      gizlenenSarkilar.add(sarki.dosyaYolu);

      if (seciliSarkiKaldiriliyor) {
        secilenSarkiIndex = -1;
        calisiyorMu = false;
        aktifDalga = null;
        dalgaHazirlaniyor = false;
        sesEnerjisi = 0;
      }
    });

    final kayitAlani = await SharedPreferences.getInstance();
    await kayitAlani.setStringList(
      'gizlenenSarkilar',
      gizlenenSarkilar.toList(),
    );

    if (!mounted) {
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${sarki.ad} listeden kaldırıldı.'),
        action: SnackBarAction(
          label: 'Geri al',
          onPressed: () async {
            setState(() {
              gizlenenSarkilar.remove(sarki.dosyaYolu);
            });

            final kayitAlani = await SharedPreferences.getInstance();
            await kayitAlani.setStringList(
              'gizlenenSarkilar',
              gizlenenSarkilar.toList(),
            );
          },
        ),
      ),
    );
  }
Future<String?> cihazSarkisiniHazirla(Sarki sarki) {
  final mevcutYol = cihazYerelDosyalari[sarki.dosyaYolu];

  if (mevcutYol != null && File(mevcutYol).existsSync()) {
    return Future.value(mevcutYol);
  }

  final devamEdenGorev =
      cihazHazirlamaGorevleri[sarki.dosyaYolu];

  if (devamEdenGorev != null) {
    return devamEdenGorev;
  }

  final yeniGorev = _cihazSarkisiniHazirla(sarki);
  cihazHazirlamaGorevleri[sarki.dosyaYolu] = yeniGorev;

  return yeniGorev;
}

Future<String?> _cihazSarkisiniHazirla(Sarki sarki) async {
  try {
    final sonuc =
        await cihazMuzikKanali.invokeMapMethod<String, dynamic>(
      'prepareDeviceSong',
      {
        'uri': sarki.dosyaYolu,
        'id': sarki.cihazSarkiId,
      },
    );

    if (sonuc == null) {
      return null;
    }

    final yerelYol = sonuc['localPath']?.toString();
    final hamKapak = sonuc['artwork'];

    Uint8List? kapak;

    if (hamKapak is Uint8List) {
      kapak = hamKapak;
    } else if (hamKapak is List<int>) {
      kapak = Uint8List.fromList(hamKapak);
    }

    if (yerelYol == null || yerelYol.isEmpty) {
      return null;
    }

    cihazYerelDosyalari[sarki.dosyaYolu] = yerelYol;
    cihazKapaklari[sarki.dosyaYolu] = kapak;

    if (mounted) {
      setState(() {});
    }

    return yerelYol;
  } catch (hata) {
    debugPrint(
      'Cihaz şarkısı hazırlanırken hata oluştu: $hata',
    );
    return null;
  } finally {
    cihazHazirlamaGorevleri.remove(sarki.dosyaYolu);
  }
}
 Future<void> _dalgayiHazirla(Sarki sarki) async {
  final kimlik = ++analizKimligi;
  final onbellektekiDalga = dalgaOnbellegi[sarki.dosyaYolu];

  if (onbellektekiDalga != null) {
    if (mounted && kimlik == analizKimligi) {
      setState(() {
        aktifDalga = onbellektekiDalga;
        dalgaHazirlaniyor = false;
      });
    }
    return;
  }

  if (mounted) {
    setState(() {
      aktifDalga = null;
      dalgaHazirlaniyor = true;
    });
  }

  try {
    final kaliciKlasor = await getApplicationSupportDirectory();
    final sarkiIndexi = sarkilar.indexOf(sarki);

    late File sesDosyasi;
    late int dosyaSurumu;
    ByteData? assetVerisi;

    final String dosyaKimligi;

    if (sarki.cihazdanMi) {
      final yerelYol = await cihazSarkisiniHazirla(sarki);

      if (yerelYol == null) {
        throw StateError('Cihaz şarkısı geçici klasöre alınamadı.');
      }

      sesDosyasi = File(yerelYol);

      if (!await sesDosyasi.exists()) {
        throw StateError('Cihaz şarkısının dosyası bulunamadı.');
      }

      dosyaSurumu = await sesDosyasi.length();
      dosyaKimligi = 'device_${sarki.cihazSarkiId ?? sarkiIndexi}';
    } else {
      assetVerisi = await rootBundle.load(sarki.dosyaYolu);
      dosyaSurumu = assetVerisi.lengthInBytes;
      dosyaKimligi = 'asset_$sarkiIndexi';

      sesDosyasi = File(
        '${kaliciKlasor.path}/'
        'manify_${sarkiIndexi}_$dosyaSurumu.mp3',
      );
    }

    final dalgaDosyasi = File(
      '${kaliciKlasor.path}/'
      'manify_${dosyaKimligi}_${dosyaSurumu}_100.wave',
    );

    if (await dalgaDosyasi.exists()) {
      try {
        final kayitliDalga =
            await JustWaveform.parse(dalgaDosyasi);

        dalgaOnbellegi[sarki.dosyaYolu] = kayitliDalga;

        if (mounted && kimlik == analizKimligi) {
          setState(() {
            aktifDalga = kayitliDalga;
            dalgaHazirlaniyor = false;
          });
        }
        return;
      } catch (_) {
        await dalgaDosyasi.delete();
      }
    }

    if (!sarki.cihazdanMi && assetVerisi != null) {
      await sesDosyasi.writeAsBytes(
        assetVerisi.buffer.asUint8List(
          assetVerisi.offsetInBytes,
          assetVerisi.lengthInBytes,
        ),
        flush: true,
      );
    }

    final sonuc = await JustWaveform.extract(
      audioInFile: sesDosyasi,
      waveOutFile: dalgaDosyasi,
      zoom: const WaveformZoom.pixelsPerSecond(100),
    ).last;

    final dalga = sonuc.waveform;

    if (dalga == null) {
      throw StateError('Ses dalgası oluşturulamadı.');
    }

    dalgaOnbellegi[sarki.dosyaYolu] = dalga;

    if (mounted && kimlik == analizKimligi) {
      setState(() {
        aktifDalga = dalga;
        dalgaHazirlaniyor = false;
      });
    }
  } catch (hata) {
    debugPrint('Ritim analizi sırasında hata oluştu: $hata');

    if (mounted && kimlik == analizKimligi) {
      setState(() {
        aktifDalga = null;
        dalgaHazirlaniyor = false;
      });
    }
  }
}

  void _sesEnerjisiniGuncelle(Duration konum) {
    final dalga = aktifDalga;
    if (!mounted || !calisiyorMu || dalga == null || dalga.length == 0) {
      return;
    }

    final konumMs = konum.inMilliseconds;
    // Şehir sahnesini en fazla yaklaşık 30 FPS yenile.
    // Ses oynatıcı ayrı ve kesintisiz çalışırken ana ekran gereksiz yere
    // saniyede onlarca kez ağır biçimde yeniden çizilmez.
    if (konumMs >= sonGorselKareMs &&
        konumMs - sonGorselKareMs < 33) {
      return;
    }
    sonGorselKareMs = konumMs;

    double aracFazArtisi = 0.0;
    if (sonAracKonumMs >= 0 &&
        konumMs >= sonAracKonumMs &&
        konumMs - sonAracKonumMs < 1000) {
      final gecenSaniye = (konumMs - sonAracKonumMs) / 1000.0;
      final modHizi = bassModu ? 0.078 : 0.048;
      aracFazArtisi = gecenSaniye * modHizi;
    }

    final merkez = dalga
        .positionToPixel(konum)
        .round()
        .clamp(0, dalga.length - 1)
        .toInt();
    final enBuyukDeger = dalga.flags == 0 ? 32768.0 : 128.0;

    double toplam = 0;
    int adet = 0;

    final ornekYaricapi = bassModu ? 1 : 2;
    for (int i = merkez - ornekYaricapi;
        i <= merkez + ornekYaricapi;
        i++) {
      if (i < 0 || i >= dalga.length) {
        continue;
      }

      final minimum = dalga.getPixelMin(i).abs().toDouble();
      final maksimum = dalga.getPixelMax(i).abs().toDouble();
      toplam += math.max(minimum, maksimum) / enBuyukDeger;
      adet++;
    }

    if (adet == 0) {
      return;
    }

    final hamEnerji = (toplam / adet).clamp(0.0, 1.0).toDouble();

    double cevreToplami = 0;
    int cevreAdedi = 0;
    for (int i = merkez - 8; i <= merkez + 8; i++) {
      if (i < 0 || i >= dalga.length || (i - merkez).abs() <= 2) {
        continue;
      }

      final minimum = dalga.getPixelMin(i).abs().toDouble();
      final maksimum = dalga.getPixelMax(i).abs().toDouble();
      cevreToplami += math.max(minimum, maksimum) / enBuyukDeger;
      cevreAdedi++;
    }

    final cevreEnerjisi =
        cevreAdedi == 0 ? hamEnerji : cevreToplami / cevreAdedi;
    final aniVurus =
        ((hamEnerji - cevreEnerjisi) * 5.0).clamp(0.0, 1.0).toDouble();
    final genelEnerji = math.sqrt(hamEnerji);
    final vurusEnerjisi = math.sqrt(aniVurus);
    final hedefEnerji =
        ((genelEnerji * 0.58) + (vurusEnerjisi * 0.62))
            .clamp(0.0, 1.0)
            .toDouble();
    final double yumusatilmisEnerji;
    if (bassModu) {
      final yukseliyor = hedefEnerji > sesEnerjisi;
      yumusatilmisEnerji = yukseliyor
          ? ((sesEnerjisi * 0.06) + (hedefEnerji * 0.94))
          : ((sesEnerjisi * 0.45) + (hedefEnerji * 0.55));
    } else {
      final belirginEnerji = math.sqrt(hamEnerji);
      yumusatilmisEnerji =
          ((sesEnerjisi * 0.15) + (belirginEnerji * 0.85))
              .clamp(0.0, 1.0)
              .toDouble();
    }

    if (konumMs < sonSahneDegisimMs) {
      sonSahneDegisimMs = -5000;
      dusukSesBolgesinde = false;
    }

    bool yeniDusukSesDurumu = dusukSesBolgesinde;
    if (yumusatilmisEnerji < 0.46) {
      yeniDusukSesDurumu = true;
    } else if (yumusatilmisEnerji > 0.57) {
      yeniDusukSesDurumu = false;
    }

    final alcakBolgeyeYeniGirdi =
        yeniDusukSesDurumu && !dusukSesBolgesinde;
    final beklemeTamam =
        konumMs - sonSahneDegisimMs >= 1800;
    final sahneDegisecek = alcakBolgeyeYeniGirdi && beklemeTamam;

    if ((yumusatilmisEnerji - sesEnerjisi).abs() < 0.003 &&
        !sahneDegisecek &&
        !bassModu &&
        seciliSayfa != 2) {
      dusukSesBolgesinde = yeniDusukSesDurumu;
      return;
    }

    final tozEnerjiArtisi = yumusatilmisEnerji - sesEnerjisi;
    final yeniEnerjiSeviyesi =
        (yumusatilmisEnerji * 5.99).floor().clamp(0, 5).toInt();

    GorselKisilik yeniOtomatikKisilik = otomatikKisilik;
    if (yumusatilmisEnerji >= 0.76 || aniVurus >= 0.62) {
      yeniOtomatikKisilik = GorselKisilik.inferno;
    } else if (yumusatilmisEnerji >= 0.54) {
      yeniOtomatikKisilik = GorselKisilik.neon;
    } else if (yumusatilmisEnerji <= 0.27) {
      yeniOtomatikKisilik = GorselKisilik.ocean;
    } else if (yumusatilmisEnerji >= 0.34 && yumusatilmisEnerji <= 0.46) {
      yeniOtomatikKisilik = GorselKisilik.cosmos;
    }

    setState(() {
      sesEnerjisi = yumusatilmisEnerji;
      enerjiSeviyesi = yeniEnerjiSeviyesi;
      otomatikKisilik = yeniOtomatikKisilik;
      sehirDonmusEnerjisi = yumusatilmisEnerji;
      oynatmaKonumuMs = konumMs;
      aracYolFazi += aracFazArtisi;
      sonAracKonumMs = konumMs;
      dusukSesBolgesinde = yeniDusukSesDurumu;
      if (bassModu) {
        tozFazi += 0.10 + (yumusatilmisEnerji * 0.12);
        if (aktifBassTozu < maksimumBassTozu &&
            (tozEnerjiArtisi > 0.010 || yumusatilmisEnerji > 0.72)) {
          final temelToz = tozEnerjiArtisi > 0.16 || yumusatilmisEnerji > 0.86
              ? 4
              : tozEnerjiArtisi > 0.07 || yumusatilmisEnerji > 0.72
              ? 2
              : 1;
          final eklenecekToz = math.max(
            1,
            (temelToz * _kisilikEfektCarpani).round(),
          );
          aktifBassTozu = math
              .min(maksimumBassTozu, aktifBassTozu + eklenecekToz)
              .toInt();
        }
      }

      if (sahneDegisecek) {
        gorselSahne = (gorselSahne + 1) % 4;
        sonSahneDegisimMs = konumMs;
      }
    });
  }

  Future<Uint8List?> _kapakBaytlariniAl(Sarki sarki) async {
    final ozelKapakYolu = sarki.ozelKapakYolu;
    if (ozelKapakYolu != null && ozelKapakYolu.isNotEmpty) {
      final dosya = File(ozelKapakYolu);
      if (await dosya.exists()) {
        return dosya.readAsBytes();
      }
    }

    if (sarki.cihazdanMi) {
      var kapak = cihazKapaklari[sarki.dosyaYolu];
      if (kapak == null) {
        await cihazSarkisiniHazirla(sarki);
        kapak = cihazKapaklari[sarki.dosyaYolu];
      }
      return kapak;
    }

    if (sarki.gorselYolu.isEmpty) {
      return null;
    }

    final veri = await rootBundle.load(sarki.gorselYolu);
    return veri.buffer.asUint8List(
      veri.offsetInBytes,
      veri.lengthInBytes,
    );
  }

  Future<Color> _kapaktanBaskinRenkCikar(Sarki sarki) async {
    final baytlar = await _kapakBaytlariniAl(sarki);
    if (baytlar == null || baytlar.isEmpty) {
      return turuncu;
    }

    ui.Codec? codec;
    ui.Image? kucukGorsel;
    try {
      codec = await ui.instantiateImageCodec(
        baytlar,
        targetWidth: 42,
        targetHeight: 42,
      );
      final kare = await codec.getNextFrame();
      kucukGorsel = kare.image;
      final pikselVerisi = await kucukGorsel.toByteData(
        format: ui.ImageByteFormat.rawRgba,
      );
      if (pikselVerisi == null) {
        return turuncu;
      }

      final kovalar = <int, int>{};
      final pikseller = pikselVerisi.buffer.asUint8List();
      for (int i = 0; i + 3 < pikseller.length; i += 4) {
        if (pikseller[i + 3] < 100) {
          continue;
        }
        final r = pikseller[i];
        final g = pikseller[i + 1];
        final b = pikseller[i + 2];
        final anahtar = ((r >> 4) << 8) | ((g >> 4) << 4) | (b >> 4);
        kovalar[anahtar] = (kovalar[anahtar] ?? 0) + 1;
      }

      Color? kazanan;
      double enYuksekPuan = -1;
      for (final kayit in kovalar.entries) {
        final r =
            (((kayit.key >> 8) & 0xF) * 17).clamp(0, 255).toInt();
        final g =
            (((kayit.key >> 4) & 0xF) * 17).clamp(0, 255).toInt();
        final b =
            ((kayit.key & 0xF) * 17).clamp(0, 255).toInt();
        final renk = Color.fromARGB(255, r, g, b);
        final hsv = HSVColor.fromColor(renk);

        // Siyah fonlar, beyaz yazılar ve gri tonlar tema rengi sayılmaz.
        if (hsv.value < 0.18 ||
            hsv.value > 0.96 ||
            hsv.saturation < 0.22) {
          continue;
        }

        final puan = kayit.value *
            (0.50 + hsv.saturation) *
            (0.55 + hsv.value);
        if (puan > enYuksekPuan) {
          enYuksekPuan = puan;
          kazanan = renk;
        }
      }

      if (kazanan == null) {
        return turuncu;
      }

      final hsv = HSVColor.fromColor(kazanan);
      return hsv
          .withSaturation(hsv.saturation.clamp(0.48, 0.88).toDouble())
          .withValue(hsv.value.clamp(0.64, 0.90).toDouble())
          .toColor();
    } catch (hata) {
      debugPrint('Kapaktan tema rengi çıkarılamadı: $hata');
      return turuncu;
    } finally {
      kucukGorsel?.dispose();
      codec?.dispose();
    }
  }

  Future<void> _kapakTemaRenginiGuncelle(Sarki sarki) async {
    final kimlik = ++temaAnalizKimligi;
    final yeniRenk = kapakTemaOnbellegi[sarki.dosyaYolu] ??
        await _kapaktanBaskinRenkCikar(sarki);
    kapakTemaOnbellegi[sarki.dosyaYolu] = yeniRenk;
    if (!mounted ||
        kimlik != temaAnalizKimligi ||
        secilenSarki?.dosyaYolu != sarki.dosyaYolu) {
      return;
    }

    setState(() {
      kapakTemaRengi = yeniRenk;
    });
  }

  Future<Uri?> _bildirimKapaginiHazirla(Sarki sarki) async {
    final onbellekteki = bildirimKapakOnbellegi[sarki.dosyaYolu];
    if (onbellekteki != null) {
      return onbellekteki;
    }

    try {
      final kapak = await _kapakBaytlariniAl(sarki);

      if (kapak == null || kapak.isEmpty) {
        return null;
      }

      final klasor = await getApplicationSupportDirectory();
      final kimlik = sarki.dosyaYolu.hashCode.abs();
      final dosya = File(
        '${klasor.path}${Platform.pathSeparator}'
        'manify_bildirim_kapak_$kimlik.img',
      );
      await dosya.writeAsBytes(kapak, flush: true);

      final uri = dosya.uri;
      bildirimKapakOnbellegi[sarki.dosyaYolu] = uri;
      return uri;
    } catch (hata) {
      debugPrint('Bildirim kapağı hazırlanamadı: $hata');
      return null;
    }
  }

  AudioSource _bildirimSesKaynagi(
    Sarki sarki, {
    Uri? kapakUri,
  }) {
    final bilgi = MediaItem(
      id: sarki.dosyaYolu,
      album: 'Manify',
      title: sarki.ad,
      artist: sarki.sanatci,
      artUri: kapakUri,
    );

    if (sarki.cihazdanMi) {
      return AudioSource.uri(
        Uri.parse(sarki.dosyaYolu),
        tag: bilgi,
      );
    }

    return AudioSource.asset(
      sarki.dosyaYolu,
      tag: bilgi,
    );
  }

  Future<List<AudioSource>> _bildirimKuyrugunuOlustur(
    Sarki seciliSarki,
  ) async {
    final seciliKapak = await _bildirimKapaginiHazirla(seciliSarki);
    aktifBildirimKuyrugu = sarkilar
        .where(
          (sarki) => !gizlenenSarkilar.contains(sarki.dosyaYolu),
        )
        .toList();
    return aktifBildirimKuyrugu.map((sarki) {
      return _bildirimSesKaynagi(
        sarki,
        kapakUri:
            sarki.dosyaYolu == seciliSarki.dosyaYolu
                ? seciliKapak
                : bildirimKapakOnbellegi[sarki.dosyaYolu],
      );
    }).toList();
  }
Future<void> sarkiSec(Sarki sarki) async {
  if (!mounted || sarkiYukleniyor) {
    return;
  }

  if (secilenSarki?.dosyaYolu == sarki.dosyaYolu &&
      oyuncu.playing) {
    return;
  }

  sarkiYukleniyor = true;
  analizKimligi++;

  setState(() {
    secilenSarkiIndex = sarkilar.indexOf(sarki);
    calisiyorMu = false;
    aktifDalga = null;
    dalgaHazirlaniyor = true;
    sesEnerjisi = 0;
    enerjiSeviyesi = 0;
    otomatikKisilik = GorselKisilik.cosmos;
    aktifBassTozu = 0;
    oynatmaKonumuMs = 0;
    aracYolFazi = 0;
    sonAracKonumMs = -1;
    sonGorselKareMs = -1000;
    tozFazi = 0;
    aktifAlevler.clear();
    alevTetikBekliyor = false;
    gorselSahne = 0;
    sonSahneDegisimMs = -5000;
    dusukSesBolgesinde = false;
    kapakTemaRengi = turuncu;
  });

  try {
    await oyuncu.stop();

    final kuyruk = await _bildirimKuyrugunuOlustur(sarki);

    bildirimKuyruguKuruluyor = true;

    try {
      await oyuncu.setAudioSources(
        kuyruk,
        initialIndex: aktifBildirimKuyrugu.indexWhere(
          (kuyrukSarkisi) =>
              kuyrukSarkisi.dosyaYolu == sarki.dosyaYolu,
        ),
        initialPosition: Duration.zero,
         
      );
    } finally {
      bildirimKuyruguKuruluyor = false;
    }

    await oyuncu.setVolume(sesSeviyesi);

    await oyuncu.setLoopMode(
      tekrarAcik ? LoopMode.one : LoopMode.off,
    );

    if (!mounted) {
      return;
    }

    setState(() {
      calisiyorMu = true;
      sesEnerjisi = 0.10;
    });

   unawaited(oyuncu.play());  

unawaited(_dalgayiHazirla(sarki));
unawaited(_kapakTemaRenginiGuncelle(sarki));
 } catch (hata) {
    debugPrint('Şarkı açılırken hata oluştu: $hata');

    if (!mounted) {
      return;
    }

    setState(() {
      calisiyorMu = false;
      sesEnerjisi = 0;
      dalgaHazirlaniyor = false;
    });
 
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Şarkı açılamadı. Ses dosyasını kontrol et.',
        ),
      ),
    );
  } finally {
    sarkiYukleniyor = false;
  }
}
  Future<void> oynatDurdur() async {
    if (!sarkiSecildiMi) {
      return;
    }

    if (oyuncu.playing) {
      await oyuncu.pause();
      if (mounted) {
        setState(() {
          calisiyorMu = false;
          sehirDonmusEnerjisi = sesEnerjisi;
          sesEnerjisi = 0;
        });
      }
    } else {
      if (mounted) {
        setState(() {
          calisiyorMu = true;
        });
      }
      await oyuncu.play();
    }
  }

  Future<void> tekrarDegistir() async {
    final yeniDurum = !tekrarAcik;

    setState(() {
      tekrarAcik = yeniDurum;
      if (yeniDurum) {
        karisikCalmaAcik = false;
      }
    });

    await oyuncu.setLoopMode(yeniDurum ? LoopMode.one : LoopMode.off);
  }

  Future<void> karisikCalmaDegistir() async {
    final yeniDurum = !karisikCalmaAcik;

    setState(() {
      karisikCalmaAcik = yeniDurum;
      if (yeniDurum) {
        tekrarAcik = false;
      }
    });

    if (yeniDurum) {
      await oyuncu.setLoopMode(LoopMode.off);
    }
  }

  int rastgeleSarkiIndexi() {
    final adaylar = List<int>.generate(
      sarkilar.length,
      (index) => index,
    ).where((index) {
      return index != secilenSarkiIndex &&
          !gizlenenSarkilar.contains(sarkilar[index].dosyaYolu);
    }).toList();

    if (adaylar.isEmpty) {
      return secilenSarkiIndex;
    }

    return adaylar[rastgeleSecici.nextInt(adaylar.length)];
  }

  Future<void> oncekiSarki() async {
    if (!sarkiSecildiMi) {
      return;
    }

    int yeniIndex = secilenSarkiIndex - 1;
    if (yeniIndex < 0) {
      yeniIndex = sarkilar.length - 1;
    }

    await sarkiSec(sarkilar[yeniIndex]);
  }

  Future<void> sonrakiSarki() async {
    if (!sarkiSecildiMi) {
      return;
    }

    int yeniIndex;
    if (karisikCalmaAcik) {
      yeniIndex = rastgeleSarkiIndexi();
    } else {
      yeniIndex = secilenSarkiIndex + 1;
      if (yeniIndex >= sarkilar.length) {
        yeniIndex = 0;
      }
    }

    await sarkiSec(sarkilar[yeniIndex]);
  }

  String sureyiYaz(Duration sure) {
    final dakika = sure.inMinutes.toString().padLeft(2, '0');
    final saniye = (sure.inSeconds % 60).toString().padLeft(2, '0');
    return '$dakika:$saniye';
  }

  String _dinlenmeSayisiniYaz(int? deger) {
    if (deger == null) {
      return '—';
    }

    final negatif = deger < 0;
    final rakamlar = deger.abs().toString();
    final parcalar = <String>[];

    for (int bitis = rakamlar.length; bitis > 0; bitis -= 3) {
      final baslangic = math.max(0, bitis - 3);
      parcalar.add(rakamlar.substring(baslangic, bitis));
    }

    final sonuc = parcalar.reversed.join('.');
    return negatif ? '-$sonuc' : sonuc;
  }


  Future<void> _kesfetVerileriniYukle({bool zorla = false}) async {
    if (kesfetYukleniyor ||
        (!zorla && turkiyeChart.isNotEmpty && globalChart.isNotEmpty)) {
      return;
    }

    if (mounted) {
      setState(() {
        kesfetYukleniyor = true;
        kesfetHatasi = null;
      });
    }

    final istemci = HttpClient()
      ..connectionTimeout = const Duration(seconds: 45);

    try {
      // Render ücretsiz sunucusu uykudaysa ilk istek uzun sürebilir.
      final istek = await istemci
          .getUrl(Uri.parse(kesfetApiAdresi))
          .timeout(const Duration(seconds: 60));

      istek.headers.set(HttpHeaders.acceptHeader, 'application/json');
      istek.headers.set(
        HttpHeaders.userAgentHeader,
        'Manify-Android/1.0',
      );

      final cevap = await istek
          .close()
          .timeout(const Duration(seconds: 90));

      final govde = await cevap
          .transform(utf8.decoder)
          .join()
          .timeout(const Duration(seconds: 30));

      if (cevap.statusCode != HttpStatus.ok) {
        throw HttpException(
          'Sunucu ${cevap.statusCode} döndürdü: '
          '${govde.length > 180 ? govde.substring(0, 180) : govde}',
        );
      }

      final cozulmus = jsonDecode(govde);
      if (cozulmus is! Map) {
        throw const FormatException('Sunucudan geçersiz JSON geldi.');
      }

      final veri = Map<String, dynamic>.from(cozulmus);
      final turkiyeHam =
          veri['turkey'] is List ? veri['turkey'] as List<dynamic> : const [];
      final globalHam =
          veri['global'] is List ? veri['global'] as List<dynamic> : const [];

      final yeniTurkiye = turkiyeHam
          .whereType<Map>()
          .map(
            (eleman) => ChartSarki.fromJson(
              Map<String, dynamic>.from(eleman),
            ),
          )
          .toList();

      final yeniGlobal = globalHam
          .whereType<Map>()
          .map(
            (eleman) => ChartSarki.fromJson(
              Map<String, dynamic>.from(eleman),
          
            ),
          )
          .toList();

      if (yeniTurkiye.isEmpty && yeniGlobal.isEmpty) {
        throw const FormatException('Türkiye ve Global listeleri boş geldi.');
      }

      if (!mounted) {
        return;
      }

      setState(() {
        turkiyeChart
          ..clear()
          ..addAll(yeniTurkiye);
        globalChart
          ..clear()
          ..addAll(yeniGlobal);
        kesfetGuncellemeTarihi =
            veri['updatedAt']?.toString() ?? '';
        kesfetYukleniyor = false;
        kesfetHatasi = null;
      });
    } on TimeoutException catch (hata) {
      debugPrint('Keşfet zaman aşımı: $hata');
      if (!mounted) {
        return;
      }
      setState(() {
        kesfetYukleniyor = false;
        kesfetHatasi =
            'Sunucu uyanırken süre doldu. Birkaç saniye sonra tekrar dene.';
      });
    } on SocketException catch (hata) {
      debugPrint('Keşfet bağlantı hatası: $hata');
      if (!mounted) {
        return;
      }
      setState(() {
        kesfetYukleniyor = false;
        kesfetHatasi =
            'İnternet bağlantısı kurulamadı. Bağlantını kontrol edip tekrar dene.';
      });
    } catch (hata, stackTrace) {
      debugPrint('Keşfet verisi alınamadı: $hata');
      debugPrintStack(stackTrace: stackTrace);
      if (!mounted) {
        return;
      }
      setState(() {
        kesfetYukleniyor = false;
        kesfetHatasi = 'Listeler alınamadı: $hata';
      });
    } finally {
      istemci.close(force: true);
    }
  }

  Future<void> _spotifydaAc(String adres) async {
    if (adres.isEmpty) return;
    final uri = Uri.tryParse(adres);
    if (uri == null || !await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Spotify bağlantısı açılamadı.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final gosterilecekSarkilar = filtrelenmisSarkilar;

    return Scaffold(
      extendBodyBehindAppBar: true,
     appBar: AppBar(
  backgroundColor: Colors.transparent,
  title: Row(
    children: [
      ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: Image.asset(
          'assets/images/manify_logo.png',
          width: 38,
          height: 38,
          fit: BoxFit.cover,
          errorBuilder: (context, hata, stackTrace) =>
              const Icon(
                Icons.music_note,
                color: turuncu,
                size: 30,
              ),
        ),
      ),
      const SizedBox(width: 10),
      const Text(
        'Manify',
        style: TextStyle(
          fontWeight: FontWeight.bold,
        ),
      ),
    ],
  ),
  actions: [
    IconButton(
      tooltip: 'TV bağlantısı',
      icon: const Icon(
        Icons.tv_rounded,
        color: turuncu,
      ),
      onPressed: () {
        showDialog(
          context: context,
          builder: (dialogContext) {
            return StatefulBuilder(
              builder: (context, dialogSetState) {
                return AlertDialog(
              title: const Row(
                children: [
                  Icon(
                    Icons.tv_rounded,
                    color: turuncu,
                  ),
                  SizedBox(width: 10),
                  Text('TV Bağlantısı'),
                ],
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Telefon ve TV aynı Wi-Fi ağına bağlı olmalıdır.',
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'TV veya bilgisayar tarayıcısında bu adresi açın:',
                    style: TextStyle(
                      color: Colors.white70,
                    ),
                  ),
                  const SizedBox(height: 10),
                  SelectableText(
                    _tvAdresi,
                    style: const TextStyle(
                      color: turuncu,
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 18),
                  Container(
                    decoration: BoxDecoration(
                      color: const Color(0x26181818),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: _tvSesiAcik
                            ? turuncu.withOpacity(0.55)
                            : Colors.white12,
                      ),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SwitchListTile(
                          value: _tvSesiAcik,
                          activeColor: turuncu,
                          title: const Text('TV/PC sesini aç'),
                          subtitle: const Text(
                            'Tarayıcıda şarkı da çalınsın',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.white60,
                            ),
                          ),
                          onChanged: (yeniDeger) async {
                            await _tvSesiniDegistir(yeniDeger);
                            if (dialogContext.mounted) {
                              dialogSetState(() {});
                            }
                          },
                        ),
                        if (_tvSesiAcik)
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.volume_up_rounded,
                                  size: 20,
                                  color: Colors.white70,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Slider(
                                    value: _tvSesSeviyesi,
                                    min: 0,
                                    max: 1,
                                    onChanged: (yeniSes) {
                                      setState(() {
                                        _tvSesSeviyesi = yeniSes;
                                      });
                                      dialogSetState(() {});
                                    },
                                  ),
                                ),
                                SizedBox(
                                  width: 34,
                                  child: Text(
                                    '${(_tvSesSeviyesi * 100).round()}',
                                    textAlign: TextAlign.end,
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: Colors.white70,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Tarayıcı ilk kullanımda ses izni isterse ekrandaki "TV SESİNİ BAŞLAT" düğmesine bir kez basın.',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.white54,
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.pop(dialogContext);
                  },
                  child: const Text('Kapat'),
                ),
              ],
                );
              },
            );
          },
        );
      },
    ),
    const SizedBox(width: 6),
  ],
),
 
      body: Stack(
        children: [
          Positioned.fill(
            child: seciliSayfa == 2
                ? CustomPaint(
                    painter: _RitimSehriPainter(
                      enerji: calisiyorMu
                          ? sesEnerjisi
                          : sehirDonmusEnerjisi,
                      zamanMs: sarkiSecildiMi
                          ? oynatmaKonumuMs
                          : bosSehirZamanMs,
                      calisiyorMu: calisiyorMu,
                      bassModu: bassModu,
                      bosSehirModu: !sarkiSecildiMi,
                      aracYolFazi: aracYolFazi,
                      havaEfekti: sehirHavaEfekti,
                      sarkiAdi:
                          secilenSarki?.ad ?? 'MANIFY',
                      sanatciAdi:
                          secilenSarki?.sanatci ?? 'NIGHT CITY',
                      vurguRengi: _senkronCerceveRengi,
                      parlamaRitmi: _ritimParlamaDegeri,
                    ),
                  )
                : _arkaPlan(),
          ),
          SafeArea(
            child: Padding(
              padding: seciliSayfa == 2
                  ? const EdgeInsets.fromLTRB(7, 10, 7, 5)
                  : const EdgeInsets.fromLTRB(16, 32, 16, 8),
              child: seciliSayfa == 2
                  ? _ritimSehriSayfasi()
                  : seciliSayfa == 3
                      ? _kesfetSayfasi()
                      : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  
              Row(
                children: [
                  Expanded(
                    child: Text(
                      seciliSayfa == 0
                          ? 'Şarkılarım'
                          : 'Favorilerim',
                      style: const TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  if (seciliSayfa == 0)
                    IconButton(
                      tooltip: 'Cihaz müziklerini yenile',
                      onPressed: () => cihazSarkilariniYenile(),
                      icon: const Icon(
                        Icons.refresh_rounded,
                        color: turuncu,
                        size: 27,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 7),
              TextField(
                onChanged: (yeniMetin) {
                  setState(() {
                    aramaMetni = yeniMetin;
                  });
                },
                decoration: InputDecoration(
                  hintText: 'Şarkı veya sanatçı ara',
                  hintStyle: const TextStyle(color: Colors.white54),
                  prefixIcon: const Icon(Icons.search, color: turuncu),
                  filled: true,
                  fillColor: const Color(0xA8181818),
                  contentPadding: const EdgeInsets.symmetric(vertical: 14),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: const BorderSide(color: Color(0xFF292929)),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: const BorderSide(color: turuncu, width: 1.5),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: gosterilecekSarkilar.isEmpty
                    ? _bosListe()
                    : ListView.separated(
                        itemCount: gosterilecekSarkilar.length,
                        separatorBuilder: (context, index) =>
                            const SizedBox(height: 8),
                        itemBuilder: (context, index) {
                          final sarki = gosterilecekSarkilar[index];
                          return _sarkiKarti(sarki);
                        },
                      ),
              ),
              if (sarkiSecildiMi) ...[
                const SizedBox(height: 8),
                _oynaticiKarti(),
              ],
                ],
              ),
            ),
          ),
          if (seciliSayfa < 2 && bassModu && calisiyorMu)
            ..._parlayanSekiller(sadeceToz: true),
        ],
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: seciliSayfa,
        onTap: (yeniSayfa) {
          setState(() {
            seciliSayfa = yeniSayfa;
          });
          if (yeniSayfa == 0) {
            cihazSarkilariniYenile(
              bildirimGoster: false,
            );
          } else if (yeniSayfa == 3) {
            unawaited(_kesfetVerileriniYukle());
          }
        },
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.library_music_outlined),
            activeIcon: Icon(Icons.library_music),
            label: 'Şarkılar',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.favorite_border),
            activeIcon: Icon(Icons.favorite),
            label: 'Favoriler',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.location_city_outlined),
            activeIcon: Icon(Icons.location_city),
            label: 'Ritim Şehri',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.explore_outlined),
            activeIcon: Icon(Icons.explore),
            label: 'Keşfet',
          ),
        ],
      ),
    );
  }

  Widget _kesfetSayfasi() {
    if (turkiyeChart.isEmpty && globalChart.isEmpty && !kesfetYukleniyor && kesfetHatasi == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        unawaited(_kesfetVerileriniYukle());
      });
    }

    if (kesfetYukleniyor && turkiyeChart.isEmpty && globalChart.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (kesfetHatasi != null && turkiyeChart.isEmpty && globalChart.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.cloud_off_rounded, size: 52, color: Colors.white54),
              const SizedBox(height: 12),
              Text(
                kesfetHatasi!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white70, height: 1.4),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: () => _kesfetVerileriniYukle(zorla: true),
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Tekrar dene'),
              ),
            ],
          ),
        ),
      );
    }

    final turkiyeBirinci = turkiyeChart.isNotEmpty ? turkiyeChart.first : null;
    final globalBirinci = globalChart.isNotEmpty ? globalChart.first : null;

    return RefreshIndicator(
      onRefresh: () => _kesfetVerileriniYukle(zorla: true),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(bottom: 18),
        children: [
          Row(
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [ 
                    Text(
                      'Keşfet',
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    SizedBox(height: 3),
                    Text(
                      'Spotify Top 50 • Günlük sıralama ve dinlenme',
                      style: TextStyle(color: Colors.white60, fontSize: 13),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Listeleri yenile',
                onPressed: kesfetYukleniyor
                    ? null
                    : () => _kesfetVerileriniYukle(zorla: true),
                icon: kesfetYukleniyor
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.refresh_rounded),
              ),
            ],
          ),
          if (kesfetGuncellemeTarihi.isNotEmpty) ...[
            const SizedBox(height: 5),
            Text(
              'Son güncelleme: $kesfetGuncellemeTarihi',
              style: const TextStyle(color: Colors.white38, fontSize: 11.5), 
            ),
          ],
          const SizedBox(height: 18),
          if (turkiyeBirinci != null)
            _kesfetZirveKarti(
              baslik: 'TÜRKİYE’DE ZİRVENİN SAHİBİ',
              sarki: turkiyeBirinci.ad,
              sanatci: turkiyeBirinci.sanatci,
              rozet: '#1 TÜRKİYE',
              ikon: Icons.local_fire_department_rounded,
              anaRenk: const Color(0xFFFF6A00),
              kapakUrl: turkiyeBirinci.kapakUrl,
              spotifyUrl: turkiyeBirinci.spotifyUrl,
              gunlukDinlenme: turkiyeBirinci.gunlukDinlenme,
            ),
         
          if (turkiyeBirinci != null && globalBirinci != null)
            const SizedBox(height: 14),
          if (globalBirinci != null)
            _kesfetZirveKarti(
              baslik: 'GLOBALDE ZİRVENİN SAHİBİ',
              sarki: globalBirinci.ad,
              sanatci: globalBirinci.sanatci,
              rozet: '#1 GLOBAL',
              ikon: Icons.public_rounded,
              anaRenk: const Color(0xFF7B61FF),
              kapakUrl: globalBirinci.kapakUrl,
              spotifyUrl: globalBirinci.spotifyUrl,
              gunlukDinlenme: globalBirinci.gunlukDinlenme,
            ),
          const SizedBox(height: 22),
          _kesfetListeBasligi('Türkiye Top 10', Icons.flag_rounded),
          const SizedBox(height: 10),
          _kesfetGercekListeKarti(turkiyeChart.take(10).toList()),
          const SizedBox(height: 22),
          _kesfetListeBasligi('Global Top 10', Icons.language_rounded),
          const SizedBox(height: 10),
          _kesfetGercekListeKarti(globalChart.take(10).toList()),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xB0141414),
              borderRadius: BorderRadius.circular(17),
              border: Border.all(color: Colors.white.withOpacity(0.08)),
            ),
            child: const Row(
              children: [
                Icon(Icons.info_outline_rounded, color: Colors.white54, size: 19),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Sıralamalar Spotify günlük chart verilerine dayanır. Gösterilen değer, ilgili günün filtrelenmiş stream sayısıdır. Şarkı kartları Spotify bağlantısına yönlendirir.',
                    style: TextStyle(color: Colors.white60, fontSize: 12.5, height: 1.35),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _kesfetGercekListeKarti(List<ChartSarki> liste) {
    if (liste.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 18),
        child: Center(child: Text('Liste bulunamadı.', style: TextStyle(color: Colors.white54))),
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: const Color(0xC4141414),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withOpacity(0.08)),
      ),
      child: Column(
        children: List.generate(liste.length, (index) {
          final sarki = liste[index];
          return InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: () => _spotifydaAc(sarki.spotifyUrl),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Row(
                children: [
                  SizedBox(
                    width: 30,
                    child: Text(
                      '${sarki.sira}',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: sarki.sira <= 3 ? turuncu : Colors.white54,
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(9),
                    child: sarki.kapakUrl.isEmpty
                        ? Container(
                            width: 48,
                            height: 48,
                            color: const Color(0xFF272727),
                            child: const Icon(Icons.music_note_rounded, color: Colors.white38),
                          )
                        : Image.network(
                            sarki.kapakUrl,
                            width: 48,
                            height: 48,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => Container(
                              width: 48,
                              height: 48,
                              color: const Color(0xFF272727),
                              child: const Icon(Icons.music_note_rounded, color: Colors.white38),
                            ),
                          ),
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          sarki.ad,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w700, color: Colors.white),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          sarki.sanatci,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: Colors.white54, fontSize: 12.5),
                        ),
                        if (sarki.gunlukDinlenme != null) ...[
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              const Icon(
                                Icons.headphones_rounded,
                                size: 13,
                                color: Color(0xFF1ED760),
                              ),
                              const SizedBox(width: 4),
                              Flexible(
                                child: Text(
                                  'Günlük ${_dinlenmeSayisiniYaz(sarki.gunlukDinlenme)} dinlenme',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Color(0xFF1ED760),
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                  const Icon(Icons.open_in_new_rounded, size: 17, color: Colors.white38),
                ],
              ),
            ),
          );
        }),
      ),
    );
  }

  Widget _kesfetZirveKarti({
    required String baslik,
    required String sarki,
    required String sanatci,
    required String rozet,
    required IconData ikon,
    required Color anaRenk,
    required String kapakUrl,
    required String spotifyUrl,
    required int? gunlukDinlenme,
  }) {
    return Container(
      height: 218,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            anaRenk.withOpacity(0.92),
            Color.lerp(anaRenk, Colors.black, 0.68)!,
            const Color(0xFF101010),
          ],
        ),
        border: Border.all(color: anaRenk.withOpacity(0.72), width: 1.3),
        boxShadow: [
          BoxShadow(color: anaRenk.withOpacity(0.24), blurRadius: 22, spreadRadius: 1),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            right: -18,
            top: -20,
            child: Icon(ikon, size: 150, color: Colors.white.withOpacity(0.08)),
          ),
          if (kapakUrl.isNotEmpty)
            Positioned(
              right: 16,
              bottom: 16,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Image.network(
                  kapakUrl,
                  width: 110,
                  height: 110,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.all(18),
            child: Row(
              children: [
                Container(
                  width: 118,
                  height: 182,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(18),
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Colors.white.withOpacity(0.24), anaRenk.withOpacity(0.35)],
                    ),
                    border: Border.all(color: Colors.white.withOpacity(0.25)),
                  ),
                  child: Icon(Icons.album_rounded, size: 61, color: Colors.white.withOpacity(0.88)),
                ),
                const SizedBox(width: 17),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        baslik,
                        style: const TextStyle(fontSize: 11, letterSpacing: 0.7, color: Colors.white70, fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 13),
                      Text(sarki, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 23, fontWeight: FontWeight.w800, height: 1.05)),
                      const SizedBox(height: 7),
                      Text(sanatci, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white70, fontSize: 13)),
                      if (gunlukDinlenme != null) ...[
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            const Icon(
                              Icons.headphones_rounded,
                              size: 15,
                              color: Color(0xFF1ED760),
                            ),
                            const SizedBox(width: 5),
                            Flexible(
                              child: Text(
                                'Günlük ${_dinlenmeSayisiniYaz(gunlukDinlenme)}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Color(0xFF1ED760),
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(color: Colors.black.withOpacity(0.28), borderRadius: BorderRadius.circular(16)),
                        child: Text(rozet, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _kesfetListeBasligi(String baslik, IconData ikon) {
    return Row(
      children: [
        Icon(ikon, color: _modVurguRengi, size: 21),
        const SizedBox(width: 8),
        Text(baslik, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold)),
      ],
    );
  }

  Widget _kesfetListeKarti(List<Map<String, String>> liste) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xC0121212),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _modVurguRengi.withOpacity(0.20)),
      ),
      child: Column(
        children: List.generate(liste.length, (index) {
          final oge = liste[index];
          return Column(
            children: [ 
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
                child: Row(
                  children: [
                    SizedBox(
                      width: 28,
                      child: Text(oge['sira']!, textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.bold, color: index == 0 ? _modVurguRengi : Colors.white60, fontSize: index == 0 ? 18 : 15)),
                    ),
                    const SizedBox(width: 10),
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(11),
                        gradient: LinearGradient(colors: [_modVurguRengi.withOpacity(0.72), const Color(0xFF242424)]),
                      ),
                      child: const Icon(Icons.music_note_rounded, color: Colors.white70),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(oge['sarki']!, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                          const SizedBox(height: 3),
                          Text(oge['sanatci']!, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white54, fontSize: 12)),
                        ],
                      ),
                    ),
                    Icon(Icons.north_east_rounded, color: Colors.white.withOpacity(0.32), size: 18),
                  ],
                ),
              ),
              if (index != liste.length - 1)
                Divider(height: 1, indent: 63, endIndent: 13, color: Colors.white.withOpacity(0.06)),
            ],
          );
        }),
      ),
    );
  }
  
  Widget _ritimSehriSayfasi() {
    final sarki = secilenSarki;
    final enerji =  
        calisiyorMu ? sesEnerjisi : sehirDonmusEnerjisi;
     
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'Ritim Şehri',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ),
            PopupMenuButton<int>(
              tooltip: 'Şehir havasını değiştir',
              initialValue: sehirHavaEfekti,
              color: const Color(0xFF21130D),
              icon: Icon(
                Icons.cloud_outlined,
                color: kapakTemaRengi,
                size: 27,
              ),
              onSelected: (secim) {
                setState(() {
                  sehirHavaEfekti = secim;
                });
              },
              itemBuilder: (context) => const [
                PopupMenuItem(
                  
                  value: 0,
                  child: Text('Açık'),
                ),
                PopupMenuItem(
                  value: 1,
                  child: Text('Yağmur'),
                ),
                PopupMenuItem(
                  value: 2,
                  child: Text('Kar'),
                ),
                PopupMenuItem(
                  value: 3,
                  child: Text('Sis'),
                ),
                PopupMenuItem(
                  value: 4,
                  child: Text('Yıldız kayması'),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          sarki == null
              ? 'Bir şarkı seç, şehir canlansın.'
              : '${sarki.ad} • ${sarki.sanatci}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 13,
            color: Colors.white60,
          ),
        ),
        const SizedBox(height: 12),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: Stack(
              children: [
                Positioned(
                  left: 14,
                  right: 14,
                  top: 14,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 11,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0x5C110B07),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: _modVurguRengi.withOpacity(
                          0.34 + (_ritimParlamaDegeri * 0.42),
                        ),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: _modVurguRengi.withOpacity(
                            0.16 + (_ritimParlamaDegeri * 0.48),
                          ),
                          blurRadius: 14 + (_ritimParlamaDegeri * 30),
                          spreadRadius: _ritimParlamaDegeri * 2.2,
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: calisiyorMu
                                ? _modVurguRengi
                                : Colors.white30,
                            shape: BoxShape.circle,
                            boxShadow: calisiyorMu
                                ? [
                                    BoxShadow(
                                      color: _modVurguRengi.withOpacity(
                                        0.55 + _ritimParlamaDegeri * 0.45,
                                      ),
                                      blurRadius: 8 + _ritimParlamaDegeri * 14,
                                      spreadRadius: 1 + _ritimParlamaDegeri * 3,
                                    ),
                                  ]
                                : null,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            sarki == null
                                ? 'MANIFY NIGHT CITY'
                                : sarki.ad.toUpperCase(),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Color.lerp(
                                _modVurguRengi,
                                Colors.white,
                                0.24,
                              ),
                              fontSize: 14,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1.4,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (sarki != null)  
                  Positioned(
                    right: 16,
                    top: 78,
                    child: Container(
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(15),
                        border: Border.all(
                          color: _senkronCerceveRengi.withOpacity(
                            0.68 + (_ritimParlamaDegeri * 0.30),
                          ),    
                          width: 2.4 + (_ritimParlamaDegeri * 1.8),
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: _senkronCerceveRengi.withOpacity(
                              0.24 + (_ritimParlamaDegeri * 0.52),
                            ),
                            blurRadius: 16 + (_ritimParlamaDegeri * 34),
                            spreadRadius: 1.4 + (_ritimParlamaDegeri * 4.2),
                          ),
                        ],
                      ),
                      child: Opacity(
                        opacity: 0.58,
                        child: _kapakGorseli(sarki, 62, 12),
                      ),
                    ),  
                  ),
                if (sarki == null)
                  const Center(
                    child: Icon(
                      Icons.location_city_rounded,
                      size: 74,
                      color: Color(0x66FF7A00),
                    ),
                  ),
              ],
            ),
          ), 
        ),
        if (sarki != null) ...[
          const SizedBox(height: 6),
          _ritimSehriOynaticiKarti(),
        ],
      ],
    );
  }

 Widget _arkaPlan() {
  final sarki = secilenSarki;

  final Uint8List? cihazKapagi =
      sarki != null && sarki.cihazdanMi
          ? cihazKapaklari[sarki.dosyaYolu]
          : null;

  final kapakGosterilebilir =
      sarki != null &&
      (!sarki.cihazdanMi || cihazKapagi != null);

  return Stack(
    fit: StackFit.expand,
    children: [
      Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFF321508),
              Color(0xFF121522),
              Color(0xFF260B1C),
            ],
            stops: [0, 0.52, 1],
          ),
        ),
      ),
      
      if (kapakGosterilebilir)
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 650),
          child: ImageFiltered(
            key: ValueKey(
              sarki!.cihazdanMi
                  ? sarki.dosyaYolu
                  : sarki.gorselYolu,
            ),
            imageFilter: ui.ImageFilter.blur(
              sigmaX: 16,
              sigmaY: 16,
            ),
            child: Transform.scale(
              scale: 1.28,
              child: sarki.cihazdanMi
                  ? Image.memory(
                      cihazKapagi!,
                      fit: BoxFit.cover,
                      gaplessPlayback: true,
                    )
                  : Image.asset(
                      sarki.gorselYolu,
                      fit: BoxFit.cover,
                      errorBuilder:
                          (context, hata, stackTrace) =>
                              const SizedBox.shrink(),
                    ),
            ),
          ),
        ),

      Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0x80000000),
              Color(0xB3121212),
              Color(0xF20B0B0B),
            ],
          ),
        ),
      ),

      if (seciliKisilik == GorselKisilik.ocean)   
        Positioned.fill( 
          child: IgnorePointer(
            child: CustomPaint(
              painter: _OceanDalgaPainter(
                faz: tozFazi * 0.42,
                enerji: calisiyorMu ? sesEnerjisi : 0.06,
                renk: _aktifKisilikPaleti.first,
              ),
            ),
          ),
        ),

      ..._parlayanSekiller(sadeceToz: false),
    ],
  );
}

  double _sekilBoyutunuHesapla(double temelBoyut, double guc) {
    final enerji = calisiyorMu ? sesEnerjisi : 0.04;
    final sekilEnerjisi = (enerji * guc).clamp(0.0, 1.0);

    // Ritmi takip etmeye devam eder, ancak şekillerin nefes alma aralığını
    // daraltır. Böylece söz/vuruş uyumu korunurken ani büyüyüp küçülme azalır.
    final dengeliEnerji = math.pow(sekilEnerjisi, 1.32).toDouble();

    return temelBoyut *
        (0.78 + (dengeliEnerji * 0.42 * _kisilikEfektCarpani)); 
  }

  List<Widget> _parlayanSekiller({required bool sadeceToz}) {
    final ekran = MediaQuery.of(context).size;
    const sahneKonumlari = [
      [Offset(-0.14, 0.05), Offset(0.70, 0.24), Offset(-0.18, 0.62), Offset(0.62, 0.80)],
      [Offset(0.56, 0.06), Offset(-0.20, 0.30), Offset(0.64, 0.55), Offset(0.08, 0.77)],
      [Offset(0.16, 0.11), Offset(0.68, 0.35), Offset(-0.16, 0.48), Offset(0.53, 0.72)],
      [Offset(-0.12, 0.20), Offset(0.52, 0.08), Offset(0.58, 0.62), Offset(0.04, 0.69)],
    ];
    
    final konumlar = sahneKonumlari[gorselSahne];
    const boyutlar = [170.0, 215.0, 180.0, 125.0];
    final renkler = _aktifKisilikPaleti;
    const gucler = [1.0, 0.88, 0.74, 0.95];

    final xKonumlari = List<double>.generate(
      4,  
      (i) => ekran.width * konumlar[i].dx,
    );
    final yKonumlari = List<double>.generate(
      4,
      (i) => ekran.height * konumlar[i].dy,
    );
    final anlikBoyutlar = List<double>.generate(
      4,
      (i) => _sekilBoyutunuHesapla(boyutlar[i], gucler[i]),
    );
    final katmanlar = <Widget>[];

    for (int i = 0; i < 4; i++) {
      if (sadeceToz && bassModu && calisiyorMu) {
        katmanlar.addAll(
          _bassTozlari(
            daireIndexi: i,
            x: xKonumlari[i],
            y: yKonumlari[i],
            boyut: anlikBoyutlar[i],
            renk: renkler[i],
            guc: gucler[i],
          ),
        );
      }

      if (!sadeceToz) {
        katmanlar.add(
          _parlayanSekil(
            anahtar: 'isik_$i',
            x: xKonumlari[i],
            y: yKonumlari[i],
            temelBoyut: boyutlar[i],
            renk: renkler[i],
            guc: gucler[i],
            sekilKisilik: seciliKisilik == GorselKisilik.otomatik
                ? const [
                    GorselKisilik.inferno,
                    GorselKisilik.neon,
                    GorselKisilik.cosmos,
                    GorselKisilik.ocean,
                  ][i]
                : aktifKisilik,
          ),
        );
      }
    }

    if (sadeceToz && bassModu && calisiyorMu) {
      final tumTozlar = <_TozNoktasi>[];
      for (int daire = 0; daire < 4; daire++) {
        for (int toz = 0; toz < 8; toz++) {
          final nokta = _tozNoktasiHesapla(
            daireIndexi: daire,
            tozIndexi: toz,
            x: xKonumlari[daire],
            y: yKonumlari[daire],
            boyut: anlikBoyutlar[daire],
            renk: renkler[daire],
            guc: gucler[daire],
          );
          if (nokta != null) {
            tumTozlar.add(nokta);
          }
        }
      }
      katmanlar.addAll(_tozKivilcimlari(tumTozlar));
    }

    if (!sadeceToz && calisiyorMu) {
      for (int i = 0; i < 4; i++) {
        for (int j = i + 1; j < 4; j++) {
          final yaricap1 = anlikBoyutlar[i] / 2;
          final yaricap2 = anlikBoyutlar[j] / 2;
          final merkez1 = Offset(
            xKonumlari[i] + yaricap1,
            yKonumlari[i] + yaricap1,
          );  
          final merkez2 = Offset(
            xKonumlari[j] + yaricap2,
            yKonumlari[j] + yaricap2,
          );
          final ortakDerinlik =
              yaricap1 + yaricap2 - (merkez1 - merkez2).distance;

          if (ortakDerinlik <= 0) {
            continue;
          }

          final ortakOran = (ortakDerinlik /
                  math.min(yaricap1, yaricap2))
              .clamp(0.0, 1.0)
              .toDouble();  
          final parlamaBoyutu =
              (ortakDerinlik * 1.80).clamp(24.0, 190.0).toDouble();
          final ortakMerkez = Offset(
            (merkez1.dx + merkez2.dx) / 2,
            (merkez1.dy + merkez2.dy) / 2,
          );

          katmanlar.add(
            _ortakAlanParlamasi(
              anahtar: 'ortak_${i}_$j',
              merkez: ortakMerkez,
              boyut: parlamaBoyutu,
              guc: ortakOran,
            ),
          );
        }
      }
    }

    return katmanlar;
  }

  List<Widget> _bassTozlari({
    required int daireIndexi,
    required double x,
    required double y,
    required double boyut,
    required Color renk,
    required double guc,
  }) {
    final tozlar = <Widget>[];

    for (int i = 0; i < 8; i++) {
      final nokta = _tozNoktasiHesapla(
        daireIndexi: daireIndexi,
        tozIndexi: i,
        x: x,
        y: y,
        boyut: boyut,
        renk: renk,
        guc: guc,
      );
      if (nokta == null) {
        continue;
      }

      tozlar.add(
        AnimatedPositioned(
          key: ValueKey(nokta.id),
          duration: const Duration(milliseconds: 78),
          curve: Curves.easeOutCubic,
          left: nokta.merkez.dx - (nokta.boyut / 2),
          top: nokta.merkez.dy - (nokta.boyut / 2),
          child: IgnorePointer( 
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 55),
              width: nokta.boyut,
              height: nokta.boyut,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: nokta.renk.withOpacity(nokta.opaklik),
                boxShadow: [
                  BoxShadow(
                    color: nokta.renk.withOpacity(nokta.opaklik * 0.95),
                    blurRadius: 8 + (sesEnerjisi * 16),
                    spreadRadius: 1.5 + (sesEnerjisi * 3.5),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return tozlar;
  }

  _TozNoktasi? _tozNoktasiHesapla({
    required int daireIndexi,
    required int tozIndexi,
    required double x,
    required double y,
    required double boyut,
    required Color renk,
    required double guc,
  }) {
    final genelTozSirasi = (tozIndexi * 4) + daireIndexi;
    if (genelTozSirasi >= aktifBassTozu) {
      return null;
    }

    final enerji = (sesEnerjisi * guc).clamp(0.0, 1.0).toDouble();
    final merkez = Offset(x + (boyut / 2), y + (boyut / 2));
    final hamIlerleme =
        ((tozFazi / (math.pi * 2)) * 0.85) +
        (tozIndexi / 8) +
        (daireIndexi * 0.13);
    final ilerleme = hamIlerleme - hamIlerleme.floor();
    final aci =
        ((math.pi * 2 * tozIndexi) / 8) + (daireIndexi * 0.61);
    final baslangicUzakligi = (boyut / 2) + 6;
    final yerCekimiYayi = 4 * ilerleme * (1 - ilerleme);
    final ruzgar =
        math.sin(
          (ilerleme * math.pi * 2) +
              (tozIndexi * 1.31) +
              (tozFazi * 0.18),
        ) *
        (14 + (enerji * 18));
    final baslangic = Offset(
      merkez.dx + (math.cos(aci) * baslangicUzakligi),
      merkez.dy + (math.sin(aci) * baslangicUzakligi),
    );
    final tozMerkezi = Offset(
      baslangic.dx +
          (math.cos(aci) * yerCekimiYayi * (28 + (enerji * 35))) +
          ruzgar,
      baslangic.dy -
          (yerCekimiYayi * (62 + (enerji * 58))) +
          (ilerleme * ilerleme * (18 + ((tozIndexi % 3) * 8))),
    );
    final tozBoyutu =
        4.5 + (enerji * (4.8 + ((tozIndexi % 3) * 1.1)));
    final opaklik =
        (0.48 + (enerji * 0.47) + (yerCekimiYayi * 0.05))
            .clamp(0.0, 0.98)
            .toDouble();

    return _TozNoktasi(
      id: 'toz_${daireIndexi}_$tozIndexi',
      daireIndexi: daireIndexi,
      merkez: tozMerkezi,
      boyut: tozBoyutu,
      renk: renk,
      opaklik: opaklik,
    );
  }

  List<Widget> _tozKivilcimlari(List<_TozNoktasi> tozlar) {
    if (seciliKisilik == GorselKisilik.ozel) {
      if (aktifAlevler.isNotEmpty) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && aktifAlevler.isNotEmpty) {
            setState(aktifAlevler.clear);
          }
        });
      }
      return const <Widget>[];
    }

    final gorunenAlevler =
        aktifAlevler.where((alev) {
          final gecenSure = oynatmaKonumuMs - alev.baslangicMs;
          return gecenSure >= 0 && gecenSure < alevSuresiMs;
        }).toList();

    final bosAlevYeri = maksimumAlevSayisi - gorunenAlevler.length;
    if (bosAlevYeri > 0 && !alevTetikBekliyor) {
      final yeniAlevler = <_AktifAlev>[];
      final kullanilanKimlikler = {
        ...gorunenAlevler.map((alev) => alev.id),
      };

      for (int i = 0; i < tozlar.length; i++) {
        for (int j = i + 1; j < tozlar.length; j++) {
          final birinci = tozlar[i];
          final ikinci = tozlar[j];
          if (birinci.daireIndexi == ikinci.daireIndexi) {
            continue;
          }

      

          final temasMesafesi =
              ((birinci.boyut + ikinci.boyut) / 2) + 10;
          final mesafe = (birinci.merkez - ikinci.merkez).distance;
          if (mesafe > temasMesafesi) {
            continue;
          }

          final temasNoktasi = Offset(
            (birinci.merkez.dx + ikinci.merkez.dx) / 2,
            (birinci.merkez.dy + ikinci.merkez.dy) / 2,
          );
          final kimlik = 'alev_${birinci.id}_${ikinci.id}';
          if (kullanilanKimlikler.contains(kimlik)) {
            continue;
          }

          kullanilanKimlikler.add(kimlik);
          yeniAlevler.add(
            _AktifAlev(
              id: kimlik,
              konum: temasNoktasi,
              baslangicMs: oynatmaKonumuMs,
            ),
          );

          if (yeniAlevler.length >= bosAlevYeri) {
            break;
          }
        }
        if (yeniAlevler.length >= bosAlevYeri) {
          break;
        }
      }

      if (yeniAlevler.isNotEmpty) {
        alevTetikBekliyor = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) {
            return;
          }
          setState(() {
            aktifAlevler
              ..removeWhere(
                (alev) =>
                    oynatmaKonumuMs - alev.baslangicMs >= alevSuresiMs,
              )
              ..addAll(yeniAlevler.take(
                maksimumAlevSayisi - aktifAlevler.length,
              ));
            alevTetikBekliyor = false;
          });
        });
      }
    }

    return gorunenAlevler.map((alev) {
      final gecenSure = oynatmaKonumuMs - alev.baslangicMs;
      final ilerleme =
          (gecenSure / alevSuresiMs).clamp(0.0, 1.0).toDouble();
      final titresim =
          0.90 + (math.sin((tozFazi * 9.5) + alev.baslangicMs) * 0.10);
      final alevBoyutu =
          (aktifKisilik == GorselKisilik.inferno ? 48.0 : 42.0) *
              (1.0 + sesEnerjisi * 0.38) *
              titresim;
      final sonum =
          ilerleme < 0.72
              ? 0.68
              : (0.68 *
                      ((1.0 - ilerleme) / 0.28).clamp(0.0, 1.0))
                  .toDouble();

      return AnimatedPositioned(
        key: ValueKey(alev.id),
        duration: const Duration(milliseconds: 55),
        curve: Curves.easeOut,
        left: alev.konum.dx - (alevBoyutu / 2),
        top:
            alev.konum.dy -
            (alevBoyutu / 2) -
            (ilerleme * 20),
        child: IgnorePointer(
          child: Opacity(
            opacity: sonum,
            child: Container(
              width: alevBoyutu,
              height: alevBoyutu,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    _aktifKisilikPaleti[2].withOpacity(0.84),
                    _aktifKisilikPaleti[0].withOpacity(0.76),
                    _aktifKisilikPaleti[1].withOpacity(0.46),
                    Colors.transparent,
                  ],
                ),
                boxShadow: [
                  BoxShadow(
                    color: _aktifKisilikPaleti.first.withOpacity(0.62),
                    blurRadius: 18 + (sesEnerjisi * 16),
                    spreadRadius: 3 + (sesEnerjisi * 4),
                  ),
                ],
              ),
              child: Transform.rotate(
                angle: aktifKisilik == GorselKisilik.neon
                    ? math.sin(tozFazi * 3.2) * 0.20
                    : 0,
                child: Icon(
                  _kisilikIkonu(aktifKisilik),
                  size: alevBoyutu * 0.76,
                  color: Color.lerp(
                    _aktifKisilikPaleti.first,
                    Colors.white,
                    0.30,
                  )!.withOpacity(0.92),
                  shadows: [
                    Shadow(
                      color: _aktifKisilikPaleti[1],
                      blurRadius: 9,
                    ),
                  ],
                ),
              ),
            ),
          ),  
        ),
      );
    }).toList();
  }

  Future<void> _ozelModRenginiSec() async {
    HSVColor geciciRenk = HSVColor.fromColor(ozelModRengi);

    final secilen = await showDialog<Color>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, dialogSetState) {
            final onizleme = geciciRenk.toColor();
            return AlertDialog(
              backgroundColor: const Color(0xFF181818),
              title: const Text('Özel mod rengini seç'),
              content: SizedBox(
                width: 320,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      height: 72,
                      decoration: BoxDecoration(
                        color: onizleme,
                        borderRadius: BorderRadius.circular(18),
                        boxShadow: [
                          BoxShadow(
                            color: onizleme.withOpacity(0.58),
                            blurRadius: 24,
                            spreadRadius: 3,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    const Align(
                      alignment: Alignment.centerLeft,
                      child: Text('Renk tonu'),
                    ),
                    Slider(
                      min: 0,
                      max: 360,
                      value: geciciRenk.hue,
                      activeColor: onizleme,
                      onChanged: (deger) => dialogSetState(() {
                        geciciRenk = geciciRenk.withHue(deger); 
                      }),
                    ),
                    const Align(
                      alignment: Alignment.centerLeft,
                      child: Text('Canlılık'), 
                    ),
                    Slider(
                      min: 0.15,
                      max: 1,
                      value: geciciRenk.saturation.clamp(0.15, 1.0),
                      activeColor: onizleme,
                      onChanged: (deger) => dialogSetState(() {
                        geciciRenk = geciciRenk.withSaturation(deger);
                      }),
                    ),
                    const Align(
                      alignment: Alignment.centerLeft,
                      child: Text('Parlaklık'),
                    ),
                    Slider(
                      min: 0.30,
                      max: 1,
                      value: geciciRenk.value.clamp(0.30, 1.0),
                      activeColor: onizleme,
                      onChanged: (deger) => dialogSetState(() {
                        geciciRenk = geciciRenk.withValue(deger);
                      }),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('İptal'),
                ),
                FilledButton(
                  style: FilledButton.styleFrom(backgroundColor: onizleme),
                  onPressed: () => Navigator.pop(dialogContext, onizleme),
                  child: Text(
                    'Uygula',
                    style: TextStyle(
                      color: ThemeData.estimateBrightnessForColor(onizleme) ==
                              Brightness.dark
                          ? Colors.white
                          : Colors.black,
                    ),
                  ),
                ),
              ],
            );
          },
        );
      },
    );

    if (secilen == null || !mounted) return;
    setState(() {
      ozelModRengi = secilen;
      seciliKisilik = GorselKisilik.ozel;
      aktifBassTozu = 0;
      aktifAlevler.clear();
    });
  }

  Widget _ortakAlanParlamasi({
    required String anahtar,
    required Offset merkez,
    required double boyut,
    required double guc,
  }) {
    final parlaklik =
        (guc * (0.45 + (sesEnerjisi * 0.80)))
            .clamp(0.0, 1.0)
            .toDouble();

    return AnimatedPositioned(  
      key: ValueKey(anahtar),
      duration: const Duration(milliseconds: 55),
      curve: Curves.easeOut,
      left: merkez.dx - (boyut / 2),
      top: merkez.dy - (boyut / 2),
      child: IgnorePointer(
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 55),
          curve: Curves.easeOut,
          width: boyut, 
          height: boyut,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(
              colors: [
                const Color(0xFFFFFF66) 
                    .withOpacity(0.18 + (parlaklik * 0.62)),
                const Color(0xFFFFEB3B)
                    .withOpacity(0.12 + (parlaklik * 0.48)),
                const Color(0xFFFFC107)
                    .withOpacity(0.04 + (parlaklik * 0.24)),
                Colors.transparent,
              ],
              stops: const [0.0, 0.28, 0.62, 1.0],
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFFFFEB3B)
                    .withOpacity(parlaklik * 0.42),
                blurRadius: 22 + (parlaklik * 52),
                spreadRadius: 3 + (parlaklik * 14),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _parlayanSekil({
    required String anahtar,
    required double x,
    required double y,
    required double temelBoyut,  
    required Color renk,
    required double guc,
    required GorselKisilik sekilKisilik,
  }) {
    final enerji = calisiyorMu ? sesEnerjisi : 0.04;
    final sekilEnerjisi =
        (enerji * guc).clamp(0.0, 1.0).toDouble();
    final boyut = _sekilBoyutunuHesapla(temelBoyut, guc);
    final opaklik = 0.07 + (sekilEnerjisi * 0.38);
    final neonMu = sekilKisilik == GorselKisilik.neon;
    final cosmosMu = sekilKisilik == GorselKisilik.cosmos;
    final oceanMu = sekilKisilik == GorselKisilik.ocean;
    final joleFazi = (tozFazi * 0.85) + (anahtar.hashCode % 17);

    final ortakIcerik = Stack(
      fit: StackFit.expand,
      children: [
        Container(
          decoration: BoxDecoration(
            shape: (neonMu || cosmosMu || oceanMu)
                ? BoxShape.rectangle
                : BoxShape.circle,
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                renk.withOpacity(opaklik),
                renk.withOpacity(opaklik * 0.38),
              ],
            ),
            border: (!neonMu && !cosmosMu && !oceanMu)
                ? Border.all(
                    color: renk.withOpacity(
                      0.10 + (sekilEnerjisi * 0.55),
                    ),
                    width: 1.5 + (sekilEnerjisi * 2.5),
                  )
                : null,
          ),
        ),
        Padding(
          padding: EdgeInsets.all(boyut * 0.14),
          child: Opacity(
            opacity: 0.10 + (sekilEnerjisi * 0.18),
            child: Image.asset(
              'assets/images/manify_logo.png',
              fit: BoxFit.cover,
              errorBuilder: (context, hata, stackTrace) =>
                  const SizedBox.shrink(),
            ),
          ),  
        ),
        if (neonMu)
          CustomPaint(
            painter: _AltigenCercevePainter(
              renk: renk, 
              enerji: sekilEnerjisi,
            ),
          ),
        if (cosmosMu)
          CustomPaint(
            painter: _UcgenCercevePainter(
              renk: renk,
              enerji: sekilEnerjisi,
            ),
          ),
        if (oceanMu)
          CustomPaint(
            painter: _JoleCercevePainter(
              renk: renk,
              enerji: sekilEnerjisi,
              faz: joleFazi,
            ),
          ),
      ],
    );

    Widget sekilliIcerik;
    if (neonMu) {
      sekilliIcerik = ClipPath(
        clipper: const _AltigenClipper(),
        child: ortakIcerik,
      );
    } else if (cosmosMu) {
      sekilliIcerik = ClipPath(
        clipper: const _UcgenClipper(),
        child: ortakIcerik,
      );
    } else if (oceanMu) {
      sekilliIcerik = ClipPath(
        clipper: _JoleClipper(
          faz: joleFazi,
          enerji: sekilEnerjisi,
        ),
        child: Transform.scale(
          scaleX: 1.0 + math.sin(joleFazi) * (0.02 + sekilEnerjisi * 0.05),
          scaleY: 1.0 - math.sin(joleFazi) * (0.02 + sekilEnerjisi * 0.04),
          child: ortakIcerik,
        ),
      );
    } else {
      sekilliIcerik = ClipOval(child: ortakIcerik);
    }

    return AnimatedPositioned(
      key: ValueKey('${anahtar}_${sekilKisilik.name}'),
      duration: const Duration(milliseconds: 720),
      curve: Curves.easeInOutCubic,
      top: y,
      left: x,
      child: IgnorePointer(
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 55),
          curve: Curves.easeOut,
          width: boyut,
          height: boyut,
          decoration: BoxDecoration(
            shape: (neonMu || cosmosMu || oceanMu)
                ? BoxShape.rectangle
                : BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: renk.withOpacity(
                  0.10 + (sekilEnerjisi * 0.60),
                ),
                blurRadius: 18 + (sekilEnerjisi * 70),
                spreadRadius: 2 + (sekilEnerjisi * 22),
              ),
            ],
          ),
          child: sekilliIcerik,
        ),
      ),
    );
  }

  Widget _bosListe() {
    final mesaj = seciliSayfa == 1
        ? 'Henüz favori şarkın yok.'
        : 'Aramana uygun şarkı bulunamadı.';

    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.music_off_outlined,
            size: 54,
            color: Colors.white30,
          ),
          const SizedBox(height: 10),
          Text(
            mesaj,
            style: const TextStyle(color: Colors.white54),
          ),
        ],
      ),
    );
  }

  Widget _sarkiKarti(Sarki sarki) {
    final asilIndex = sarkilar.indexOf(sarki);
    final seciliMi = asilIndex == secilenSarkiIndex;
    final favoriMi = favoriSarkilar.contains(sarki.ad);

    return Material(
      color: seciliMi ? seciliKartRengi : kartRengi,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: () => sarkiSec(sarki),
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: seciliMi ? turuncu : const Color(0xFF292929),
              width: seciliMi ? 1.4 : 1,
            ),
          ),
          child: Row(
            children: [
              _kapakGorseli(sarki, 48, 13),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      sarki.ad,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight:
                            seciliMi ? FontWeight.bold : FontWeight.w600,
                        color: seciliMi ? turuncu : Colors.white,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      sarki.sanatci,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        color: Colors.white60,
                      ),
                    ),
                  ],
                ),
              ),
              PopupMenuButton<String>(
                tooltip: 'Şarkı işlemleri',
                color: const Color(0xFF202020),
                icon: const Icon(
                  Icons.more_vert,
                  color: Colors.white54,
                ),
                onSelected: (islem) {
                  if (islem == 'duzenle') {
                    unawaited(
                      Future<void>.delayed(
                        const Duration(milliseconds: 250),
                        () {
                          if (mounted) {
                            unawaited(sarkiBilgileriniDuzenle(sarki));
                          }
                        },
                      ),
                    );
                  } else if (islem == 'kaldir') {
                    unawaited(
                      Future<void>.delayed(
                        const Duration(milliseconds: 250),
                        () {
                          if (mounted) {
                            unawaited(sarkiyiListedenKaldir(sarki));
                          }
                        },
                      ),
                    );
                  }
                },
                itemBuilder: (context) => [
                  if (sarki.cihazdanMi)
                    const PopupMenuItem<String>(
                      value: 'duzenle',
                      child: Row(
                        children: [
                          Icon(
                            Icons.edit_outlined,
                            color: turuncu,
                            size: 20,
                          ),
                          SizedBox(width: 10),
                          Text(
                          
                            'Bilgileri düzenle',
                            style: TextStyle(color: Colors.white),
                          ),
                        ],
                      ),
                    ),
                  const PopupMenuItem<String>(
                    value: 'kaldir',
                    child: Row(
                      children: [
                        Icon(
                          Icons.remove_circle_outline,
                          color: Colors.white60,
                          size: 20,
                        ),
                        SizedBox(width: 10),
                        Text(
                          'Listeden kaldır',
                          style: TextStyle(color: Colors.white),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              IconButton(
                tooltip: favoriMi ? 'Favorilerden çıkar' : 'Favorilere ekle',
                onPressed: () => favoriDegistir(sarki),
                icon: Icon(
                  favoriMi ? Icons.favorite : Icons.favorite_border,
                  color: favoriMi ? turuncu : Colors.white54,
                ),
              ),
              Icon(
                seciliMi && calisiyorMu
                    ? Icons.pause_circle_filled
                    : Icons.play_circle_fill,
                color: seciliMi ? turuncu : Colors.white70,
                size: 30,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _ritimSehriOynaticiKarti() {
    final sarki = secilenSarki!;
    final parlama = _ritimParlamaDegeri.clamp(0.0, 1.0).toDouble();
    final cerceveRengi = _senkronCerceveRengi;

    return Container(
      height: 74,
      padding: const EdgeInsets.fromLTRB(8, 7, 8, 7),
      decoration: BoxDecoration(
        color: const Color(0xD4141010),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: cerceveRengi.withOpacity(0.68 + parlama * 0.30),
          width: 1.8 + parlama * 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: _modVurguRengi.withOpacity(0.22 + parlama * 0.48),
            blurRadius: 13 + parlama * 25,
            spreadRadius: 0.8 + parlama * 2.4,
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(2),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(13),
              border: Border.all(
                color: cerceveRengi.withOpacity(0.58 + parlama * 0.38),
                width: 1.2 + parlama * 0.8,
              ),
              boxShadow: [
                BoxShadow(
                  color: _modVurguRengi.withOpacity(0.16 + parlama * 0.34),
                  blurRadius: 7 + parlama * 13,
                ),
              ],
            ),
            child: _kapakGorseli(sarki, 48, 10),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  sarki.ad,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,  
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  sarki.sanatci,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 10.5,
                    color: Colors.white60,
                  ),
                ),
                const SizedBox(height: 5),
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: LinearProgressIndicator(
                    minHeight: 3,
                    value: oyuncu.duration == null ||
                            oyuncu.duration!.inMilliseconds <= 0
                        ? 0
                        : (oynatmaKonumuMs /
                                oyuncu.duration!.inMilliseconds)
                            .clamp(0.0, 1.0),
                    backgroundColor: Colors.white12,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      cerceveRengi.withOpacity(0.86),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 5),
          IconButton(
            visualDensity: VisualDensity.compact,
            constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
            padding: EdgeInsets.zero,
            tooltip: 'Önceki şarkı',
            onPressed: oncekiSarki,
            icon: const Icon(Icons.skip_previous_rounded, size: 24),
          ),
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: _modVurguRengi.withOpacity(0.16 + parlama * 0.16),
              border: Border.all(
                color: cerceveRengi.withOpacity(0.78 + parlama * 0.20),
                width: 1.4 + parlama * 0.8,
              ),
              boxShadow: [
                BoxShadow(
                  color: _modVurguRengi.withOpacity(0.24 + parlama * 0.46),
                  blurRadius: 8 + parlama * 15,
                  spreadRadius: parlama * 1.2,
                ),
              ],
            ),
            child: IconButton(
              padding: EdgeInsets.zero,
              tooltip: calisiyorMu ? 'Duraklat' : 'Oynat',
              onPressed: oynatDurdur,
              icon: Icon(
                calisiyorMu
                    ? Icons.pause_rounded
                    : Icons.play_arrow_rounded,
                color: Colors.white,
                size: 25,
              ),
            ),
          ),
          IconButton(
            visualDensity: VisualDensity.compact,
            constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
            padding: EdgeInsets.zero,
            tooltip: 'Sonraki şarkı',
            onPressed: sonrakiSarki,
            icon: const Icon(Icons.skip_next_rounded, size: 24),
          ),
        ],
      ),
    );
  }

  Widget _oynaticiKarti() {
    final sarki = secilenSarki!;

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
      decoration: BoxDecoration(
        color: const Color(0xA8181818),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: _senkronCerceveRengi.withOpacity(
            0.68 + (_ritimParlamaDegeri * 0.30),
          ),
          width: 2.4 + (_ritimParlamaDegeri * 1.8),
        ),
        boxShadow: [
          BoxShadow(
            color: _modVurguRengi.withOpacity(
              0.24 + (_ritimParlamaDegeri * 0.52),
            ),
            blurRadius: 16 + (_ritimParlamaDegeri * 34),
            spreadRadius: 1.4 + (_ritimParlamaDegeri * 4.2),
            offset: const Offset(0, 3),
          ),
          BoxShadow(
            color: Color.lerp(
              _modVurguRengi,
              Colors.white,
              0.28,
            )!.withOpacity(0.08 + (_ritimParlamaDegeri * 0.24)),
            blurRadius: 5 + (_ritimParlamaDegeri * 13),
            spreadRadius: _ritimParlamaDegeri * 1.2,
          
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              _kapakGorseli(sarki, 44, 12),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      sarki.ad,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      sarki.sanatci,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Colors.white60,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: karisikCalmaDegistir,
                tooltip: karisikCalmaAcik
                    ? 'Karışık çalmayı kapat'
                    : 'Karışık çalmayı aç',
                icon: Icon(
                  Icons.shuffle_rounded,
                  color: karisikCalmaAcik
                      ? kapakTemaRengi
                      : Colors.white54, 
                ),
              ),
              IconButton(
                onPressed: tekrarDegistir,
                tooltip: 'Tekrar',
                icon: Icon(
                  Icons.repeat_one,
                  color: tekrarAcik
                      ? kapakTemaRengi
                      : Colors.white54,
                ),
              ),
            ],
          ),
          if (dalgaHazirlaniyor)
            const Padding( 
              padding: EdgeInsets.only(top: 7),
              child: Text( 
                'Şarkının ritmi analiz ediliyor...',
                style: TextStyle(
                  fontSize: 11,
                  color: Colors.white54,
                ),
              ),
            ),
          const SizedBox(height: 8),
          SizedBox(
            width: 230,
            height: 36,
            child: SegmentedButton<bool>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment<bool>(
                  value: false,
                  icon: Icon(Icons.graphic_eq, size: 17),
                  label: Text('Ritim'),
                ),
                ButtonSegment<bool>(
                  value: true,
                  icon: Icon(Icons.surround_sound, size: 17),
                  label: Text('Bass'),
                ),
              ],
              selected: {bassModu},
              onSelectionChanged: (secim) {
                setState(() {
                  bassModu = secim.first;
                });
              },
              style: ButtonStyle(
                visualDensity: VisualDensity.compact,
                backgroundColor:
                    WidgetStateProperty.resolveWith<Color?>(
                  (durumlar) => durumlar.contains(WidgetState.selected)
                      ? kapakTemaRengi
                      : Colors.transparent, 
                ),
                foregroundColor:
                    WidgetStateProperty.resolveWith<Color?>(
                  (durumlar) => durumlar.contains(WidgetState.selected)
                      ? Colors.black
                      : Colors.white,
                ),
                textStyle: WidgetStateProperty.all(
                  const TextStyle(fontSize: 12),
                ),
                padding: WidgetStateProperty.all(
                  const EdgeInsets.symmetric(horizontal: 10),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),  
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            decoration: BoxDecoration(
              color: const Color(0x42181818),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: _aktifKisilikPaleti.first.withOpacity(0.42),
              ),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<GorselKisilik>(
                value: seciliKisilik,
                isExpanded: true,
                borderRadius: BorderRadius.circular(16),
                dropdownColor: const Color(0xFF21130D),
                iconEnabledColor: _aktifKisilikPaleti.first,
                items: GorselKisilik.values.map((kisilik) {
                  return DropdownMenuItem<GorselKisilik>(
                    value: kisilik,
      
                    child: Row(
                      children: [ 
                        Icon(
                          _kisilikIkonu(kisilik),   
                          size: 18,
                          color: kisilik == seciliKisilik
                              ? _aktifKisilikPaleti.first
                              : Colors.white70,
                        ),
                        const SizedBox(width: 9),
                        Text(_kisilikAdi(kisilik)),
                        if (kisilik == GorselKisilik.ozel) ...[
                          const Spacer(),
                          Container(
                            width: 18,
                            height: 18,
                            decoration: BoxDecoration(
                              color: ozelModRengi,
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white70),
                              boxShadow: [
                                BoxShadow(
                                  color: ozelModRengi.withOpacity(0.55),
                                  blurRadius: 8,
                                ),
                              ],
                            ),
                          ),
                        ],
                        if (kisilik == GorselKisilik.otomatik) ...[
                          const Spacer(),
                          Text(
                            '${_kisilikAdi(otomatikKisilik)} • Seviye $enerjiSeviyesi',
                            style: const TextStyle(
                              fontSize: 10,
                              color: Colors.white54,
                            ),
                          ),
                        ],
                      ],
                    ),
                  );
                }).toList(),
                onChanged: (yeniKisilik) async {
                  if (yeniKisilik == null) return;
                  if (yeniKisilik == GorselKisilik.ozel) {
                    await _ozelModRenginiSec();
                    return;
                  }
                  setState(() {
                    seciliKisilik = yeniKisilik;
                    aktifBassTozu = 0;
                    aktifAlevler.clear();
                  });
                },
              ),
            ),
          ),
          StreamBuilder<Duration>(
            stream: oyuncu.positionStream,
            builder: (context, snapshot) {
              final konum = snapshot.data ?? Duration.zero;
              final toplamSure = oyuncu.duration ?? Duration.zero;
              final maksimum = toplamSure.inMilliseconds > 0
                  ? toplamSure.inMilliseconds.toDouble()
                  : 1.0;
              final deger =
                  konum.inMilliseconds.toDouble().clamp(0.0, maksimum);

              return Column(
                children: [
                  SliderTheme(
                    data: SliderTheme.of(context).copyWith(
                      activeTrackColor: kapakTemaRengi,
                      thumbColor: kapakTemaRengi,
                      overlayColor: kapakTemaRengi.withOpacity(0.16),
                    ),
                    child: Slider(
                      value: deger,  
                      max: maksimum,
                      onChanged: (yeniDeger) {
                        oyuncu.seek(
                          Duration(milliseconds: yeniDeger.toInt()),
                        );
                      },
                    ),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        sureyiYaz(konum),
                        style: const TextStyle(
                          fontSize: 11,
                          color: Colors.white54,
                        ),
                      ),
                      Text(
                        sureyiYaz(toplamSure),
                        style: const TextStyle(
                          fontSize: 11,
                          color: Colors.white54,
                        ),
                      ),
                    ],
                  ),
                ],
              );
            },
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton(
                onPressed: oncekiSarki,
                icon: const Icon(Icons.skip_previous, size: 34),
              ),
              const SizedBox(width: 6),
              IconButton( 
                onPressed: oynatDurdur,
                icon: Icon(
                  calisiyorMu
                      ? Icons.pause_circle_filled
                      : Icons.play_circle_fill,
                  color: kapakTemaRengi,
                  size: 48,
                ),
              ),
              const SizedBox(width: 6),
              IconButton(
                onPressed: sonrakiSarki,
                icon: const Icon(Icons.skip_next, size: 34),
              ),
            ],
          ),
          Center(
            child: Container(
              width: 205,
              height: 34,
              padding: const EdgeInsets.symmetric(horizontal: 9),
              decoration: BoxDecoration(
                color: const Color(0x52181818),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: const Color(0x33FFFFFF)),
              ),
              child: Row(
                children: [
                  Icon(
                    sesSeviyesi == 0
                        ? Icons.volume_off_rounded
                        : sesSeviyesi < 0.5 
                        ? Icons.volume_down_rounded
                        : Icons.volume_up_rounded,
                    size: 16,
                    color: kapakTemaRengi.withOpacity(0.88),
                  ),
                  const SizedBox(width: 5),
                  Expanded(
                    child: SliderTheme(
                      data: SliderTheme.of(context).copyWith(
                        trackHeight: 2,
                        thumbShape: const RoundSliderThumbShape(
                          enabledThumbRadius: 5,
                        ),
                        overlayShape: const RoundSliderOverlayShape(
                          overlayRadius: 10,
                        ),
                        activeTrackColor:
                            kapakTemaRengi.withOpacity(0.85),
                        inactiveTrackColor: Colors.white24,
                        thumbColor: Color.lerp(
                          kapakTemaRengi,
                          Colors.white,
                          0.18,
                        ),
                        overlayColor:
                            kapakTemaRengi.withOpacity(0.12),
                      ),
                      child: Slider(
                        value: sesSeviyesi,
                        min: 0,
                        max: 1,
                        onChanged: (yeniSes) {
                          setState(() {
                            sesSeviyesi = yeniSes;
                          });
                          oyuncu.setVolume(yeniSes);
                        },
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  SizedBox(
                    width: 28,
                    child: Text(
                      '${(sesSeviyesi * 100).round()}',
                      textAlign: TextAlign.end,
                      style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: Colors.white60,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
  
 Widget _kapakGorseli(Sarki sarki, double boyut, double koseler) {
  final varsayilanKapak = Container(
    width: boyut,
    height: boyut,
    color: const Color(0xFF292929),
    child: const Icon(
      Icons.music_note,
      color: turuncu,
      size: 27,
    ),  
  );

  final ozelKapakYolu = sarki.ozelKapakYolu;
  if (ozelKapakYolu != null &&
      ozelKapakYolu.isNotEmpty &&
      File(ozelKapakYolu).existsSync()) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(koseler),
      child: Image.file(
        File(ozelKapakYolu),
        width: boyut,
        height: boyut,
        fit: BoxFit.cover,
        gaplessPlayback: true,
        errorBuilder: (context, hata, stackTrace) {
          return varsayilanKapak; 
        },
      ),
    );
  }

  if (sarki.cihazdanMi) { 
    final kapak = cihazKapaklari[sarki.dosyaYolu];

    return ClipRRect(
      borderRadius: BorderRadius.circular(koseler),
      child: kapak == null
          ? varsayilanKapak
          : Image.memory(
              kapak,
              width: boyut,
              height: boyut,
              fit: BoxFit.cover,
              gaplessPlayback: true,
              errorBuilder: (context, hata, stackTrace) {
                return varsayilanKapak;
              },
            ),
    );
  }

  return ClipRRect(
    borderRadius: BorderRadius.circular(koseler),
    child: Image.asset(
      sarki.gorselYolu,
      width: boyut,
      height: boyut,
      fit: BoxFit.cover,
      errorBuilder: (context, hata, stackTrace) {
        return varsayilanKapak;
      },
    ),
  );
}

  @override
  void dispose() {
    tvSenkronZamanlayici?.cancel();
    bosSehirZamanlayici?.cancel();
    oynaticiDinleyici.cancel();
    oynatmaDurumuDinleyici.cancel();
    kuyrukDinleyici.cancel();
    konumDinleyici.cancel();
    oyuncu.dispose();
    super.dispose();
  }
}

class _RitimSehriPainter extends CustomPainter {
  const _RitimSehriPainter({
    required this.enerji,
    required this.zamanMs,
    required this.calisiyorMu,
    required this.bassModu,
    required this.bosSehirModu,
    required this.aracYolFazi,
    required this.havaEfekti,
    required this.sarkiAdi,
    required this.sanatciAdi,
    required this.vurguRengi,
    required this.parlamaRitmi,
  });

  final double enerji;
  final int zamanMs;
  final bool calisiyorMu;
  final bool bassModu;
  final bool bosSehirModu;
  final double aracYolFazi;
  final int havaEfekti;
  final String sarkiAdi;
  final String sanatciAdi;
  final Color vurguRengi;
  final double parlamaRitmi;

  @override
  void paint(Canvas canvas, Size size) {
    final e = enerji.clamp(0.0, 1.0).toDouble();
    final t = zamanMs / 1000.0;

    final gokyuzu = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Color(0xFF090707),
          Color(0xFF180B05),
          Color(0xFF2A1004),
        ],
        stops: [0, 0.58, 1],
      ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, gokyuzu);

    final ufukParlamasi = Paint()
      ..shader = RadialGradient(
        colors: [
          vurguRengi.withOpacity(0.18 + e * 0.34),
          Colors.transparent,
        ],
      ).createShader(
        Rect.fromCircle(
          center: Offset(size.width * 0.50, size.height * 0.70),
          radius: size.width * (0.55 + e * 0.15),
        ),
      );
    canvas.drawRect(Offset.zero & size, ufukParlamasi);

    final yildiz = Paint()..color = const Color(0x66FFD2A8);
    for (int i = 0; i < 34; i++) {
      final x = ((i * 73) % 101) / 101 * size.width;
      final y = 52 + (((i * 47) % 97) / 97) * size.height * 0.36;
      final nabiz = 0.55 + 0.45 * math.sin(t * 1.4 + i);
      yildiz.color = Color.fromRGBO(255, 205, 160, 0.18 + nabiz * 0.40);
      canvas.drawCircle(Offset(x, y), 0.7 + (i % 3) * 0.35, yildiz);
    }

    final ayMerkezi = Offset(size.width * 0.80, size.height * 0.075);
    final ayIsigi = Paint()
      ..color = vurguRengi.withOpacity(0.20 + e * 0.26)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12);
    canvas.drawCircle(ayMerkezi, 29 + e * 7, ayIsigi);
    canvas.drawCircle(
      ayMerkezi,
      18,
      Paint()..color = const Color(0xFFFF8A32),
    );
    canvas.drawCircle(
      ayMerkezi.translate(-7, -5),
      18,
      Paint()..color = const Color(0xFF110908),
    );

    _yuksektenSehirCiz(canvas, size, e, t);
    _havaEfektiCiz(canvas, size, t);
    return;

    final tabanY = size.height * 0.74;

    final uzakTabanY = tabanY - 2;
    final uzakBinaGenisligi = size.width / 18;
    for (int i = 0; i < 18; i++) {
      final uzakYukseklik =
          size.height * (0.08 + ((i * 29) % 12) / 100);
      final uzakBina = Rect.fromLTRB(
        i * uzakBinaGenisligi,
        uzakTabanY - uzakYukseklik,
        (i + 1) * uzakBinaGenisligi - 1,
        uzakTabanY,
      );
      canvas.drawRect(
        uzakBina,
        Paint()
          ..color = Color.fromRGBO(
            58,
            25,
            16,
            0.72 + e * 0.18,
          ),
      );
      if (i % 3 == 0) {
        canvas.drawCircle(
          Offset(uzakBina.center.dx, uzakBina.top + 9),
          1.4,
          Paint()
            ..color = Color.fromRGBO(
              255,
              122,
              24,
              0.35 + e * 0.40,
            ),
        );
      }
    }

    final binaSayisi = 14;
    final binaGenisligi = size.width / binaSayisi;

    for (int i = 0; i < binaSayisi; i++) {
      final dalga = 0.5 + 0.5 * math.sin(t * 3.2 + i * 0.92);
      final temelYukseklik =
          size.height * (0.16 + ((i * 37) % 19) / 100);
      final hareket =
          size.height * e * (0.06 + dalga * 0.09);
      final yukseklik = temelYukseklik + hareket;
      final sol = i * binaGenisligi + 1.5;
      final sag = (i + 1) * binaGenisligi - 1.5;
      final bina = Rect.fromLTRB(sol, tabanY - yukseklik, sag, tabanY);

      final binaBoyasi = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color.lerp(
              const Color(0xFF2B1710),
              const Color(0xFF70300A),
              e * 0.55,
            )!,
            const Color(0xFF0E0908),
          ],
        ).createShader(bina);
      canvas.drawRRect(
        RRect.fromRectAndRadius(bina, const Radius.circular(3)),
        binaBoyasi,
      );

      final kenar = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8
        ..color = Color.fromRGBO(255, 112, 20, 0.15 + e * 0.30);
      canvas.drawRRect(
        RRect.fromRectAndRadius(bina, const Radius.circular(3)),
        kenar,
      );

      final pencereGenisligi =
          math.max(2.2, binaGenisligi * 0.16).toDouble();
      final pencereYuksekligi =
          math.max(3.0, binaGenisligi * 0.18).toDouble();
      for (int kat = 0; kat < 7; kat++) {
        final py = bina.bottom - 13 - kat * 16;
        if (py < bina.top + 8) {
          continue;
        }
        for (int sutun = 0; sutun < 2; sutun++) {
          final acik =
              ((i * 11 + kat * 7 + sutun * 3 + (t * 2).floor()) % 5) != 0;
          final px = bina.left +
              bina.width * (sutun == 0 ? 0.25 : 0.65) -
              pencereGenisligi / 2;
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromLTWH(
                px,
                py,
                pencereGenisligi,
                pencereYuksekligi,
              ),
              const Radius.circular(1),
            ),
            Paint()
              ..color = acik
                  ? Color.fromRGBO(255, 139, 42, 0.38 + e * 0.55)
                  : const Color(0xFF19100D),
          );
        }
      }
    }

    final yol = Rect.fromLTWH(
      0,
      tabanY,
      size.width,
      size.height - tabanY,
    );
    canvas.drawRect(yol, Paint()..color = const Color(0xFF080707));

    final yolCizgisi = Paint()
      ..color = const Color(0x66FF7A18)
      ..strokeWidth = 2;
    final kayma = (t * 70) % 44;
    for (double x = -44 + kayma; x < size.width; x += 44) {
      canvas.drawLine(
        Offset(x, tabanY + 34),
        Offset(x + 20, tabanY + 34),
        yolCizgisi,
      );
    }

    const aracRenkleri = [
      Color(0xFFFF3434),
      Color(0xFF3297FF),
      Color(0xFFFFD43B),
      Color(0xFFB95CFF),
      Color(0xFFFF7A18),
    ];

    for (int i = 0; i < aracRenkleri.length; i++) {
      final renk = aracRenkleri[i];
      final hiz = 38.0 + i * 13 + e * (82 + i * 7);
      final tersYon = i.isOdd;
      final hamX =
          ((t * hiz + i * size.width * 0.23) % (size.width + 90)) - 45;
      final aracX = tersYon ? size.width - hamX : hamX;
      final aracY = tabanY + 14 + i * 15;
      final aracBoyu = 21.0 + (i % 2) * 5;

      final aracIsigi = Paint()
        ..color = renk.withOpacity(0.38 + e * 0.48)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);
      canvas.drawCircle(
        Offset(aracX, aracY),
        7 + e * 4,
        aracIsigi,
      );

      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(
            aracX - aracBoyu / 2,
            aracY - 4,
            aracBoyu,
            8,
          ),
          const Radius.circular(4),
        ),
        Paint()..color = renk,
      );

      final camSol = tersYon ? aracX - 1 : aracX - 7;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(camSol, aracY - 7, 8, 4),
          const Radius.circular(2),
        ),
        Paint()..color = const Color(0xCC17151B),
      );

      canvas.drawCircle(
        Offset(aracX - aracBoyu * 0.28, aracY + 4),
        2.3,
        Paint()..color = Colors.black,
      );
      canvas.drawCircle(
        Offset(aracX + aracBoyu * 0.28, aracY + 4),
        2.3,
        Paint()..color = Colors.black,
      );
    }

    final yansima = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Color.fromRGBO(255, 99, 0, 0.14 + e * 0.18),
          Colors.transparent,
        ],
      ).createShader(
        Rect.fromLTWH(0, tabanY, size.width, size.height - tabanY),
      );
    canvas.drawRect(yol, yansima);
  }

  void _billboardCiz(
    Canvas canvas,
    Size size,
    String sarki,
    String sanatci,
    double e,
  ) {
    final tabela = Rect.fromLTWH(
      size.width * 0.055,
      size.height * 0.385,
      (size.width * 0.37).clamp(112.0, 150.0).toDouble(),
      54,
    );

    final direk = Paint()
      ..color = const Color(0xFF4C3328)
      ..strokeWidth = 3;
    canvas.drawLine(
      Offset(tabela.left + 18, tabela.bottom),
      Offset(tabela.left + 14, tabela.bottom + 29),
      direk,
    );
    canvas.drawLine(
      Offset(tabela.right - 18, tabela.bottom),
      Offset(tabela.right - 14, tabela.bottom + 29),
      direk,
    );
    canvas.drawLine(
      Offset(tabela.left + 10, tabela.bottom + 29),
      Offset(tabela.left + 22, tabela.bottom + 29),
      direk,
    );
    canvas.drawLine(
      Offset(tabela.right - 22, tabela.bottom + 29),
      Offset(tabela.right - 10, tabela.bottom + 29),
      direk,
    );

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        tabela.inflate(3),
        const Radius.circular(7),
      ),
      Paint()
        ..color = vurguRengi.withOpacity(0.06 + e * 0.88)
        ..maskFilter = MaskFilter.blur(
          BlurStyle.normal,
          7 + e * 15,
        ),
    );

    final panel = RRect.fromRectAndRadius(
      tabela,
      const Radius.circular(5),
    );
    canvas.drawRRect(
      panel,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xF5221712),
            Color(0xF50B0908),
          ],
        ).createShader(tabela),
    );
    canvas.drawRRect(
      panel,
      Paint()
        ..color = vurguRengi.withOpacity(0.30 + e * 0.70)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1 + e * 1.5,
    );

    final sarkiYazisi = TextPainter(
      text: TextSpan(
        text: sarki.trim().toUpperCase(),
        style: TextStyle(
          color: Color.lerp(
            Color.lerp(vurguRengi, Colors.black, 0.35)!,
            Colors.white,
            0.08 + e * 0.62,
          ),
          fontSize: 14,
          fontWeight: FontWeight.w900,
          letterSpacing: 0.8,
          shadows: [
            Shadow(
              color: vurguRengi.withOpacity(0.12 + e * 0.86),
              blurRadius: 3 + e * 13,
            ),
          ],
        ),
      ),
      maxLines: 1,
      ellipsis: '…',
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: tabela.width - 18);
    sarkiYazisi.paint(
      canvas,
      Offset(tabela.left + 9, tabela.top + 8),
    );

    final sanatciYazisi = TextPainter(
      text: TextSpan(
        text: sanatci.trim(),
        style: const TextStyle(
          color: Color(0xFFD8A27C),
          fontSize: 8.5,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.45,
        ),
      ),
      maxLines: 1,
      ellipsis: '…',
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: tabela.width - 18);
    sanatciYazisi.paint(
      canvas,
      Offset(tabela.left + 9, tabela.top + 33),
    );

    for (final vida in [
      Offset(tabela.left + 5, tabela.top + 5),
      Offset(tabela.right - 5, tabela.top + 5),
      Offset(tabela.left + 5, tabela.bottom - 5),
      Offset(tabela.right - 5, tabela.bottom - 5),
    ]) {
      canvas.drawCircle(
        vida,
        1.2,
        Paint()..color = const Color(0xFFFFB06A),
      );
    }
  }

  void _metroCiz(
    Canvas canvas,
    Size size,
    double e,
    double t,
  ) {
    const donguSuresi = 12.0;
    const gecisSuresi = 5.5;
    final donguAni = t % donguSuresi;
    final rayY = size.height * 0.355;

    // Ray şehirde kalır ancak uzakta olduğu için çok ince ve siliktir.
    canvas.drawLine(
      Offset(0, rayY + 17),
      Offset(size.width, rayY + 17),
      Paint()
        ..color = const Color(0x664B352A)
        ..strokeWidth = 2.2,
    );
    canvas.drawLine(
      Offset(0, rayY + 20),
      Offset(size.width, rayY + 20),
      Paint()
        ..color = const Color(0x5530201A)
        ..strokeWidth = 1.2,
    );
    for (double x = 24; x < size.width; x += 74) {
      canvas.drawLine(
        Offset(x, rayY + 18),
        Offset(x - 4, rayY + 39),
        Paint()
          ..color = const Color(0x5546332A)
          ..strokeWidth = 2,
      );
    }

    // Döngünün geri kalanında metro tamamen şehir dışındadır.
    if (donguAni >= gecisSuresi) {
      return;
    }

    final ilerleme = donguAni / gecisSuresi;
    final toplamUzunluk =
        (size.width * 0.40).clamp(132.0, 168.0).toDouble();
    final trenX =
        -toplamUzunluk - 18 + ilerleme * (size.width + toplamUzunluk + 36);
    final giris = (ilerleme / 0.10).clamp(0.0, 1.0).toDouble();
    final cikis =
        ((1.0 - ilerleme) / 0.10).clamp(0.0, 1.0).toDouble();
    final opaklik = math.min(giris, cikis);
    final vagonGenisligi = (toplamUzunluk - 8) / 3;

    for (int i = 0; i < 3; i++) {
      final sol = trenX + i * (vagonGenisligi + 4);
      final govde = Rect.fromLTWH(
        sol,
        rayY,
        vagonGenisligi,
        18,
      );
      final vagonSekli = RRect.fromRectAndRadius(
        govde,
        Radius.circular(i == 0 || i == 2 ? 5 : 2.5),
      );

      canvas.drawRRect(
        vagonSekli,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color.fromRGBO(106, 58, 38, opaklik),
              Color.fromRGBO(31, 22, 19, opaklik),
            ],
          ).createShader(govde),
      );
      canvas.drawRRect(
        vagonSekli,
        Paint()
          ..color = vurguRengi.withOpacity(
            opaklik * (0.42 + e * 0.48),
          )
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1,
      );

      final camSayisi = i == 1 ? 4 : 3;
      final camAraligi = (vagonGenisligi - 12) / camSayisi;
      for (int cam = 0; cam < camSayisi; cam++) {
        final pencere = Rect.fromLTWH(
          sol + 6 + cam * camAraligi,
          rayY + 4,
          math.max(5.0, camAraligi - 3).toDouble(),
          7,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            pencere,
            const Radius.circular(1.5),
          ),
          Paint()
            ..color = Color.lerp(
              vurguRengi,
              Colors.white,
              0.28,
            )!
                .withOpacity(opaklik * (0.22 + e * 0.72)),
        );
      }

      canvas.drawCircle(
        Offset(sol + vagonGenisligi * 0.25, rayY + 18),
        2.1,
        Paint()..color = Color.fromRGBO(8, 8, 8, opaklik),
      );
      canvas.drawCircle(
        Offset(sol + vagonGenisligi * 0.75, rayY + 18),
        2.1,
        Paint()..color = Color.fromRGBO(8, 8, 8, opaklik),
      );
    }

    // Yalnızca öndeki vagonda küçük bir yön ışığı bulunur.
    canvas.drawCircle(
      Offset(trenX + toplamUzunluk - 2, rayY + 9),
      2.3,
      Paint()
        ..color = vurguRengi.withOpacity(
          opaklik * (0.45 + e * 0.55),
        )
        ..maskFilter = MaskFilter.blur(
          BlurStyle.normal,
          2 + e * 5,
        ),
    );
  }

  void _havaEfektiCiz(
    Canvas canvas,
    Size size,
    double t,
  ) {
    if (havaEfekti == 1) {
      final yagmur = Paint()
        ..color = const Color(0x889EDBFF)
        ..strokeWidth = 1.15
        ..strokeCap = StrokeCap.round;
      for (int i = 0; i < 46; i++) {
        final x = ((i * 79) % 101) / 101 * size.width;
        final y =
            (i * 43.0 + t * (175 + i % 5 * 12)) % (size.height + 30) - 15;
        canvas.drawLine(
          Offset(x, y),
          Offset(x - 4, y + 13),
          yagmur,
        );
      }
      return;
    } 

    if (havaEfekti == 2) {
      final kar = Paint()..color = const Color(0xCCFFF4E8);
      for (int i = 0; i < 42; i++) {
        final y =
            (i * 47.0 + t * (20 + i % 4 * 4)) % (size.height + 20) - 10;
        final temelX = ((i * 67) % 103) / 103 * size.width;
        final x = temelX + math.sin(t * 1.2 + i) * 7;
        canvas.drawCircle(
          Offset(x, y),
          1.0 + (i % 3) * 0.55,
          kar,
        );
      } 
      return;
    }

    if (havaEfekti == 3) {
      canvas.drawRect(
        Offset.zero & size,
        Paint()..color = const Color(0x2EFF6F20),
      );
      for (int i = 0; i < 8; i++) {
        final kayma = math.sin(t * 0.17 + i * 1.4) * 32;
        final sisAlani = Rect.fromCenter( 
          center: Offset(
            size.width * (0.04 + i * 0.145) + kayma,
            size.height * (0.19 + i * 0.10),
          ),
          width: size.width * 0.80,
          height: 72 + i * 9,
        ); 
        canvas.drawOval(
          sisAlani,
          Paint()
            ..shader = const RadialGradient(
              colors: [
                Color(0xA6FF9C55),
                Color(0x68FF7628),
                Color(0x00FF5A16),
              ],
              stops: [0, 0.60, 1],
            ).createShader(sisAlani),
        );
      }
      return; 
    }  

    if (havaEfekti == 4) {
      for (int i = 0; i < 4; i++) {
        final dongu = (t * 0.16 + i * 0.27) % 1.0;
        if (dongu > 0.42) {
          continue;
        }
        final ilerleme = dongu / 0.42;
        final x = size.width * (1.12 - ilerleme * 1.18);
        final y = size.height * (0.10 + i * 0.075 + ilerleme * 0.16);
        final saydamlik =
            math.sin(ilerleme * math.pi).clamp(0.0, 1.0).toDouble();
        final kuyruk = Paint()
          ..color = Color.fromRGBO(255, 153, 62, saydamlik * 0.80)
          ..strokeWidth = 2
          ..strokeCap = StrokeCap.round;
        canvas.drawLine(
          Offset(x, y),
          Offset(x + 34, y - 15),
          kuyruk,
        );
        canvas.drawCircle(
          Offset(x, y),
          2.2,
          Paint()
            ..color = Color.fromRGBO(
              255,
              231,
              196,
              saydamlik,
            ),
        );
      }
    }
  }

  void _yuksektenSehirCiz(
    Canvas canvas,
    Size size,
    double e,
    double t,
  ) {
    final ufukY = size.height * 0.34;
    final altY = size.height;
    final merkezX = size.width * 0.50;
    final derinlikYuksekligi = altY - ufukY;
    const yolUfukOrani = 0.040;
    const yolAltOrani = 0.235;

    final zemin = Rect.fromLTWH(
      0,
      ufukY,
      size.width,
      derinlikYuksekligi,
    );
    canvas.drawRect(
      zemin,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xFF241008),
            Color(0xFF120B09),
            Color(0xFF050505),
          ],
        ).createShader(zemin),
    );

    final ufukIsigi = Paint()
      ..shader = RadialGradient(
        colors: [
          vurguRengi.withOpacity(0.30 + e * 0.30),
          Colors.transparent,
        ],
      ).createShader(
        Rect.fromCircle(
          center: Offset(merkezX, ufukY),
          radius: size.width * 0.58,
        ),
      );
    canvas.drawRect(
      Rect.fromLTWH(0, ufukY - 100, size.width, 220),
      ufukIsigi,
    );

    final anaYol = Path()
      ..moveTo(merkezX - size.width * yolUfukOrani, ufukY)
      ..lineTo(merkezX + size.width * yolUfukOrani, ufukY)
      ..lineTo(merkezX + size.width * yolAltOrani, altY)
      ..lineTo(merkezX - size.width * yolAltOrani, altY)
      ..close();
    canvas.drawPath(
      anaYol,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xFF171310),
            Color(0xFF090909),
          ],
        ).createShader(zemin),
    );

    final yolKenari = Paint()
      ..color = vurguRengi.withOpacity(0.22 + e * 0.25)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    canvas.drawLine(
      Offset(merkezX - size.width * yolUfukOrani, ufukY),
      Offset(merkezX - size.width * yolAltOrani, altY),
      yolKenari,
    );
    canvas.drawLine(
      Offset(merkezX + size.width * yolUfukOrani, ufukY),
      Offset(merkezX + size.width * yolAltOrani, altY),
      yolKenari,
    );

    for (int cizgi = -1; cizgi <= 1; cizgi++) {
      final baslangicX = merkezX + cizgi * size.width * 0.018;
      final bitisX = merkezX + cizgi * size.width * 0.115;
      final serit = Paint()
        ..color = Color.lerp(
          vurguRengi,
          Colors.white,
          0.45, 
        )!
            .withOpacity(0.33)
        ..strokeWidth = 1.2;
      for (int parca = 0; parca < 8; parca++) {
        final p1 = parca / 8;
        final p2 = math.min(1.0, p1 + 0.055 + p1 * 0.035);
        final y1 = ufukY +
            math.pow(p1, 1.55).toDouble() * derinlikYuksekligi;
        final y2 = ufukY +
            math.pow(p2, 1.55).toDouble() * derinlikYuksekligi;
        canvas.drawLine(
          Offset(
            baslangicX + (bitisX - baslangicX) * p1,
            y1,
          ),
          Offset(
            baslangicX + (bitisX - baslangicX) * p2,
            y2,
          ),
          serit,
        );
      }
    }

    // Mevcut binaların arkasındaki uzak şehir silüeti.
    // Bu katman önce çizildiği için öndeki bina konumlarını hiç değiştirmez.
    for (int i = 0; i < 20; i++) {
      final oran = i / 19;
      final x = -12.0 + oran * (size.width + 24);
      final yolBoslugu =
          (x - merkezX).abs() < size.width * yolUfukOrani * 1.45;
      if (yolBoslugu) {
        continue;
      }
      final tohum = i * 37 + 11;
      final genislik = 13.0 + (tohum % 9);
      final yukseklik = 27.0 + (tohum % 38);
      final tabanY = ufukY + 9 + (i % 3) * 3;
      final bina = Rect.fromLTWH(
        x - genislik / 2,
        tabanY - yukseklik,
        genislik,
        yukseklik,
      );
      canvas.drawRect(
        bina,
        Paint()..color = const Color(0xFF190D09),
      );
      canvas.drawRect(
        Rect.fromLTWH(
          bina.left + genislik * 0.38,
          bina.top - 4,
          genislik * 0.24,
          4,
        ),
        Paint()..color = const Color(0xFF29140C),
      );
      for (double py = bina.top + 7; py < bina.bottom - 3; py += 8) {
        for (int sutun = 0; sutun < 2; sutun++) {
          final acik = (tohum + py.floor() + sutun * 5) % 4 != 0;
          canvas.drawRect(
            Rect.fromLTWH(
              bina.left + 3 + sutun * (genislik * 0.48),
              py,
              2.2,
              2.8,
            ),
            Paint()
              ..color = acik
                  ? vurguRengi.withOpacity(0.35 + e * 0.30)
                  : const Color(0xFF0D0908),
          );
        }
      }
    }

    // Metro uzak silüetin önünde, ana binaların arkasında hareket eder.
    // Böylece şehir dolmaz; binalar treni doğal olarak kısmen örter.
    _metroCiz(
      canvas,
      size,
      e,
      t,
    );

    for (int sira = 0; sira < 6; sira++) {
      final derinlik = (sira + 1) / 6;
      final perspektif =
          math.pow(derinlik, 1.45).toDouble();
      final tabanY =
          ufukY + perspektif * derinlikYuksekligi * 0.88;
      final olcek = 0.36 + derinlik * 1.08;
      final yolYarisi = size.width *
          (yolUfukOrani +
              (yolAltOrani - yolUfukOrani) * perspektif);

      for (int taraf = -1; taraf <= 1; taraf += 2) {
        for (int blok = 0; blok < 3; blok++) {
          final tohum = sira * 31 + blok * 17 + (taraf + 1) * 7;
          final genislik =
              (22.0 + (tohum % 13)) * olcek;
          final temelYukseklik =
              (38.0 + (tohum % 43)) * olcek;
          final dalga =
              0.5 + 0.5 * math.sin(t * 3.0 + tohum * 0.21);
          final hareket = bosSehirModu
              ? (0.5 +
                        0.5 *
                            math.sin(
                              t * 0.72 + tohum * 0.19,
                            )) *
                    8 *
                    olcek
              : e * dalga * 15 * olcek;
          final yukseklik = temelYukseklik + hareket;
          final sokakBoslugu = (12 + blok * 34) * olcek;
          final merkez = merkezX +
              taraf * (yolYarisi + sokakBoslugu + genislik / 2);
          final sol = merkez - genislik / 2;
          final ust = tabanY - yukseklik;
          final yanPay = 7.0 * olcek;
          final catiPay = 5.0 * olcek;
    
          final onYuz = Rect.fromLTWH(
            sol,
            ust,
            genislik,
            yukseklik,
          );
          canvas.drawRect(
            onYuz,
            Paint()
              ..shader = LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color.lerp(
                    const Color(0xFF5A2712),
                    const Color(0xFFA34412),
                    e * 0.45,
                  )!,
                  const Color(0xFF100B09),
                ],
              ).createShader(onYuz),
          );

          final yanYuz = Path()
            ..moveTo(sol + genislik, ust)
            ..lineTo(sol + genislik + yanPay, ust - catiPay)
            ..lineTo(sol + genislik + yanPay, tabanY - catiPay)
            ..lineTo(sol + genislik, tabanY)
            ..close();
          canvas.drawPath(
            yanYuz,
            Paint()..color = const Color(0xFF26100A),
          );

          final cati = Path()
            ..moveTo(sol, ust)
            ..lineTo(sol + yanPay, ust - catiPay)
            ..lineTo(sol + genislik + yanPay, ust - catiPay)
            ..lineTo(sol + genislik, ust)
            ..close();
          canvas.drawPath(
            cati,
            Paint()
              ..color = Color.fromRGBO(
                255,
                104,
                20,
                0.20 + e * 0.30,
              ), 
          );
          
          final pencere = Paint();
          final pencereW =
              math.max(1.6, genislik * 0.15).toDouble();
          final pencereH =
              math.max(2.0, 3.5 * olcek).toDouble();
          final katSayisi =
              math.max(2, (yukseklik / (12 * olcek)).floor());
          for (int kat = 1; kat < katSayisi; kat++) {
            final py = tabanY - kat * 11 * olcek;
            if (py < ust + 5) {
              continue;
            }
            for (int sutun = 0; sutun < 2; sutun++) {
              final acik =
                  ((tohum + kat * 5 + sutun * 3 + (t * 2).floor()) %
                          5) !=
                      0;
              pencere.color = acik
                  ? Color.lerp(
                      vurguRengi,
                      Colors.white,
                      0.30,
                    )!
                      .withOpacity(0.36 + e * 0.52)
                  : const Color(0xFF1A100D);
              final px =
                  sol + genislik * (sutun == 0 ? 0.28 : 0.67);
              canvas.drawRRect(
                RRect.fromRectAndRadius(
                  Rect.fromLTWH(px, py, pencereW, pencereH),
                  const Radius.circular(1),
                ),
                pencere,
              );
            }
          }

        }
      } 
    }

    _billboardCiz(
      canvas,
      size,
      sarkiAdi,
      sanatciAdi, 
      parlamaRitmi.clamp(0.0, 1.0).toDouble(),
    );

    for (int detay = 1; detay <= 7; detay++) {
      final p = detay / 8;
      final perspektif = math.pow(p, 1.45).toDouble();
      final y = ufukY + perspektif * derinlikYuksekligi;
      final yolYarisi = size.width *
          (yolUfukOrani +
              (yolAltOrani - yolUfukOrani) * perspektif);
      final olcek = 0.25 + perspektif * 0.95;

      final yanSokak = Paint()
        ..color = vurguRengi.withOpacity(
          0.08 + perspektif * 0.12,
        )
        ..strokeWidth = math.max(1.0, 4 * olcek).toDouble();
      canvas.drawLine(
        Offset(0, y),
        Offset(merkezX - yolYarisi, y),
        yanSokak,
      );
      canvas.drawLine(
        Offset(merkezX + yolYarisi, y),
        Offset(size.width, y),
        yanSokak,
      );

      for (int taraf = -1; taraf <= 1; taraf += 2) {
        final lambaX =
            merkezX + taraf * (yolYarisi + 8 * olcek);
        final direkBoyu = 22 * olcek;
        final direk = Paint()
          ..color = const Color(0xFF5E4638)
          ..strokeWidth = math.max(1.0, 2.1 * olcek).toDouble();
        canvas.drawLine(
          Offset(lambaX, y),
          Offset(lambaX, y - direkBoyu),
          direk,
        );
        canvas.drawCircle(
          Offset(lambaX, y - direkBoyu),
          3.0 * olcek,
          Paint()
            ..color = Color.fromRGBO(
              255,
              164,
              69,
              0.48 + e * 0.48,
            ),
        );

        final agacX =
            merkezX + taraf * (yolYarisi + 25 * olcek);
        canvas.drawLine(
          Offset(agacX, y),
          Offset(agacX, y - 12 * olcek),
          Paint()
            ..color = const Color(0xFF56351F)
            ..strokeWidth = math.max(1.0, 2 * olcek).toDouble(),
        );
        canvas.drawCircle(
          Offset(agacX, y - 16 * olcek),
          7 * olcek,
          Paint()
            ..color = Color.lerp(
              const Color(0xFF18301D),
              const Color(0xFF80511B),
              e * 0.32,
            )!,
        );
      }
    }

    const aracRenkleri = [
      Color(0xFFFF3434),
      Color(0xFF3297FF),
      Color(0xFFFFD43B),
      Color(0xFFB95CFF),
      Color(0xFFFF7A18),
    ];
    const seritKonumlari = [-0.72, -0.36, 0.0, 0.36, 0.72];

    for (int i = 0; i < aracRenkleri.length; i++) {
      // Şarkı çalarken birikimli faz kullanılır. Mod değişince konum
      // korunur; yalnızca bundan sonraki ilerleme hızı değişir.
      final hamDongu = i * 0.23 +
          (bosSehirModu
              ? t * (0.020 + i * 0.002)
              : aracYolFazi * (1.0 + i * 0.10));
      final tur = (hamDongu / 1.18).floor();
      final dongu = hamDongu % 1.18;
      if (dongu > 1.0) {
        continue;
        
      }
      final girisSaydamligi =
          (dongu / 0.10).clamp(0.0, 1.0).toDouble();
      final cikisSaydamligi =
          ((1.0 - dongu) / 0.24).clamp(0.0, 1.0).toDouble();
      final aracSaydamligi =
          math.min(girisSaydamligi, cikisSaydamligi).toDouble();
      final p = 0.92 - dongu * 0.80;
      final perspektif = math.pow(p, 1.55).toDouble();
      final y = ufukY + perspektif * derinlikYuksekligi;
      final yolYarisi = size.width *
          (yolUfukOrani +
              (yolAltOrani - yolUfukOrani) * perspektif);
      final tarafDegisimi = tur.isEven ? 1.0 : -1.0;
      final x = merkezX +
          seritKonumlari[i] * tarafDegisimi * yolYarisi * 0.72;
      final olcek = 0.30 + perspektif * 0.90;
      final renk = aracRenkleri[i];

      // Aracın tamamı parlamaz; ritim yalnızca öndeki far huzmelerini
      // güçlendirip zayıflatır.
      final farVurusu = calisiyorMu
          ? math.pow(e, 0.72).toDouble()
          : 0.10;
      final farUzunlugu = (34 + farVurusu * 32) * olcek;
      final farSaydamligi =
          ((0.05 + farVurusu * 0.78) * aracSaydamligi)
              .clamp(0.0, 0.83)
              .toDouble();
      for (final farTarafi in [-1.0, 1.0]) {
        final farX = x + farTarafi * 3.7 * olcek;
        final farHuzmesi = Path()
          ..moveTo(farX - 1.1 * olcek, y - 12 * olcek)
          ..lineTo(farX + 1.1 * olcek, y - 12 * olcek)
          ..lineTo(
            farX + 11.5 * olcek,
            y - 12 * olcek - farUzunlugu,
          )
          ..lineTo(
            farX - 11.5 * olcek,
            y - 12 * olcek - farUzunlugu,
          )
          ..close();
        canvas.drawPath(
          farHuzmesi,
          Paint()
            ..shader = LinearGradient(
              begin: Alignment.bottomCenter,
              end: Alignment.topCenter,
              colors: [
                renk.withOpacity(farSaydamligi),  
                renk.withOpacity(0),
              ],
            ).createShader(farHuzmesi.getBounds()),
        );
      }
      // Araç yolun kaçış noktasına dönüktür; artık yana bakmaz.
      final govde = Path()
        ..moveTo(x - 5.8 * olcek, y - 14 * olcek)
        ..lineTo(x + 5.8 * olcek, y - 14 * olcek)
        ..lineTo(x + 8.0 * olcek, y + 13 * olcek)
        ..quadraticBezierTo(
          x,
          y + 16 * olcek,
          x - 8.0 * olcek,
          y + 13 * olcek,
        )
        ..close();
      canvas.drawPath(
        govde,
        Paint()..color = renk.withOpacity(aracSaydamligi),
      );

      final tavan = RRect.fromRectAndRadius(
        Rect.fromLTRB(
          x - 4.8 * olcek,
          y - 8.5 * olcek,
          x + 4.8 * olcek,
          y + 4.5 * olcek,
        ),
        Radius.circular(3 * olcek),
      );
      canvas.drawRRect(
        tavan,
        Paint()
          ..color = Color.lerp(renk, Colors.black, 0.20)!
              .withOpacity(aracSaydamligi),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTRB(
            x - 3.8 * olcek,
            y - 7.2 * olcek,
            x + 3.8 * olcek,
            y - 1.0 * olcek, 
          ),
          Radius.circular(1.5 * olcek),
        ),
        Paint()
          ..color = const Color(0xFF9DDCFF)
              .withOpacity(0.80 * aracSaydamligi),
      );
      final tekerBoyasi = Paint()
        ..color = const Color(0xFF111111).withOpacity(aracSaydamligi);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(x - 7.4 * olcek, y + 7 * olcek),
            width: 2.8 * olcek,
            height: 7 * olcek,
          ),
          Radius.circular(1.2 * olcek),
        ),
        tekerBoyasi,  
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(x + 7.4 * olcek, y + 7 * olcek),
            width: 2.8 * olcek,
            height: 7 * olcek,
          ),
          Radius.circular(1.2 * olcek),
        ),
        tekerBoyasi,
      );
      canvas.drawCircle(
        Offset(x - 3.7 * olcek, y - 11.5 * olcek),
        (1.15 + farVurusu * 1.15) * olcek,
        Paint()
          ..color = renk.withOpacity(
            ((0.25 + farVurusu * 0.75) * aracSaydamligi)
                .clamp(0.0, 1.0)
                .toDouble(),
          ),
      );
      canvas.drawCircle(
        Offset(x + 3.7 * olcek, y - 11.5 * olcek),
        (1.15 + farVurusu * 1.15) * olcek,
        Paint()
          ..color = renk.withOpacity(
            ((0.25 + farVurusu * 0.75) * aracSaydamligi)
                .clamp(0.0, 1.0)
                .toDouble(),
          ),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTRB(
            x - 4.8 * olcek,
            y + 10.5 * olcek,
            x + 4.8 * olcek,
            y + 12.5 * olcek,
          ),
          Radius.circular(1 * olcek), 
        ),
        Paint()
          ..color = const Color(0xFFFF3B2F)
              .withOpacity(0.67 * aracSaydamligi),
      );
    }

    final kopruP = 0.56;
    final kopruPerspektif = math.pow(kopruP, 1.55).toDouble();
    final kopruY =
        ufukY + kopruPerspektif * derinlikYuksekligi;
    final kopruYolYarisi = size.width *
        (yolUfukOrani +
            (yolAltOrani - yolUfukOrani) * kopruPerspektif);
    final kopruSol = merkezX - kopruYolYarisi - 34;
    final kopruSag = merkezX + kopruYolYarisi + 34;

    final kopruTepeY = kopruY - 58.0;
    double kopruUstuY(double x) {
      final oran =
          ((x - kopruSol) / (kopruSag - kopruSol))
              .clamp(0.0, 1.0)
              .toDouble();
      return kopruY - 5 - math.sin(oran * math.pi) * 4;
    }

    double kopruKemerY(double x) {
      final oran =
          ((x - kopruSol) / (kopruSag - kopruSol))
              .clamp(0.0, 1.0)
              .toDouble();
      return kopruY -
          math.sin(oran * math.pi) * (kopruY - kopruTepeY);
    }

    // Referanstaki gibi: altta tabliye, üstte ayrı kemer ve arada askılar.
    // Araları tamamen boş bırakıldığı için yol ve binalar görünür.
    final tabliyeYolu = Path();
    final kemerYolu = Path();
    for (double x = kopruSol; x <= kopruSag; x += 3) {
      if (x == kopruSol) {
        tabliyeYolu.moveTo(x, kopruUstuY(x));
        kemerYolu.moveTo(x, kopruKemerY(x));
      } else {
        tabliyeYolu.lineTo(x, kopruUstuY(x));
        kemerYolu.lineTo(x, kopruKemerY(x));
      }
    }
    final kopruAnaBoyasi = Paint()
      ..color = const Color(0xFF7A3518)
      ..strokeWidth = 4.2
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    final kopruVurguBoyasi = Paint()
      ..color = const Color(0xFFFF7A2A)
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;
    canvas.drawPath(kemerYolu, kopruAnaBoyasi);
    canvas.drawPath(kemerYolu, kopruVurguBoyasi);
    canvas.drawPath(tabliyeYolu, kopruAnaBoyasi);
    canvas.drawPath(tabliyeYolu, kopruVurguBoyasi);

    final korkuluk = Paint()
      ..color = const Color(0xFFFF9140)
      ..strokeWidth = 1.2;
    final ustKorkuluk = Path();
    for (double x = kopruSol; x <= kopruSag; x += 4) {
      final y = kopruUstuY(x) - 7;
      if (x == kopruSol) {
        ustKorkuluk.moveTo(x, y);
      } else {
        ustKorkuluk.lineTo(x, y);
      }
    }
    canvas.drawPath(ustKorkuluk, korkuluk);
    for (double x = kopruSol; x <= kopruSag; x += 13) {
      final tabliyeY = kopruUstuY(x);
      final kemerY = kopruKemerY(x);
      canvas.drawLine(
        Offset(x, kemerY + 2),
        Offset(x, tabliyeY - 7),
        korkuluk,
      );
      canvas.drawLine(
        Offset(x, tabliyeY - 7),
        Offset(x, tabliyeY - 1),
        korkuluk,
      );
    }

    final destek = Paint()
      ..color = const Color(0xFF492314)
      ..strokeWidth = 3;
    canvas.drawLine(
      Offset(kopruSol + 2, kopruY - 2),
      Offset(kopruSol - 9, kopruY + 35),
      destek,
    );
    canvas.drawLine(
      Offset(kopruSol + 2, kopruY - 2),
      Offset(kopruSol + 13, kopruY + 35),
      destek,
    );
    canvas.drawLine(
      Offset(kopruSag - 2, kopruY - 2),
      Offset(kopruSag - 13, kopruY + 35),
      destek,
    );
    canvas.drawLine(
      Offset(kopruSag - 2, kopruY - 2),
      Offset(kopruSag + 9, kopruY + 35),
      destek,
    );

    const insanRenkleri = [
      Color(0xFFFFC06A),
      Color(0xFF66AEFF),
      Color(0xFFFF6262),
      Color(0xFFC477FF),
      Color(0xFFFFD83D),
    ];
    const ziplamaHizlari = [0.95, 1.28, 0.82, 1.42, 1.08];
    const ziplamaBaslangiclari = [0.08, 0.61, 0.27, 0.83, 0.42];
    for (int i = 0; i < insanRenkleri.length; i++) {
      final x = kopruSol +
          (kopruSag - kopruSol) * (i + 1) /
              (insanRenkleri.length + 1);
      // Her insan farklı hızda ve farklı zamanda zıplar. Kısa temas anı
      // korunur ama hareketin donmuş görünmesine neden olacak bekleme yapılmaz.
      final hamDongu =
          t * ziplamaHizlari[i] + ziplamaBaslangiclari[i];
      final donguNumarasi = hamDongu.floor();
      final ziplamaDongusu = hamDongu % 1.0;
      final karisikDeger = (math.sin(
                    (donguNumarasi + 1) * (i + 3) * 12.9898,
                  ) *
                  43758.5453)
              .abs() %
          1.0;
      final yerdeBekleme = 0.02 + karisikDeger * 0.05;
      final ziplamaAsamasi =
          ((ziplamaDongusu - yerdeBekleme) /
                  (1.0 - yerdeBekleme))
              .clamp(0.0, 1.0)
              .toDouble();
      // Üçgen hareket sayesinde çıkış ve iniş hızı döngü boyunca sabittir.
      // Yükseklik ritim değişse bile havadayken yeniden hesaplanmaz.
      final ritim = calisiyorMu
          ? (1.0 - (ziplamaAsamasi * 2 - 1).abs())
              .clamp(0.0, 1.0)
              .toDouble()
          : 0.0;
      final ziplamaYuksekligi =
          14.0 + karisikDeger * 14.0 + (i % 2) * 2.0;
      final zipla = ritim * ziplamaYuksekligi;
      final ayakY = kopruUstuY(x) - 5 - zipla;
      final renk = Color.lerp(
        insanRenkleri[i],
        Colors.white,
        e * 0.25,
      )!;
      final insan = Paint()
        ..color = renk
        ..strokeWidth = 1.8
        ..strokeCap = StrokeCap.round;

      canvas.drawCircle(
        Offset(x, ayakY - 12),
        2.7,
        insan,
      );
      canvas.drawLine(
        Offset(x, ayakY - 9),
        Offset(x, ayakY - 3),
        insan,
      );
      canvas.drawLine(
        Offset(x, ayakY - 7),
        Offset(x - 4, ayakY - 10 - ritim * 2),
        insan,
      );
      canvas.drawLine(
        Offset(x, ayakY - 7),
        Offset(x + 4, ayakY - 10 - ritim * 2),
        insan,
      );
      canvas.drawLine(
        Offset(x, ayakY - 3),
        Offset(x - 3, ayakY),
        insan,
      );
      canvas.drawLine(
        Offset(x, ayakY - 3),
        Offset(x + 3, ayakY),
        insan,
      );

      if (!bosSehirModu) {
        // Kalp insanın o anki konumunun üzerinden çıkar. Başla arasında
        // boşluk vardır; kişi havadaysa kalp de daha yüksekten başlar.
        final kalpDongusu = (t * 0.22 + i * 0.19) % 1.0;
        final kalpBaslangicY = ayakY - 23;
        final kalpX =
            x + math.sin(kalpDongusu * math.pi * 2 + i) * 3.5;
        final kalpY = kalpBaslangicY - kalpDongusu * 32;
        final kalpSaydamlik =
            math.sin(kalpDongusu * math.pi)
                .clamp(0.0, 1.0)
                .toDouble();
        final kalpBoyutu = 2.2 + kalpDongusu * 1.1;
        final kalp = Path()
          ..moveTo(kalpX, kalpY + kalpBoyutu)
          ..cubicTo(
            kalpX - kalpBoyutu * 1.8,
            kalpY,
            kalpX - kalpBoyutu,
            kalpY - kalpBoyutu * 1.5,
            kalpX,
            kalpY - kalpBoyutu * 0.35,
          )
          ..cubicTo(
            kalpX + kalpBoyutu,
            kalpY - kalpBoyutu * 1.5,
            kalpX + kalpBoyutu * 1.8,
            kalpY,
            kalpX,
            kalpY + kalpBoyutu,
          )
          ..close();
        canvas.drawPath(
          kalp,
          Paint()
            ..color = insanRenkleri[i].withOpacity(kalpSaydamlik),
        );
      }
    }

    final onPlanGolgesi = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Colors.transparent,
          Color(0xA8000000),
        ],
      ).createShader(
        Rect.fromLTWH(
          0,
          size.height * 0.72,
          size.width,
          size.height * 0.28,
        ),
      );
    canvas.drawRect(
      Rect.fromLTWH(
        0,
        size.height * 0.72,
        size.width,
        size.height * 0.28,
      ),
      onPlanGolgesi,
    );
  }

  @override
  bool shouldRepaint(covariant _RitimSehriPainter eski) {
    return eski.enerji != enerji ||
        eski.zamanMs != zamanMs ||
        eski.calisiyorMu != calisiyorMu ||
        eski.bassModu != bassModu ||
        eski.bosSehirModu != bosSehirModu ||
        eski.aracYolFazi != aracYolFazi ||
        eski.havaEfekti != havaEfekti ||
        eski.sarkiAdi != sarkiAdi ||
        eski.sanatciAdi != sanatciAdi ||
        eski.vurguRengi != vurguRengi ||
        eski.parlamaRitmi != parlamaRitmi;
  }
}
