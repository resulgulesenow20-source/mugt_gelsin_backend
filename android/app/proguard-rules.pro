# Preserve Flutter embedding and plugin registration while letting R8 optimize & obfuscate
-keep class com.gelsin.app.MainActivity { *; }
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.embedding.** { *; }
-keep class io.flutter.plugins.** { *; }

# Keep annotations and generic signatures needed by Firebase/Gson/AndroidX reflection
-keepattributes *Annotation*,Signature,InnerClasses,EnclosingMethod

# Suppress harmless missing-class warnings from transitive libraries during R8 shrinking
-dontwarn com.google.errorprone.annotations.**
-dontwarn javax.annotation.**
-dontwarn org.codehaus.mojo.animal_sniffer.**
-dontwarn com.google.android.play.core.**
-keep class com.android.installreferrer.** { *; }
