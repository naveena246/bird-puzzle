package gujarat.tourism.gir_puzzle

import android.app.admin.DeviceAdminReceiver

/** Lets the kiosk make this app the "device owner", which allows a full screen lock. */
class KioskAdminReceiver : DeviceAdminReceiver()
