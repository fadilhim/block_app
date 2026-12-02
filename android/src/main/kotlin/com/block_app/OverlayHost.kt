package com.block_app

import android.content.Context
import android.graphics.PixelFormat
import android.os.Build
import android.util.Log
import android.view.Gravity
import android.view.WindowManager
import com.block_app.messages.OverlayStyleMessage
import io.flutter.FlutterInjector
import io.flutter.embedding.android.FlutterView
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.dart.DartExecutor
import io.flutter.plugin.common.MethodChannel

/**
 * Owns the window and the engine that draw the blocking overlay.
 *
 * The engine runs the plugin's own entrypoint, so the host app's `main` never
 * executes a second time and the overlay does not depend on the host app being
 * alive.
 */
internal class OverlayHost(
    private val context: Context,
    private val onDismissed: () -> Unit,
) {
    companion object {
        private const val TAG = "BlockAppOverlay"
        private const val CHANNEL_NAME = "com.block_app/overlay"
        private const val ENTRYPOINT = "blockAppOverlayMain"

        // The entrypoint lives in the plugin's library, not the host app's root
        // library, so the engine has to be pointed at the library by URI.
        private const val ENTRYPOINT_LIBRARY =
            "package:block_app/src/overlay/overlay_entrypoint.dart"
    }

    private val windowManager =
        context.getSystemService(Context.WINDOW_SERVICE) as WindowManager

    private var engine: FlutterEngine? = null
    private var channel: MethodChannel? = null
    private var view: FlutterView? = null
    private var windowAdded = false

    /**
     * Last content sent to the overlay engine. The engine's Dart side is not
     * listening yet when the first overlay appears, so it asks for this on
     * `attached` and gets the state it missed.
     */
    private var pending: Map<String, Any>? = null

    val isShowing: Boolean get() = windowAdded

    fun show(packageName: String, label: String, style: OverlayStyleMessage) {
        val overlayChannel = ensureEngine()
        val flutterView = checkNotNull(view)

        // The view is created once and stays attached to the engine. Re-attaching
        // a fresh FlutterView per show leaves it with a zero-size surface, and
        // the window then paints the previous frame or nothing at all.
        if (!windowAdded) {
            try {
                windowManager.addView(flutterView, windowParams())
            } catch (e: Exception) {
                Log.w(TAG, "Overlay permission missing or window rejected", e)
                return
            }
            windowAdded = true
        }

        val content = mapOf(
            "packageName" to packageName,
            "label" to label,
            "title" to style.title,
            "message" to style.message,
            "actionLabel" to style.actionLabel,
            "backgroundColor" to style.backgroundColor,
            "textColor" to style.textColor,
            "iconColor" to style.iconColor,
        )
        pending = content
        overlayChannel.invokeMethod("show", content)
    }

    fun hide() {
        if (!windowAdded) return
        windowAdded = false
        pending = null
        channel?.invokeMethod("hide", null)
        try {
            windowManager.removeView(view)
        } catch (e: Exception) {
            Log.w(TAG, "Could not remove overlay view", e)
        }
    }

    fun destroy() {
        hide()
        channel?.setMethodCallHandler(null)
        channel = null
        view?.detachFromFlutterEngine()
        view = null
        engine?.destroy()
        engine = null
    }

    private fun ensureEngine(): MethodChannel {
        channel?.let { return it }

        val loader = FlutterInjector.instance().flutterLoader()
        // A service can be the first thing the process runs, for example after a
        // reboot, so the engine cannot assume an activity initialized Flutter.
        loader.startInitialization(context)
        loader.ensureInitializationComplete(context, null)

        val newEngine = FlutterEngine(context)
        newEngine.dartExecutor.executeDartEntrypoint(
            DartExecutor.DartEntrypoint(
                loader.findAppBundlePath(),
                ENTRYPOINT_LIBRARY,
                ENTRYPOINT,
            ),
        )
        val newChannel = MethodChannel(newEngine.dartExecutor.binaryMessenger, CHANNEL_NAME)
        newChannel.setMethodCallHandler { call, result ->
            when (call.method) {
                "closeOverlay" -> {
                    onDismissed()
                    result.success(true)
                }
                // The overlay widget came up and is ready for state.
                "attached" -> {
                    val content = pending
                    if (content == null) {
                        newChannel.invokeMethod("hide", null)
                    } else {
                        newChannel.invokeMethod("show", content)
                    }
                    result.success(true)
                }
                else -> result.notImplemented()
            }
        }

        engine = newEngine
        channel = newChannel
        view = FlutterView(context).also { it.attachToFlutterEngine(newEngine) }
        return newChannel
    }

    private fun windowParams() = WindowManager.LayoutParams(
        WindowManager.LayoutParams.MATCH_PARENT,
        WindowManager.LayoutParams.MATCH_PARENT,
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY
        } else {
            @Suppress("DEPRECATION")
            WindowManager.LayoutParams.TYPE_SYSTEM_ALERT
        },
        WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE or
            WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN,
        PixelFormat.TRANSLUCENT,
    ).apply {
        gravity = Gravity.CENTER
    }
}
