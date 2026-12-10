package mg.zanakiantsa.zanakiantsa

import android.media.AudioAttributes
import android.media.AudioFormat
import android.media.AudioTrack
import android.os.Build

/// Moteur de piano à faible latence (ADR 0086) : les notes, fabriquées par l'app (Dart), sont gardées en mémoire et
/// mélangées ici, directement dans une sortie AudioTrack en mode « faible latence ». Une note rejouée s'efface en 15 ms
/// (pas de clic) ; plusieurs notes sonnent ensemble (accords, deux mains).
class PianoEngine(private val rate: Int = 48000) {
    private val notes = HashMap<Int, FloatArray>()
    // gain : la nuance (ADR 0116) ; cut : échantillons avant que la note s'éteigne (note piquée, ADR 0117), -1 : jamais.
    private class Voice(val midi: Int, val pcm: FloatArray, val gain: Float = 1f, var cut: Int = -1) {
        var pos = 0
        var fade = -1 // échantillons restants avant silence quand la note est coupée
        var fadeLen = 1
        fun release(samples: Int) { if (fade < 0) { fade = samples; fadeLen = samples } }
    }
    private val voices = ArrayList<Voice>()
    private val lock = Object()
    @Volatile private var running = false
    private var track: AudioTrack? = null

    fun load(midi: Int, pcm: FloatArray) = synchronized(lock) { notes[midi] = pcm }

    fun play(midi: Int, gain: Float = 1f, ms: Int = -1) {
        val pcm = synchronized(lock) { notes[midi] } ?: return
        start()
        synchronized(lock) {
            for (v in voices) if (v.midi == midi) v.release(rate * 15 / 1000)
            if (voices.size >= 24) voices.removeAt(0)
            voices.add(Voice(midi, pcm, gain, if (ms > 0) rate * ms / 1000 else -1))
        }
    }

    /// La touche relâchée (staccato, ADR 0117) : la note s'éteint en 60 ms, comme l'étouffoir d'un piano.
    fun stop(midi: Int) = synchronized(lock) { for (v in voices) if (v.midi == midi) v.release(rate * 60 / 1000) }

    @Synchronized
    private fun start() {
        if (running) return
        val min = AudioTrack.getMinBufferSize(rate, AudioFormat.CHANNEL_OUT_MONO, AudioFormat.ENCODING_PCM_FLOAT)
        val builder = AudioTrack.Builder()
            .setAudioAttributes(AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_GAME).setContentType(AudioAttributes.CONTENT_TYPE_MUSIC).build())
            .setAudioFormat(AudioFormat.Builder().setSampleRate(rate).setEncoding(AudioFormat.ENCODING_PCM_FLOAT).setChannelMask(AudioFormat.CHANNEL_OUT_MONO).build())
            .setBufferSizeInBytes(min)
            .setTransferMode(AudioTrack.MODE_STREAM)
        if (Build.VERSION.SDK_INT >= 26) builder.setPerformanceMode(AudioTrack.PERFORMANCE_MODE_LOW_LATENCY)
        val t = builder.build()
        track = t
        running = true
        t.play()
        Thread {
            val frames = 128
            val buf = FloatArray(frames)
            var idle = 0
            while (running) {
                java.util.Arrays.fill(buf, 0f)
                synchronized(lock) {
                    val it = voices.iterator()
                    while (it.hasNext()) {
                        val v = it.next()
                        for (i in 0 until frames) {
                            if (v.pos >= v.pcm.size || v.fade == 0) break
                            if (v.cut == 0) v.release(rate * 60 / 1000)
                            if (v.cut > 0) v.cut--
                            var s = v.pcm[v.pos++] * v.gain
                            if (v.fade > 0) { s *= v.fade.toFloat() / v.fadeLen; v.fade-- }
                            buf[i] += s
                        }
                        if (v.pos >= v.pcm.size || v.fade == 0) it.remove()
                    }
                    idle = if (voices.isEmpty()) idle + 1 else 0
                }
                // Limiteur doux : plusieurs notes ensemble ne saturent pas.
                for (i in 0 until frames) { val x = buf[i]; buf[i] = if (x > 1f || x < -1f) x / Math.abs(x) * 0.98f else x }
                try { t.write(buf, 0, frames, AudioTrack.WRITE_BLOCKING) } catch (e: Exception) { break }
                // Dix secondes sans note : on rend la sortie audio (batterie), elle repart à la note suivante.
                if (idle > rate * 10 / frames) break
            }
            synchronized(this) { running = false; try { t.stop() } catch (_: Exception) {}; t.release(); if (track === t) track = null }
        }.start()
    }

    fun stopAll() = synchronized(lock) { for (v in voices) v.release(rate * 15 / 1000) }

    fun release() { running = false }
}
