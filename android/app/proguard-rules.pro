# App chết màn hình đen ở bản release vì 2 lý do, cả hai đều do R8:
#
# 1) package:jni (shared_preferences 2.5.x) tìm method bằng chữ ký JVM hardcode
#    trong code Dart: getAll(Ljava/lang/String;Ljava/util/List;Lkotlin/coroutines/Continuation;)
#    R8 đổi tên kotlin.coroutines.Continuation → q1/d → GetMethodID thất bại với
#    NoSuchMethodError trước khi runApp() chạy.
# 2) R8 cắt mất phần thân của SharedPreferencesApiRegistrar (flutter/flutter#153075).
#
# Tự được Flutter thêm vào proguardFiles khi file này tồn tại.
-dontobfuscate
-keep class io.flutter.plugins.sharedpreferences.** { *; }
