package com.engagis.cashcompass.widgets

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.util.SizeF
import android.view.View
import android.widget.RemoteViews
import com.engagis.cashcompass.MainActivity
import com.engagis.cashcompass.R

private const val DASH = "–"

/** Opens the app at [path] (a route such as /transactions/new) when a widget is tapped. */
private fun open(ctx: Context, path: String, code: Int): PendingIntent {
    val intent = Intent(Intent.ACTION_VIEW, Uri.parse("wais://app$path"))
        .setClass(ctx, MainActivity::class.java)
        .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP)
    return PendingIntent.getActivity(ctx, code, intent, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
}

private fun dp(ctx: Context, v: Int) = (v * ctx.resources.displayMetrics.density).toInt()

/**
 * Every widget has a small layout and a wide one. From Android 12 the launcher picks whichever fits
 * the size the user gave the widget; before that the small layout is used.
 */
abstract class WaisWidgetProvider : AppWidgetProvider() {
    abstract fun bind(ctx: Context, data: WidgetData, wide: Boolean): RemoteViews

    /** Width in dp from which the wide layout is used. */
    open val wideFromDp: Float = 230f

    fun build(ctx: Context, data: WidgetData): RemoteViews {
        val small = bind(ctx, data, false)
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S) return small
        val wide = bind(ctx, data, true)
        return RemoteViews(mapOf(SizeF(if (wideFromDp < 200f) 40f else 110f, if (wideFromDp < 200f) 40f else 110f) to small, SizeF(wideFromDp, if (wideFromDp < 200f) 40f else 100f) to wide))
    }

    override fun onUpdate(ctx: Context, mgr: AppWidgetManager, ids: IntArray) {
        val data = WidgetStore.load(ctx)
        for (id in ids) mgr.updateAppWidget(id, build(ctx, data))
    }

    companion object {
        val providers = listOf(
            TodayWidget::class.java, BudgetWidget::class.java, GoalWidget::class.java, QuickAddWidget::class.java,
        )

        /** Redraws every WAIS widget on the home screen from the stored figures. */
        fun refreshAll(ctx: Context) {
            val mgr = AppWidgetManager.getInstance(ctx)
            val data = WidgetStore.load(ctx)
            for (cls in providers) {
                val provider = cls.getDeclaredConstructor().newInstance()
                for (id in mgr.getAppWidgetIds(ComponentName(ctx, cls))) mgr.updateAppWidget(id, provider.build(ctx, data))
            }
        }

        fun component(ctx: Context, kind: String): ComponentName? = when (kind) {
            "today" -> ComponentName(ctx, TodayWidget::class.java)
            "budget" -> ComponentName(ctx, BudgetWidget::class.java)
            "goal" -> ComponentName(ctx, GoalWidget::class.java)
            "quickAdd" -> ComponentName(ctx, QuickAddWidget::class.java)
            else -> null
        }
    }
}

/** Today's spending, the streak and the last seven days. */
class TodayWidget : WaisWidgetProvider() {
    override fun bind(ctx: Context, data: WidgetData, wide: Boolean): RemoteViews {
        val v = RemoteViews(ctx.packageName, if (wide) R.layout.widget_today_wide else R.layout.widget_today)
        val fresh = data.hasData && data.isToday
        v.setTextViewText(R.id.today_label, if (data.hasData) data.str("lblToday", ctx.getString(R.string.widget_today)) else ctx.getString(R.string.widget_today))
        v.setTextViewText(R.id.today_amount, if (fresh) data.str("todaySpent") else DASH)
        v.setTextViewText(
            R.id.today_note,
            when {
                !data.hasData -> ctx.getString(R.string.widget_open_to_set_up)
                fresh -> data.str("todayNote")
                else -> data.str("lblOpen")
            },
        )
        // Two views, one coloured and one plain, so each keeps its own colour when the phone changes theme.
        val warm = data.bool("streakDone") && fresh
        v.setTextViewText(R.id.today_streak, data.str("streakText"))
        v.setTextViewText(R.id.today_streak_idle, data.str("streakText"))
        v.setViewVisibility(R.id.today_streak, if (warm) View.VISIBLE else View.GONE)
        v.setViewVisibility(R.id.today_streak_idle, if (warm) View.GONE else View.VISIBLE)
        val shape = data.list("week")
        if (fresh && shape.size == 7) {
            v.setViewVisibility(R.id.today_week, View.VISIBLE)
            val (w, h) = if (wide) dp(ctx, 150) to dp(ctx, 64) else dp(ctx, 150) to dp(ctx, 36)
            v.setImageViewBitmap(R.id.today_week, Drawing.week(w, h, shape, Drawing.TEAL))
        } else {
            v.setViewVisibility(R.id.today_week, View.INVISIBLE)
        }
        v.setOnClickPendingIntent(R.id.today_root, open(ctx, "/trans", 1))
        v.setOnClickPendingIntent(R.id.today_add, open(ctx, "/transactions/new", 2))
        return v
    }
}

