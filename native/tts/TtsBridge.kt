package __PKG__

import android.app.Activity
import android.speech.tts.TextToSpeech
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.util.Locale

/// (296) جسر الكلام: واجهة صغيرة على محرك الكلام المدمج في أندرويد.
///
/// مفيش أي صوت جوه التطبيق — اللي بيتولد على الجهاز بمحركه.
/// الطرق:
///   available {lang} → Boolean: هل فيه صوت للغة دي على الجهاز؟
///   speak {text, lang} → بيتكلم (بيقطع أي كلام شغال)
///   stop → بيسكت
/// أي فشل بيرجع false/null بهدوء، ومش بيرمي حاجة على Dart.
object TtsBridge {
    private const val CHANNEL = "mycash/tts"
    private var engine: TextToSpeech? = null
    private var ready = false
    private var inited = false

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
                                val loc = Locale.forLanguageTag(
                                    if (lang == "ar") "ar-EG" else "en-US"
                                )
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
                                try {
                                    val loc = Locale.forLanguageTag(
                                        if (lang == "ar") "ar-EG" else "en-US"
                                    )
                                    engine?.language = loc
                                    engine?.setSpeechRate(0.95f)
                                    engine?.setPitch(1.0f)
                                    engine?.speak(text, TextToSpeech.QUEUE_FLUSH, null, "mycash")
                                    result.success(true)
                                } catch (e: Exception) {
                                    result.success(false)
                                }
                            }
                        }
                        "stop" -> {
                            try {
                                engine?.stop()
                            } catch (_: Exception) {
                            }
                            result.success(true)
                        }
                        else -> result.notImplemented()
                    }
                }
            }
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
            then()
        }
    }
}
