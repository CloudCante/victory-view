package dev.victoryview.victory_view

import android.app.Service
import android.content.Intent
import android.os.IBinder

class TrackingService : Service() {
    companion object { @Volatile var running = false }
    override fun onBind(intent: Intent): IBinder? = null
    override fun onStartCommand(intent: Intent, flags: Int, startId: Int): Int {
        val payload = intent.getStringExtra("ticket") ?: return START_NOT_STICKY
        startForeground(71, TicketNotification(this).build(payload))
        running = true
        return START_NOT_STICKY
    }
    override fun onTimeout(startId: Int, fgsType: Int) { stopSelf() }
    override fun onDestroy() {
        running = false
        stopForeground(STOP_FOREGROUND_REMOVE)
        super.onDestroy()
    }
}
