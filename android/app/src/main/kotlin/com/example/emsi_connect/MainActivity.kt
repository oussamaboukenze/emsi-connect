package com.example.emsi_connect

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val prefs = getSharedPreferences("emsi_tasks", MODE_PRIVATE)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "emsi/tasks").setMethodCallHandler { call, result ->
            when (call.method) {
                "load" -> result.success(prefs.getString("tasks", null))
                "save" -> {
                    val data = call.arguments as? String
                    if (data == null) result.error("INVALID", "Données absentes", null)
                    else if (prefs.edit().putString("tasks", data).commit()) result.success(null)
                    else result.error("SAVE", "Sauvegarde impossible", null)
                }
                else -> result.notImplemented()
            }
        }
    }
}
