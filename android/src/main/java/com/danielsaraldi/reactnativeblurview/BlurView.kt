package com.danielsaraldi.reactnativeblurview

import android.content.Context
import android.content.res.Configuration
import android.graphics.Color
import android.os.Build
import android.util.AttributeSet
import android.util.Log
import android.view.ViewGroup
import android.app.Activity
import androidx.core.graphics.ColorUtils
import androidx.core.graphics.drawable.toDrawable
import com.facebook.react.bridge.ReactApplicationContext
import eightbitlab.com.blurview.BlurViewFacade
import com.facebook.react.uimanager.ThemedReactContext
import com.facebook.react.uimanager.UIManagerHelper
import com.facebook.react.uimanager.common.UIManagerType
import kotlin.math.roundToInt

class BlurView : eightbitlab.com.blurview.BlurView {
  private var targetId: Int? = null
  private var androidColor: Int? = null
  private var colorString: String = "light"
  private var overlayColor: BlurOverlayColor = BlurOverlayColor.fromString(this.colorString, resources.configuration)
  private var radius: Float = 20f * INTENSITY
  private var rawRadius: Float = 10f
  private var downscaleFactor: Float = 6f
  private var targetView: TargetView? = null
  private var suspended: Boolean = false
  private var blurFacade: BlurViewFacade? = null
  private var setupTarget: TargetView? = null
  private var setupDownscaleFactor: Float = 0f
  private var setupPosted: Boolean = false
  private val setupRunnable: Runnable = Runnable {
    this.setupPosted = false
    this.applySetup()
  }
  private var reactContext: ReactApplicationContext

  companion object {
    private const val TAG: String = "BlurView"
    private const val INTENSITY: Float = 0.175f
    private const val MAX_RADIUS: Float = 100f * INTENSITY
    private const val MIN_RADIUS: Float = 0.00001f
    private const val MIN_DOWNSCALE_FACTOR: Float = 1f
    private const val MAX_DOWNSCALE_FACTOR: Float = 100f
  }

  constructor(context: Context?) : super(context) {
    this.reactContext = (context as ThemedReactContext).reactApplicationContext

    this.setupBlurView()
  }

  constructor(context: Context?, attrs: AttributeSet?) : super(context, attrs) {
    this.reactContext = (context as ThemedReactContext).reactApplicationContext

    this.setupBlurView()
  }

  constructor(context: Context?, attrs: AttributeSet?, defStyleAttr: Int) : super(
    context,
    attrs,
    defStyleAttr
  ) {
    this.reactContext = (context as ThemedReactContext).reactApplicationContext

    this.setupBlurView()
  }

  override fun onAttachedToWindow() {
    super.onAttachedToWindow()

    if (this.targetView == null && this.targetId != null) {
      this.resolveTargetView()
    }

    this.findProgressiveMask()?.let { mask ->
      this.suspended = mask.isMaskEmpty
    }

    this.requestSetup()
  }

  override fun onDetachedFromWindow() {
    super.onDetachedFromWindow()

    this.removeCallbacks(this.setupRunnable)
    this.setupPosted = false
  }

  override fun generateLayoutParams(p: ViewGroup.LayoutParams?): ViewGroup.LayoutParams {
    return ViewGroup.MarginLayoutParams(p)
  }

  override fun checkLayoutParams(p: ViewGroup.LayoutParams?): Boolean {
    return p is ViewGroup.MarginLayoutParams
  }

  override fun onMeasure(widthMeasureSpec: Int, heightMeasureSpec: Int) {
    // Trust React Native to provide correct dimensions
    setMeasuredDimension(
      MeasureSpec.getSize(widthMeasureSpec),
      MeasureSpec.getSize(heightMeasureSpec)
    )
  }

  /**
   * Override onLayout to properly position children according to React Native's Yoga layout.
   */
  override fun onLayout(changed: Boolean, left: Int, top: Int, right: Int, bottom: Int) {
    // No-op: Layout is handled by React Native's UIManager.
    // We override this to prevent the superclass (BlurViewGroup/FrameLayout) from
    // re-positioning children based on its own logic (e.g. gravity), which would
    // conflict with React Native's layout.
  }

  /**
   * Handle configuration changes, such as dark mode or orientation changes.
   * This ensures the blur view updates its overlay color based on the new
   * configuration.
   */
  override fun onConfigurationChanged(config: Configuration) {
    super.onConfigurationChanged(config)

    // The window background may change with the theme.
    if (this.setupTarget != null) {
      this.blurFacade?.setFrameClearDrawable(this.getAppropriateBackground())
    }

    val currentOverlayColor = BlurOverlayColor.fromString(this.colorString, config)
    if (this.androidColor != null || currentOverlayColor == this.overlayColor) return

    this.setOverlayColor(this.colorString)
  }

  private fun setupBlurView() {
    val color = this.getBlurColor()

    super.setBackgroundColor(color)
    super.layoutParams = ViewGroup.LayoutParams(
      ViewGroup.LayoutParams.MATCH_PARENT,
      ViewGroup.LayoutParams.MATCH_PARENT
    )
    super.clipChildren = true
    super.clipToOutline = true
  }

  /**
   * Schedules `applySetup` for the next frame, after all views are mounted.
   * Several calls in the same frame, such as one per prop setter on mount,
   * run it only once.
   */
  private fun requestSetup() {
    if (this.setupPosted) return

    this.setupPosted = true
    this.post(this.setupRunnable)
  }

