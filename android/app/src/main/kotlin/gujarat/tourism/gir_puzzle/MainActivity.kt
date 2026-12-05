package gujarat.tourism.gir_puzzle

import android.app.ActivityManager
import android.app.admin.DevicePolicyManager
import android.app.role.RoleManager
import android.content.ComponentName
import android.content.Intent
import android.content.IntentFilter
import android.content.pm.PackageManager
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.os.UserManager
import android.provider.Settings
import android.view.WindowManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    /** Set once staff have entered the code, so the app does not lock again on its way out. */
    private var leaving = false

    /** A test-only fault to inject (see docs/reliability.md); the shipped app never reads it. */
    private var fault: String? = null

    private val handler = Handler(Looper.getMainLooper())

    /** Pins the screen on a device where this app is not the device owner. */
    private val pin = object : Runnable {
        override fun run() {
            if (leaving || isOwner()) return
            if (!isPinnedOrLocked()) {
                try {
                    startLockTask()
                } catch (e: Exception) {
                    Health.log(this@MainActivity, "screen pinning refused: ${e.javaClass.simpleName}")
                }
            }
            // Looked at again shortly: unpinning does not always change focus.
            handler.postDelayed(this, 3_000)
        }
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        recordCrashes()
        fault = intent?.getStringExtra("fault")
        // A kiosk must not let the screen sleep between visitors.
        window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        fault = intent.getStringExtra("fault") ?: fault
    }

    override fun onResume() {
        super.onResume()
        if (leaving) return
        lock()
        if (Health.inCrashLoop(this)) {
            WatchdogService.disarm(this)
            startActivity(Intent(this, SafeModeActivity::class.java))
        } else {
            WatchdogService.arm(this)
        }
    }

    /**
     * Pins again whenever the app is in front and not pinned: when it opens,
     * and after "No thanks" or the unpin gesture. The short wait lets Android's
     * own message close first.
     */
    override fun onWindowFocusChanged(hasFocus: Boolean) {
        super.onWindowFocusChanged(hasFocus)
        handler.removeCallbacks(pin)
        if (hasFocus) handler.postDelayed(pin, 1_000)
    }

    override fun onPause() {
        handler.removeCallbacks(pin)
        // Behind another screen the app may rest; silence is not a freeze.
        WatchdogService.disarm(this)
        super.onPause()
    }

    /** Notes a crash before Android ends the process, for crash-loop protection. */
    private fun recordCrashes() {
        val before = Thread.getDefaultUncaughtExceptionHandler()
        if (before is CrashRecorder) return
        Thread.setDefaultUncaughtExceptionHandler(CrashRecorder(applicationContext, before))
    }

    private class CrashRecorder(
        val context: android.content.Context,
        val next: Thread.UncaughtExceptionHandler?,
    ) : Thread.UncaughtExceptionHandler {
        override fun uncaughtException(thread: Thread, error: Throwable) {
            Health.failure(context, "crash: ${error.javaClass.simpleName}: ${error.message}")
            try {
                // Asked for while this app is still on screen, so Android allows it.
                ReviveActivity.open(context)
                // Ending quietly keeps Android's "keeps stopping" box away.
                android.os.Process.killProcess(android.os.Process.myPid())
            } catch (e: Exception) {
                next?.uncaughtException(thread, error)
            }
        }
    }

    /** Faults used to prove recovery works. Only a test build asks for them. */
    private fun injectNativeFault(kind: String) {
        window.decorView.post {
            when (kind) {
                "nativefreeze" -> Thread.sleep(120_000)
                "crash" -> throw IllegalStateException("injected crash")
            }
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "gir_puzzle/kiosk")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "beat" -> {
                        if (!leaving) WatchdogService.beat(this)
                        result.success(null)
                    }
                    "log" -> {
                        Health.log(this, call.arguments as? String ?: "")
                        result.success(null)
                    }
                    "takeFault" -> {
                        result.success(fault)
                        fault = null
                    }
                    "nativeFault" -> {
                        injectNativeFault(call.arguments as? String ?: "")
                        result.success(null)
                    }
                    "isDeviceOwner" -> result.success(isOwner())
                    "quit" -> {
                        quit()
                        result.success(null)
                    }
                    "release" -> {
                        releaseKiosk()
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private val policy: DevicePolicyManager
        get() = getSystemService(DevicePolicyManager::class.java)

    private val admin: ComponentName
        get() = ComponentName(this, KioskAdminReceiver::class.java)

    /** True when the kiosk was set up with this app as the "device owner" (docs/kiosk.md). */
    private fun isOwner(): Boolean = policy.isDeviceOwnerApp(packageName)

    /**
     * Full kiosk lock, only possible as device owner: no Home, no recent apps,
     * no notification shade, no power menu, and this app is the home screen,
     * so it comes back after a restart. Only [quit], behind the code, undoes it.
     */
    private fun lock() {
        if (!isOwner()) return
        policy.setLockTaskPackages(admin, arrayOf(packageName))
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            policy.setLockTaskFeatures(admin, DevicePolicyManager.LOCK_TASK_FEATURE_NONE)
        }
        val home = IntentFilter(Intent.ACTION_MAIN).apply {
            addCategory(Intent.CATEGORY_HOME)
            addCategory(Intent.CATEGORY_DEFAULT)
        }
        policy.clearPackagePersistentPreferredActivities(admin, packageName)
        policy.addPersistentPreferredActivity(admin, home, ComponentName(this, MainActivity::class.java))
        policy.setKeyguardDisabled(admin, true)
        // Safe mode would start the device without this app.
        policy.addUserRestriction(admin, UserManager.DISALLOW_SAFE_BOOT)
        val activities = getSystemService(ActivityManager::class.java)
        if (activities.lockTaskModeState == ActivityManager.LOCK_TASK_MODE_NONE) {
            startLockTask()
        }
    }

    private fun isPinnedOrLocked(): Boolean =
        getSystemService(ActivityManager::class.java).lockTaskModeState !=
            ActivityManager.LOCK_TASK_MODE_NONE

    private fun unpin() {
        try {
            if (isPinnedOrLocked()) stopLockTask()
        } catch (e: Exception) {
            Health.log(this, "unpin failed: ${e.javaClass.simpleName}")
        }
    }

    private fun unlock() {
        handler.removeCallbacks(pin)
        unpin()
        if (!isOwner()) return
        policy.clearPackagePersistentPreferredActivities(admin, packageName)
        policy.setKeyguardDisabled(admin, false)
        policy.clearUserRestriction(admin, UserManager.DISALLOW_SAFE_BOOT)
    }

    /**
     * Closes the app. On a locked kiosk this unlocks it until the app is next
     * started, and opens the Android settings for staff. If this app is only
     * the home screen, Android would start it again at once, so the home-app
     * settings are opened first.
     */
    private fun quit() {
        leaving = true
        WatchdogService.disarm(this)
        // A pinned app cannot close itself.
        if (!isOwner()) unlock()
        when {
            isOwner() -> {
                unlock()
                openSettings(Settings.ACTION_SETTINGS)
            }
            isDefaultHome() -> openSettings(Settings.ACTION_HOME_SETTINGS)
        }
        finishAndRemoveTask()
    }

    /** Gives up device ownership, so the app can be removed without wiping the kiosk. */
    @Suppress("DEPRECATION")
    private fun releaseKiosk() {
        leaving = true
        WatchdogService.disarm(this)
        if (!isOwner()) unlock()
        if (isOwner()) {
            unlock()
            policy.clearDeviceOwnerApp(packageName)
        }
        // Android keeps this app as the home screen; staff pick another here.
        openSettings(Settings.ACTION_HOME_SETTINGS)
        finishAndRemoveTask()
    }

    private fun openSettings(action: String) {
        try {
            startActivity(Intent(action).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
        } catch (e: Exception) {
            startActivity(Intent(Settings.ACTION_SETTINGS).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
        }
    }

    /** True only when Android has chosen this app as the device's home screen. */
    private fun isDefaultHome(): Boolean {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            val roles = getSystemService(RoleManager::class.java)
            return roles != null && roles.isRoleHeld(RoleManager.ROLE_HOME)
        }
        val home = Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_HOME)
        val info = packageManager.resolveActivity(home, PackageManager.MATCH_DEFAULT_ONLY)
        return info?.activityInfo?.packageName == packageName
    }
}
