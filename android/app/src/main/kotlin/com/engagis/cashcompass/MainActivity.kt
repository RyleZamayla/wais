package com.engagis.cashcompass

import android.appwidget.AppWidgetManager
import com.engagis.cashcompass.widgets.WaisWidgetProvider
import com.engagis.cashcompass.widgets.WidgetStore
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import org.json.JSONObject

// local_auth (biometrics) needs a FragmentActivity.
class MainActivity : FlutterFragmentActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // The app hands the widgets their figures here (see lib/core/services/home_widgets.dart).
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "wais/widgets").setMethodCallHandler { call, result ->
            when (call.method) {
                "update" -> {
                    val map = call.arguments as? Map<*, *>
                    if (map == null) {
                        result.error("bad_args", "Expected a map", null)
                    } else {
                        WidgetStore.save(applicationContext, JSONObject(map).toString())
                        WaisWidgetProvider.refreshAll(applicationContext)
                        result.success(null)
                    }
                }
                "canPin" -> result.success(AppWidgetManager.getInstance(this).isRequestPinAppWidgetSupported)
                "pin" -> {
                    val component = WaisWidgetProvider.component(this, call.arguments as? String ?: "")
                    result.success(
                        component != null && AppWidgetManager.getInstance(this).requestPinAppWidget(component, null, null),
                    )
                }
                else -> result.notImplemented()
            }
        }
    }
}
