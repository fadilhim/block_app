package com.block_app

import android.content.Intent
import android.content.pm.ApplicationInfo
import android.content.pm.PackageManager
import android.graphics.Bitmap
import androidx.core.graphics.drawable.toBitmap
import com.block_app.messages.AppInfoMessage
import java.io.ByteArrayOutputStream

/**
 * Reads the apps this app is allowed to see.
 *
 * Only launcher activities are listed. Android 11+ package visibility means a
 * library must not declare `QUERY_ALL_PACKAGES`, so the plugin declares a
 * `<queries>` intent for MAIN/LAUNCHER instead and lists precisely that set.
 */
internal object AppCatalog {
    private const val ICON_SIZE_PX = 96

    fun launchableApps(
        packageManager: PackageManager,
        includeSystemApps: Boolean,
        includeIcons: Boolean,
    ): List<AppInfoMessage> {
        val launcherIntent = Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_LAUNCHER)
        @Suppress("DEPRECATION")
        val activities = packageManager.queryIntentActivities(launcherIntent, 0)
        val seen = HashSet<String>()
        val apps = ArrayList<AppInfoMessage>(activities.size)

        for (activity in activities) {
            val info = activity.activityInfo?.applicationInfo ?: continue
            if (!seen.add(info.packageName)) continue
            val isSystemApp = (info.flags and ApplicationInfo.FLAG_SYSTEM) != 0
            if (isSystemApp && !includeSystemApps) continue
            apps.add(
                AppInfoMessage(
                    packageName = info.packageName,
                    label = info.loadLabel(packageManager).toString(),
                    isSystemApp = isSystemApp,
                    icon = if (includeIcons) iconPng(packageManager, info.packageName) else null,
                ),
            )
        }

        return apps.sortedBy { it.label.lowercase() }
    }

    fun labelFor(packageManager: PackageManager, packageName: String): String = try {
        packageManager.getApplicationLabel(packageManager.getApplicationInfo(packageName, 0)).toString()
    } catch (e: PackageManager.NameNotFoundException) {
        packageName
    }

    /** The launcher app itself, never blocked by an allow list. */
    fun homePackage(packageManager: PackageManager): String? {
        val intent = Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_HOME)
        return packageManager.resolveActivity(intent, PackageManager.MATCH_DEFAULT_ONLY)
            ?.activityInfo?.packageName
    }

    private fun iconPng(packageManager: PackageManager, packageName: String): ByteArray? = try {
        val bitmap = packageManager.getApplicationIcon(packageName).toBitmap(ICON_SIZE_PX, ICON_SIZE_PX)
        ByteArrayOutputStream().use { stream ->
            bitmap.compress(Bitmap.CompressFormat.PNG, 100, stream)
            stream.toByteArray()
        }
    } catch (e: Exception) {
        null
    }
}
