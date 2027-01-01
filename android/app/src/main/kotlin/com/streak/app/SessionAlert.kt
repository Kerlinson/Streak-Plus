package com.streak.app

import android.content.Context
import android.media.AudioAttributes
import android.media.AudioManager
import android.media.MediaPlayer
import android.os.Handler
import android.os.Looper
import android.os.VibrationEffect
import android.os.Vibrator
import org.json.JSONObject
import kotlin.math.roundToInt

// One owner for alerts started by Flutter or by the background timer.
internal object SessionAlert {
    private val handler = Handler(Looper.getMainLooper())
    private var player: MediaPlayer? = null
    private var motor: Vibrator? = null
    private var restore: (() -> Unit)? = null
    private val timeout = Runnable { stop() }

    fun stop() {
        handler.removeCallbacks(timeout)
        player?.release()
        player = null
        runCatching { motor?.cancel() }
        motor = null
        runCatching { restore?.invoke() }
        restore = null
    }

    fun play(context: Context, options: JSONObject) {
        stop()
        val seconds = options.optInt("seconds", 30).coerceIn(0, 1200)
        if (seconds > 0) handler.postDelayed(timeout, seconds * 1000L)
        val attr = AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_ALARM)
            .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION).build()
        if (options.optBoolean("vibrate")) runCatching {
            motor = context.getSystemService(Context.VIBRATOR_SERVICE) as? Vibrator
            val pattern = longArrayOf(0, 240, 110, 240, 1200)
            if (android.os.Build.VERSION.SDK_INT >= 26) {
                motor?.vibrate(VibrationEffect.createWaveform(pattern, 0), attr)
            } else {
                motor?.vibrate(pattern, 0, attr)
            }
        }
        val volume = options.optDouble("volume", 0.5).coerceIn(0.0, 1.0)
        if (!options.optBoolean("sound") || (volume <= 0.0 && !options.optBoolean("override"))) return
        val path = options.optString("path")
        runCatching {
            val mp = MediaPlayer()
            player = mp
            mp.setAudioAttributes(AudioAttributes.Builder()
                .setUsage(AudioAttributes.USAGE_MEDIA)
                .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION).build())
            if (path.isEmpty()) {
                context.assets.openFd("flutter_assets/assets/sounds/chime.mp3").use {
                    mp.setDataSource(it.fileDescriptor, it.startOffset, it.length)
                }
            } else mp.setDataSource(path)
            mp.isLooping = true
            mp.setOnErrorListener { source, _, _ ->
                if (player === source) stop()
                true
            }
            mp.setOnPreparedListener { source ->
                if (player === source) {
                    var gain = volume.toFloat()
                    if (options.optBoolean("override")) runCatching {
                        val manager = context.getSystemService(Context.AUDIO_SERVICE) as AudioManager
                        val stream = AudioManager.STREAM_MUSIC
                        val previous = manager.getStreamVolume(stream)
                        val target = (volume * manager.getStreamMaxVolume(stream)).roundToInt()
                        manager.setStreamVolume(stream, target, 0)
                        if (options.optBoolean("restore", true)) {
                            restore = {
                                if (manager.getStreamVolume(stream) == target)
                                    manager.setStreamVolume(stream, previous, 0)
                            }
                        }
                        gain = 1f
                    }
                    runCatching {
                        source.setVolume(gain, gain)
                        source.start()
                    }.onFailure { stop() }
                }
            }
            mp.prepareAsync()
        }.onFailure {
            player?.release()
            player = null
        }
    }
}
