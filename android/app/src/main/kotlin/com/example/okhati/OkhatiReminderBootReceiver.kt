package com.example.okhati

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Build
import com.dexterous.flutterlocalnotifications.ScheduledNotificationBootReceiver
import com.dexterous.flutterlocalnotifications.ScheduledNotificationReceiver
import org.json.JSONArray
import java.time.LocalDate
import java.time.LocalDateTime
import java.time.LocalTime
import java.time.format.DateTimeFormatter
import java.time.format.DateTimeParseException

/** Filters stale Okhati schedules, then delegates alarm restoration to the plugin. */
class OkhatiReminderBootReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        discardExpiredOrMissedReminders(context)
        // If a legacy install still contains more alarms than Android permits,
        // discard only Okhati's excess requests and retain other notifications.
        try {
            ScheduledNotificationBootReceiver().onReceive(context, intent)
        } catch (_: RuntimeException) {
            trimExcessReminders(context)
            try {
                ScheduledNotificationBootReceiver().onReceive(context, intent)
            } catch (_: RuntimeException) {
                // Keep the process alive; foreground sync rebuilds reminders.
            }
        }
    }

    private fun trimExcessReminders(context: Context) {
        val preferences = context.getSharedPreferences(PREFERENCES, Context.MODE_PRIVATE)
        val scheduled = try {
            JSONArray(preferences.getString(PREFERENCES, "[]"))
        } catch (_: Exception) {
            return
        }
        val now = LocalDateTime.now()
        val retained = JSONArray()
        val okhati = mutableListOf<org.json.JSONObject>()
        for (index in 0 until scheduled.length()) {
            val request = scheduled.optJSONObject(index) ?: continue
            if (request.optString("payload", "").startsWith(PAYLOAD_PREFIX)) {
                okhati.add(request)
            } else {
                retained.put(request)
            }
        }
        val safeLimit = (MAX_ALARMS - retained.length()).coerceAtLeast(0)
        okhati.sortedBy { request ->
            try {
                LocalDateTime.parse(request.getString("scheduledDateTime"))
            } catch (_: Exception) {
                now
            }
        }.take(safeLimit).forEach(retained::put)
        preferences.edit().putString(PREFERENCES, retained.toString()).apply()
    }

    private fun discardExpiredOrMissedReminders(context: Context) {
        val preferences = context.getSharedPreferences(PREFERENCES, Context.MODE_PRIVATE)
        val json = preferences.getString(PREFERENCES, null) ?: return
        val scheduled = try {
            JSONArray(json)
        } catch (_: Exception) {
            return
        }

        val now = LocalDateTime.now()
        val today = now.toLocalDate()
        val retained = JSONArray()
        val removedIds = mutableListOf<Int>()

        for (index in 0 until scheduled.length()) {
            val request = scheduled.optJSONObject(index) ?: continue
            val payload = request.optString("payload", "")
            if (!payload.startsWith(PAYLOAD_PREFIX)) {
                retained.put(request)
                continue
            }

            val parts = payload.split('|')
            if (parts.size < 5) {
                retained.put(request)
                continue
            }

            val endDate = parts[4]
            if (endDate != "-" && parseDateKey(endDate)?.isBefore(today) == true) {
                request.optInt("id", -1).takeIf { it >= 0 }?.let(removedIds::add)
                continue
            }

            val slot = parts[3]
            if (slot.startsWith("weekly:")) {
                val next = nextWeeklyTime(slot, now)
                if (next != null) {
                    request.put(
                        "scheduledDateTime",
                        next.format(DateTimeFormatter.ISO_LOCAL_DATE_TIME),
                    )
                }
                retained.put(request)
                continue
            }

            val scheduledAt = try {
                LocalDateTime.parse(
                    request.getString("scheduledDateTime"),
                    DateTimeFormatter.ISO_LOCAL_DATE_TIME,
                )
            } catch (_: Exception) {
                null
            }
            if (scheduledAt == null || !scheduledAt.isAfter(now)) {
                request.optInt("id", -1).takeIf { it >= 0 }?.let(removedIds::add)
            } else {
                retained.put(request)
            }
        }

        preferences.edit().putString(PREFERENCES, retained.toString()).apply()
        removedIds.forEach { cancelPendingAlarm(context, it) }
    }

    private fun nextWeeklyTime(slot: String, now: LocalDateTime): LocalDateTime? {
        val parts = slot.split(':')
        if (parts.size != 3) return null
        val weekday = parts[1].toIntOrNull()?.plus(1) ?: return null
        if (weekday !in 1..7) return null
        val time = try {
            LocalTime.parse(parts[2], DateTimeFormatter.ofPattern("HHmm"))
        } catch (_: DateTimeParseException) {
            return null
        }
        val daysAhead = (weekday - now.dayOfWeek.value + 7) % 7
        var next = LocalDateTime.of(now.toLocalDate().plusDays(daysAhead.toLong()), time)
        if (!next.isAfter(now)) next = next.plusWeeks(1)
        return next
    }

    private fun parseDateKey(value: String): LocalDate? = try {
        LocalDate.parse(value, DateTimeFormatter.BASIC_ISO_DATE)
    } catch (_: DateTimeParseException) {
        null
    }

    private fun cancelPendingAlarm(context: Context, id: Int) {
        val notificationIntent = Intent(context, ScheduledNotificationReceiver::class.java)
        val flags = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            PendingIntent.FLAG_NO_CREATE or PendingIntent.FLAG_IMMUTABLE
        } else {
            PendingIntent.FLAG_NO_CREATE
        }
        val pendingIntent = PendingIntent.getBroadcast(context, id, notificationIntent, flags)
        if (pendingIntent != null) {
            context.getSystemService(AlarmManager::class.java)?.cancel(pendingIntent)
            pendingIntent.cancel()
        }
    }

    private companion object {
        const val PREFERENCES = "scheduled_notifications"
        const val PAYLOAD_PREFIX = "okhati-reminder-v1|"
        const val MAX_ALARMS = 450
    }
}
