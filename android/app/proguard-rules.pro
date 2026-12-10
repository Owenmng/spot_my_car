# --- Flutter / Dart ---
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugins.** { *; }
-keep class io.flutter.embedding.** { *; }
-dontwarn io.flutter.**

# --- TensorFlow Lite (CPU + GPU delegates) ---
-keep class org.tensorflow.lite.** { *; }
-dontwarn org.tensorflow.lite.**

# --- Firebase / Google Play services / AdMob ---
# Ces bibliothèques fournissent leurs propres règles : on ne les garde plus en entier,
# sinon R8 ne peut rien optimiser (Play demande au moins 25 % d'obscurcissement).
-dontwarn com.google.firebase.**
-dontwarn com.google.android.gms.**

# --- Gson ---
-keep class sun.misc.Unsafe { *; }
-dontwarn com.google.gson.**

# flutter_local_notifications : sérialisation Gson des notifications programmées
-keep class com.dexterous.** { *; }
-keepattributes Signature
-keep class com.google.gson.reflect.TypeToken { *; }
-keep class * extends com.google.gson.reflect.TypeToken
