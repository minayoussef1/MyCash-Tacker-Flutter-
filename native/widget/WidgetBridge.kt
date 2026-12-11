package __PKG__

import android.app.Activity
import android.content.Context
import android.content.Intent
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/// (270) قناة الويدجت: Dart بيبعت الملخص هنا، وهنا بنبعتله الضغطة اللي فتحت
/// التطبيق أو اللي وصلت وهو شغال.
object WidgetBridge {
    private const val CH = "mycash/widget"
    private var channel: MethodChannel? = null
    private var pending: String? = null

    fun attach(activity: Activity, engine: FlutterEngine) {
        pending = readIntent(activity.intent)
        val ch = MethodChannel(engine.dartExecutor.binaryMessenger, CH)
        channel = ch
        ch.setMethodCallHandler { call, res ->
            when (call.method) {
                "summary" -> {
                    save(activity, call.arguments as? Map<*, *>)
                    res.success(true)
                }
                "take" -> {
                    val p = pending
                    pending = null
                    res.success(p)
                }
                else -> res.notImplemented()
            }
        }
    }

    /// التطبيق كان شغال في الخلفية واتفتح من الويدجت
    fun onNewIntent(intent: Intent?) {
        val v = readIntent(intent) ?: return
        pending = v
        try {
            channel?.invokeMethod("intent", v)
        } catch (_: Throwable) {
            // مفيش Dart جاهز — القيمة مستنية في pending
        }
    }

    private fun readIntent(i: Intent?): String? {
        val a = i?.getStringExtra("mycash_action") ?: return null
        val tx = i.getStringExtra("mycash_tx")
        return if (tx != null && tx.isNotEmpty()) "$a:$tx" else a
    }

    private fun save(ctx: Context, map: Map<*, *>?) {
        if (map == null) return
        val e = MyCashWidgetProvider.prefs(ctx).edit()
        e.putString("netText", "${map["netText"] ?: "0"}")
        e.putString("cur", "${map["cur"] ?: ""}")
        e.putBoolean("netUp", map["netUp"] != false)
        e.putBoolean("netZero", map["netZero"] == true)
        e.putBoolean("hasLast", map["hasLast"] == true)
        e.putString("lastLabel", "${map["lastLabel"] ?: ""}")
        e.putString("lastAmtText", "${map["lastAmtText"] ?: ""}")
        e.putString("lastId", "${map["lastId"] ?: ""}")
        e.apply()
        MyCashWidgetProvider.refreshAll(ctx)
    }
}
