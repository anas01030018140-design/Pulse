package com.anas.pulse_music

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Canvas
import android.graphics.Paint
import android.graphics.PorterDuff
import android.graphics.PorterDuffXfermode
import android.graphics.RectF
import android.os.Handler
import android.os.Looper
import android.widget.RemoteViews
import java.io.File

/** Home-screen widgets: mini (4x1) and player (4x2). */
open class PulseWidgetBase(private val large: Boolean) : AppWidgetProvider() {

    override fun onUpdate(ctx: Context, mgr: AppWidgetManager, ids: IntArray) {
        render(ctx, mgr, ids, large)
    }

    override fun onReceive(ctx: Context, intent: Intent) {
        val action = when (intent.action) {
            ACTION_TOGGLE -> "toggle"
            ACTION_NEXT -> "next"
            ACTION_PREV -> "previous"
            else -> null
        }
        if (action == null) {
            super.onReceive(ctx, intent)
            return
        }
        val ch = MainActivity.channel
        if (ch != null) {
            Handler(Looper.getMainLooper()).post {
                try { ch.invokeMethod("widgetAction", action) } catch (_: Exception) {}
            }
        } else {
            // App isn't running: open it and perform the action there.
            try {
                ctx.startActivity(
                    Intent(ctx, MainActivity::class.java)
                        .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        .putExtra("widgetAction", action)
                )
            } catch (_: Exception) {}
            updateAll(ctx)
        }
    }

    companion object {
        const val ACTION_TOGGLE = "com.anas.pulse.WIDGET_TOGGLE"
        const val ACTION_NEXT = "com.anas.pulse.WIDGET_NEXT"
        const val ACTION_PREV = "com.anas.pulse.WIDGET_PREV"
        private const val PREFS = "pulse_widget"

        fun save(
            ctx: Context, title: String, artist: String, playing: Boolean,
            accent: Int, artChanged: Boolean, art: ByteArray?
        ) {
            ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE).edit()
                .putString("title", title)
                .putString("artist", artist)
                .putBoolean("playing", playing)
                .putInt("accent", accent)
                .apply()
            if (artChanged) {
                val f = File(ctx.filesDir, "widget_art.jpg")
                try {
                    if (art != null) f.writeBytes(art) else if (f.exists()) f.delete()
                } catch (_: Exception) {}
            }
        }

        fun updateAll(ctx: Context) {
            val mgr = AppWidgetManager.getInstance(ctx)
            val small = mgr.getAppWidgetIds(ComponentName(ctx, PulseWidgetSmall::class.java))
            if (small.isNotEmpty()) render(ctx, mgr, small, false)
            val big = mgr.getAppWidgetIds(ComponentName(ctx, PulseWidgetLarge::class.java))
            if (big.isNotEmpty()) render(ctx, mgr, big, true)
        }

        private fun loadArt(ctx: Context, sizePx: Int, circle: Boolean): Bitmap? {
            val f = File(ctx.filesDir, "widget_art.jpg")
            if (!f.exists()) return null
            return try {
                val src = BitmapFactory.decodeFile(f.absolutePath) ?: return null
                val side = minOf(src.width, src.height)
                val sq = Bitmap.createBitmap(
                    src, (src.width - side) / 2, (src.height - side) / 2, side, side
                )
                val scaled = Bitmap.createScaledBitmap(sq, sizePx, sizePx, true)
                val out = Bitmap.createBitmap(sizePx, sizePx, Bitmap.Config.ARGB_8888)
                val c = Canvas(out)
                val paint = Paint(Paint.ANTI_ALIAS_FLAG)
                val r = RectF(0f, 0f, sizePx.toFloat(), sizePx.toFloat())
                if (circle) c.drawOval(r, paint) else c.drawRoundRect(r, sizePx * 0.18f, sizePx * 0.18f, paint)
                paint.xfermode = PorterDuffXfermode(PorterDuff.Mode.SRC_IN)
                c.drawBitmap(scaled, 0f, 0f, paint)
                out
            } catch (_: Exception) {
                null
            }
        }

        fun render(ctx: Context, mgr: AppWidgetManager, ids: IntArray, large: Boolean) {
            val p = ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            val title = p.getString("title", null) ?: "Pulse"
            val artist = p.getString("artist", null) ?: "Tap to open your music"
            val playing = p.getBoolean("playing", false)
            val accent = p.getInt("accent", 0xFFFF3B47.toInt())

            val v = RemoteViews(ctx.packageName, if (large) R.layout.widget_large else R.layout.widget_small)
            v.setTextViewText(R.id.w_title, title)
            v.setTextViewText(R.id.w_artist, artist)
            v.setImageViewResource(R.id.w_play_icon, if (playing) R.drawable.ic_w_pause else R.drawable.ic_w_play)
            v.setInt(R.id.w_play_bg, "setColorFilter", accent)
            v.setInt(R.id.w_accent, "setColorFilter", accent)

            val artPx = (ctx.resources.displayMetrics.density * (if (large) 112 else 48)).toInt()
            val art = loadArt(ctx, artPx, !large)
            if (art != null) v.setImageViewBitmap(R.id.w_art, art)
            else v.setImageViewResource(R.id.w_art, R.mipmap.ic_launcher)

            val alive = MainActivity.channel != null
            val cls = if (large) PulseWidgetLarge::class.java else PulseWidgetSmall::class.java
            val base = if (large) 20 else 10
            fun action(name: String, extra: String, code: Int): PendingIntent =
                if (alive) {
                    PendingIntent.getBroadcast(
                        ctx, base + code, Intent(ctx, cls).setAction(name),
                        PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
                    )
                } else {
                    PendingIntent.getActivity(
                        ctx, base + code,
                        Intent(ctx, MainActivity::class.java)
                            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP)
                            .putExtra("widgetAction", extra),
                        PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
                    )
                }
            v.setOnClickPendingIntent(R.id.w_play, action(ACTION_TOGGLE, "toggle", 1))
            v.setOnClickPendingIntent(R.id.w_next, action(ACTION_NEXT, "next", 2))
            v.setOnClickPendingIntent(R.id.w_prev, action(ACTION_PREV, "previous", 3))

            val open = PendingIntent.getActivity(
                ctx, base,
                Intent(ctx, MainActivity::class.java)
                    .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP),
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            v.setOnClickPendingIntent(R.id.w_root, open)
            mgr.updateAppWidget(ids, v)
        }
    }
}

class PulseWidgetSmall : PulseWidgetBase(false)
class PulseWidgetLarge : PulseWidgetBase(true)
