package com.block_app

import android.os.Handler
import android.os.Looper
import com.block_app.messages.BlockedAppMessage
import com.block_app.messages.PigeonEventSink

/**
 * Carries block events from the service to the host app's Flutter isolate.
 *
 * The service runs its own engine for the overlay, whose messenger cannot reach
 * the host app's Dart side. This relay holds the sink registered on the host
 * engine instead, which is why listeners actually fire.
 */
internal object BlockEventRelay {
    private val mainHandler = Handler(Looper.getMainLooper())
    private var sink: PigeonEventSink<BlockedAppMessage>? = null

    fun attach(eventSink: PigeonEventSink<BlockedAppMessage>) {
        sink = eventSink
    }

    /**
     * Releases [eventSink] only if it is still the active one, so tearing down a
     * different engine cannot unsubscribe the host app.
     */
    fun detach(eventSink: PigeonEventSink<BlockedAppMessage>) {
        if (sink === eventSink) sink = null
    }

    /** Safe to call from any thread. */
    fun emit(event: BlockedAppMessage) {
        mainHandler.post {
            try {
                sink?.success(event)
            } catch (e: Exception) {
                sink = null
            }
        }
    }
}
