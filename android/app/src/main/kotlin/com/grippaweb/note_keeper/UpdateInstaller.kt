package com.grippaweb.note_keeper

import android.app.Activity
import android.app.PendingIntent
import android.content.ActivityNotFoundException
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.pm.PackageInstaller
import android.net.Uri
import android.os.Build
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.IOException
import kotlin.concurrent.thread

/**
 * Asks Android to install a new version of this app. Android shows its own
 * confirmation and accepts only packages signed with the same key.
 */
class UpdateInstaller(
    private val activity: Activity,
    messenger: BinaryMessenger,
) : BroadcastReceiver(), MethodChannel.MethodCallHandler {
    private val channel = MethodChannel(messenger, "com.grippaweb.note_keeper/update")
    private val statusAction = "${activity.packageName}.UPDATE_STATUS"
    private var pendingResult: MethodChannel.Result? = null
    private var currentSession = NO_SESSION
    private var confirmationShown = false

    init {
        val filter = IntentFilter(statusAction)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            activity.registerReceiver(this, filter, Context.RECEIVER_NOT_EXPORTED)
        } else {
            // Without the permission, declared in the manifest and reserved to
            // this app, any other app could send a false status
            activity.registerReceiver(this, filter, statusAction, null)
        }
        channel.setMethodCallHandler(this)
    }

    fun dispose() {
        channel.setMethodCallHandler(null)
        activity.unregisterReceiver(this)
        pendingResult = null
    }

    /**
     * If the user refuses to let this app install packages, Android closes its
     * window without sending a status: the request would wait forever.
     */
    fun onActivityResumed() {
        if (!confirmationShown || Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        confirmationShown = false
        if (pendingResult == null || activity.packageManager.canRequestPackageInstalls()) return
        val refusedSession = currentSession
        currentSession = NO_SESSION
        finish("cancelled")
        try {
            activity.packageManager.packageInstaller.abandonSession(refusedSession)
        } catch (_: SecurityException) {
            // Already closed by the system
        }
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "install" -> install(File(call.arguments as String), result)
            "openPage" -> result.success(openPage(call.arguments as String))
            else -> result.notImplemented()
        }
    }

    private fun install(apk: File, result: MethodChannel.Result) {
        // A previous request may still wait for an answer of the user
        finish("cancelled")
        pendingResult = result
        thread {
            try {
                val session = createSession(apk)
                activity.runOnUiThread { commit(session) }
            } catch (error: IOException) {
                activity.runOnUiThread { finish("failed", error.message) }
            } catch (error: SecurityException) {
                activity.runOnUiThread { finish("failed", error.message) }
            }
        }
    }

    /** Copies the package into the installer, which takes a few seconds. */
    private fun createSession(apk: File): Int {
        val installer = activity.packageManager.packageInstaller
        val parameters = PackageInstaller.SessionParams(
            PackageInstaller.SessionParams.MODE_FULL_INSTALL,
        )
        // Any other app inside the package is refused
        parameters.setAppPackageName(activity.packageName)
        parameters.setSize(apk.length())
        val sessionId = installer.createSession(parameters)
        try {
            installer.openSession(sessionId).use { session ->
                session.openWrite("update", 0, apk.length()).use { output ->
                    apk.inputStream().use { it.copyTo(output) }
                    session.fsync(output)
                }
            }
        } catch (error: IOException) {
            installer.abandonSession(sessionId)
            throw error
        }
        return sessionId
    }

    private fun commit(sessionId: Int) {
        currentSession = sessionId
        val intent = Intent(statusAction).setPackage(activity.packageName)
        // Android adds the status to the intent, so it must be mutable
        val mutable =
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) PendingIntent.FLAG_MUTABLE else 0
        val callback = PendingIntent.getBroadcast(
            activity,
            sessionId,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or mutable,
        )
        try {
            activity.packageManager.packageInstaller.openSession(sessionId).use {
                it.commit(callback.intentSender)
            }
        } catch (error: IOException) {
            finish("failed", error.message)
        } catch (error: SecurityException) {
            finish("failed", error.message)
        }
    }

    override fun onReceive(context: Context, intent: Intent) {
        val sessionId = intent.getIntExtra(PackageInstaller.EXTRA_SESSION_ID, NO_SESSION)
        if (sessionId == NO_SESSION || sessionId != currentSession) return
        when (intent.getIntExtra(PackageInstaller.EXTRA_STATUS, PackageInstaller.STATUS_FAILURE)) {
            PackageInstaller.STATUS_PENDING_USER_ACTION -> askConfirmation(intent)
            PackageInstaller.STATUS_SUCCESS -> {
                pendingResult?.success(null)
                pendingResult = null
            }
            PackageInstaller.STATUS_FAILURE_ABORTED -> finish("cancelled")
            else -> finish("failed", intent.getStringExtra(PackageInstaller.EXTRA_STATUS_MESSAGE))
        }
    }

    private fun askConfirmation(status: Intent) {
        val confirmation =
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                status.getParcelableExtra(Intent.EXTRA_INTENT, Intent::class.java)
            } else {
                @Suppress("DEPRECATION")
                status.getParcelableExtra(Intent.EXTRA_INTENT)
            }
        try {
            activity.startActivity(confirmation!!)
            confirmationShown = true
        } catch (error: ActivityNotFoundException) {
            finish("failed", error.message)
        }
    }

    private fun openPage(address: String): Boolean =
        try {
            activity.startActivity(Intent(Intent.ACTION_VIEW, Uri.parse(address)))
            true
        } catch (_: ActivityNotFoundException) {
            false
        }

    private fun finish(code: String, message: String? = null) {
        pendingResult?.error(code, message, null)
        pendingResult = null
    }

    private companion object {
        const val NO_SESSION = -1
    }
}