  private fun applySetup() {
    val color = this.getBlurColor()

    if (this.targetView == null && this.targetId != null) {
      this.resolveTargetView()
    }

    val target = this.targetView

    if (target == null) {
      this.blurFacade = null
      this.setupTarget = null

      super.setBackgroundColor(color)
      super.setOverlayColor(color)
      this.applyBlurEnabled()

      Log.e(TAG, "Target view not found: $targetId")
      return
    }

    if (target !== this.setupTarget || this.downscaleFactor != this.setupDownscaleFactor) {
      this.blurFacade = super.setupWith(target.blurTarget, this.downscaleFactor, false)
        .setFrameClearDrawable(this.getAppropriateBackground())
      this.setupTarget = target
      this.setupDownscaleFactor = this.downscaleFactor
    }

    super.setBlurRadius(this.radius)
    super.setOverlayColor(color)
    this.applyBlurEnabled()
  }

  private fun applyBlurEnabled() {
    val enabled = this.setupTarget != null && !this.suspended

    super.setBlurAutoUpdate(enabled)
    super.setBlurEnabled(enabled)
  }

  private fun findProgressiveMask(): ProgressiveMaskView? {
    var current = this.parent

    while (current != null) {
      if (current is ProgressiveMaskView) return current
      current = current.parent
    }

    return null
  }

  /**
   * Stops capturing and blurring the target while suspended. Used by
   * `ProgressiveMaskView` when its mask is empty.
   */
  fun setSuspended(suspended: Boolean) {
    if (this.suspended == suspended) return

    this.suspended = suspended
    this.applyBlurEnabled()
  }

  /**
   * This method attempts to obtain a background in the following priority order:
   * 1. The current window's decor view background (if available)
   * 2. A fallback overlay color converted to a drawable
   */
  private fun getAppropriateBackground(): android.graphics.drawable.Drawable {
    try {
      val activity = this.getActivityFromContext()
      activity?.window?.decorView?.background?.let {
        return it
      }

      activity?.window?.let { window ->
        val windowBackground = window.decorView.background
        windowBackground?.let {
          return it
        }
      }

      return this.overlayColor.color.toDrawable()
    } catch (e: Exception) {
      Log.e(TAG, "Error getting background: ${e.message}")

      return this.overlayColor.color.toDrawable()
    }
  }

  /**
   * Traverses the context hierarchy to find the associated Activity.
   * This method unwraps the context chain by checking each context in the hierarchy.
   * It handles ContextWrapper instances by accessing their base context recursively
   * until it either finds an Activity or reaches the end of the chain.
   */
  private fun getActivityFromContext(): Activity? {
    var context = this.context

    while (context != null) {
      when (context) {
        is Activity -> return context
        is android.content.ContextWrapper -> {
          context = context.baseContext
        }
        else -> {
          Log.e(TAG, "Context is not an Activity or ContextWrapper")
          break
        }
      }
    }

    return null
  }

  private fun getBlurColor(): Int {
    this.androidColor?.let { return it }

    val currentColor = this.overlayColor.color
    val alphaFactor = Color.alpha(currentColor) * (this.rawRadius / 100f)
    val alpha = alphaFactor.roundToInt()
    return ColorUtils.setAlphaComponent(currentColor, alpha)
  }

  private fun resolveTargetView() {
    val id = this.targetId

    if (id == null) {
      this.targetView = null
      return
    }

    this.targetView = try {
      val fabricUIManager = UIManagerHelper.getUIManager(
        reactContext,
        UIManagerType.FABRIC
      )
      fabricUIManager?.resolveView(id) as? TargetView
    } catch (e: Exception) {
      Log.w(TAG, "Unable to resolve target view $id: ${e.message}")
      null
    }
  }

  fun setOverlayColor(overlayColor: String) {
    val overlay = BlurOverlayColor.fromString(overlayColor, resources.configuration)

    this.overlayColor = overlay
    this.colorString = overlayColor

    if (this.androidColor != null) return

    val color = this.getBlurColor()
    super.setBackgroundColor(color)
    super.setOverlayColor(color)
  }

  fun setAndroidColor(androidColor: Int?) {
    this.androidColor = androidColor

    val color = this.getBlurColor()
    super.setBackgroundColor(color)
    super.setOverlayColor(color)
  }

  fun setRadius(radius: Float) {
    this.rawRadius = radius.coerceIn(0f, 100f)

    val radiusValue = radius * INTENSITY
    val clippedRadius = radiusValue.coerceIn(MIN_RADIUS, MAX_RADIUS)

    this.radius = clippedRadius

    super.setBlurRadius(clippedRadius)

    val color = this.getBlurColor()
    super.setBackgroundColor(color)
    super.setOverlayColor(color)
  }

  fun setDownscaleFactor(downscaleFactor: Float) {
    val clipped = downscaleFactor.coerceIn(MIN_DOWNSCALE_FACTOR, MAX_DOWNSCALE_FACTOR)

    if (this.downscaleFactor == clipped) return

    this.downscaleFactor = clipped

    this.requestSetup()
  }

  fun setTargetId(targetId: Int?) {
    if (this.targetId == targetId && this.targetView != null) return

    this.targetId = targetId
    this.resolveTargetView()
    this.requestSetup()
  }
}
