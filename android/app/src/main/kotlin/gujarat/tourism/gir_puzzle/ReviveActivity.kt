package gujarat.tourism.gir_puzzle

import android.app.Activity
import android.app.ActivityManager
import android.content.Context
import android.content.Intent
import android.graphics.Color
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.os.Process
import android.view.View
import android.view.WindowManager

/**
 * Restarts the app. It must be opened while the app is still on screen
 * (frozen, or in the middle of crashing), because Android refuses to let an
 * app that has vanished open itself again. Once this plain green screen is up,
 * in the watchdog's process, it ends the old app process and opens a new one,
 * or safe mode if restarting keeps failing.
 */
class ReviveActivity : Activity() {
    companion object {
        fun open(c: Context) {
            c.startActivity(
                Intent(c, ReviveActivity::class.java)
                    .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_NO_ANIMATION),
            )
        }
    }

    private val handler = Handler(Looper.getMainLooper())
    private var started = false

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
        setContentView(View(this).apply { setBackgroundColor(Color.rgb(23, 49, 38)) })
    }

    override fun onResume() {
        super.onResume()
        if (started) return
        started = true
        handler.postDelayed({ restart() }, 700)
    }

    private fun restart() {
        getSystemService(ActivityManager::class.java)
            .runningAppProcesses
            ?.filter { it.processName == packageName }
            ?.forEach { Process.killProcess(it.pid) }
        handler.postDelayed({
            val next = if (Health.inCrashLoop(this)) SafeModeActivity::class.java else MainActivity::class.java
            Health.log(this, "restarting: ${next.simpleName}")
            // Safe mode sends no heartbeat, so the watchdog must stand down;
            // a restarted app gets its start-up time again.
            if (next == MainActivity::class.java) {
                WatchdogService.arm(this)
            } else {
                WatchdogService.disarm(this)
            }
            startActivity(
                Intent(this, next)
                    .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TASK),
            )
            finish()
        }, 900)
    }

    @Deprecated("Back must not leave the kiosk")
    override fun onBackPressed() {
    }

    override fun onWindowFocusChanged(focused: Boolean) {
        super.onWindowFocusChanged(focused)
        if (focused) Health.fullScreen(window)
    }

    override fun onDestroy() {
        handler.removeCallbacksAndMessages(null)
        super.onDestroy()
    }
}
