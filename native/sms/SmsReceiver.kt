package __PKG__

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.provider.Telephony

/// بيستقبل الرسائل اللي بتوصل والتطبيق مقفول ويحطها في الطابور.
/// مش بيسجل أي حركة، ومش بيعمل أي إشعار.
class SmsReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context?, intent: Intent?) {
        if (context == null || intent == null) return
        if (intent.action != Telephony.Sms.Intents.SMS_RECEIVED_ACTION) return
        try {
            val parts = Telephony.Sms.Intents.getMessagesFromIntent(intent) ?: return
            val body = StringBuilder()
            var sender = ""
            for (p in parts) {
                if (sender.isEmpty()) sender = p.originatingAddress ?: ""
                body.append(p.messageBody ?: "")
            }
            if (body.isNotEmpty()) SmsBridge.enqueue(context, sender, body.toString())
        } catch (e: Exception) {
            // رسالة مش مقروءة: بنتجاهلها
        }
    }
}
