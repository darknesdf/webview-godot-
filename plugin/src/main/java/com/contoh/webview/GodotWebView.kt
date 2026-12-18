package com.contoh.webview

import android.app.Presentation
import android.content.Context
import android.graphics.SurfaceTexture
import android.hardware.display.DisplayManager
import android.hardware.display.VirtualDisplay
import android.os.SystemClock
import android.view.InputDevice
import android.view.MotionEvent
import android.view.Surface
import android.view.View
import android.view.ViewGroup
import android.webkit.WebChromeClient
import android.view.WindowManager
import android.webkit.WebResourceRequest
import android.webkit.WebView
import android.webkit.WebViewClient
import org.godotengine.godot.Godot
import org.godotengine.godot.plugin.GodotPlugin
import org.godotengine.godot.plugin.UsedByGodot
import javax.microedition.khronos.opengles.GL10

class GodotWebView(godot: Godot) : GodotPlugin(godot) {
    private var texture: SurfaceTexture? = null
    private var surface: Surface? = null
    private var display: VirtualDisplay? = null
    private var screen: Presentation? = null
    private var web: WebView? = null
    private var url = ""
    private var width = 960
    private var height = 540
    private var downTime = 0L
    private var desktopMode = false
    @Volatile private var dirty = false

    override fun getPluginName() = "GodotWebView"

    @UsedByGodot
    fun start(address: String, textureId: Int, w: Int, h: Int) {
        url = address
        width = w
        height = h
        runOnRenderThread {
            if (texture != null) return@runOnRenderThread
            val st = SurfaceTexture(textureId)
            st.setDefaultBufferSize(w, h)
            st.setOnFrameAvailableListener { dirty = true }
            texture = st
            surface = Surface(st)
            activity?.runOnUiThread { build() }
        }
    }

    override fun onGLDrawFrame(gl: GL10?) {
        if (dirty) {
            dirty = false
            texture?.updateTexImage()
        }
    }

    // Harus dipanggil di UI thread
    private fun build() {
        val act = activity ?: return
        val manager = act.getSystemService(Context.DISPLAY_SERVICE) as DisplayManager
        val vd = manager.createVirtualDisplay(
            "tv", width, height, if (desktopMode) 120 else 240, surface,
            DisplayManager.VIRTUAL_DISPLAY_FLAG_PRESENTATION
        ) ?: return
        val p = Presentation(act, vd.display)
        val view = WebView(p.context)
        view.settings.javaScriptEnabled = true
        view.settings.domStorageEnabled = true
        if (desktopMode) {
            view.settings.userAgentString =
                "Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/140.0.0.0 Safari/537.36"
            view.settings.useWideViewPort = true
            view.settings.loadWithOverviewMode = true
        }
        view.webViewClient = object : WebViewClient() {
            override fun shouldOverrideUrlLoading(v: WebView, r: WebResourceRequest): Boolean =
                r.url.scheme != "http" && r.url.scheme != "https"

            override fun doUpdateVisitedHistory(v: WebView, address: String, isReload: Boolean) {
                url = address
            }
        }
        // tombol layar penuh di dalam YouTube
        view.webChromeClient = object : WebChromeClient() {
            private var custom: View? = null

            override fun onShowCustomView(v: View, callback: CustomViewCallback) {
                custom = v
                p.addContentView(v, ViewGroup.LayoutParams(-1, -1))
            }

            override fun onHideCustomView() {
                (custom?.parent as? ViewGroup)?.removeView(custom)
                custom = null
            }
        }
        p.window?.addFlags(WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE)
        p.setContentView(view)
        p.show()
        view.loadUrl(url)
        display = vd
        screen = p
        web = view
    }

    private fun destroy() {
        screen?.dismiss()
        web?.destroy()
        display?.release()
        screen = null
        web = null
        display = null
    }

    // Bangun ulang layar dan WebView dari nol
    @UsedByGodot
    fun reload() {
        activity?.runOnUiThread {
            if (surface != null) {
                destroy()
                build()
            }
        }
    }

    @UsedByGodot
    fun js(code: String) {
        activity?.runOnUiThread { web?.evaluateJavascript(code, null) }
    }

    @UsedByGodot
    fun load(address: String) {
        activity?.runOnUiThread { web?.loadUrl(address) }
    }

    @UsedByGodot
    fun volume(direction: Int) {
        val audio = activity?.getSystemService(Context.AUDIO_SERVICE) as? android.media.AudioManager ?: return
        val adjust = if (direction == 0) android.media.AudioManager.ADJUST_TOGGLE_MUTE else direction
        audio.adjustStreamVolume(android.media.AudioManager.STREAM_MUSIC, adjust, android.media.AudioManager.FLAG_SHOW_UI)
    }

    @UsedByGodot
    fun current(): String = url

    @UsedByGodot
    fun desktop(on: Boolean) {
        activity?.runOnUiThread {
            desktopMode = on
            url = if (on) url.replace("//m.youtube.com", "//www.youtube.com")
                else url.replace("//www.youtube.com", "//m.youtube.com")
            if (surface != null) {
                destroy()
                build()
            }
        }
    }

    // action: 0 = tekan, 1 = lepas, 2 = geser; u, v = 0.0 - 1.0
    @UsedByGodot
    fun touch(action: Int, u: Float, v: Float) {
        activity?.runOnUiThread {
            val now = SystemClock.uptimeMillis()
            if (action == MotionEvent.ACTION_DOWN) downTime = now
            val e = MotionEvent.obtain(downTime, now, action, u * width, v * height, 0)
            e.source = InputDevice.SOURCE_TOUCHSCREEN
            web?.dispatchTouchEvent(e)
            e.recycle()
        }
    }

    override fun onMainPause() {
        activity?.runOnUiThread { web?.onPause() }
    }

    override fun onMainResume() {
        activity?.runOnUiThread { web?.onResume() }
    }
}
