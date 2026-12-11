# R8 / ProGuard rules for My Cash Tracker (phase 279).
#
# Deliberately conservative: whole plugin packages are kept instead of chasing
# individual members, so a plugin update cannot silently lose a class. Minify is
# on, resource shrinking is off (the workflow sets isShrinkResources = false),
# so nothing reached only by a resource name at runtime can disappear either.

-keepattributes Signature
-keepattributes *Annotation*
-keepattributes EnclosingMethod
-keepattributes InnerClasses
-keepattributes SourceFile,LineNumberTable

# --- Flutter engine / embedding (the engine ships consumer rules; belt and braces)
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }
-dontwarn io.flutter.**

# --- Our own Kotlin: MainActivity, SMS bridge + receiver, widget provider, voice bridge
-keep class com.mycash.app.mycash.** { *; }

# --- NotificationListenerService: the system creates it from its class name in
#     the manifest, so it must survive R8 even if nothing in the app references it
-keep class * extends android.service.notification.NotificationListenerService { <init>(...); }
-keepclassmembers class * extends android.service.notification.NotificationListenerService { *; }
-keep class * extends android.content.BroadcastReceiver { <init>(...); }

# --- flutter_local_notifications: GSON models + receivers are looked up by name
-keep class com.dexterous.** { *; }
-keep class com.google.gson.** { *; }
-keep class * extends com.google.gson.TypeAdapter
-keep class * implements com.google.gson.TypeAdapterFactory
-keep class * implements com.google.gson.JsonSerializer
-keep class * implements com.google.gson.JsonDeserializer
-keepclassmembers,allowobfuscation class * { @com.google.gson.annotations.SerializedName <fields>; }
-dontwarn com.google.gson.**

# --- workmanager: Worker classes are instantiated from their class name
-keep class androidx.work.** { *; }
-keep class * extends androidx.work.ListenableWorker { <init>(...); }
-keep class * extends androidx.work.Worker { <init>(...); }
-keep class * extends androidx.work.CoroutineWorker { <init>(...); }
-keep class be.tramckrijte.workmanager.** { *; }
-dontwarn androidx.work.**

# --- speech_to_text
-keep class com.csdcorp.speech_to_text.** { *; }
-dontwarn com.csdcorp.speech_to_text.**

# --- permission_handler
-keep class com.baseflow.permissionhandler.** { *; }

# --- flutter_secure_storage
-keep class com.it_nomads.fluttersecurestorage.** { *; }

# --- other plugins in use: share_plus, connectivity_plus, path_provider,
#     package_info_plus, image_picker, url_launcher
-keep class dev.fluttercommunity.plus.** { *; }
-keep class io.flutter.plugins.imagepicker.** { *; }
-keep class io.flutter.plugins.connectivity.** { *; }
-keep class io.flutter.plugins.pathprovider.** { *; }
-keep class io.flutter.plugins.packageinfo.** { *; }
-keep class io.flutter.plugins.urllauncher.** { *; }
-keep class io.flutter.plugins.share.** { *; }

# --- optional classes referenced by transitive libraries but not shipped
-dontwarn javax.annotation.**
-dontwarn javax.lang.model.**
-dontwarn org.checkerframework.**
-dontwarn com.google.errorprone.annotations.**
-dontwarn org.bouncycastle.**
-dontwarn org.conscrypt.**
-dontwarn org.openjsse.**
-dontwarn java.lang.invoke.**
