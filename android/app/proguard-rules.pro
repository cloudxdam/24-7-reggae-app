# Prevent R8 from removing reflection/JNI calls from audio_service, just_audio, and audio_session
-keep class com.ryanheise.** { *; }

# Keep androidx.media classes for MediaStyle notifications
-keep class androidx.media.** { *; }