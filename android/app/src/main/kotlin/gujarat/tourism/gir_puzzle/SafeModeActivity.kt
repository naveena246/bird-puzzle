package gujarat.tourism.gir_puzzle

import android.app.Activity
import android.content.Intent
import android.graphics.BitmapFactory
import android.graphics.Color
import android.os.Bundle
import android.os.CountDownTimer
import android.view.Gravity
import android.view.View
import android.view.WindowManager
import android.widget.FrameLayout
import android.widget.ImageView
import android.widget.LinearLayout
import android.widget.TextView

/**
 * The last resort, when the app keeps failing: a plain native screen (no
 * Flutter, in the watchdog's process) with the lion painting and a short
 * message. After a minute's rest it opens the app again.
 */
class SafeModeActivity : Activity() {
    private var timer: CountDownTimer? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
        Health.log(this, "safe mode shown")
        WatchdogService.disarm(this)

        val root = FrameLayout(this)
        root.setBackgroundColor(Color.rgb(13, 27, 20))
        root.addView(painting(), FrameLayout.LayoutParams(-1, -1))
        root.addView(View(this).apply { setBackgroundColor(Color.argb(150, 6, 16, 12)) })

        val column = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER
            setPadding(48, 48, 48, 48)
        }
        column.addView(text("થોડી જ વારમાં પાછા આવીએ છીએ", 26f))
        column.addView(text("हम अभी वापस आते हैं", 24f))
        column.addView(text("We will be right back", 24f))
        val count = text("", 18f)
        column.addView(count)
        root.addView(column, FrameLayout.LayoutParams(-1, -1))
        root.addView(
            text("POWERED BY BYTEOSAURUS  |  © 2026", 11f),
            FrameLayout.LayoutParams(-1, -2, Gravity.BOTTOM),
        )
        setContentView(root)

        timer = object : CountDownTimer(60_000, 1_000) {
            override fun onTick(left: Long) {
                count.text = "${(left + 999) / 1000}"
            }

            override fun onFinish() {
                Health.clearFailures(this@SafeModeActivity)
                startActivity(
                    Intent(this@SafeModeActivity, MainActivity::class.java)
                        .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK),
                )
                finish()
            }
        }.start()
    }

    private fun painting(): ImageView = ImageView(this).apply {
        scaleType = ImageView.ScaleType.CENTER_CROP
        try {
            assets.open("flutter_assets/assets/puzzles/lion.webp").use {
                setImageBitmap(BitmapFactory.decodeStream(it, null, BitmapFactory.Options().apply { inSampleSize = 1 }))
            }
        } catch (e: Exception) {
            Health.log(context, "safe mode painting not read: ${e.javaClass.simpleName}")
        }
    }

    private fun text(value: String, size: Float) = TextView(this).apply {
        text = value
        textSize = size
        gravity = Gravity.CENTER
        setTextColor(Color.rgb(255, 247, 232))
        setPadding(0, 14, 0, 14)
    }

    @Deprecated("Back must not leave the kiosk")
    override fun onBackPressed() {
    }

    override fun onWindowFocusChanged(focused: Boolean) {
        super.onWindowFocusChanged(focused)
        if (focused) Health.fullScreen(window)
    }

    override fun onDestroy() {
        timer?.cancel()
        super.onDestroy()
    }
}
