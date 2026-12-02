package com.block_app

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import com.block_app.messages.PolicyMode

/** Restarts blocking after a reboot, since a policy outlives the process. */
class BootReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action != Intent.ACTION_BOOT_COMPLETED) return

        val policy = BlockingConfigStore.loadPolicy(context)
        val idle = policy.mode == PolicyMode.BLOCKLIST && policy.packages.isEmpty()
        if (!idle) BlockingService.start(context)
    }
}
