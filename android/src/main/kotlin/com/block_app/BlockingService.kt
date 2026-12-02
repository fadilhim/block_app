package com.block_app

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.Service
import android.app.usage.UsageEvents
import android.app.usage.UsageStatsManager
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.util.Log
import androidx.core.app.NotificationCompat
import androidx.core.content.ContextCompat
import androidx.core.app.ServiceCompat
import com.block_app.messages.BlockedAppMessage
import com.block_app.messages.PolicyMessage
import com.block_app.messages.PolicyMode
import java.util.concurrent.Executors
import java.util.concurrent.TimeUnit

/**
 * Watches the foreground app and covers blocked apps with the plugin overlay.
 *
 * Detection polls `UsageStatsManager`, the only API available to a normal
 * consumer app, so a blocked app is visible for up to one poll interval before
 * the overlay lands. An AccessibilityService would be instant but is not an
 * allowed use of the accessibility API on Google Play.
 */
class BlockingService : Service() {
    companion object {
        private const val TAG = "BlockAppService"
        private const val CHANNEL_ID = "com.block_app.blocking"
        private const val NOTIFICATION_ID = 0x0B10C
        private const val POLL_INTERVAL_MS = 200L
        private const val FOREGROUND_QUERY_WINDOW_MS = 5_000L

        @Volatile
        private var instance: BlockingService? = null

        fun start(context: Context) {
            val intent = Intent(context, BlockingService::class.java)
            ContextCompat.startForegroundService(context, intent)
        }

        fun stop(context: Context) {
            context.stopService(Intent(context, BlockingService::class.java))
        }

        /** Re-reads the persisted policy in a running service. */
        fun refreshPolicy(context: Context) {
            instance?.let { it.policy = BlockingConfigStore.loadPolicy(context) }
        }

        /** Hides a visible overlay, if any. */
        fun closeOverlay() {
            instance?.dismissOverlay()
        }
    }

    private val poller = Executors.newSingleThreadScheduledExecutor()
    private val mainHandler = Handler(Looper.getMainLooper())

    @Volatile
    private var policy: PolicyMessage = PolicyMessage(PolicyMode.BLOCKLIST, emptyList())

    private var overlay: OverlayHost? = null
    private var overlayPackage: String? = null
    private var lastForeground: String? = null
    private var dismissedFor: String? = null
    private var homePackage: String? = null

    /** Set before teardown so an in-flight poll cannot build a new overlay. */
    @Volatile
    private var destroyed = false

    override fun onCreate() {
        super.onCreate()
        createNotificationChannel()
        ServiceCompat.startForeground(
            this,
            NOTIFICATION_ID,
            buildNotification(),
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
                ServiceInfo.FOREGROUND_SERVICE_TYPE_SPECIAL_USE
            } else {
                0
            },
        )

        policy = BlockingConfigStore.loadPolicy(this)
        homePackage = AppCatalog.homePackage(packageManager)
        instance = this
        poller.scheduleAtFixedRate({ pollSafely() }, 0, POLL_INTERVAL_MS, TimeUnit.MILLISECONDS)
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        policy = BlockingConfigStore.loadPolicy(this)
        return START_STICKY
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onDestroy() {
        destroyed = true
        instance = null
        poller.shutdownNow()
        mainHandler.removeCallbacksAndMessages(null)
        overlay?.destroy()
        overlay = null
        super.onDestroy()
    }

    private fun dismissOverlay() {
        mainHandler.post {
            dismissedFor = lastForeground
            overlay?.hide()
            overlayPackage = null
        }
    }

    private fun pollSafely() {
        try {
            poll()
        } catch (e: Exception) {
            Log.w(TAG, "Foreground poll failed", e)
        }
    }

    private fun poll() {
        // A resume event ages out of the query window while the user sits in an
        // app, so fall back to the last one instead of skipping evaluation.
        val foreground = foregroundPackage() ?: lastForeground ?: return

        if (foreground != lastForeground) {
            lastForeground = foreground
            dismissedFor = null
        }

        val blocked = foreground != packageName && foreground != dismissedFor && isBlocked(foreground)
        mainHandler.post {
            if (destroyed) return@post
            if (blocked) showOverlay(foreground) else hideOverlay()
        }
    }

    private fun isBlocked(candidate: String): Boolean = when (policy.mode) {
        PolicyMode.BLOCKLIST -> policy.packages.contains(candidate)
        PolicyMode.ALLOWLIST ->
            !policy.packages.contains(candidate) &&
                candidate != homePackage
    }

    private fun showOverlay(packageName: String) {
        if (overlayPackage == packageName && overlay?.isShowing == true) return

        val host = overlay ?: OverlayHost(this) { dismissOverlay() }.also { overlay = it }
        val label = AppCatalog.labelFor(packageManager, packageName)
        host.show(packageName, label, BlockingConfigStore.loadOverlayStyle(this))

        if (!host.isShowing) return
        overlayPackage = packageName
        BlockEventRelay.emit(
            BlockedAppMessage(packageName, label, System.currentTimeMillis()),
        )
    }

    private fun hideOverlay() {
        if (overlay == null) return
        overlay?.hide()
        overlayPackage = null
    }

    /** The last app that resumed, which is the app in front. */
    private fun foregroundPackage(): String? {
        val usageStats = getSystemService(Context.USAGE_STATS_SERVICE) as UsageStatsManager
        val now = System.currentTimeMillis()
        val events = usageStats.queryEvents(now - FOREGROUND_QUERY_WINDOW_MS, now) ?: return null
        val event = UsageEvents.Event()
        var foreground: String? = null

        while (events.hasNextEvent()) {
            events.getNextEvent(event)
            if (event.eventType == UsageEvents.Event.ACTIVITY_RESUMED) {
                foreground = event.packageName
            }
        }

        return foreground
    }

    private fun createNotificationChannel() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val channel = NotificationChannel(
            CHANNEL_ID,
            "App blocking",
            NotificationManager.IMPORTANCE_LOW,
        ).apply {
            description = "Keeps app blocking running"
            setShowBadge(false)
        }
        val manager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        manager.createNotificationChannel(channel)
    }

    private fun buildNotification(): Notification =
        NotificationCompat.Builder(this, CHANNEL_ID)
            .setContentTitle("App blocking is on")
            .setSmallIcon(android.R.drawable.ic_lock_lock)
            .setPriority(NotificationCompat.PRIORITY_LOW)
            .setOngoing(true)
            .build()
}
