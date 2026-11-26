package com.engagis.cashcompass.widgets

import android.content.Context
import org.json.JSONObject
import java.util.Calendar

/** The latest figures the app handed over (see lib/core/services/home_widgets.dart). Widgets only draw this. */
object WidgetStore {
    private const val PREFS = "wais_widgets"
    private const val KEY = "payload"

    fun save(ctx: Context, json: String) {
        ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE).edit().putString(KEY, json).apply()
    }

    fun load(ctx: Context): WidgetData {
        val raw = ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE).getString(KEY, null)
        val json = try { raw?.let { JSONObject(it) } } catch (e: Exception) { null }
        return WidgetData(json)
    }
}

class WidgetData(private val j: JSONObject?) {
    val hasData: Boolean get() = j != null
    fun str(k: String, d: String = ""): String = j?.optString(k, d) ?: d
    fun bool(k: String): Boolean = j?.optBoolean(k, false) ?: false
    fun num(k: String): Double = j?.optDouble(k, 0.0) ?: 0.0
    fun list(k: String): List<Double> {
        val a = j?.optJSONArray(k) ?: return emptyList()
        return (0 until a.length()).map { a.optDouble(it, 0.0) }
    }
    fun int(k: String, d: Int = 0): Int = j?.optLong(k, d.toLong())?.toInt() ?: d

    /** True while the figures were made for today (they were made when the app last ran). */
    val isToday: Boolean get() = str("day") == todayKey()

    /** True while today falls inside the budget month the figures were made for. */
    val inBudgetMonth: Boolean
        get() {
            val t = todayKey()
            return hasData && t >= str("monthStart") && t < str("monthEnd")
        }

    companion object {
        fun todayKey(): String {
            val c = Calendar.getInstance()
            return "%04d-%02d-%02d".format(c.get(Calendar.YEAR), c.get(Calendar.MONTH) + 1, c.get(Calendar.DAY_OF_MONTH))
        }
    }
}
