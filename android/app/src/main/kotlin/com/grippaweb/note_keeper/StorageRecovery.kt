package com.grippaweb.note_keeper

import android.app.KeyguardManager
import android.content.Context
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import java.io.IOException
import java.security.GeneralSecurityException
import java.security.KeyStore

/**
 * Replaces a key of the Android Keystore that no longer works, for example
 * because the screen lock was removed. flutter_secure_storage 11 cannot do it:
 * with `resetOnError` it repeats the same failed attempt until it crashes.
 *
 * The names below are those used by the library for its default namespace:
 * check them when it is updated.
 */
class StorageRecovery(private val context: Context, messenger: BinaryMessenger) {
    init {
        MethodChannel(messenger, "com.grippaweb.note_keeper/storage")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "hasScreenLock" -> result.success(hasScreenLock())
                    "reset" -> try {
                        reset()
                        result.success(null)
                    } catch (error: GeneralSecurityException) {
                        result.error("reset", error.message, null)
                    } catch (error: IOException) {
                        result.error("reset", error.message, null)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun hasScreenLock(): Boolean =
        (context.getSystemService(Context.KEYGUARD_SERVICE) as KeyguardManager).isDeviceSecure

    private fun reset() {
        val keyStore = KeyStore.getInstance("AndroidKeyStore")
        keyStore.load(null)
        val alias = "${context.packageName}.FlutterSecureStoragePluginKey"
        if (keyStore.containsAlias(alias)) keyStore.deleteEntry(alias)

        for (name in PREFERENCES) {
            context.getSharedPreferences(name, Context.MODE_PRIVATE).edit().clear().commit()
        }
    }

    private companion object {
        val PREFERENCES = listOf(
            "FlutterSecureStorage",
            "FlutterSecureKeyStorage",
            "FlutterSecureStorageConfiguration",
            "FlutterSecureStorageConfiguration:FlutterSecureStorage",
        )
    }
}
