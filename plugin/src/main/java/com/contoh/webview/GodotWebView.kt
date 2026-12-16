package com.contoh.webview

import android.graphics.Color
import android.view.ViewGroup
import android.webkit.WebResourceRequest
import android.webkit.WebView
import android.webkit.WebViewClient
import android.widget.Button
import android.widget.LinearLayout
import org.godotengine.godot.Godot
import org.godotengine.godot.plugin.GodotPlugin
import org.godotengine.godot.plugin.UsedByGodot

class GodotWebView(godot: Godot) : GodotPlugin(godot) {
    private var root: LinearLayout? = null
    private var web: WebView? = null

    override fun getPluginName() = "GodotWebView"

    @UsedByGodot
    fun open(url: String) {
        val act = activity ?: return
        act.runOnUiThread {
            if (root == null) {
                val view = WebView(act)
                view.settings.javaScriptEnabled = true
                view.settings.domStorageEnabled = true
                view.webViewClient = object : WebViewClient() {
                    // Tahan link non-web (intent://, vnd.youtube:) supaya tidak error
                    override fun shouldOverrideUrlLoading(v: WebView, r: WebResourceRequest): Boolean =
                        r.url.scheme != "http" && r.url.scheme != "https"
                }
                val back = Button(act).apply {
                    text = "Tutup"
                    setOnClickListener { close() }
                }
                val box = LinearLayout(act).apply {
                    orientation = LinearLayout.VERTICAL
                    setBackgroundColor(Color.BLACK)
                    fitsSystemWindows = true
                    addView(back, LinearLayout.LayoutParams(-1, -2))
                    addView(view, LinearLayout.LayoutParams(-1, 0, 1f))
                }
                act.addContentView(box, ViewGroup.LayoutParams(-1, -1))
                web = view
                root = box
            }
            web?.loadUrl(url)
        }
    }

    @UsedByGodot
    fun close() {
        activity?.runOnUiThread {
            (root?.parent as? ViewGroup)?.removeView(root)
            web?.destroy()
            web = null
            root = null
        }
    }
}
