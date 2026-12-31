package app.musicjester

import android.content.Context
import com.ryanheise.audioservice.AudioServiceActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : AudioServiceActivity() {
    companion object {
        /// True while this app process has a live Flutter engine.
        @Volatile
        var isReady = false
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        flutterEngine.addEngineLifecycleListener(
            object : FlutterEngine.EngineLifecycleListener {
                override fun onPreEngineRestart() {}

                override fun onEngineWillDestroy() {
                    isReady = false
                    MusicJesterWidgetProvider.resetAndUpdate(this@MainActivity)
                }
            }
        )
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            MusicJesterWidgetProvider.WIDGET_CHANNEL
        ).setMethodCallHandler { call, result ->
            if (call.method != "update") {
                result.notImplemented()
                return@setMethodCallHandler
            }
            val prefs = getSharedPreferences(
                MusicJesterWidgetProvider.WIDGET_PREFS,
                Context.MODE_PRIVATE
            )
            prefs.edit()
                .putString(
                    MusicJesterWidgetProvider.PREF_TITLE,
                    call.argument<String>("title")
                        ?: getString(R.string.app_name)
                )
                .putString(
                    MusicJesterWidgetProvider.PREF_SUBTITLE,
                    call.argument<String>("subtitle")
                        ?: getString(R.string.widget_open)
                )
                .putBoolean(
                    MusicJesterWidgetProvider.PREF_PLAYING,
                    call.argument<Boolean>("playing") ?: false
                )
                .apply()
            MusicJesterWidgetProvider.updateAll(this)
            result.success(null)
        }
        isReady = true
    }
}
