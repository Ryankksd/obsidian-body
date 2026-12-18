package io.obsidianbody.obsidian_body

import android.os.Build
import android.os.Bundle
import io.flutter.embedding.android.FlutterFragmentActivity

// FlutterFragmentActivity é exigida pelo local_auth (biometria).
class MainActivity : FlutterFragmentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        useHighestRefreshRate()
    }

    override fun onResume() {
        super.onResume()
        useHighestRefreshRate()
    }

    /**
     * Pede a maior taxa de atualização da tela (90/120 Hz) na resolução atual.
     * Vários aparelhos (Samsung, Xiaomi, Motorola) deixam o app em 60 Hz se ele
     * não pedir, e a rolagem fica menos lisa do que nos outros apps.
     */
    private fun useHighestRefreshRate() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M) return
        @Suppress("DEPRECATION")
        val display = (if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) display else windowManager.defaultDisplay)
            ?: return
        val current = display.mode
        val best = display.supportedModes
            .filter { it.physicalWidth == current.physicalWidth && it.physicalHeight == current.physicalHeight }
            .maxByOrNull { it.refreshRate } ?: return
        if (best.modeId == window.attributes.preferredDisplayModeId) return
        window.attributes = window.attributes.also { it.preferredDisplayModeId = best.modeId }
    }
}
