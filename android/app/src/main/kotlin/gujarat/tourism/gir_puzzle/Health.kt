package gujarat.tourism.gir_puzzle

import android.content.Context
import android.util.Log
import android.view.View
import android.view.Window
import java.io.File
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

/**
 * The offline diagnostics log and the count of recent failures. Used by both
 * the app's process and the watchdog's process, so it only uses plain files.
 */
object Health {
    private const val TAG = "GirHealth"
    private const val MAX_LOG_BYTES = 256 * 1024L

    /** This many failures within [WINDOW_MS] means restarting is not helping. */
    const val LOOP_LIMIT = 3
    const val WINDOW_MS = 5 * 60 * 1000L

    /** Where maintenance staff can copy the log from (docs/reliability.md). */
    private fun logFile(c: Context) = File(c.getExternalFilesDir(null) ?: c.filesDir, "diagnostics.log")

    private fun failureFile(c: Context) = File(c.filesDir, "failures.txt")

    /** Hides the status and navigation bars, as on the app's own screens. */
    @Suppress("DEPRECATION")
    fun fullScreen(window: Window) {
        window.decorView.systemUiVisibility = View.SYSTEM_UI_FLAG_IMMERSIVE_STICKY or
            View.SYSTEM_UI_FLAG_HIDE_NAVIGATION or View.SYSTEM_UI_FLAG_FULLSCREEN or
            View.SYSTEM_UI_FLAG_LAYOUT_STABLE or View.SYSTEM_UI_FLAG_LAYOUT_HIDE_NAVIGATION or
            View.SYSTEM_UI_FLAG_LAYOUT_FULLSCREEN
    }

    @Synchronized
    fun log(c: Context, line: String) {
        Log.i(TAG, line)
        try {
            val f = logFile(c)
            if (f.length() > MAX_LOG_BYTES) {
                val old = File(f.parentFile, "diagnostics.old.log")
                old.delete()
                f.renameTo(old)
            }
            val at = SimpleDateFormat("yyyy-MM-dd HH:mm:ss", Locale.US).format(Date())
            logFile(c).appendText("$at ${line.take(500)}\n")
        } catch (e: Exception) {
            Log.w(TAG, "log not written: $e")
        }
    }

    /** Records a crash or freeze, for crash-loop protection. */
    @Synchronized
    fun failure(c: Context, reason: String) {
        log(c, "FAILURE $reason")
        try {
            val recent = recent(c) + System.currentTimeMillis()
            failureFile(c).writeText(recent.joinToString("\n"))
        } catch (e: Exception) {
            Log.w(TAG, "failure not recorded: $e")
        }
    }

    private fun recent(c: Context): List<Long> = try {
        val since = System.currentTimeMillis() - WINDOW_MS
        failureFile(c).readLines().mapNotNull { it.toLongOrNull() }.filter { it >= since }
    } catch (e: Exception) {
        emptyList()
    }

    fun inCrashLoop(c: Context): Boolean = recent(c).size >= LOOP_LIMIT

    fun clearFailures(c: Context) {
        failureFile(c).delete()
    }
}
