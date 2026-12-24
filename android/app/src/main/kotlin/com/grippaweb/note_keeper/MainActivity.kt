package com.grippaweb.note_keeper

import android.os.Bundle
import android.view.WindowManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine

class MainActivity : FlutterActivity() {
    private var updateInstaller: UpdateInstaller? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // Keeps the notes out of screenshots and of the list of recent apps
        window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        StorageRecovery(this, flutterEngine.dartExecutor.binaryMessenger)
        SecretClipboard(this, flutterEngine.dartExecutor.binaryMessenger)
        updateInstaller = UpdateInstaller(this, flutterEngine.dartExecutor.binaryMessenger)
    }

    override fun onResume() {
        super.onResume()
        updateInstaller?.onActivityResumed()
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        updateInstaller?.dispose()
        updateInstaller = null
        super.cleanUpFlutterEngine(flutterEngine)
    }
}
