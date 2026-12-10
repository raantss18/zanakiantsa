package mg.zanakiantsa.zanakiantsa

import android.Manifest
import android.content.Intent
import android.content.pm.PackageManager
import android.media.AudioFormat
import android.media.AudioRecord
import android.media.MediaRecorder
import android.net.Uri
import android.os.Build
import android.provider.Settings
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import java.io.File

/// Canal « zanakiantsa/system » : numéro de version installé, lancement de l'installateur (ADR 0011), dossiers du moteur
/// d'échecs (ADR 0051).
class MainActivity : FlutterActivity() {
    // Micro du piano (ADR 0083) : le son est analysé dans l'app et jamais enregistré ni envoyé (CLAUDE.md règle 5).
    private var micPermission: MethodChannel.Result? = null
    private var recorder: AudioRecord? = null
    @Volatile private var listening = false

    override fun onRequestPermissionsResult(requestCode: Int, permissions: Array<out String>, grantResults: IntArray) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == MIC_REQUEST) {
            micPermission?.success(grantResults.isNotEmpty() && grantResults[0] == PackageManager.PERMISSION_GRANTED)
            micPermission = null
        }
    }

    private fun stopMic() {
        listening = false
        recorder?.run { try { stop() } catch (_: Exception) {}; release() }
        recorder = null
    }

    private val piano = PianoEngine()

    override fun onDestroy() {
        piano.release()
        stopMic()
        super.onDestroy()
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // Piano à faible latence (ADR 0086).
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "zanakiantsa/piano").setMethodCallHandler { call, result ->
            when (call.method) {
                "load" -> { piano.load(call.argument<Int>("midi")!!, call.argument<FloatArray>("pcm")!!); result.success(true) }
                "play" -> {
                    piano.play(call.argument<Int>("midi")!!, (call.argument<Double>("gain") ?: 1.0).toFloat(), call.argument<Int>("ms") ?: -1)
                    result.success(true)
                }
                "stop" -> { piano.stop(call.argument<Int>("midi")!!); result.success(true) }
                "stopAll" -> { piano.stopAll(); result.success(true) }
                else -> result.notImplemented()
            }
        }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "zanakiantsa/micro").setMethodCallHandler { call, result ->
            when (call.method) {
                "permission" -> {
                    if (checkSelfPermission(Manifest.permission.RECORD_AUDIO) == PackageManager.PERMISSION_GRANTED) {
                        result.success(true)
                    } else {
                        micPermission?.success(false)
                        micPermission = result
                        requestPermissions(arrayOf(Manifest.permission.RECORD_AUDIO), MIC_REQUEST)
                    }
                }
                else -> result.notImplemented()
            }
        }
        // Échantillons 16 bits mono à 22 050 Hz, par paquets de 1024, tant que l'écran de piano écoute.
        EventChannel(flutterEngine.dartExecutor.binaryMessenger, "zanakiantsa/micro/pcm").setStreamHandler(object : EventChannel.StreamHandler {
            override fun onListen(arguments: Any?, events: EventChannel.EventSink) {
                if (checkSelfPermission(Manifest.permission.RECORD_AUDIO) != PackageManager.PERMISSION_GRANTED) {
                    events.error("permission", "micro refusé", null)
                    return
                }
                stopMic()
                val rate = 22050
                val min = AudioRecord.getMinBufferSize(rate, AudioFormat.CHANNEL_IN_MONO, AudioFormat.ENCODING_PCM_16BIT)
                val rec = try {
                    // VOICE_RECOGNITION : sans réglage automatique du volume, mieux pour mesurer des notes (le volume d'une
                    // attaque reste visible).
                    AudioRecord(MediaRecorder.AudioSource.VOICE_RECOGNITION, rate, AudioFormat.CHANNEL_IN_MONO, AudioFormat.ENCODING_PCM_16BIT, maxOf(min, 8192))
                } catch (e: SecurityException) {
                    events.error("permission", "micro refusé", null)
                    return
                }
                recorder = rec
                listening = true
                rec.startRecording()
                Thread {
                    val buf = ShortArray(1024)
                    while (listening) {
                        // Le micro peut être libéré pendant une lecture (fin de l'écoute) : on s'arrête simplement.
                        val n = try { rec.read(buf, 0, buf.size) } catch (e: Exception) { break }
                        if (n <= 0) continue
                        val bytes = ByteArray(n * 2)
                        for (i in 0 until n) {
                            bytes[2 * i] = (buf[i].toInt() and 0xff).toByte()
                            bytes[2 * i + 1] = (buf[i].toInt() shr 8).toByte()
                        }
                        runOnUiThread { if (listening) events.success(bytes) }
                    }
                }.start()
            }

            override fun onCancel(arguments: Any?) = stopMic()
        })
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "zanakiantsa/system").setMethodCallHandler { call, result ->
            when (call.method) {
                "build" -> {
                    val info = packageManager.getPackageInfo(packageName, 0)
                    result.success(if (Build.VERSION.SDK_INT >= 28) info.longVersionCode.toInt() else @Suppress("DEPRECATION") info.versionCode)
                }
                // Dossiers où lancer et nourrir le moteur lc0 (ADR 0051) : ses bibliothèques natives, et les fichiers de l'appli.
                "engineDirs" -> result.success(mapOf("lib" to applicationInfo.nativeLibraryDir, "files" to filesDir.absolutePath))
                "install" -> {
                    // Sans l'autorisation « installer des applis inconnues », on ouvre le réglage : le parent l'accorde
                    // puis relance la mise à jour.
                    if (!packageManager.canRequestPackageInstalls()) {
                        startActivity(Intent(Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES, Uri.parse("package:$packageName")))
                        result.success(false)
                        return@setMethodCallHandler
                    }
                    val file = File(call.argument<String>("path")!!)
                    val uri = FileProvider.getUriForFile(this, "$packageName.updates", file)
                    // ACTION_INSTALL_PACKAGE n'est traité que par l'installateur du système ; ACTION_VIEW proposait aussi
                    // d'autres applis (PictoBlox…) dans une fenêtre « Ouvrir avec » (vu sur la SM-X135G, 2026-11-02).
                    @Suppress("DEPRECATION")
                    startActivity(Intent(Intent.ACTION_INSTALL_PACKAGE).apply {
                        setDataAndType(uri, "application/vnd.android.package-archive")
                        addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_ACTIVITY_NEW_TASK)
                    })
                    result.success(true)
                }
                // Les pages du projet sur GitHub (avis, ADR 0074), et elles seules : jamais une adresse venue d'ailleurs.
                "open" -> {
                    val url = call.argument<String>("url") ?: ""
                    if (!url.startsWith("https://github.com/raantss18/zanakiantsa")) {
                        result.success(false)
                        return@setMethodCallHandler
                    }
                    try {
                        startActivity(Intent(Intent.ACTION_VIEW, Uri.parse(url)).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
                        result.success(true)
                    } catch (e: Exception) {
                        result.success(false) // pas de navigateur (ou bloqué par le contrôle parental)
                    }
                }
                else -> result.notImplemented()
            }
        }
    }

    companion object {
        private const val MIC_REQUEST = 4207
    }
}
