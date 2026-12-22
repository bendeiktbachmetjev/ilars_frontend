# Rules for the release build (the Flutter Gradle plugin adds this file itself).
#
# flutter_local_notifications stores the planned reminders as JSON with Gson
# 2.8.9, which has no rules of its own. Without these the release build strips
# the types Gson reads, and every reminder fails with "Missing type parameter".
# Copied from the plugin's example app (17.2.4).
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
