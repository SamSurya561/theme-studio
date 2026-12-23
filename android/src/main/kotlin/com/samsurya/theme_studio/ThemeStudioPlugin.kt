package com.samsurya.theme_studio

import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.pm.ActivityInfo
import android.content.pm.PackageManager
import android.content.pm.ShortcutInfo
import android.content.pm.ShortcutManager
import android.graphics.BitmapFactory
import android.graphics.drawable.Icon
import android.os.Build
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/** Changes the launcher icon by switching activity-aliases, and pins a shortcut with your own logo. */
class ThemeStudioPlugin : FlutterPlugin, MethodChannel.MethodCallHandler {
    private lateinit var channel: MethodChannel
    private lateinit var context: Context

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        context = binding.applicationContext
        channel = MethodChannel(binding.binaryMessenger, "theme_studio/icon")
        channel.setMethodCallHandler(this)
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) = channel.setMethodCallHandler(null)

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) = try {
        when (call.method) {
            "setIcon" -> setIcon(call.argument<String>("alias") ?: "MainActivity", result)
            "pinShortcut" -> pin(call.argument<ByteArray>("png")!!, call.argument<String>("label") ?: "App", result)
            else -> result.notImplemented()
        }
    } catch (e: Exception) {
        result.error("theme_studio", e.message, null)
    }

    private fun aliases(): List<ActivityInfo> =
        context.packageManager.getPackageInfo(context.packageName, PackageManager.GET_ACTIVITIES or PackageManager.MATCH_DISABLED_COMPONENTS)
            .activities?.filter { it.targetActivity != null } ?: emptyList()

    private fun setIcon(alias: String, result: MethodChannel.Result) {
        val all = aliases().map { it.name }
        // The Kotlin package can differ from the app id, so match the last part.
        val wanted = all.firstOrNull { it.substringAfterLast('.') == alias }
            ?: return result.error("unknown", "No icon $alias", null)
        fun switch(name: String, state: Int) =
            context.packageManager.setComponentEnabledSetting(ComponentName(context.packageName, name), state, PackageManager.DONT_KILL_APP)
        // Turn the new one on first so there is always an icon.
        switch(wanted, PackageManager.COMPONENT_ENABLED_STATE_ENABLED)
        for (a in all) if (a != wanted) switch(a, PackageManager.COMPONENT_ENABLED_STATE_DISABLED)
        result.success(true)
    }

    private fun pin(png: ByteArray, label: String, result: MethodChannel.Result) {
        val sm = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) context.getSystemService(ShortcutManager::class.java) else null
        if (sm == null || !sm.isRequestPinShortcutSupported) return result.success(false)
        // Open the real screen, not an alias that may be switched off later.
        val target = aliases().firstOrNull()?.targetActivity
        val intent = if (target != null) Intent().setComponent(ComponentName(context.packageName, target))
        else context.packageManager.getLaunchIntentForPackage(context.packageName)!!
        val info = ShortcutInfo.Builder(context, "theme_studio_" + System.currentTimeMillis())
            .setShortLabel(label)
            .setIcon(Icon.createWithBitmap(BitmapFactory.decodeByteArray(png, 0, png.size)))
            .setIntent(intent.setAction(Intent.ACTION_MAIN))
            .build()
        result.success(sm.requestPinShortcut(info, null))
    }
}
