package com.anas.pulse_music

import android.content.ContentUris
import android.content.Intent
import android.provider.OpenableColumns
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.media.MediaMetadataRetriever
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.provider.MediaStore
import android.view.WindowManager
import com.ryanheise.audioservice.AudioServiceActivity
import io.flutter.embedding.android.FlutterActivityLaunchConfigs.BackgroundMode
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import java.util.concurrent.Executors

class MainActivity : AudioServiceActivity() {
    private val io = Executors.newFixedThreadPool(2)
    private val main = Handler(Looper.getMainLooper())

    companion object {
        /** Live channel to Dart (null when the Flutter engine isn't running). */
        @JvmStatic
        var channel: MethodChannel? = null
    }

    // Transparent Flutter surface so the (blurred) wallpaper can show through.
    override fun getBackgroundMode(): BackgroundMode = BackgroundMode.transparent

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val ch = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "pulse/native")
        channel = ch
        ch.setMethodCallHandler { call, result ->
                when (call.method) {
                    "initialIntent" -> result.success(viewIntentData(intent))
                    "initialWidgetAction" -> {
                        val a = intent?.getStringExtra("widgetAction")
                        intent?.removeExtra("widgetAction")
                        result.success(a)
                    }
                    "updateWidget" -> {
                        val art = call.argument<ByteArray>("art")
                        PulseWidgetBase.save(
                            this,
                            call.argument<String>("title") ?: "Pulse",
                            call.argument<String>("artist") ?: "",
                            call.argument<Boolean>("playing") ?: false,
                            (call.argument<Number>("accent")?.toLong() ?: 0xFFFF3B47L).toInt(),
                            call.argument<Boolean>("artChanged") ?: false,
                            art
                        )
                        PulseWidgetBase.updateAll(this)
                        result.success(null)
                    }
                    "songs" -> io.execute {
                        val list = try { querySongs() } catch (e: Exception) { emptyList() }
                        main.post { result.success(list) }
                    }
                    "art" -> {
                        val id = call.argument<Number>("id")?.toLong() ?: 0L
                        val size = call.argument<Number>("size")?.toInt() ?: 512
                        io.execute {
                            val bytes = loadArt(id, size)
                            main.post { result.success(bytes) }
                        }
                    }
                    "lyrics" -> {
                        val id = call.argument<Number>("id")?.toLong() ?: 0L
                        io.execute {
                            val text = try { readUslt(id) } catch (e: Exception) { null }
                            main.post { result.success(text) }
                        }
                    }
                    "setWallpaperBlur" -> {
                        val enabled = call.argument<Boolean>("enabled") ?: false
                        val radius = call.argument<Number>("radius")?.toInt() ?: 0
                        setWallpaperBlur(enabled, radius)
                        result.success(blurSupported())
                    }
                    "blurSupported" -> result.success(blurSupported())
                    else -> result.notImplemented()
                }
            }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        viewIntentData(intent)?.let { channel?.invokeMethod("openUri", it) }
        intent.getStringExtra("widgetAction")?.let {
            intent.removeExtra("widgetAction")
            channel?.invokeMethod("widgetAction", it)
        }
    }

    /** Audio file opened from another app (file manager, browser download...). */
    private fun viewIntentData(i: Intent?): Map<String, String>? {
        if (i == null || i.action != Intent.ACTION_VIEW) return null
        val uri = i.data ?: return null
        var title = uri.lastPathSegment ?: "Audio"
        try {
            contentResolver.query(uri, arrayOf(OpenableColumns.DISPLAY_NAME), null, null, null)
                ?.use { c -> if (c.moveToFirst()) c.getString(0)?.let { title = it } }
        } catch (_: Exception) {}
        title = title.substringAfterLast('/').substringBeforeLast('.')
        // Consume so it isn't replayed on rotation / resume.
        i.action = Intent.ACTION_MAIN
        return mapOf("uri" to uri.toString(), "title" to title)
    }

    private fun querySongs(): List<Map<String, Any?>> {
        val out = ArrayList<Map<String, Any?>>()
        val collection = MediaStore.Audio.Media.EXTERNAL_CONTENT_URI
        val projection = arrayOf(
            MediaStore.Audio.Media._ID,
            MediaStore.Audio.Media.TITLE,
            MediaStore.Audio.Media.ARTIST,
            MediaStore.Audio.Media.ALBUM,
            MediaStore.Audio.Media.ALBUM_ID,
            MediaStore.Audio.Media.DURATION,
            MediaStore.Audio.Media.SIZE,
            MediaStore.Audio.Media.DATE_ADDED
        )
        // Skip voice notes / ringtones (shorter than 30s).
        val selection = "${MediaStore.Audio.Media.DURATION} >= 30000"
        contentResolver.query(
            collection, projection, selection, null,
            "${MediaStore.Audio.Media.DATE_ADDED} DESC"
        )?.use { c ->
            val idC = c.getColumnIndexOrThrow(MediaStore.Audio.Media._ID)
            val titleC = c.getColumnIndexOrThrow(MediaStore.Audio.Media.TITLE)
            val artistC = c.getColumnIndexOrThrow(MediaStore.Audio.Media.ARTIST)
            val albumC = c.getColumnIndexOrThrow(MediaStore.Audio.Media.ALBUM)
            val albumIdC = c.getColumnIndexOrThrow(MediaStore.Audio.Media.ALBUM_ID)
            val durC = c.getColumnIndexOrThrow(MediaStore.Audio.Media.DURATION)
            val sizeC = c.getColumnIndexOrThrow(MediaStore.Audio.Media.SIZE)
            val dateC = c.getColumnIndexOrThrow(MediaStore.Audio.Media.DATE_ADDED)
            while (c.moveToNext()) {
                val id = c.getLong(idC)
                val albumId = c.getLong(albumIdC)
                out.add(
                    mapOf(
                        "id" to id,
                        "title" to (c.getString(titleC) ?: "Unknown"),
                        "artist" to (c.getString(artistC) ?: ""),
                        "album" to (c.getString(albumC) ?: ""),
                        "albumId" to albumId,
                        "duration" to c.getLong(durC),
                        "size" to c.getLong(sizeC),
                        "dateAdded" to c.getLong(dateC),
                        "uri" to ContentUris.withAppendedId(collection, id).toString(),
                        "artUri" to "content://media/external/audio/albumart/$albumId"
                    )
                )
            }
        }
        return out
    }

    private fun loadArt(id: Long, size: Int): ByteArray? {
        val r = MediaMetadataRetriever()
        return try {
            r.setDataSource(
                this,
                ContentUris.withAppendedId(MediaStore.Audio.Media.EXTERNAL_CONTENT_URI, id)
            )
            val pic = r.embeddedPicture ?: return null
            val bounds = BitmapFactory.Options().apply { inJustDecodeBounds = true }
            BitmapFactory.decodeByteArray(pic, 0, pic.size, bounds)
            var sample = 1
            while (bounds.outWidth / (sample * 2) >= size) sample *= 2
            if (sample == 1) return pic
            val bmp = BitmapFactory.decodeByteArray(
                pic, 0, pic.size, BitmapFactory.Options().apply { inSampleSize = sample }
            ) ?: return pic
            val s = ByteArrayOutputStream()
            bmp.compress(Bitmap.CompressFormat.JPEG, 90, s)
            s.toByteArray()
        } catch (e: Exception) {
            null
        } finally {
            try { r.release() } catch (_: Exception) {}
        }
    }

    // ---------- Embedded lyrics: ID3v2.3 / v2.4 USLT frame ----------
    private fun readUslt(id: Long): String? {
        val uri = ContentUris.withAppendedId(MediaStore.Audio.Media.EXTERNAL_CONTENT_URI, id)
        contentResolver.openInputStream(uri)?.use { input ->
            val header = ByteArray(10)
            if (!readFully(input, header)) return null
            if (header[0] != 'I'.code.toByte() || header[1] != 'D'.code.toByte() ||
                header[2] != '3'.code.toByte()) return null
            val ver = header[3].toInt()
            if (ver < 3) return null
            val size = synchsafe(header, 6)
            if (size <= 0 || size > 30_000_000) return null
            val tag = ByteArray(size)
            if (!readFully(input, tag)) return null
            var pos = 0
            if ((header[5].toInt() and 0x40) != 0) {
                pos += if (ver == 4) synchsafe(tag, 0) else be32(tag, 0) + 4
            }
            while (pos + 10 <= size) {
                if (tag[pos].toInt() == 0) break
                val fid = String(tag, pos, 4, Charsets.ISO_8859_1)
                val fsize = if (ver == 4) synchsafe(tag, pos + 4) else be32(tag, pos + 4)
                if (fsize <= 0 || pos + 10 + fsize > size) break
                if (fid == "USLT" && fsize > 5) {
                    val f = tag.copyOfRange(pos + 10, pos + 10 + fsize)
                    val enc = f[0].toInt()
                    val start = skipString(f, 4, enc)
                    if (start >= f.size) return null
                    val cs = when (enc) {
                        0 -> Charsets.ISO_8859_1
                        1 -> Charsets.UTF_16
                        2 -> Charsets.UTF_16BE
                        else -> Charsets.UTF_8
                    }
                    val text = String(f, start, f.size - start, cs).replace("\u0000", "").trim()
                    return text.ifEmpty { null }
                }
                pos += 10 + fsize
            }
        }
        return null
    }

    private fun readFully(input: java.io.InputStream, buf: ByteArray): Boolean {
        var off = 0
        while (off < buf.size) {
            val n = input.read(buf, off, buf.size - off)
            if (n < 0) return false
            off += n
        }
        return true
    }

    private fun synchsafe(b: ByteArray, o: Int): Int =
        ((b[o].toInt() and 0x7f) shl 21) or ((b[o + 1].toInt() and 0x7f) shl 14) or
            ((b[o + 2].toInt() and 0x7f) shl 7) or (b[o + 3].toInt() and 0x7f)

    private fun be32(b: ByteArray, o: Int): Int =
        ((b[o].toInt() and 0xff) shl 24) or ((b[o + 1].toInt() and 0xff) shl 16) or
            ((b[o + 2].toInt() and 0xff) shl 8) or (b[o + 3].toInt() and 0xff)

    /** Skips a null-terminated string (the USLT descriptor) and returns the next index. */
    private fun skipString(f: ByteArray, from: Int, enc: Int): Int {
        var i = from
        if (enc == 1 || enc == 2) {
            while (i + 1 < f.size) {
                if (f[i].toInt() == 0 && f[i + 1].toInt() == 0) return i + 2
                i += 2
            }
            return f.size
        }
        while (i < f.size) {
            if (f[i].toInt() == 0) return i + 1
            i++
        }
        return f.size
    }

    private fun blurSupported(): Boolean {
        if (Build.VERSION.SDK_INT < 31) return false
        val wm = getSystemService(WINDOW_SERVICE) as WindowManager
        return wm.isCrossWindowBlurEnabled
    }

    private fun setWallpaperBlur(enabled: Boolean, radius: Int) {
        if (enabled) {
            window.addFlags(WindowManager.LayoutParams.FLAG_SHOW_WALLPAPER)
        } else {
            window.clearFlags(WindowManager.LayoutParams.FLAG_SHOW_WALLPAPER)
        }
        if (Build.VERSION.SDK_INT >= 31) {
            window.setBackgroundBlurRadius(if (enabled) radius else 0)
        }
    }
}
