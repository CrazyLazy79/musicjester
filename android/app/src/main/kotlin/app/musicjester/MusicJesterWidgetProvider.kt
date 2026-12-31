package app.musicjester

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.media.AudioManager
import android.view.KeyEvent
import android.widget.RemoteViews

private fun openAppIntent(context: Context): Intent =
    Intent(context, MainActivity::class.java).apply {
        flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
    }

private fun buildViews(context: Context): RemoteViews {
    val views = RemoteViews(context.packageName, R.layout.widget_music_jester)
    val prefs = context.getSharedPreferences(
        MusicJesterWidgetProvider.WIDGET_PREFS,
        Context.MODE_PRIVATE
    )
    // After the app process ends, old song text is stale and media keys have
    // no session. Show the default text and use the app-open fallback.
    val connected = MainActivity.isReady
    val title = if (connected) {
        prefs.getString(MusicJesterWidgetProvider.PREF_TITLE, null)
    } else null
    val subtitle = if (connected) {
        prefs.getString(MusicJesterWidgetProvider.PREF_SUBTITLE, null)
    } else null
    val playing = connected &&
        prefs.getBoolean(MusicJesterWidgetProvider.PREF_PLAYING, false)

    views.setTextViewText(
        R.id.widget_title,
        title ?: context.getString(R.string.app_name)
    )
    views.setTextViewText(
        R.id.widget_subtitle,
        subtitle ?: context.getString(R.string.widget_open)
    )
    views.setImageViewResource(
        R.id.widget_play_pause,
        if (playing) android.R.drawable.ic_media_pause
        else android.R.drawable.ic_media_play
    )

    val openPendingIntent = PendingIntent.getActivity(
        context,
        0,
        openAppIntent(context),
        PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
    )
    views.setOnClickPendingIntent(R.id.widget_root, openPendingIntent)
    // Without a live engine, open the app directly. This works even when
    // Android blocks an activity start from a broadcast receiver.
    val controlIntent = { requestCode: Int, action: String ->
        if (connected) mediaButtonIntent(context, requestCode, action)
        else openPendingIntent
    }
    views.setOnClickPendingIntent(
        R.id.widget_play_pause,
        controlIntent(1, MusicJesterWidgetProvider.ACTION_TOGGLE)
    )
    views.setOnClickPendingIntent(
        R.id.widget_previous,
        controlIntent(2, MusicJesterWidgetProvider.ACTION_PREVIOUS)
    )
    views.setOnClickPendingIntent(
        R.id.widget_next,
        controlIntent(3, MusicJesterWidgetProvider.ACTION_NEXT)
    )
    return views
}

private fun mediaButtonIntent(
    context: Context,
    requestCode: Int,
    action: String
): PendingIntent {
    val intent = Intent(context, MusicJesterWidgetProvider::class.java).apply {
        this.action = action
    }
    return PendingIntent.getBroadcast(
        context,
        requestCode,
        intent,
        PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
    )
}

class MusicJesterWidgetProvider : AppWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray
    ) {
        for (appWidgetId in appWidgetIds) {
            appWidgetManager.updateAppWidget(appWidgetId, buildViews(context))
        }
    }

    override fun onReceive(context: Context, intent: Intent) {
        super.onReceive(context, intent)
        val keyCode = when (intent.action) {
            ACTION_TOGGLE -> KeyEvent.KEYCODE_MEDIA_PLAY_PAUSE
            ACTION_PREVIOUS -> KeyEvent.KEYCODE_MEDIA_PREVIOUS
            ACTION_NEXT -> KeyEvent.KEYCODE_MEDIA_NEXT
            else -> null
        } ?: return

        if (!MainActivity.isReady) {
            resetAndUpdate(context)
            context.startActivity(openAppIntent(context))
            return
        }

        val audioManager =
            context.getSystemService(Context.AUDIO_SERVICE) as AudioManager
        audioManager.dispatchMediaKeyEvent(
            KeyEvent(KeyEvent.ACTION_DOWN, keyCode)
        )
        audioManager.dispatchMediaKeyEvent(
            KeyEvent(KeyEvent.ACTION_UP, keyCode)
        )
    }

    companion object {
        const val ACTION_TOGGLE = "app.musicjester.WIDGET_TOGGLE"
        const val ACTION_PREVIOUS = "app.musicjester.WIDGET_PREVIOUS"
        const val ACTION_NEXT = "app.musicjester.WIDGET_NEXT"
        const val WIDGET_CHANNEL = "app.musicjester/widget"
        const val WIDGET_PREFS = "music_jester_widget"
        const val PREF_TITLE = "title"
        const val PREF_SUBTITLE = "subtitle"
        const val PREF_PLAYING = "playing"

        fun updateAll(context: Context) {
            val manager = AppWidgetManager.getInstance(context)
            val ids = manager.getAppWidgetIds(
                ComponentName(context, MusicJesterWidgetProvider::class.java)
            )
            for (appWidgetId in ids) {
                manager.updateAppWidget(appWidgetId, buildViews(context))
            }
        }

        fun resetAndUpdate(context: Context) {
            context.getSharedPreferences(WIDGET_PREFS, Context.MODE_PRIVATE)
                .edit()
                .clear()
                .apply()
            updateAll(context)
        }
    }
}