/** What is left of this month's budget. */
class BudgetWidget : WaisWidgetProvider() {
    override fun bind(ctx: Context, data: WidgetData, wide: Boolean): RemoteViews {
        val v = RemoteViews(ctx.packageName, if (wide) R.layout.widget_budget_wide else R.layout.widget_budget)
        val ok = data.hasData && data.inBudgetMonth
        val hasBudget = ok && data.bool("hasBudget")
        val over = ok && data.bool("budgetOver")
        val accent = if (over) Drawing.ROSE else Drawing.TEAL
        val fraction = if (hasBudget) data.num("budgetFraction") else 0.0
        v.setTextViewText(R.id.budget_label, if (data.hasData) data.str("lblBudget") else ctx.getString(R.string.widget_budget))
        val big = if (ok) data.str("budgetBig") else DASH
        v.setTextViewText(R.id.budget_big, big)
        v.setTextViewText(R.id.budget_big_over, big)
        v.setViewVisibility(R.id.budget_big, if (over) View.GONE else View.VISIBLE)
        v.setViewVisibility(R.id.budget_big_over, if (over) View.VISIBLE else View.GONE)
        v.setTextViewText(
            R.id.budget_sub,
            when {
                !data.hasData -> ctx.getString(R.string.widget_open_to_set_up)
                ok -> data.str("budgetSub")
                else -> data.str("lblOpen")
            },
        )
        v.setTextViewText(R.id.budget_days, if (hasBudget && data.isToday) data.str("budgetDays") else "")
        if (wide) {
            v.setImageViewBitmap(R.id.budget_ring, Drawing.ring(dp(ctx, 96), fraction, accent))
            v.setTextViewText(R.id.budget_pct, if (hasBudget) "${Math.round(fraction * 100)}%" else DASH)
            v.setTextViewText(R.id.budget_spent, if (hasBudget) data.str("lblSpent", "spent") else "")
        } else {
            v.setImageViewBitmap(R.id.budget_bar, Drawing.bar(dp(ctx, 220), dp(ctx, 8), fraction, accent))
        }
        v.setOnClickPendingIntent(R.id.budget_root, open(ctx, "/stats", 3))
        return v
    }
}

/** Progress towards a savings goal. */
class GoalWidget : WaisWidgetProvider() {
    override fun bind(ctx: Context, data: WidgetData, wide: Boolean): RemoteViews {
        val v = RemoteViews(ctx.packageName, if (wide) R.layout.widget_goal_wide else R.layout.widget_goal)
        val has = data.hasData && data.bool("hasGoal")
        val ring = if (data.bool("goalReached")) Drawing.MINT else (if (has) data.int("goalColor", Drawing.TEAL) or 0xFF000000.toInt() else Drawing.TEAL)
        v.setTextViewText(R.id.goal_name, if (data.hasData) data.str("goalName") else ctx.getString(R.string.widget_open_to_set_up))
        v.setTextViewText(R.id.goal_big, if (has) data.str("goalBig") else DASH)
        v.setTextViewText(R.id.goal_sub, if (has) data.str("goalSub") else "")
        v.setImageViewBitmap(R.id.goal_ring, Drawing.ring(dp(ctx, if (wide) 104 else 96), if (has) data.num("goalFraction") else 0.0, ring))
        v.setOnClickPendingIntent(R.id.goal_root, open(ctx, "/goals", 4))
        return v
    }
}

/** One tap to the new-transaction form. */
class QuickAddWidget : WaisWidgetProvider() {
    override val wideFromDp = 140f // a button two cells wide has room for its label
    override fun bind(ctx: Context, data: WidgetData, wide: Boolean): RemoteViews {
        val v = RemoteViews(ctx.packageName, if (wide) R.layout.widget_quick_add_wide else R.layout.widget_quick_add)
        if (wide) v.setTextViewText(R.id.quick_label, if (data.hasData) data.str("lblAdd") else ctx.getString(R.string.widget_add))
        v.setOnClickPendingIntent(R.id.quick_root, open(ctx, "/transactions/new", 5))
        return v
    }
}
