package com.block_app

import android.content.Context
import com.block_app.messages.OverlayStyleMessage
import com.block_app.messages.PolicyMessage
import com.block_app.messages.PolicyMode

/**
 * Persistence for the blocking policy and overlay style.
 *
 * Both are read outside the Flutter engine's lifetime, so the service can come
 * back from a reboot or a process death and keep enforcing what the app asked
 * for. Colors are stored as longs to stay unsigned.
 */
internal object BlockingConfigStore {
    private const val PREFS_NAME = "com.block_app.config"

    private const val KEY_POLICY_MODE = "policy.mode"
    private const val KEY_POLICY_PACKAGES = "policy.packages"
    private const val KEY_OVERLAY_TITLE = "overlay.title"
    private const val KEY_OVERLAY_MESSAGE = "overlay.message"
    private const val KEY_OVERLAY_ACTION = "overlay.action"
    private const val KEY_OVERLAY_BACKGROUND = "overlay.background"
    private const val KEY_OVERLAY_TEXT = "overlay.text"
    private const val KEY_OVERLAY_ICON = "overlay.icon"

    private const val MODE_ALLOWLIST = "allowlist"
    private const val MODE_BLOCKLIST = "blocklist"

    fun loadPolicy(context: Context): PolicyMessage {
        val prefs = prefs(context)
        val mode = if (prefs.getString(KEY_POLICY_MODE, MODE_BLOCKLIST) == MODE_ALLOWLIST) {
            PolicyMode.ALLOWLIST
        } else {
            PolicyMode.BLOCKLIST
        }
        val packages = prefs.getStringSet(KEY_POLICY_PACKAGES, emptySet())?.toList() ?: emptyList()
        return PolicyMessage(mode, packages)
    }

    fun savePolicy(context: Context, policy: PolicyMessage) {
        prefs(context).edit()
            .putString(
                KEY_POLICY_MODE,
                if (policy.mode == PolicyMode.ALLOWLIST) MODE_ALLOWLIST else MODE_BLOCKLIST,
            )
            .putStringSet(KEY_POLICY_PACKAGES, policy.packages.toSet())
            .apply()
    }

    fun loadOverlayStyle(context: Context): OverlayStyleMessage {
        val prefs = prefs(context)
        return OverlayStyleMessage(
            prefs.getString(KEY_OVERLAY_TITLE, "App blocked")!!,
            prefs.getString(KEY_OVERLAY_MESSAGE, "This app is blocked while your focus session is running.")!!,
            prefs.getString(KEY_OVERLAY_ACTION, "Close")!!,
            prefs.getLong(KEY_OVERLAY_BACKGROUND, 0xF2101010L),
            prefs.getLong(KEY_OVERLAY_TEXT, 0xFFFFFFFFL),
            prefs.getLong(KEY_OVERLAY_ICON, 0xFFE53935L),
        )
    }

    fun saveOverlayStyle(context: Context, style: OverlayStyleMessage) {
        prefs(context).edit()
            .putString(KEY_OVERLAY_TITLE, style.title)
            .putString(KEY_OVERLAY_MESSAGE, style.message)
            .putString(KEY_OVERLAY_ACTION, style.actionLabel)
            .putLong(KEY_OVERLAY_BACKGROUND, style.backgroundColor)
            .putLong(KEY_OVERLAY_TEXT, style.textColor)
            .putLong(KEY_OVERLAY_ICON, style.iconColor)
            .apply()
    }

    private fun prefs(context: Context) =
        context.applicationContext.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
}
