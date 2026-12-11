package __PKG__

import android.content.Context
import android.content.Intent
import android.provider.Settings
import org.json.JSONArray
import org.json.JSONObject

/**
 * صندوق الإشعارات + البوابة.
 *
 * القاعدة اللي بتحمي المستخدم: مفيش نص إشعار بيتكتب على القرص غير لما
 * تكون المراقبة شغالة والتطبيق ده مسموح. تطبيق مش مسموح بيتسجل اسمه بس
 * (عشان يظهر في شاشة الاختيار) من غير أي نص.
 *
 * اللي بيتحفظ:
 *  - q: آخر 200 إشعار للتطبيقات المسموحة بس (عنوان + نص).
 *  - seen: "باكدج\u0001اسم" للتطبيقات اللي ظهرت — من غير أي نص.
 *  - on / pick: نسخة من اختيار المستخدم، عشان الخدمة تعرف تقرر وهي شغالة
 *    في الخلفية من غير ما تحتاج التطبيق مفتوح.
 */
object NotifBridge {
    private const val PREFS = "mycash_notif"
    private const val KEY = "q"
    private const val SEEN = "seen"
    private const val ON = "on"
    private const val PICK = "pick"
    private const val CAP = 200

    // نسخة قاعدة التخزين: أي ترقية بتغيّر القواعد بتمسح اللي اتخزن بالقواعد القديمة
    private const val VER = "v"
    private const val VER_NOW = 2
    private const val SEP = "\u0001"

    private fun prefs(ctx: Context) =
        ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE)

    /** الخدمة مفعّلة من إعدادات النظام؟ */
    fun enabled(ctx: Context): Boolean {
        val flat = try {
            Settings.Secure.getString(ctx.contentResolver, "enabled_notification_listeners")
        } catch (e: Exception) {
            null
        } ?: return false
        val me = ctx.packageName
        return flat.split(":").any { it.contains(me) }
    }

    /** نسخة اختيار المستخدم جاية من التطبيق: on + قائمة الباكدجات (null = الكل). */
    fun configure(ctx: Context, on: Boolean, picked: List<String>?) {
        try {
            val p0 = prefs(ctx)
            // قبل كده كانت القواعد أوسع (كان بيتخزن نص كل الإشعارات). أي حاجة
            // اتخزنت تحت القواعد القديمة بتتمسح مرة واحدة قبل أول سحب.
            if (p0.getInt(VER, 0) < VER_NOW) {
                p0.edit().remove(KEY).remove(SEEN).putInt(VER, VER_NOW).apply()
            }
            val e = prefs(ctx).edit().putBoolean(ON, on)
            if (picked == null) e.remove(PICK) else e.putString(PICK, picked.joinToString(SEP))
            e.apply()
            // قفل المراقبة = بنمسح اللي اتخزن على طول
            if (!on) clear(ctx)
        } catch (e: Exception) {
        }
    }

    fun captureOn(ctx: Context): Boolean =
        try { prefs(ctx).getBoolean(ON, false) } catch (e: Exception) { false }

    private fun pickedSet(ctx: Context): Set<String>? {
        val v = try { prefs(ctx).getString(PICK, null) } catch (e: Exception) { null }
        if (v.isNullOrEmpty()) return null
        return v.split(SEP).filter { it.isNotEmpty() }.toSet()
    }

    /** هل التطبيق ده مسموح دلوقتي؟ (المراقبة شغالة + من الاختيار أو الكل) */
    fun allowed(ctx: Context, pkg: String): Boolean {
        if (!captureOn(ctx)) return false
        val p = pickedSet(ctx) ?: return true
        return p.contains(pkg)
    }

    /** تسجيل ظهور تطبيق (اسم بس، من غير نص) عشان شاشة الاختيار تتملى. */
    fun noteSeen(ctx: Context, pkg: String, app: String) {
        try {
            val p = prefs(ctx)
            val cur = p.getStringSet(SEEN, emptySet()) ?: emptySet()
            val key = "$pkg$SEP$app"
            // بنستبدل القديم لو الاسم اتغيّر
            val next = cur.filterNot { it.substringBefore(SEP) == pkg }.toMutableSet()
            next.add(key)
            p.edit().putStringSet(SEEN, next).apply()
        } catch (e: Exception) {
        }
    }

    fun push(ctx: Context, pkg: String, app: String, title: String, body: String) {
        try {
            val p = prefs(ctx)
            val arr = try {
                JSONArray(p.getString(KEY, "[]"))
            } catch (e: Exception) {
                JSONArray()
            }
            val o = JSONObject()
            o.put("pkg", pkg)
            o.put("app", app)
            o.put("title", title)
            o.put("body", body)
            o.put("at", System.currentTimeMillis())
            arr.put(o)
            val start = if (arr.length() > CAP) arr.length() - CAP else 0
            val trimmed = JSONArray()
            for (i in start until arr.length()) trimmed.put(arr.get(i))
            p.edit().putString(KEY, trimmed.toString()).apply()
        } catch (e: Exception) {
            // إشعار مش مفهوم = بنعديه
        }
    }

    fun drain(ctx: Context): List<Map<String, Any>> {
        val p = prefs(ctx)
        val arr = try {
            JSONArray(p.getString(KEY, "[]"))
        } catch (e: Exception) {
            JSONArray()
        }
        p.edit().putString(KEY, "[]").apply()
        val out = ArrayList<Map<String, Any>>()
        for (i in 0 until arr.length()) {
            val o = arr.optJSONObject(i) ?: continue
            val m = HashMap<String, Any>()
            m["pkg"] = o.optString("pkg")
            m["app"] = o.optString("app")
            m["title"] = o.optString("title")
            m["body"] = o.optString("body")
            m["at"] = o.optLong("at")
            out.add(m)
        }
        return out
    }

    /** التطبيقات اللي ظهرت: باكدج + اسم بس. */
    fun seen(ctx: Context): List<Map<String, String>> {
        val out = ArrayList<Map<String, String>>()
        try {
            val cur = prefs(ctx).getStringSet(SEEN, emptySet()) ?: emptySet()
            for (k in cur) {
                val pkg = k.substringBefore(SEP)
                if (pkg.isEmpty()) continue
                val m = HashMap<String, String>()
                m["pkg"] = pkg
                m["app"] = k.substringAfter(SEP, pkg)
                out.add(m)
            }
        } catch (e: Exception) {
        }
        return out
    }

    /** مسح كل اللي اتخزن: النصوص وأسماء التطبيقات. */
    fun clear(ctx: Context) {
        try {
            prefs(ctx).edit().remove(KEY).remove(SEEN).apply()
        } catch (e: Exception) {
        }
    }

    /** بيفتح شاشة "الوصول للإشعارات" في إعدادات أندرويد. */
    fun openSettings(ctx: Context) {
        try {
            val i = Intent(Settings.ACTION_NOTIFICATION_LISTENER_SETTINGS)
            i.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            ctx.startActivity(i)
        } catch (e: Exception) {
            // بعض الأجهزة القديمة مش عندها الشاشة دي
        }
    }
}
