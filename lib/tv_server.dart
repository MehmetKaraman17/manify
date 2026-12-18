import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
 
import 'package:flutter/services.dart';

import 'tv_page.dart';

class TvServer {
  HttpServer? _server;
  static const int port = 8080;

  String? _kapakYolu;
  Uint8List? _kapakBaytlari;
  int? _kapakBaytKimligi;
  String? _sesYolu;
  int _kapakVersiyonu = 0;
  int _sesVersiyonu = 0;

  Map<String, dynamic> _durum = <String, dynamic>{
    'bassModu': true,
    'mod': 'Otomatik',
    'sarki': 'Şarkı seçilmedi',
    'sanatci': '',
    'calisiyorMu': false,
    'enerji': 0.0,
    'kapakVersiyonu': 0,
    'sesVersiyonu': 0,
    'pozisyonMs': 0,
    'sureMs': 0,
    'tvSesiAcik': false,
    'tvSesSeviyesi': 1.0,
  };

  /// Eski çağrılar bozulmasın diye sesle ilgili alanlar isteğe bağlıdır.
  void guncelle({
    required bool bassModu,
    required String mod,
    required String sarki,
    required String sanatci,
    required bool calisiyorMu,
    required double enerji,
    required String? kapakYolu,
    Uint8List? kapakBaytlari,
    String? sesYolu,
    int pozisyonMs = 0,
    int sureMs = 0,
    bool tvSesiAcik = false,
    double tvSesSeviyesi = 1.0,
  }) {
    final String? yeniKapak = _temizYol(kapakYolu);
    final int? yeniKapakBaytKimligi =
        kapakBaytlari == null ? null : identityHashCode(kapakBaytlari);
    final String? yeniSes = _temizYol(sesYolu);

    if (_kapakYolu != yeniKapak ||
        _kapakBaytKimligi != yeniKapakBaytKimligi) {
      _kapakYolu = yeniKapak;
      _kapakBaytlari = kapakBaytlari;
      _kapakBaytKimligi = yeniKapakBaytKimligi;
      _kapakVersiyonu++;
    }

    if (_sesYolu != yeniSes) {
      _sesYolu = yeniSes;
      _sesVersiyonu++;
    }

    _durum = <String, dynamic>{
      'bassModu': bassModu,
      'mod': mod,
      'sarki': sarki,
      'sanatci': sanatci,
      'calisiyorMu': calisiyorMu,
      'enerji': enerji.clamp(0.0, 1.0),
      'kapakVersiyonu': _kapakVersiyonu,
      'sesVersiyonu': _sesVersiyonu,
      'pozisyonMs': pozisyonMs < 0 ? 0 : pozisyonMs,
      'sureMs': sureMs < 0 ? 0 : sureMs,
      'tvSesiAcik': tvSesiAcik,
      'tvSesSeviyesi': tvSesSeviyesi.clamp(0.0, 1.0),
    };
  }

  String? _temizYol(String? yol) {
    if (yol == null || yol.trim().isEmpty) return null;
    return yol.trim();
  }

  Future<String> baslat() async {
    if (_server != null) return adresiGetir();

  _server = await HttpServer.bind(  
  InternetAddress.anyIPv4,
  8080,
  shared: true,
);
  
    _server!.listen(
      _istegiYonet,
      onError: (Object hata, StackTrace stackTrace) {
        print('MANIFY TV SUNUCU HATASI: $hata');
      },
    );

    final String adres = await adresiGetir();
    print('MANIFY TV: $adres');
    return adres;
  }

  Future<void> durdur() async {
    await _server?.close(force: true);
    _server = null;
  }
   
  Future<String> adresiGetir() async {
    final List<NetworkInterface> arayuzler =
        await NetworkInterface.list(
      type: InternetAddressType.IPv4,
      includeLoopback: false,
    );
    
    String? ilkAdres;

    for (final NetworkInterface arayuz in arayuzler) {
      for (final InternetAddress adres in arayuz.addresses) {
        final String ip = adres.address;
        ilkAdres ??= ip;

        if (ip.startsWith('192.168.') ||
            ip.startsWith('10.') ||
            ip.startsWith('172.')) {
          return 'http://$ip:$port';
        }
      } 
    }

    return 'http://${ilkAdres ?? 'IP_BULUNAMADI'}:$port';
  }

  Future<void> _istegiYonet(HttpRequest istek) async {
    final HttpResponse cevap = istek.response;

    cevap.headers.set(
      'Cache-Control',
      'no-store, no-cache, must-revalidate',
      
    
    );
    cevap.headers.set('Pragma', 'no-cache');
    cevap.headers.set('Access-Control-Allow-Origin', '*');
    cevap.headers.set('Accept-Ranges', 'bytes');

    try {
      switch (istek.uri.path) {
        case '/':
        case '/index.html':
          cevap.headers.contentType = ContentType.html;
          cevap.write(tvPageHtml);
          break;

        case '/durum':
          cevap.headers.contentType = ContentType.json;
          cevap.write(jsonEncode(_durum));
          break;

        case '/kapak':
          await _dosyayiGonder(
            istek: istek,
            cevap: cevap,
            yol: _kapakYolu,
            dogrudanBaytlar: _kapakBaytlari,
            resimMi: true,
          );
          break;

        case '/ses':
          await _dosyayiGonder(
            istek: istek,
            cevap: cevap,
            yol: _sesYolu,
            resimMi: false,
          );
          break;

        default:
          cevap.statusCode = HttpStatus.notFound;
          cevap.write('Bulunamadı');
      }
    } catch (hata, stackTrace) {
      print('TV İSTEK HATASI: $hata');
      print(stackTrace);

      // headersSent kullanmıyoruz; bazı Dart sürümlerinde bulunmuyor.
      try {
        cevap.statusCode = HttpStatus.internalServerError;
        cevap.write('Sunucu hatası');
      } catch (_) {
        // Cevap başladıysa yalnızca finally içinde kapatılır.
      }
    } finally {
      await cevap.close();
    }
  }

