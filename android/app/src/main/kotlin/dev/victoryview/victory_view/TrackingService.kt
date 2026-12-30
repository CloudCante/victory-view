package dev.victoryview.victory_view

import android.app.Notification
import android.app.NotificationManager
import android.app.Service
import android.content.Intent
import android.os.IBinder
import org.json.JSONObject

class TrackingService : Service() {
    companion object {
        var instance: TrackingService? = null
            private set
    }

    private data class Entry(val id: Int, val notification: Notification)
    private val bets = linkedMapOf<String, Entry>()
    private var nextId = 71
    private val manager by lazy { getSystemService(NotificationManager::class.java) }
    private val renderer by lazy { TicketNotification(this) }

    override fun onBind(intent: Intent): IBinder? = null

    override fun onStartCommand(intent: Intent, flags: Int, startId: Int): Int {
        val payload = intent.getStringExtra("ticket") ?: return START_NOT_STICKY
        instance = this
        post(payload, true)
        return START_NOT_STICKY
    }

    fun update(payload: String) = post(payload, false)

    private fun post(payload: String, starting: Boolean): Boolean {
        val key = JSONObject(payload).getString("id")
        val existing = bets[key]
        if (!starting && existing == null) return false
        val item = Entry(existing?.id ?: nextId++, renderer.build(payload))
        if (bets.isEmpty()) startForeground(item.id, item.notification)
        else manager.notify(item.id, item.notification)
        bets[key] = item
        return true
    }

    fun remove(key: String) {
        val primary = bets.keys.firstOrNull() == key
        val item = bets.remove(key) ?: return
        if (bets.isEmpty()) {
            stopForeground(STOP_FOREGROUND_REMOVE)
            stopSelf()
        } else if (primary) {
            val next = bets.values.first()
            startForeground(next.id, next.notification)
        }
        manager.cancel(item.id)
    }

    override fun onTimeout(startId: Int, fgsType: Int) { stopSelf() }

    override fun onDestroy() {
        instance = null
        stopForeground(STOP_FOREGROUND_REMOVE)
        bets.values.forEach { manager.cancel(it.id) }
        bets.clear()
        super.onDestroy()
    }
}