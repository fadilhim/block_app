package com.block_app

import android.content.Context
import com.block_app.messages.AppInfoMessage
import com.block_app.messages.BlockAppHostApi
import com.block_app.messages.OverlayStyleMessage
import com.block_app.messages.PermissionsMessage
import com.block_app.messages.PolicyMessage
import com.block_app.messages.PolicyMode
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext

/**
 * Android implementation of the Dart-facing contract.
 *
 * Everything runs off the application context, so the API keeps working while
 * no activity is resumed, for example when the blocking service is started from
 * a boot receiver.
 */
internal class HostApiImpl(
    private val contextProvider: () -> Context?,
) : BlockAppHostApi {
    override suspend fun getInstalledApps(
        includeSystemApps: Boolean,
        includeIcons: Boolean,
    ): List<AppInfoMessage> {
        val context = context()
        return withContext(Dispatchers.IO) {
            AppCatalog.launchableApps(context.packageManager, includeSystemApps, includeIcons)
        }
    }

    override fun applyPolicy(policy: PolicyMessage) {
        val context = context()
        BlockingConfigStore.savePolicy(context, policy)
        BlockingService.refreshPolicy(context)

        val idle = policy.mode == PolicyMode.BLOCKLIST && policy.packages.isEmpty()
        if (idle) BlockingService.stop(context) else BlockingService.start(context)
    }

    override fun getPolicy(): PolicyMessage = BlockingConfigStore.loadPolicy(context())

    override fun startBlocking() {
        BlockingService.start(context())
    }

    override fun stopBlocking() {
        BlockingService.stop(context())
    }

    override fun checkPermissions(): PermissionsMessage {
        val context = context()
        return PermissionsMessage(
            PermissionChecker.canDrawOverlays(context),
            PermissionChecker.hasUsageAccess(context),
        )
    }

    override fun requestOverlayPermission(): Boolean {
        val context = context()
        if (PermissionChecker.canDrawOverlays(context)) return true
        PermissionChecker.openOverlaySettings(context)
        return false
    }

    override fun requestUsageStatsPermission(): Boolean {
        val context = context()
        if (PermissionChecker.hasUsageAccess(context)) return true
        PermissionChecker.openUsageAccessSettings(context)
        return false
    }

    override fun setOverlayStyle(style: OverlayStyleMessage) {
        BlockingConfigStore.saveOverlayStyle(context(), style)
    }

    override fun closeOverlay() {
        BlockingService.closeOverlay()
    }

    private fun context(): Context = contextProvider()
        ?: throw IllegalStateException("block_app has no application context")
}
