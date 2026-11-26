package com.engagis.cashcompass.widgets

import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Paint
import android.graphics.RectF

/** Small bitmaps for progress: widgets are RemoteViews, which cannot run custom drawing code. */
object Drawing {
    const val TEAL = 0xFF22B3A5.toInt()
    const val AMBER = 0xFFFFB454.toInt()
    const val ROSE = 0xFFE5566F.toInt()
    const val MINT = 0xFF3DDC97.toInt()
    // Grey with some transparency reads on both a light and a dark widget.
    const val TRACK = 0x44808A94

    /** A ring, filled clockwise from the top. */
    fun ring(px: Int, fraction: Double, color: Int): Bitmap {
        val bmp = Bitmap.createBitmap(px, px, Bitmap.Config.ARGB_8888)
        val c = Canvas(bmp)
        val stroke = px * 0.11f
        val rect = RectF(stroke / 2, stroke / 2, px - stroke / 2, px - stroke / 2)
        val p = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            style = Paint.Style.STROKE
            strokeWidth = stroke
            strokeCap = Paint.Cap.ROUND
        }
        p.color = TRACK
        c.drawArc(rect, 0f, 360f, false, p)
        val sweep = (fraction.coerceIn(0.0, 1.0) * 360).toFloat()
        if (sweep > 0.5f) {
            p.color = color
            c.drawArc(rect, -90f, sweep, false, p)
        }
        return bmp
    }

    /** A rounded bar, filled from the left. */
    fun bar(w: Int, h: Int, fraction: Double, color: Int): Bitmap {
        val bmp = Bitmap.createBitmap(w, h, Bitmap.Config.ARGB_8888)
        val c = Canvas(bmp)
        val p = Paint(Paint.ANTI_ALIAS_FLAG)
        val r = h / 2f
        p.color = TRACK
        c.drawRoundRect(RectF(0f, 0f, w.toFloat(), h.toFloat()), r, r, p)
        val fill = (w * fraction.coerceIn(0.0, 1.0)).toFloat()
        if (fill > 0f) {
            p.color = color
            c.drawRoundRect(RectF(0f, 0f, maxOf(fill, h.toFloat()), h.toFloat()), r, r, p)
        }
        return bmp
    }

    /** Seven small bars (oldest first); the last one, today, is drawn in colour. */
    fun week(w: Int, h: Int, shape: List<Double>, color: Int): Bitmap {
        val bmp = Bitmap.createBitmap(w, h, Bitmap.Config.ARGB_8888)
        val c = Canvas(bmp)
        val p = Paint(Paint.ANTI_ALIAS_FLAG)
        val n = shape.size.coerceAtLeast(1)
        val gap = w * 0.04f
        val bw = (w - gap * (n - 1)) / n
        for (i in 0 until n) {
            val f = shape.getOrElse(i) { 0.0 }.coerceIn(0.0, 1.0)
            val bh = maxOf(h * 0.10f, (h * f).toFloat()) // a stub for a quiet day
            val x = i * (bw + gap)
            p.color = if (i == n - 1) color else TRACK
            c.drawRoundRect(RectF(x, h - bh, x + bw, h.toFloat()), bw / 2.5f, bw / 2.5f, p)
        }
        return bmp
    }
}
