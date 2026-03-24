# AutoValue
-keep class com.google.auto.value.** { *; }

# OpenTelemetry (source of the issue)
-keep class io.opentelemetry.** { *; }

# Suppress warnings
-dontwarn com.google.auto.value.**
-dontwarn io.opentelemetry.**

-dontwarn com.google.auto.value.AutoValue$CopyAnnotations