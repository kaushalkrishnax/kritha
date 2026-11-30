package com.kritha.app.notifications

import android.app.Notification
import android.app.RemoteInput
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.os.Bundle
import android.provider.Settings
import android.service.notification.NotificationListenerService
import android.service.notification.StatusBarNotification
import androidx.core.app.NotificationManagerCompat

class KrithaNotificationListenerService : NotificationListenerService() {
    companion object {
        @Volatile
        var instance: KrithaNotificationListenerService? = null
            private set

        fun isEnabled(context: Context): Boolean {
            if (NotificationManagerCompat.getEnabledListenerPackages(context).contains(context.packageName)) {
                return true
            }
            val flat = Settings.Secure.getString(
                context.contentResolver,
                "enabled_notification_listeners",
            ) ?: return false
            val component = ComponentName(context, KrithaNotificationListenerService::class.java)
            return flat.split(':').any {
                it.equals(component.flattenToString(), ignoreCase = true) ||
                    it.equals(component.flattenToShortString(), ignoreCase = true)
            }
        }
    }

    override fun onListenerConnected() {
        super.onListenerConnected()
        instance = this
    }

    override fun onListenerDisconnected() {
        if (instance === this) instance = null
        super.onListenerDisconnected()
    }

    override fun onDestroy() {
        if (instance === this) instance = null
        super.onDestroy()
    }

    fun readActiveNotifications(limit: Int = 20): List<Map<String, Any?>> {
        val active: Array<StatusBarNotification> = runCatching { activeNotifications }.getOrNull()
            ?: return emptyList()
        return active
            .filter { it.packageName != packageName }
            .sortedByDescending { it.postTime }
            .take(limit)
            .map { sbn ->
                val extras = sbn.notification.extras
                val title = extras?.getCharSequence(Notification.EXTRA_TITLE)?.toString() ?: ""
                val text = extras?.getCharSequence(Notification.EXTRA_TEXT)?.toString()
                    ?: extras?.getCharSequence(Notification.EXTRA_BIG_TEXT)?.toString()
                    ?: ""
                val canReply = sbn.notification.actions?.any {
                    it.remoteInputs != null && it.remoteInputs.isNotEmpty()
                } == true
                mapOf(
                    "key" to sbn.key,
                    "package" to sbn.packageName,
                    "title" to title,
                    "text" to text,
                    "post_time" to sbn.postTime,
                    "can_reply" to canReply,
                )
            }
    }

    fun replyToNotification(key: String?, packageFilter: String?, replyText: String): Boolean {
        val active: Array<StatusBarNotification> = runCatching { activeNotifications }.getOrNull()
            ?: return false
        val target = active.firstOrNull { sbn ->
            val keyMatch = !key.isNullOrBlank() && sbn.key == key
            val pkgMatch = !packageFilter.isNullOrBlank() &&
                sbn.packageName.contains(packageFilter, ignoreCase = true)
            (keyMatch || (key.isNullOrBlank() && pkgMatch)) &&
                sbn.notification.actions?.any { it.remoteInputs != null && it.remoteInputs.isNotEmpty() } == true
        } ?: active.firstOrNull { sbn ->
            sbn.packageName != packageName &&
                sbn.notification.actions?.any { it.remoteInputs != null && it.remoteInputs.isNotEmpty() } == true
        } ?: return false

        val action = target.notification.actions?.firstOrNull {
            it.remoteInputs != null && it.remoteInputs.isNotEmpty() && it.actionIntent != null
        } ?: return false

        val intent = Intent()
        val bundle = Bundle()
        for (remoteInput in action.remoteInputs) {
            bundle.putCharSequence(remoteInput.resultKey, replyText)
        }
        RemoteInput.addResultsToIntent(action.remoteInputs, intent, bundle)
        return runCatching {
            action.actionIntent.send(this, 0, intent)
            true
        }.getOrDefault(false)
    }
}
