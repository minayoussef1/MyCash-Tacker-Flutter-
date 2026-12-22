# (529) قواعد R8 — الحد الأدنى اللي بيخلي التطبيق يفتح بعد التصغير.
#
# الهدف: نقلل الحجم من غير ما نكسر أي حاجة بتشتغل بالانعكاس (reflection)
# أو بالاسم. القواعد دي متحفظة أكتر من اللازم عن قصد: حجم أكبر شوية أهون
# بكتير من تطبيق بيكرش أول ما يفتح.

# ---- Flutter نفسه ----
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }
-dontwarn io.flutter.embedding.**

# ---- جسر الـplugins (بتتنادى من الـengine) ----
-keep class io.flutter.plugin.** { *; }
-keepclassmembers class * {
    @io.flutter.plugin.common.PluginRegistry$Registrar *;
}

# ---- كلاسـات جسرنا في native/ (بتتربط بالاسم من MainActivity) ----
-keep class **.SmsBridge { *; }
-keep class **.SmsReceiver { *; }
-keep class **.NotifBridge { *; }
-keep class **.NotifListener { *; }
-keep class **.WidgetBridge { *; }
-keep class **.MyCashWidgetProvider { *; }
-keep class **.TtsBridge { *; }
-keep class **.VoiceBridge { *; }
-keep class **.DevBridge { *; }

# ---- مكتبات بتستخدم انعكاس ----
-keep class com.google.android.gms.** { *; }
-dontwarn com.google.android.gms.**
-keep class com.google.gson.** { *; }
-keep class com.dexterous.** { *; }
-keep class com.baseflow.** { *; }
-dontwarn com.baseflow.**

# ---- سلوك Kotlin/Java اللي R8 بيشيله افتراضيًا ----
-keepattributes Signature
-keepattributes *Annotation*
-keepattributes EnclosingMethod
-keepattributes InnerClasses
-keepclassmembers class * {
    @androidx.annotation.Keep *;
}
-keep class kotlin.Metadata { *; }

# ---- منع تحذيرات بتوقف البناء ----
-dontwarn javax.annotation.**
-dontwarn org.jetbrains.annotations.**
