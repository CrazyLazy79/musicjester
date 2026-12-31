package app.musicjester

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

/// Clears the song text and playback state after a reboot or app update.
class WidgetBootReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action == Intent.ACTION_BOOT_COMPLETED ||
            intent.action == Intent.ACTION_MY_PACKAGE_REPLACED
        ) {
            MusicJesterWidgetProvider.resetAndUpdate(context)
        }
    }
}
