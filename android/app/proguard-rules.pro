# Keep Flutter's reflection-invoked plugin registrant and AndroidX startup
# initializers under R8 full mode (AGP 9+).
-keep class io.flutter.plugins.GeneratedPluginRegistrant { *; }
-keep class * implements androidx.startup.Initializer {
    <init>();
}
