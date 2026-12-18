package com.example.muzik_uygulamasi

import android.app.Activity
import android.content.ContentUris
import android.content.Intent
import android.media.MediaMetadataRetriever
import android.net.Uri
import android.provider.MediaStore
import com.ryanheise.audioservice.AudioServiceActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : AudioServiceActivity() {

    private val kanalAdi = "manify/device_music"
    private val kapakSecmeKodu = 9401
    private var bekleyenKapakSonucu: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            kanalAdi
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "getDeviceSongs" -> {
                    Thread {
                        try {
                            val sarkilar = cihazSarkilariniGetir()
                            runOnUiThread {
                                result.success(sarkilar)
                            }
                        } catch (hata: Exception) {
                            runOnUiThread {
                                result.error(
                                    "MUZIK_TARAMA_HATASI",
                                    hata.message,
                                    null
                                )
                            }
                        }
                    }.start()
                }

                "prepareDeviceSong" -> {
                    val uriMetni = call.argument<String>("uri")
                    val sarkiId = call.argument<Number>("id")?.toLong()

                    if (uriMetni == null || sarkiId == null) {
                        result.error(
                            "GECERSIZ_SARKI",
                            "Şarkı adresi veya kimliği bulunamadı.",
                            null
                        )
                        return@setMethodCallHandler
                    }

                    Thread {
                        try {
                            val hazirlanan =
                                cihazSarkisiniHazirla(uriMetni, sarkiId)
                            runOnUiThread {
                                result.success(hazirlanan)
                            }
                        } catch (hata: Exception) {
                            runOnUiThread {
                                result.error(
                                    "SARKI_HAZIRLAMA_HATASI",
                                    hata.message,
                                    null
                                )
                            }
                        }
                    }.start()
                }

                "pickArtwork" -> {
                    if (bekleyenKapakSonucu != null) {
                        result.error(
                            "KAPAK_SECIMI_SURUYOR",
                            "Başka bir kapak seçimi hâlâ açık.",
                            null
                        )
                        return@setMethodCallHandler
                    }

                    bekleyenKapakSonucu = result

                    val secici = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
                        type = "image/*"
                        addCategory(Intent.CATEGORY_OPENABLE)
                    }

                    try {
                        startActivityForResult(secici, kapakSecmeKodu)
                    } catch (hata: Exception) {
                        bekleyenKapakSonucu = null
                        result.error(
                            "KAPAK_SECICI_ACILAMADI",
                            hata.message,
                            null
                        )
                    }
                }

                else -> result.notImplemented()
            }
        }
    }

    @Deprecated("Deprecated in Android")
    override fun onActivityResult(
        requestCode: Int,
        resultCode: Int,
        data: Intent?
    ) {
        super.onActivityResult(requestCode, resultCode, data)

        if (requestCode != kapakSecmeKodu) {
            return
        }

        val flutterSonucu = bekleyenKapakSonucu ?: return
        bekleyenKapakSonucu = null
        val secilenAdres = data?.data

        if (resultCode != Activity.RESULT_OK || secilenAdres == null) {
            flutterSonucu.success(null)
            return
        }

        Thread {
            try {
                val kapakBaytlari =
                    contentResolver.openInputStream(secilenAdres)?.use {
                        it.readBytes()
                    } ?: throw IllegalStateException(
                        "Seçilen kapak dosyası okunamadı."
                    )

                runOnUiThread {
                    flutterSonucu.success(kapakBaytlari)
                }
            } catch (hata: Exception) {
                runOnUiThread {
                    flutterSonucu.error(
                        "KAPAK_OKUMA_HATASI",
                        hata.message,
                        null
                    )
                }
            }
        }.start()
    }

    private fun cihazSarkilariniGetir(): List<Map<String, Any?>> {
        val sarkilar = mutableListOf<Map<String, Any?>>()
        val muzikAdresi = MediaStore.Audio.Media.EXTERNAL_CONTENT_URI

        val sutunlar = arrayOf(
            MediaStore.Audio.Media._ID,
            MediaStore.Audio.Media.TITLE,
            MediaStore.Audio.Media.ARTIST,
            MediaStore.Audio.Media.DURATION
        )

        val siralama =
            "${MediaStore.Audio.Media.TITLE} COLLATE NOCASE ASC"

        contentResolver.query(
            muzikAdresi,
            sutunlar,
            null,
            null,
            siralama
        )?.use { sonuc ->
            val idSutunu =
                sonuc.getColumnIndexOrThrow(MediaStore.Audio.Media._ID)
            val adSutunu =
                sonuc.getColumnIndexOrThrow(MediaStore.Audio.Media.TITLE)
            val sanatciSutunu =
                sonuc.getColumnIndexOrThrow(MediaStore.Audio.Media.ARTIST)
            val sureSutunu =
                sonuc.getColumnIndexOrThrow(MediaStore.Audio.Media.DURATION)

            while (sonuc.moveToNext()) {
                val id = sonuc.getLong(idSutunu)
                val ad = sonuc.getString(adSutunu)
                    ?: "Bilinmeyen şarkı"
                val sanatci = sonuc.getString(sanatciSutunu)
                    ?: "Bilinmeyen sanatçı"
                val sure = sonuc.getLong(sureSutunu)

                val sarkiAdresi =
                    ContentUris.withAppendedId(muzikAdresi, id)

                sarkilar.add(
                    mapOf(
                        "id" to id,
                        "title" to ad,
                        "artist" to sanatci,
                        "uri" to sarkiAdresi.toString(),
                        "duration" to sure
                    )
                )
            }
        }

        return sarkilar
    }

    private fun cihazSarkisiniHazirla(
        uriMetni: String,
        sarkiId: Long
    ): Map<String, Any?> {
        val sarkiUri = Uri.parse(uriMetni)
        val mimeTuru = contentResolver.getType(sarkiUri)

        val uzanti = when (mimeTuru) {
            "audio/mp4", "audio/x-m4a" -> "m4a"
            "audio/wav", "audio/x-wav" -> "wav"
            "audio/ogg" -> "ogg"
            "audio/flac" -> "flac"
            "audio/aac" -> "aac"
            else -> "mp3"
        }

        val geciciDosya = File(
            cacheDir,
            "manify_device_${sarkiId}.$uzanti"
        )

        if (!geciciDosya.exists() || geciciDosya.length() == 0L) {
            contentResolver.openInputStream(sarkiUri).use { giris ->
                if (giris == null) {
                    throw IllegalStateException(
                        "Şarkı dosyası açılamadı."
                    )
                }

                geciciDosya.outputStream().use { cikis ->
                    giris.copyTo(cikis)
                }
            }
        }

        var kapakVerisi: ByteArray? = null
        val bilgiOkuyucu = MediaMetadataRetriever()

        try {
            bilgiOkuyucu.setDataSource(this, sarkiUri)
            kapakVerisi = bilgiOkuyucu.embeddedPicture
        } finally {
            bilgiOkuyucu.release()
        }

        return mapOf(
            "localPath" to geciciDosya.absolutePath,
            "artwork" to kapakVerisi
        )
    }
}