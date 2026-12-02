package com.block_app

import android.content.Context
import com.block_app.messages.BlockAppHostApi
import com.block_app.messages.BlockedAppMessage
import com.block_app.messages.OnBlockedAppEventChannel
import com.block_app.messages.OnBlockedAppStreamHandler
import com.block_app.messages.PigeonEventSink
import io.flutter.embedding.engine.plugins.FlutterPlugin

/** BlockAppPlugin */
class BlockAppPlugin : FlutterPlugin {
    private var eventChannel: OnBlockedAppEventChannel? = null
    private var relayHandler: RelayStreamHandler? = null

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        val context = binding.applicationContext
        BlockAppHostApi.setUp(binding.binaryMessenger, HostApiImpl { context })

        val handler = RelayStreamHandler()
        relayHandler = handler
        eventChannel = OnBlockedAppStreamHandler.register(binding.binaryMessenger, handler)
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        BlockAppHostApi.setUp(binding.binaryMessenger, null)
        eventChannel?.setStreamHandler(null)
        eventChannel = null
        // Removing the handler does not fire onCancel, so drop the sink here or
        // the service keeps emitting into a destroyed engine's messenger.
        relayHandler?.release()
        relayHandler = null
    }

    /** Forwards the Dart-side subscription to [BlockEventRelay]. */
    private class RelayStreamHandler : OnBlockedAppStreamHandler() {
        private var sink: PigeonEventSink<BlockedAppMessage>? = null

        override fun onListen(p0: Any?, sink: PigeonEventSink<BlockedAppMessage>) {
            this.sink = sink
            BlockEventRelay.attach(sink)
        }

        override fun onCancel(p0: Any?) {
            release()
        }

        fun release() {
            sink?.let { BlockEventRelay.detach(it) }
            sink = null
        }
    }
}
