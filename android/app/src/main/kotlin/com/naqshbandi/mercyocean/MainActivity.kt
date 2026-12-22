package com.naqshbandi.mercyocean

import io.flutter.embedding.android.FlutterActivity

class MainActivity : FlutterActivity() {
    private var channel: io.flutter.plugin.common.MethodChannel? = null
    override fun configureFlutterEngine(engine: io.flutter.embedding.engine.FlutterEngine) {
        super.configureFlutterEngine(engine)
        channel = io.flutter.plugin.common.MethodChannel(engine.dartExecutor.binaryMessenger, "mercy/adhan")
    }
    private fun stopRecentAdhan() {
        if (android.os.Build.VERSION.SDK_INT < 23) return
        val service = getSystemService(android.content.Context.NOTIFICATION_SERVICE) as android.app.NotificationManager
        val now = System.currentTimeMillis()
        service.activeNotifications.filter {
            it.id in 564000..564049 && (now - it.postTime) in 0L..210000L
        }.forEach { service.cancel(it.id) }
    }
    override fun dispatchKeyEvent(event: android.view.KeyEvent): Boolean {
        if (event.action == android.view.KeyEvent.ACTION_DOWN &&
            (event.keyCode == android.view.KeyEvent.KEYCODE_VOLUME_UP || event.keyCode == android.view.KeyEvent.KEYCODE_VOLUME_DOWN)) {
            channel?.invokeMethod("volumeChanged", null)
            stopRecentAdhan()
        }
        return super.dispatchKeyEvent(event)
    }
    override fun onStop() {
        val power = getSystemService(android.content.Context.POWER_SERVICE) as android.os.PowerManager
        if (!power.isInteractive) stopRecentAdhan()
        super.onStop()
    }
}
