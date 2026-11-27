# Reglas para la versión de publicación (R8 reduce el tamaño del APK).
# TensorFlow Lite: la aceleración por GPU es opcional y no se incluye; se evitan avisos.
-dontwarn org.tensorflow.lite.gpu.**
-keep class org.tensorflow.lite.** { *; }
