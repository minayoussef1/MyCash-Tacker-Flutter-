package __PKG__

import android.content.Context
import android.os.Build

/** معلومات الجهاز والنسخة اللي بتتحط مع كل خطأ في سجل الأخطاء. */
object DevBridge {
    fun info(ctx: Context): Map<String, String> {
        val out = HashMap<String, String>()
        out["device"] = "${Build.MANUFACTURER} ${Build.MODEL}".trim()
        out["brand"] = Build.BRAND ?: ""
        out["android"] = "Android ${Build.VERSION.RELEASE} (SDK ${Build.VERSION.SDK_INT})"
        try {
            val pm = ctx.packageManager
            val pi = pm.getPackageInfo(ctx.packageName, 0)
            out["app"] = pi.versionName ?: ""
            val code = if (Build.VERSION.SDK_INT >= 28) pi.longVersionCode else pi.versionCode.toLong()
            out["code"] = code.toString()
            out["pkg"] = ctx.packageName
        } catch (e: Exception) {
            out["app"] = ""
            out["code"] = ""
        }
        return out
    }
}
