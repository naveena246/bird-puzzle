package gujarat.tourism.gir_puzzle

import android.app.ActivityManager
import android.app.Service
import android.content.Context
import android.content.Intent
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.os.Process
import android.os.SystemClock

/**
 * Runs in its own process (":watchdog"), so it keeps working when the app
 * freezes. While the app is on screen it expects a heartbeat every couple of
 * seconds. The beat starts in Dart and passes through Android's main thread,
 * so it stops if either one hangs. Silence for [LIMIT_MS] means the app is
 * stuck: [ReviveActivity] ends it and opens it again.
 */
class WatchdogService : Service() {
    companion object {
        private const val LIMIT_MS = 15_000L

        /** Extra time to start up before silence counts. */
        private const val START_GRACE_MS = 30_000L
        private const val CHECK_MS = 2_000L

        private const val ARM = "arm"
        private const val BEAT = "beat"
        private const val DISARM = "disarm"

        fun arm(c: Context) = send(c, ARM)

        fun beat(c: Context) = send(c, BEAT)

        fun disarm(c: Context) = send(c, DISARM)

        private fun send(c: Context, what: String) {
            try {
                c.startService(Intent(c, WatchdogService::class.java).setAction(what))
            } catch (e: Exception) {
                Health.log(c, "watchdog $what not delivered: ${e.javaClass.simpleName}")
            }
        }
    }

    private val handler = Handler(Looper.getMainLooper())
    private var armed = false
    private var deadline = 0L

    private val check = object : Runnable {
        override fun run() {
            if (armed && SystemClock.elapsedRealtime() > deadline) recover()
            handler.postDelayed(this, CHECK_MS)
        }
    }

    override fun onCreate() {
        super.onCreate()
        handler.postDelayed(check, CHECK_MS)
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        val now = SystemClock.elapsedRealtime()
        when (intent?.action) {
            ARM -> {
                armed = true
                deadline = maxOf(deadline, now + START_GRACE_MS)
            }
            BEAT -> {
                armed = true
                deadline = now + LIMIT_MS
            }
            DISARM -> {
                armed = false
                deadline = 0
            }
        }
        return START_NOT_STICKY
    }

    private fun recover() {
        Health.failure(this, "app froze (no heartbeat for ${LIMIT_MS / 1000}s); restarting it")
        deadline = SystemClock.elapsedRealtime() + START_GRACE_MS
        val stuck = appProcessIds()
        try {
            // While the frozen app is still on screen Android allows this.
            ReviveActivity.open(this)
        } catch (e: Exception) {
            Health.log(this, "Android refused the restart: ${e.javaClass.simpleName}")
        }
        // A hung main thread can hold the recovery screen back (and bring up
        // Android's "not responding" box), so end the stuck process from here
        // as well. The request above has already been accepted by then.
        handler.postDelayed({ stuck.forEach { Process.killProcess(it) } }, 2_000)
    }

    private fun appProcessIds(): List<Int> = getSystemService(ActivityManager::class.java)
        .runningAppProcesses
        ?.filter { it.processName == packageName }
        ?.map { it.pid }
        ?: emptyList()

    override fun onDestroy() {
        handler.removeCallbacksAndMessages(null)
        super.onDestroy()
    }
}
