package __PKG__

import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.Intent
import android.speech.RecognizerIntent
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/// جسر نافذة الصوت بتاعة النظام (ACTION_RECOGNIZE_SPEECH).
/// بيتستخدم لما خدمة التعرف جوه التطبيق مش ظاهرة للتطبيق.
/// بيرجّع أول جملة اتسمعت، أو null لو المستخدم قفل النافذة أو مفيش كلام.
/// أكواد الخطأ: no_activity (مفيش تطبيق بيرد على النافذة)، busy، start_failed،
/// recognizer_error (النافذة رجعت كود خطأ من عندها).
object VoiceBridge {
    private const val CHANNEL = "mycash/voice_intent"
    private const val REQ = 4721
    private var pending: MethodChannel.Result? = null

    fun attach(activity: Activity, engine: FlutterEngine) {
        MethodChannel(engine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "recognize" -> start(
                        activity,
                        call.argument<String>("lang") ?: "ar-EG",
                        call.argument<String>("prompt") ?: "",
                        result
                    )
                    else -> result.notImplemented()
                }
            }
    }

    private fun start(activity: Activity, lang: String, prompt: String, result: MethodChannel.Result) {
        if (pending != null) {
            result.error("busy", "recognizer dialog already open", null)
            return
        }
        val i = Intent(RecognizerIntent.ACTION_RECOGNIZE_SPEECH)
        i.putExtra(RecognizerIntent.EXTRA_LANGUAGE_MODEL, RecognizerIntent.LANGUAGE_MODEL_FREE_FORM)
        i.putExtra(RecognizerIntent.EXTRA_LANGUAGE, lang)
        i.putExtra(RecognizerIntent.EXTRA_MAX_RESULTS, 1)
        if (prompt.isNotEmpty()) i.putExtra(RecognizerIntent.EXTRA_PROMPT, prompt)
        pending = result
        try {
            activity.startActivityForResult(i, REQ)
        } catch (e: ActivityNotFoundException) {
            pending = null
            result.error("no_activity", "no app can handle ACTION_RECOGNIZE_SPEECH", null)
        } catch (e: Exception) {
            pending = null
            result.error("start_failed", e.toString(), null)
        }
    }

    /// بتتنادى من MainActivity.onActivityResult. true = الطلب بتاعنا.
    fun onResult(requestCode: Int, resultCode: Int, data: Intent?): Boolean {
        if (requestCode != REQ) return false
        val r = pending
        pending = null
        if (r == null) return true
        when (resultCode) {
            Activity.RESULT_OK -> {
                val list = data?.getStringArrayListExtra(RecognizerIntent.EXTRA_RESULTS)
                val first = if (list != null && list.size > 0) list[0] else null
                r.success(first)
            }
            Activity.RESULT_CANCELED -> r.success(null)
            else -> r.error("recognizer_error", "result code " + resultCode, null)
        }
        return true
    }
}
