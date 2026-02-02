# Firebase and MLKit keep rules
-keep class com.google.mlkit.vision.text.** { *; }
-keep class com.google.firebase.** { *; }
-keep class com.google.android.gms.** { *; }

# Firebase Analytics and other Firebase modules keep rules
-keep class com.google.firebase.analytics.** { *; }
-keep class com.google.firebase.messaging.** { *; }

# Don't strip out core classes needed for Firebase and MLKit
-dontwarn com.google.firebase.**
-dontwarn com.google.mlkit.**

# Keep classes for multiDex
-keep class androidx.multidex.** { *; }
