package dev.victoryview.victory_view

import android.app.*
import android.content.Context
import android.content.Intent
import android.graphics.Typeface
import android.text.SpannableStringBuilder
import android.text.Spanned
import android.text.style.StyleSpan
import org.json.JSONObject

class TicketNotification(private val context: Context) {
    private val manager = context.getSystemService(NotificationManager::class.java)

    private fun lines(data: JSONObject): CharSequence {
        val rows = data.getJSONArray("rows")
        val text = SpannableStringBuilder()
        for (i in 0 until minOf(6, rows.length())) {
            val item = rows.getJSONObject(i)
            if (i > 0) text.append("\n")
            text.append(item.getString("name").take(14), StyleSpan(Typeface.BOLD), Spanned.SPAN_EXCLUSIVE_EXCLUSIVE)
            text.append("  ").append(item.getString("label")).append(" · ").append(item.getString("value"))
        }
        if (rows.length() > 6) text.append("\n+${rows.length() - 6} more")
        return text
    }

    private fun progress(builder: Notification.Builder, data: JSONObject) {
        val rows = data.getJSONArray("rows")
        val first = rows.getJSONObject(0)
        val count = (0 until rows.length()).count {
            rows.getJSONObject(it).getString("standing") == "qualifying"
        }
        val fraction = if (rows.length() == 1) first.getDouble("fraction")
            else count.toDouble() / rows.length()
        val color = when {
            count == rows.length() -> 0xFF27AE60
            rows.length() == 1 && first.getString("standing") == "missed" -> 0xFFD84040
            (0 until rows.length()).all {
                rows.getJSONObject(it).getString("standing") == "waiting"
            } -> 0xFF909090
            else -> 0xFFFFB300
        }
        builder.setColor(color.toInt()).setProgress(100, (fraction * 100).toInt(), false)
    }

    fun build(payload: String): Notification {
        val data = JSONObject(payload)
        val channel = NotificationChannel("tracking", "Live tracking", NotificationManager.IMPORTANCE_DEFAULT)
        channel.setSound(null, null)
        manager.createNotificationChannel(channel)
        val open = PendingIntent.getActivity(context, 0, Intent(context, MainActivity::class.java), PendingIntent.FLAG_IMMUTABLE)
        val builder = Notification.Builder(context, channel.id)
            .setSmallIcon(R.drawable.stats)
            .setContentIntent(open)
            .setContentTitle(data.getString("title"))
            .setContentText(data.getString("summary"))
            .setSubText(data.getString("chip"))
            .setStyle(Notification.BigTextStyle().bigText(lines(data)))
            .setOngoing(true).setOnlyAlertOnce(true).setShowWhen(false)
            .setVisibility(Notification.VISIBILITY_PUBLIC)
            .setForegroundServiceBehavior(Notification.FOREGROUND_SERVICE_IMMEDIATE)
        progress(builder, data)
        if (android.os.Build.VERSION.SDK_INT >= 37) {
            builder.setShortCriticalText(data.getString("chip")).setRequestPromotedOngoing(true)
        }
        return builder.build()
    }
}
