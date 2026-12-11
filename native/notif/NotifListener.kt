package __PKG__

import android.app.Notification
import android.service.notification.NotificationListenerService
import android.service.notification.StatusBarNotification

/**
 * بيسمع إشعارات التطبيقات اللي المستخدم سمح بيها من إعدادات أندرويد.
 *
 * البوابة هنا، مش في Dart:
 *  - المراقبة مقفولة من التطبيق؟ مفيش أي حاجة بتتخزن، ولا حتى اسم التطبيق.
 *  - المراقبة شغالة وتطبيق مش من اختياره؟ بيتسجل اسمه بس للاكتشاف،
 *    والنص ما بيتقراش أصلاً.
 *  - مسموح؟ العنوان والنص بيتخزنوا في الصندوق (آخر 200) لحد ما التطبيق يسحبهم.
 */
class NotifListener : NotificationListenerService() {

    override fun onNotificationPosted(sbn: StatusBarNotification?) {
        try {
            val s = sbn ?: return
            val pkg = s.packageName ?: return
            val ctx = applicationContext ?: return
            if (pkg == ctx.packageName) return

            // 1) المراقبة مقفولة: مفيش أي كتابة على القرص
            if (!NotifBridge.captureOn(ctx)) return

            val app = try {
                val pm = ctx.packageManager
                pm.getApplicationLabel(pm.getApplicationInfo(pkg, 0)).toString()
            } catch (e: Exception) {
                pkg
            }

            // 2) مش من اختياره: الاسم بس، والنص ما بيتقراش
            if (!NotifBridge.allowed(ctx, pkg)) {
                NotifBridge.noteSeen(ctx, pkg, app)
                return
            }

            // 3) مسموح: النص بيتخزن لحد ما التطبيق يسحبه
            val n = s.notification ?: return
            val ex = n.extras ?: return
            val title = ex.getCharSequence(Notification.EXTRA_TITLE)?.toString() ?: ""
            var text = ex.getCharSequence(Notification.EXTRA_TEXT)?.toString() ?: ""
            if (text.isEmpty()) {
                text = ex.getCharSequence(Notification.EXTRA_BIG_TEXT)?.toString() ?: ""
            }
            if (text.isEmpty()) {
                text = ex.getCharSequence(Notification.EXTRA_SUMMARY_TEXT)?.toString() ?: ""
            }
            val body = if (text.isNotEmpty()) text else title
            if (body.isEmpty()) {
                NotifBridge.noteSeen(ctx, pkg, app)
                return
            }
            NotifBridge.noteSeen(ctx, pkg, app)
            NotifBridge.push(ctx, pkg, app, title, body)
        } catch (e: Exception) {
            // أي إشعار بشكل غريب بيتعدّى، مفيش كراش
        }
    }
}
