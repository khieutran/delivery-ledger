package com.tvkhieu98.sogiaohang

import android.os.Build
import android.os.Bundle
import android.view.Display
import io.flutter.embedding.android.FlutterActivity

class MainActivity : FlutterActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        preferHighestRefreshRate()
    }

    /**
     * Nhiều máy Android (nhất là Xiaomi) để app ở 60 Hz dù màn 90/120 Hz (specs/010-ui-polish R6).
     * Chọn chế độ cùng độ phân giải hiện tại có tần số cao nhất; hệ thống không cho (tiết kiệm pin) thì tự giữ 60 Hz.
     */
    @Suppress("DEPRECATION")
    private fun preferHighestRefreshRate() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M) return
        try {
            val display: Display =
                (if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) display else windowManager.defaultDisplay)
                    ?: return
            val current = display.mode
            val best = display.supportedModes
                .filter { it.physicalWidth == current.physicalWidth && it.physicalHeight == current.physicalHeight }
                .maxByOrNull { it.refreshRate }
                ?: return
            if (best.modeId == current.modeId) return
            window.attributes = window.attributes.apply { preferredDisplayModeId = best.modeId }
        } catch (_: Exception) {
            // Không đổi được tần số thì chạy bình thường.
        }
    }
}
