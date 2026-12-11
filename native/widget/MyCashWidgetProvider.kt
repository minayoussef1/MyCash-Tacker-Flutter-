package __PKG__

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.os.Bundle
import android.view.View
import android.widget.RemoteViews

/// (270) ويدجت الشاشة الرئيسية: صافي النهاردة + آخر عملية + 3 أزرار.
/// الأرقام بتوصل جاهزة من Dart (WidgetBridge) عشان نفس تنسيق التطبيق،
/// والويدجت نفسه مابيقراش ملفات ولا بيحسب حاجة.
class MyCashWidgetProvider : AppWidgetProvider() {

    override fun onUpdate(context: Context, mgr: AppWidgetManager, ids: IntArray) {
        for (id in ids) mgr.updateAppWidget(id, build(context, id))
    }

    override fun onAppWidgetOptionsChanged(
        context: Context, mgr: AppWidgetManager, id: Int, newOptions: Bundle
    ) {
        mgr.updateAppWidget(id, build(context, id))
    }

    companion object {
        const val PREFS = "mycash_widget"
        private const val WIDE_DP = 250

        fun prefs(c: Context) = c.getSharedPreferences(PREFS, Context.MODE_PRIVATE)

        fun refreshAll(c: Context) {
            val mgr = AppWidgetManager.getInstance(c)
            val ids = mgr.getAppWidgetIds(ComponentName(c, MyCashWidgetProvider::class.java))
            for (id in ids) mgr.updateAppWidget(id, build(c, id))
        }

        private fun open(c: Context, act: String, tx: String, req: Int): PendingIntent {
            val i = Intent(c, MainActivity::class.java)
            i.flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
            i.putExtra("mycash_action", act)
            if (tx.isNotEmpty()) i.putExtra("mycash_tx", tx)
            return PendingIntent.getActivity(
                c, req, i,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
        }

        fun build(c: Context, id: Int): RemoteViews {
            val p = prefs(c)
            val opts = AppWidgetManager.getInstance(c).getAppWidgetOptions(id)
            val wide = opts.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH) >= WIDE_DP
            val v = RemoteViews(
                c.packageName,
                if (wide) R.layout.mycash_w_medium else R.layout.mycash_w_small
            )

            val net = p.getString("netText", "0") ?: "0"
            val cur = p.getString("cur", "") ?: ""
            v.setTextViewText(R.id.mycash_net, if (cur.isEmpty()) net else "$net $cur")
            val zero = p.getBoolean("netZero", true)
            val up = p.getBoolean("netUp", true)
            v.setTextColor(
                R.id.mycash_net,
                c.resources.getColor(
                    if (zero) R.color.mycash_w_mut
                    else if (up) R.color.mycash_w_pos
                    else R.color.mycash_w_neg
                )
            )

            val has = p.getBoolean("hasLast", false)
            val label = p.getString("lastLabel", "") ?: ""
            val amt = p.getString("lastAmtText", "") ?: ""
            val txId = p.getString("lastId", "") ?: ""
            if (wide) {
                v.setTextViewText(
                    R.id.mycash_last,
                    if (has) "$label · $amt $cur" else c.getString(R.string.mycash_w_empty)
                )
            }
            v.setViewVisibility(R.id.mycash_repeat, if (has) View.VISIBLE else View.GONE)

            v.setOnClickPendingIntent(R.id.mycash_voice, open(c, "voice", "", 1))
            v.setOnClickPendingIntent(R.id.mycash_add, open(c, "add", "", 2))
            v.setOnClickPendingIntent(R.id.mycash_repeat, open(c, "repeat", txId, 3))
            v.setOnClickPendingIntent(R.id.mycash_root, open(c, "add", "", 4))
            return v
        }
    }
}
