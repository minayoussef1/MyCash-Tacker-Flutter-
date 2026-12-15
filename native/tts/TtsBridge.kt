package __PKG__

import android.app.Activity
import android.os.Handler
import android.os.Looper
import android.speech.tts.TextToSpeech
import android.speech.tts.UtteranceProgressListener
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.util.Locale

/// (296) جسر الكلام: واجهة صغيرة على محرك الكلام المدمج في أندرويد.
///
/// مفيش أي صوت جوه التطبيق — اللي بيتولد على الجهاز بمحركه.
/// الطرق:
///   available {lang} → Boolean: هل فيه صوت للغة دي على الجهاز؟
///   speak {text, lang} → بيتكلم (بيقطع أي كلام شغال) وبيرجع true لو المحرك
///                        استلم الكلام فعلًا. محرك مش جاهز = false، مش true.
///   speakWait {text, lang} → نفس speak بس بيرجع لما الكلام يخلص فعلًا
///                        (onDone)، عشان اللي بعده (فتح المايك) يبقى بعد
///                        آخر كلمة مش قبلها.
///   stop → بيسكت (وبيفشّل أي speakWait معلّق)
/// أي فشل بيرجع false بهدوء، ومش بيرمي حاجة على Dart.
object TtsBridge {
    private const val CHANNEL = "mycash/tts"
    private const val UTTERANCE = "mycash"
    private const val MAX_WAIT_MS = 30000L

    private var engine: TextToSpeech? = null
    private var ready = false
    private var inited = false
    private val main = Handler(Looper.getMainLooper())

    /// نداء speakWait اللي مستني onDone. واحد بس في نفس الوقت.
    private var pending: MethodChannel.Result? = null
    private var pendingId: String? = null

    fun attach(activity: Activity, flutterEngine: FlutterEngine) {
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result ->
                activity.runOnUiThread {
                    when (call.method) {
                        "available" -> {
                            val lang = call.argument<String>("lang") ?: "ar"
                            ensure(activity) {
                                val out = HashMap<String, Any>()
                                val tts = engine
                                if (tts == null || !ready) {
                                    out["ok"] = false
                                    out["reason"] = "init_failed"
                                    result.success(out)
                                    return@ensure
                                }
                                val loc = localeFor(lang)
                                val code = try {
                                    tts.isLanguageAvailable(loc)
                                } catch (e: Exception) {
                                    TextToSpeech.LANG_NOT_SUPPORTED
                                }
                                val ok = code >= TextToSpeech.LANG_AVAILABLE
                                out["ok"] = ok
                                if (!ok) {
                                    out["reason"] = if (code == TextToSpeech.LANG_MISSING_DATA)
                                        "missing_data" else "no_language"
                                }
                                result.success(out)
                            }
                        }
                        "speak" -> {
                            val text = call.argument<String>("text") ?: ""
                            val lang = call.argument<String>("lang") ?: "ar"
                            ensure(activity) {
                                result.success(say(text, lang, wait = false))
                            }
                        }
                        "speakWait" -> {
                            val text = call.argument<String>("text") ?: ""
                            val lang = call.argument<String>("lang") ?: "ar"
                            ensure(activity) {
                                val ok = say(text, lang, wait = true)
                                if (ok) {
                                    pending = result
                                    pendingId = UTTERANCE
                                    // شبكة أمان: لو onDone مجاش لأي سبب
                                    main.postDelayed({
                                        if (pending === result) finishPending(false)
                                    }, MAX_WAIT_MS)
                                } else {
                                    result.success(false)
                                }
                            }
                        }
                        "stop" -> {
                            try {
                                engine?.stop()
                            } catch (_: Exception) {
                            }
                            finishPending(false)
                            result.success(true)
                        }
                        else -> result.notImplemented()
                    }
                }
            }
    }

    private fun localeFor(lang: String): Locale =
        Locale.forLanguageTag(if (lang == "ar") "ar-EG" else "en-US")

    /// بيتكلم ويرجع true بس لو المحرك جاهز واستلم النص.
    private fun say(text: String, lang: String, wait: Boolean): Boolean {
        val tts = engine
        if (tts == null || !ready || text.isEmpty()) return false
        return try {
            tts.language = localeFor(lang)
            tts.setSpeechRate(0.95f)
            tts.setPitch(1.0f)
            val code = tts.speak(text, TextToSpeech.QUEUE_FLUSH, null, UTTERANCE)
            code == TextToSpeech.SUCCESS
        } catch (e: Exception) {
            false
        }
    }

    /// بينفّذ نداء speakWait مرة واحدة بس، وبيرجّع الرد على الـUI thread.
    private fun finishPending(ok: Boolean) {
        val r = pending ?: return
        pending = null
        pendingId = null
        main.post { r.success(ok) }
    }

    /// بيعمل المحرك أول مرة بس. `then` بيتنفذ لما يبقى جاهز؛ لو التهيئة فشلت
    /// بننفذها برضك بس المحرك هيفضل null فالنتيجة تبقى false.
    private fun ensure(activity: Activity, then: () -> Unit) {
        if (inited) {
            then()
            return
        }
        inited = true
        engine = TextToSpeech(activity) { status ->
            ready = status == TextToSpeech.SUCCESS
            if (ready) {
                // (355) لازم نعرف امتى الكلام خلص: من غيره المايك بيفتح قبل
                // آخر كلمة والتطبيق بيسمع نفسه.
                engine?.setOnUtteranceProgressListener(
                    object : UtteranceProgressListener() {
                        override fun onStart(utteranceId: String?) {}

                        override fun onDone(utteranceId: String?) {
                            if (utteranceId == pendingId) finishPending(true)
                        }

                        @Deprecated("Deprecated in Java")
                        override fun onError(utteranceId: String?) {
                            if (utteranceId == pendingId) finishPending(false)
                        }

                        override fun onError(utteranceId: String?, errorCode: Int) {
                            if (utteranceId == pendingId) finishPending(false)
                        }
                    }
                )
            }
            then()
        }
    }
}
