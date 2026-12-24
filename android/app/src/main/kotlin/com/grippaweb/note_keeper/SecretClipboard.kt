package com.grippaweb.note_keeper

import android.content.ClipData
import android.content.ClipboardManager
import android.content.Context
import android.os.PersistableBundle
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel

/** Copies a text that Android must not show in its previews. */
class SecretClipboard(context: Context, messenger: BinaryMessenger) {
    init {
        val clipboard = context.getSystemService(Context.CLIPBOARD_SERVICE) as ClipboardManager
        MethodChannel(messenger, "com.grippaweb.note_keeper/clipboard")
            .setMethodCallHandler { call, result ->
                if (call.method == "copySecret") {
                    val clip = ClipData.newPlainText("", call.arguments as String)
                    // Read by Android 13 and later, ignored by earlier versions
                    clip.description.extras = PersistableBundle().apply {
                        putBoolean("android.content.extra.IS_SENSITIVE", true)
                    }
                    clipboard.setPrimaryClip(clip)
                    result.success(null)
                } else {
                    result.notImplemented()
                }
            }
    }
}
