# Flutter/Dart specific
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.**  { *; }
-dontwarn io.flutter.embedding.**

# Razorpay
-keepclassmembers class * {
    @android.webkit.JavascriptInterface <methods>;
}
-keepattributes JavascriptInterface
-keepattributes *Annotation*
-dontwarn com.razorpay.**
-keep class com.razorpay.** {*;}

# OkHttp / Retrofit
-dontwarn okhttp3.**
-dontwarn okio.**

# Keep Supabase/HTTP related
-keep class com.google.** { *; }
