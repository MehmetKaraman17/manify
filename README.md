# Manify

Flutter ile geliştirdiğim müzik çalar uygulaması. Demo parçaların yanında telefondaki müzikleri tarayıp çalabiliyor, arka planda oynatma desteği veriyor ve aynı ağdaki TV/tarayıcıya görsel efektli ekran yansıtabiliyor.

## Özellikler

- Arka planda müzik çalma ve bildirim kontrolleri
- Cihazdaki müzikleri listeleme ve özel kapak görseli seçme
- Ses tepkili görsel modlar ve TV ekranı (`http://<TELEFON_IP>:8080`)
- Google Cast desteği
- Spotify Türkiye ve Global Günlük Top 50 listeleri için Node.js backend servisi

## Kurulum

Flutter tarafını çalıştırmak için:

```bash
flutter pub get
flutter run
```

Backend servisini çalıştırmak için:

```bash
cd backend
npm install
npm start
```

Sunucu varsayılan olarak `http://localhost:3000/api/charts` adresinde çalışır.