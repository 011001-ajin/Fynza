package io.fynza.app.theme

import android.app.WallpaperManager
import android.content.Context
import android.os.Build
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

class DynamicColorPlugin(private val context: Context) : MethodChannel.MethodCallHandler {

    companion object {
        const val CHANNEL = "io.fynza.app/dynamic_color"

        fun register(context: Context, messenger: BinaryMessenger): DynamicColorPlugin {
            val channel = MethodChannel(messenger, CHANNEL)
            val plugin = DynamicColorPlugin(context)
            channel.setMethodCallHandler(plugin)
            return plugin
        }
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "getDynamicColors" -> {
                result.success(extractDynamicColors())
            }
            else -> result.notImplemented()
        }
    }

    private fun extractDynamicColors(): Map<String, Int>? {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            return try {
                val seedColor = context.getColor(android.R.color.system_accent1_500)
                val lightSurface = context.getColor(android.R.color.system_neutral1_10)
                val darkSurface = context.getColor(android.R.color.system_neutral1_900)
                mapOf(
                    "seedColor" to seedColor,
                    "lightSurface" to lightSurface,
                    "darkSurface" to darkSurface
                )
            } catch (_: Exception) {
                extractWallpaperManagerColor()
            }
        }
        return extractWallpaperManagerColor()
    }

    private fun extractWallpaperManagerColor(): Map<String, Int>? {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O_MR1) {
            return null
        }
        return try {
            val wallpaperManager = WallpaperManager.getInstance(context)
            val colors = wallpaperManager.getWallpaperColors(WallpaperManager.FLAG_SYSTEM)
            val primary = colors?.primaryColor?.toArgb() ?: return null
            mapOf("seedColor" to primary)
        } catch (_: Exception) {
            null
        }
    }
}
