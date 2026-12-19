package com.chessoffline

import android.annotation.SuppressLint
import android.app.Activity
import android.os.*
import android.view.View
import android.webkit.JavascriptInterface
import android.webkit.WebView
import android.webkit.WebViewClient

class MainActivity : Activity() {
    private lateinit var web: WebView
    private lateinit var vib: Vibrator

    inner class Native {
        @JavascriptInterface fun info() = "Haptic native aktif (Android ${Build.VERSION.SDK_INT}). Atur kekuatan di slider."
        @JavascriptInterface fun haptic(kind: String, strength: Double) {
            val s = strength.toFloat().coerceIn(0.1f, 1f)
            try { vib.vibrate(effect(kind, s)) } catch (_: Exception) {}
        }
    }

    private fun effect(kind: String, s: Float): VibrationEffect {
        if (Build.VERSION.SDK_INT >= 30) {
            val P = VibrationEffect.Composition::class.java
            fun prim(vararg p: Pair<Int, Float>, gap: Int = 0): VibrationEffect? {
                if (!vib.areAllPrimitivesSupported(*p.map { it.first }.toIntArray())) return null
                val c = VibrationEffect.startComposition()
                p.forEachIndexed { i, x -> c.addPrimitive(x.first, x.second.coerceIn(0.05f, 1f), if (i == 0) 0 else gap) }
                return c.compose()
            }
            val e = when (kind) {
                "select" -> prim(VibrationEffect.Composition.PRIMITIVE_LOW_TICK to s * 0.5f)
                "move" -> prim(VibrationEffect.Composition.PRIMITIVE_CLICK to s * 0.8f)
                "capture" -> prim(VibrationEffect.Composition.PRIMITIVE_THUD to s, VibrationEffect.Composition.PRIMITIVE_CLICK to s * 0.6f, gap = 15)
                "check" -> prim(VibrationEffect.Composition.PRIMITIVE_CLICK to s, VibrationEffect.Composition.PRIMITIVE_CLICK to s, gap = 110)
                "win" -> prim(VibrationEffect.Composition.PRIMITIVE_CLICK to s * .7f, VibrationEffect.Composition.PRIMITIVE_CLICK to s * .85f, VibrationEffect.Composition.PRIMITIVE_CLICK to s, VibrationEffect.Composition.PRIMITIVE_THUD to s, gap = 90)
                else -> prim(VibrationEffect.Composition.PRIMITIVE_THUD to s, VibrationEffect.Composition.PRIMITIVE_THUD to s * .6f, gap = 120)
            }
            if (e != null) return e
        }
        if (Build.VERSION.SDK_INT >= 29) {
            return VibrationEffect.createPredefined(when (kind) {
                "select" -> VibrationEffect.EFFECT_TICK
                "capture", "lose" -> VibrationEffect.EFFECT_HEAVY_CLICK
                "check", "win" -> VibrationEffect.EFFECT_DOUBLE_CLICK
                else -> VibrationEffect.EFFECT_CLICK
            })
        }
        val amp = (255 * s).toInt().coerceIn(1, 255)
        return when (kind) {
            "select" -> VibrationEffect.createOneShot(8, amp)
            "move" -> VibrationEffect.createOneShot(15, amp)
            "capture" -> VibrationEffect.createOneShot(26, amp)
            else -> VibrationEffect.createWaveform(longArrayOf(0, 18, 90, 18), intArrayOf(0, amp, 0, amp), -1)
        }
    }

    @SuppressLint("SetJavaScriptEnabled")
    override fun onCreate(b: Bundle?) {
        super.onCreate(b)
        vib = if (Build.VERSION.SDK_INT >= 31)
            (getSystemService(VIBRATOR_MANAGER_SERVICE) as VibratorManager).defaultVibrator
        else @Suppress("DEPRECATION") getSystemService(VIBRATOR_SERVICE) as Vibrator
        web = WebView(this)
        web.settings.javaScriptEnabled = true
        web.settings.domStorageEnabled = true
        web.settings.mediaPlaybackRequiresUserGesture = false
        web.overScrollMode = View.OVER_SCROLL_NEVER
        web.setBackgroundColor(0xFF131F24.toInt())
        web.addJavascriptInterface(Native(), "Native")
        web.webViewClient = WebViewClient()
        setContentView(web)
        web.loadUrl("file:///android_asset/index.html")
    }

    @Deprecated("Deprecated in Java")
    override fun onBackPressed() {
        web.evaluateJavascript("window.appBack&&window.appBack()") { r -> if (r != "true") finish() }
    }
}
