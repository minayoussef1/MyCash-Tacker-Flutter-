package __PKG__

import android.Manifest
import android.content.Context
import android.content.pm.PackageManager
import android.database.Cursor
import android.os.Build
import android.provider.Telephony
import org.json.JSONArray
import org.json.JSONObject

/// قراءة رسائل البنك من صندوق الوارد + طابور للرسائل اللي بتوصل والتطبيق مقفول.
/// مفيش أي تسجيل هنا: بنخزّن نص الرسالة بس، والواجهة هي اللي بتسأل المستخدم.
object SmsBridge {
    private const val PREFS = "mycash_sms"
    private const val QUEUE = "queue"
    private const val MAX_QUEUE = 60
    private const val MAX_INBOX = 200
    private const val DAYS = 30

    fun granted(ctx: Context, perm: String): Boolean =
        if (Build.VERSION.SDK_INT >= 23) {
            ctx.checkSelfPermission(perm) == PackageManager.PERMISSION_GRANTED
        } else {
            ctx.packageManager.checkPermission(perm, ctx.packageName) == PackageManager.PERMISSION_GRANTED
        }

    fun canRead(ctx: Context): Boolean = granted(ctx, Manifest.permission.READ_SMS)

    fun enqueue(ctx: Context, sender: String, body: String) {
        if (body.isBlank()) return
        val prefs = ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        val arr = try {
            JSONArray(prefs.getString(QUEUE, "[]") ?: "[]")
        } catch (e: Exception) {
            JSONArray()
        }
        val item = JSONObject()
        item.put("sender", sender)
        item.put("body", body)
        item.put("ts", System.currentTimeMillis())
        arr.put(item)
        val out = JSONArray()
        val start = if (arr.length() > MAX_QUEUE) arr.length() - MAX_QUEUE else 0
        var i = start
        while (i < arr.length()) {
            out.put(arr.get(i))
            i++
        }
        prefs.edit().putString(QUEUE, out.toString()).apply()
    }

    private fun drainQueue(ctx: Context): JSONArray {
        val prefs = ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        val arr = try {
            JSONArray(prefs.getString(QUEUE, "[]") ?: "[]")
        } catch (e: Exception) {
            JSONArray()
        }
        prefs.edit().putString(QUEUE, "[]").apply()
        return arr
    }

    /// رسائل صندوق الوارد من المرسلين المعلنين بس، آخر 30 يوم.
    private fun scanInbox(ctx: Context, senders: List<String>): JSONArray {
        val out = JSONArray()
        if (senders.isEmpty() || !canRead(ctx)) return out
        val since = System.currentTimeMillis() - DAYS.toLong() * 86400000L
        val sel = StringBuilder("DATE >= ? AND (")
        val args = ArrayList<String>()
        args.add(since.toString())
        var i = 0
        for (s in senders) {
            val clean = s.trim().replace("%", "")
            if (clean.isEmpty()) continue
            if (i > 0) sel.append(" OR ")
            sel.append("ADDRESS LIKE ?")
            args.add("%" + clean + "%")
            i++
        }
        if (i == 0) return out
        sel.append(")")
        var c: Cursor? = null
        try {
            c = ctx.contentResolver.query(
                Telephony.Sms.Inbox.CONTENT_URI,
                arrayOf(Telephony.Sms.ADDRESS, Telephony.Sms.BODY, Telephony.Sms.DATE),
                sel.toString(),
                args.toTypedArray(),
                "DATE DESC"
            )
            if (c != null) {
                var n = 0
                while (c.moveToNext() && n < MAX_INBOX) {
                    val o = JSONObject()
                    o.put("sender", c.getString(0) ?: "")
                    o.put("body", c.getString(1) ?: "")
                    o.put("ts", c.getLong(2))
                    out.put(o)
                    n++
                }
            }
        } catch (e: Exception) {
            // صلاحية اتشالت أو صندوق مش متاح: بنرجع اللي في الطابور بس
        } finally {
            c?.close()
        }
        return out
    }

    /// (527) مسح أول تشغيل: مرة واحدة، بموافقة المستخدم، وبسقف.
    /// الأحدث الأول، وسقف كلي وسقف لكل مرسل — التليفون ممكن يكون فيه سنين
    /// رسايل، وإحنا محتاجين نعرف «عنده إيه» مش نقرا كل حاجة.
    fun scan(ctx: Context, senders: List<String>, days: Int, max: Int, perSender: Int): List<Map<String, Any>> {
        val res = ArrayList<Map<String, Any>>()
        if (senders.isEmpty() || !canRead(ctx) || max <= 0) return res
        val since = System.currentTimeMillis() - days.toLong() * 86400000L
        val sel = StringBuilder("DATE >= ? AND (")
        val args = ArrayList<String>()
        args.add(since.toString())
        var i = 0
        for (s in senders) {
            val clean = s.trim().replace("%", "")
            if (clean.isEmpty()) continue
            if (i > 0) sel.append(" OR ")
            sel.append("ADDRESS LIKE ?")
            args.add("%" + clean + "%")
            i++
        }
        if (i == 0) return res
        sel.append(")")
        val per = HashMap<String, Int>()
        var c: Cursor? = null
        try {
            c = ctx.contentResolver.query(
                Telephony.Sms.Inbox.CONTENT_URI,
                arrayOf(Telephony.Sms.ADDRESS, Telephony.Sms.BODY, Telephony.Sms.DATE),
                sel.toString(),
                args.toTypedArray(),
                "DATE DESC"
            )
            if (c != null) {
                while (c.moveToNext() && res.size < max) {
                    val sender = c.getString(0) ?: ""
                    val body = c.getString(1) ?: ""
                    if (body.isBlank()) continue
                    val key = sender.uppercase()
                    val n = per[key] ?: 0
                    if (n >= perSender) continue
                    per[key] = n + 1
                    val o = HashMap<String, Any>()
                    o["sender"] = sender
                    o["body"] = body
                    o["ts"] = c.getLong(2)
                    res.add(o)
                }
            }
        } catch (e: Exception) {
            // صلاحية اتشالت أو صندوق مش متاح: بنرجع اللي اتقرا
        } finally {
            c?.close()
        }
        return res
    }

    /// الطابور الأول وبعده صندوق الوارد، ومن غير تكرار.
    fun drain(ctx: Context, senders: List<String>): List<Map<String, Any>> {
        val res = ArrayList<Map<String, Any>>()
        val seen = HashSet<String>()
        val batches = arrayListOf(drainQueue(ctx), scanInbox(ctx, senders))
        for (arr in batches) {
            var i = 0
            while (i < arr.length()) {
                val o = arr.optJSONObject(i)
                i++
                if (o == null) continue
                val sender = o.optString("sender", "")
                val body = o.optString("body", "")
                if (body.isBlank()) continue
                val key = sender + "|" + body
                if (!seen.add(key)) continue
                val m = HashMap<String, Any>()
                m["sender"] = sender
                m["body"] = body
                m["ts"] = o.optLong("ts", 0L)
                res.add(m)
            }
        }
        return res
    }
}
