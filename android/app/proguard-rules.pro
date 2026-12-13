# Watcher release (R8) keep rules.
# Wired in android/app/build.gradle.kts next to proguard-android-optimize.txt.

# ---------------------------------------------------------------------------
# flutter_local_notifications
# The plugin stores scheduled notifications as JSON through Gson and restores
# them by reflection after a reboot. If these classes or their generic type
# information are stripped, scheduled reminders are silently lost.
# ---------------------------------------------------------------------------
-keep class com.dexterous.flutterlocalnotifications.** { *; }

# Gson (reflection-based serialisation)
-keepattributes Signature
-keepattributes *Annotation*
-dontwarn sun.misc.**
-keep class * extends com.google.gson.TypeAdapter
-keep class * implements com.google.gson.TypeAdapterFactory
-keep class * implements com.google.gson.JsonSerializer
-keep class * implements com.google.gson.JsonDeserializer
-keepclassmembers,allowobfuscation class * {
    @com.google.gson.annotations.SerializedName <fields>;
}
-keep,allowobfuscation,allowshrinking class com.google.gson.reflect.TypeToken
-keep,allowobfuscation,allowshrinking class * extends com.google.gson.reflect.TypeToken