  Future<void> _dosyayiGonder({
    required HttpRequest istek,
    required HttpResponse cevap,
    required String? yol,
    Uint8List? dogrudanBaytlar,
    required bool resimMi,
  }) async {
    if (yol == null && dogrudanBaytlar == null) {
      cevap.statusCode = HttpStatus.notFound;
      return;
    }

    final Uint8List? baytlar =
        dogrudanBaytlar ?? (yol == null ? null : await _baytlariOku(yol));

    if (baytlar == null || baytlar.isEmpty) {
      cevap.statusCode = HttpStatus.notFound;
      return;
    }
 
    cevap.headers.contentType = resimMi
        ? _resimTuru(yol ?? '', baytlar)
        : _sesTuru(yol ?? '');

    final String? rangeBasligi   =
        istek.headers.value(HttpHeaders.rangeHeader);

    if (rangeBasligi == null || !rangeBasligi.startsWith('bytes=')) {
      cevap.contentLength = baytlar.length; 
   
      if (istek.method != 'HEAD') cevap.add(baytlar);
      return;  

    
    }
     
    final RegExpMatch? eslesme =
        RegExp(r'bytes=(\d*)-(\d*)').firstMatch(rangeBasligi);

    if (eslesme == null) {
      cevap.statusCode = HttpStatus.requestedRangeNotSatisfiable;
      return;
    } 
   
    final int toplam = baytlar.length;
    int baslangic = int.tryParse(eslesme.group(1) ?? '') ?? 0;
    int bitis = int.tryParse(eslesme.group(2) ?? '') ?? (toplam - 1);
    
    if (baslangic < 0) baslangic = 0;
    if (bitis >= toplam) bitis = toplam - 1;

    if (baslangic >= toplam || baslangic > bitis) {
      cevap.statusCode = HttpStatus.requestedRangeNotSatisfiable;
      cevap.headers.set(HttpHeaders.contentRangeHeader, 'bytes */$toplam');
      return;
    }

    final Uint8List parca =
        Uint8List.sublistView(baytlar, baslangic, bitis + 1);
  
    cevap.statusCode = HttpStatus.partialContent;
    cevap.headers.set(
      HttpHeaders.contentRangeHeader,
      'bytes $baslangic-$bitis/$toplam',
    );
    cevap.contentLength = parca.length;

    if (istek.method != 'HEAD') cevap.add(parca);
  }

  Future<Uint8List?> _baytlariOku(String yol) async {
    final File dosya = File(yol);

    if (await dosya.exists()) {
      return dosya.readAsBytes();
    }
                  
    try {
      final ByteData veri = await rootBundle.load(yol);
      return veri.buffer.asUint8List(
        veri.offsetInBytes, 
        veri.lengthInBytes,
      );
    } catch (_) {
      return null;
    }
  }
  
  ContentType _resimTuru(String yol, Uint8List baytlar) {
    final String kucuk = yol.toLowerCase();
    

    if (kucuk.endsWith('.png') ||
        (baytlar.length >= 8 &&
            baytlar[0] == 0x89 &&
            baytlar[1] == 0x50 &&
            baytlar[2] == 0x4E &&
            baytlar[3] == 0x47)) { 
      return ContentType('image', 'png');
    }
    if (kucuk.endsWith('.webp') ||
        (baytlar.length >= 12 &&
            baytlar[0] == 0x52 &&
            baytlar[1] == 0x49 &&
            baytlar[2] == 0x46 &&
            baytlar[3] == 0x46 &&
            baytlar[8] == 0x57 &&
            baytlar[9] == 0x45 &&
            baytlar[10] == 0x42 &&
            baytlar[11] == 0x50)) {
      return ContentType('image', 'webp');
    }
    if (kucuk.endsWith('.gif') ||
        (baytlar.length >= 3 &&
            baytlar[0] == 0x47 &&
            baytlar[1] == 0x49 &&
            baytlar[2] == 0x46)) {
      return ContentType('image', 'gif');
    }

    return ContentType('image', 'jpeg');
  }

  ContentType _sesTuru(String yol) {
    final String kucuk = yol.toLowerCase();

    if (kucuk.endsWith('.wav')) return ContentType('audio', 'wav');
    if (kucuk.endsWith('.ogg')) return ContentType('audio', 'ogg');
    if (kucuk.endsWith('.m4a') || kucuk.endsWith('.mp4')) {
      return ContentType('audio', 'mp4');
    }
    if (kucuk.endsWith('.aac')) return ContentType('audio', 'aac');
    if (kucuk.endsWith('.flac')) return ContentType('audio', 'flac');

    return ContentType('audio', 'mpeg');
  }
}
