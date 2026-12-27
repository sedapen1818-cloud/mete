package com.aluvizyon.aluvizyon

import android.annotation.SuppressLint
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    // Ücretsiz denemenin aynı telefonda bir kez verilmesi için.
    @SuppressLint("HardwareIds")
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "aluvizyon/cihaz").setMethodCallHandler { cagri, sonuc ->
            if (cagri.method == "kimlik") {
                sonuc.success(Settings.Secure.getString(contentResolver, Settings.Secure.ANDROID_ID))
            } else {
                sonuc.notImplemented()
            }
        }
    }
}
