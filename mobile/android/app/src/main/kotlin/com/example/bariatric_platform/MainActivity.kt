package com.example.bariatric_platform

import android.content.Context
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.util.Log
import android.view.View
import android.view.ViewGroup
import android.view.WindowInsets
import android.view.WindowInsetsAnimation
import android.view.inputmethod.InputMethodManager
import io.flutter.embedding.android.FlutterFragmentActivity

/**
 * Fix for PHASE_CLIENT_APPLY_ANIMATION keyboard suppression on Android 12+ (API 31+).
 *
 * Root cause (confirmed via logcat analysis):
 *   The sequence restartInput() → showSoftInput() fails at PHASE_CLIENT_APPLY_ANIMATION.
 *   The sequence hideSoftInputFromWindow() → restartInput() → showSoftInput() succeeds.
 *   This is exactly what happens during a focus transfer (Flutter calls clearClient()
 *   which calls hideSoftInputFromWindow() before the next setClient()+show()).
 *
 * Fix: call hideSoftInputFromWindow() on resume to prime the IME server state.
 * After this, the first user tap goes through the working hide→show path.
 *
 * Additionally, a native DISPATCH_MODE_STOP callback on the decorView blocks
 * Flutter's ImeSyncDeferringInsetsCallback from interfering with insets animations.
 */
class MainActivity : FlutterFragmentActivity() {

    private val handler = Handler(Looper.getMainLooper())

    override fun onResume() {
        super.onResume()

        // 1. Prime IME server state immediately (no delay needed).
        primeImeState()

        // 2. Install insets animation blocker once the FlutterView is attached.
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            handler.postDelayed({ installNativeInsetsBlocker() }, 200L)
        }
    }

    /**
     * Calls hideSoftInputFromWindow() to reset the IME server state.
     *
     * Without this, the very first showSoftInput() after launch is cancelled by
     * the system at PHASE_CLIENT_APPLY_ANIMATION (confirmed: onPrepare is never
     * called, so the cancellation is server-side before callbacks are dispatched).
     * After a hide→show cycle the server accepts the show request correctly.
     */
    private fun primeImeState() {
        val imm = getSystemService(Context.INPUT_METHOD_SERVICE) as InputMethodManager
        val token = window.decorView.windowToken
        imm.hideSoftInputFromWindow(token, 0)
        Log.d("KeyboardFix", "IME state primed — hideSoftInputFromWindow dispatched")
    }

    /**
     * Installs a native WindowInsetsAnimation.Callback with DISPATCH_MODE_STOP on
     * the decorView, and clears Flutter's ImeSyncDeferringInsetsCallback on FlutterView.
     * Belt-and-suspenders on top of the IME primer.
     */
    @androidx.annotation.RequiresApi(Build.VERSION_CODES.R)
    private fun installNativeInsetsBlocker() {
        val blocker = object : WindowInsetsAnimation.Callback(DISPATCH_MODE_STOP) {
            override fun onPrepare(animation: WindowInsetsAnimation) {
                // If we reach here the animation is properly dispatched — log for diagnostics.
                Log.d("KeyboardFix", "native onPrepare — IME animation intercepted at decorView ✓")
            }
            override fun onStart(
                animation: WindowInsetsAnimation,
                bounds: WindowInsetsAnimation.Bounds
            ): WindowInsetsAnimation.Bounds = bounds
            override fun onProgress(
                insets: WindowInsets,
                runningAnimations: MutableList<WindowInsetsAnimation>
            ): WindowInsets = insets
            override fun onEnd(animation: WindowInsetsAnimation) {}
        }

        window.decorView.setWindowInsetsAnimationCallback(blocker)
        Log.d("KeyboardFix", "Native DISPATCH_MODE_STOP installed on decorView (API ${Build.VERSION.SDK_INT})")

        findFlutterView(window.decorView)?.also { fv ->
            fv.setWindowInsetsAnimationCallback(null)
            Log.d("KeyboardFix", "Cleared ImeSyncDeferringInsetsCallback on FlutterView")
            fv.addOnAttachStateChangeListener(object : View.OnAttachStateChangeListener {
                override fun onViewAttachedToWindow(v: View) {
                    v.setWindowInsetsAnimationCallback(null)
                    Log.d("KeyboardFix", "Re-cleared FlutterView callback after re-attach")
                }
                override fun onViewDetachedFromWindow(v: View) {}
            })
        }
    }

    private fun findFlutterView(root: View): View? {
        if (root.javaClass.name.endsWith("FlutterView")) return root
        if (root is ViewGroup) {
            for (i in 0 until root.childCount) {
                findFlutterView(root.getChildAt(i))?.let { return it }
            }
        }
        return null
    }
}
