package io.fynza.app.theme

import android.graphics.fonts.FontStyle
import android.graphics.fonts.SystemFonts
import android.os.Build
import android.os.Handler
import android.os.Looper
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.util.Locale

class SystemFontsPlugin : MethodChannel.MethodCallHandler {

    companion object {
        const val CHANNEL = "io.fynza.app/system_fonts"
        private const val MAX_FONT_BYTES = 8L * 1024L * 1024L
        private const val MAX_DISCOVERED_FONTS = 64

        fun register(messenger: BinaryMessenger): SystemFontsPlugin {
            val channel = MethodChannel(messenger, CHANNEL)
            val plugin = SystemFontsPlugin()
            channel.setMethodCallHandler(plugin)
            return plugin
        }
    }

    private data class Candidate(
        val file: File,
        val familyKey: String,
        val displayName: String,
        val familyName: String,
        val score: Int
    )

    private val mainHandler = Handler(Looper.getMainLooper())

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "getAvailableFonts" -> {
                Thread {
                    val fonts = try {
                        discoverFonts()
                    } catch (_: Exception) {
                        emptyList()
                    }
                    mainHandler.post { result.success(fonts) }
                }.start()
            }
            else -> result.notImplemented()
        }
    }

    private fun discoverFonts(): List<Map<String, String>> {
        val candidates = linkedMapOf<String, Candidate>()

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            for (font in SystemFonts.getAvailableFonts()) {
                val file = font.file ?: continue
                if (font.ttcIndex > 0) continue
                val style = font.style
                val isUpright = style.slant == FontStyle.FONT_SLANT_UPRIGHT
                if (!isUpright) continue
                val isRegularWeight = style.weight == FontStyle.FONT_WEIGHT_NORMAL
                considerFile(file, isRegularWeight, candidates)
            }
        }

        val fontDirs = listOf(
            "/system/fonts",
            "/product/fonts",
            "/system_ext/fonts",
            "/vendor/fonts"
        )
        for (dirPath in fontDirs) {
            val dir = File(dirPath)
            if (!dir.isDirectory || !dir.canRead()) continue
            val files = dir.listFiles() ?: continue
            for (file in files) {
                considerFile(file, isRegularHint = null, candidates = candidates)
            }
        }

        return candidates.values
            .sortedBy { it.displayName.lowercase(Locale.ROOT) }
            .take(MAX_DISCOVERED_FONTS)
            .map { candidate ->
                mapOf(
                    "filePath" to candidate.file.absolutePath,
                    "displayName" to candidate.displayName,
                    "familyName" to candidate.familyName
                )
            }
    }

    private fun considerFile(
        file: File,
        isRegularHint: Boolean?,
        candidates: MutableMap<String, Candidate>
    ) {
        if (!file.isFile || !file.canRead()) return
        val length = file.length()
        if (length <= 0L || length > MAX_FONT_BYTES) return

        val name = file.name
        val dot = name.lastIndexOf('.')
        if (dot <= 0 || dot == name.length - 1) return
        val ext = name.substring(dot + 1).lowercase(Locale.ROOT)
        if (ext != "ttf" && ext != "otf") return

        val stem = name.substring(0, dot)
        if (shouldSkipStem(stem)) return

        val lowerStem = stem.lowercase(Locale.ROOT)
        if (lowerStem.contains("italic") || lowerStem.contains("oblique")) return

        val familyKey = normalizeFamilyKey(stem)
        if (familyKey.isEmpty()) return

        val score = scoreCandidate(stem, isRegularHint)
        val existing = candidates[familyKey]
        if (existing != null && existing.score >= score) return

        val displayName = formatDisplayName(familyKey)
        val safeId = familyKey.replace(Regex("[^A-Za-z0-9_]"), "_")
        candidates[familyKey] = Candidate(
            file = file,
            familyKey = familyKey,
            displayName = displayName,
            familyName = "FynzaDeviceFont_$safeId",
            score = score
        )
    }

    private fun shouldSkipStem(stem: String): Boolean {
        val lower = stem.lowercase(Locale.ROOT)
        if (lower.contains("emoji") ||
            lower.contains("clock") ||
            lower.contains("symbol") ||
            lower.contains("dingbat") ||
            lower.contains("braille") ||
            lower.contains("music") ||
            lower.contains("math") ||
            lower.contains("lastresort") ||
            lower.contains("fallback")
        ) {
            return true
        }

        // Skip regional non-Latin Noto script fonts while retaining core Noto Sans/Serif/Mono
        if (lower.startsWith("notosans")) {
            val allowedNotoSans = lower.startsWith("notosans-") ||
                lower == "notosans" ||
                lower.startsWith("notosansregular") ||
                lower.startsWith("notosansdisplay") ||
                lower.startsWith("notosansmono") ||
                lower.startsWith("notosansui")
            if (!allowedNotoSans) return true
        }
        if (lower.startsWith("notoserif")) {
            val allowedNotoSerif = lower.startsWith("notoserif-") ||
                lower == "notoserif" ||
                lower.startsWith("notoserifregular") ||
                lower.startsWith("notoserifdisplay")
            if (!allowedNotoSerif) return true
        }
        if (lower.startsWith("notonaskh") ||
            lower.startsWith("notonastaliq") ||
            lower.startsWith("notokufi") ||
            lower.startsWith("notolooped") ||
            lower.startsWith("notomusic")
        ) {
            return true
        }
        return false
    }

    private fun normalizeFamilyKey(stem: String): String {
        var key = stem.replace(Regex("\\[.*?\\]"), "")
        val suffixPattern = Regex(
            "(?:[-_](?:Regular|Medium|Bold|SemiBold|Semibold|DemiBold|ExtraBold|UltraBold|Light|ExtraLight|Thin|Black|Heavy|Book|Normal|Roman|Upright|Variable|VF|400|500|600|700))+$",
            RegexOption.IGNORE_CASE
        )
        key = suffixPattern.replace(key, "")
        key = key.replace(Regex("[-_]+$"), "")
        return key.trim()
    }

    private fun scoreCandidate(stem: String, isRegularHint: Boolean?): Int {
        var score = 0
        val lower = stem.lowercase(Locale.ROOT)
        if (isRegularHint == true) score += 40
        if (lower.endsWith("-regular") || lower.endsWith("_regular")) score += 30
        if (!lower.contains("-") && !lower.contains("_")) score += 20
        if (lower.contains("vf") || lower.contains("[")) score += 10
        if (lower.contains("bold") ||
            lower.contains("black") ||
            lower.contains("heavy") ||
            lower.contains("thin") ||
            lower.contains("light") ||
            lower.contains("medium")
        ) {
            score -= 15
        }
        return score
    }

    private fun formatDisplayName(familyKey: String): String {
        val withSpaces = familyKey
            .replace(Regex("([a-z])([A-Z])"), "$1 $2")
            .replace(Regex("([A-Z]+)([A-Z][a-z])"), "$1 $2")
            .replace('-', ' ')
            .replace('_', ' ')
            .replace(Regex("\\s+"), " ")
            .trim()
        return withSpaces.ifEmpty { familyKey }
    }
}
