# Release builds are shrunk by R8. Google's ad library starts WorkManager
# when the app launches, and WorkManager creates its Room database by
# reflection through the no-argument constructor. R8 removes that
# constructor, so the app closed right after launch. Keep it.
# See https://github.com/googleads/googleads-mobile-flutter/issues/1532
-keep class androidx.work.impl.WorkDatabase_Impl { <init>(); }
-keepclassmembers class * extends androidx.room.RoomDatabase { <init>(); }
