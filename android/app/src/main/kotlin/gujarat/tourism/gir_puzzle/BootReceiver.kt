package gujarat.tourism.gir_puzzle

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

/** Opens the app when the kiosk starts (and after the app is updated). */
class BootReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val launch = Intent(context, MainActivity::class.java).addFlags(
            Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP,
        )
        context.startActivity(launch)
    }
}
