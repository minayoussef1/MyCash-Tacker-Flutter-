package __PKG__

import android.app.Activity
import android.os.Build
import android.view.Display
import android.view.Surface
import android.view.SurfaceView
import android.view.View
import android.view.ViewGroup
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/// (554) معدل تحديث الشاشة: الجسر بيقرا أوضاع العرض من النظام، وبيطلب
/// المعدل اللي النظام شغال بيه فعلًا — مش أعلى معدل.
///
/// القرار (أنهي وضع، وأي معدل) في Dart: lib/core/perf/display_mode.dart،
/// ومتحرس باختبارات. الجسر رفيع عن قصد:
///   modes → {current: <modeId>, modes: [{id, w, h, rate}]}
///   apply {rate, id} → "surface" | "mode" | "none"
///
/// الترتيب: Surface.setFrameRate(rate, FIXED_SOURCE) على سطح العرض لو
/// اتلقط، وإلا preferredDisplayModeId للوضع اللي بنفس المقاس وبنفس المعدل.
/// الحالتين بيطلبوا نفس المعدل اللي الشاشة عليه، فمفيش أي إجبار على ١٢٠.
///
/// أي فشل بيرجع بهدوء ومش بيرمي حاجة على Dart: لو الجهاز أو النسخة مش
/// داعمة، التطبيق بيفضل زي ما هو.
object DisplayBridge {
    private const val CHANNEL = "mycash/display"

    fun attach(activity: Activity, flutterEngine: FlutterEngine) {
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result ->
                activity.runOnUiThread {
                    try {
                        when (call.method) {
                            "modes" -> result.success(readModes(activity))
                            "apply" -> result.success(
                                apply(
                                    activity,
                                    call.argument<Double>("rate"),
                                    call.argument<Int>("id"),
                                )
                            )
                            else -> result.notImplemented()
                        }
                    } catch (e: Throwable) {
                        if (call.method == "modes") result.success(null)
                        else result.success("none")
                    }
                }
            }
    }

    @Suppress("DEPRECATION")
    private fun displayOf(activity: Activity): Display? =
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) activity.display
        else activity.windowManager?.defaultDisplay

    private fun readModes(activity: Activity): Map<String, Any?>? {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M) return null
        val d = displayOf(activity) ?: return null
        val list = ArrayList<Map<String, Any?>>()
        for (m in d.supportedModes) {
            list.add(
                mapOf(
                    "id" to m.modeId,
                    "w" to m.physicalWidth,
                    "h" to m.physicalHeight,
                    "rate" to m.refreshRate.toDouble(),
                )
            )
        }
        return mapOf("current" to d.mode?.modeId, "modes" to list)
    }

    private fun apply(activity: Activity, rate: Double?, id: Int?): String {
        if (rate == null || rate <= 0.0) return "none"
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            val s = findSurface(activity)
            if (s != null && s.isValid) {
                try {
                    s.setFrameRate(
                        rate.toFloat(),
                        Surface.FRAME_RATE_COMPATIBILITY_FIXED_SOURCE,
                    )
                    return "surface"
                } catch (e: Throwable) {
                    // بنكمّل على وضع العرض
                }
            }
        }
        if (id != null && setPreferred(activity, id)) return "mode"
        return "none"
    }

    private fun setPreferred(activity: Activity, id: Int): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M) return false
        val w = activity.window ?: return false
        val lp = w.attributes
        if (lp.preferredDisplayModeId == id) return true
        lp.preferredDisplayModeId = id
        w.attributes = lp
        return true
    }

    private fun findSurface(activity: Activity): Surface? {
        val root = activity.window?.decorView ?: return null
        val sv = findSurfaceView(root, 0) ?: return null
        return sv.holder?.surface
    }

    private fun findSurfaceView(v: View, depth: Int): SurfaceView? {
        if (v is SurfaceView) return v
        if (depth > 8 || v !is ViewGroup) return null
        for (i in 0 until v.childCount) {
            val r = findSurfaceView(v.getChildAt(i), depth + 1)
            if (r != null) return r
        }
        return null
    }
}
