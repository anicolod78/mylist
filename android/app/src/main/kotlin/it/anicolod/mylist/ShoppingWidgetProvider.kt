package it.anicolod.mylist

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetProvider

/**
 * Widget della home screen che mostra la lista della spesa PREFERITA.
 * I dati (title/body) sono scritti da Flutter tramite il pacchetto home_widget.
 */
class ShoppingWidgetProvider : HomeWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences
    ) {
        appWidgetIds.forEach { widgetId ->
            val views = RemoteViews(context.packageName, R.layout.shopping_widget).apply {
                val title = widgetData.getString("title", "Lista spesa") ?: "Lista spesa"
                val body = widgetData.getString("body", "…") ?: "…"
                setTextViewText(R.id.widget_title, title)
                setTextViewText(R.id.widget_body, body)

                // Tap sul widget → apre l'app.
                val pendingIntent = HomeWidgetLaunchIntent.getActivity(
                    context,
                    MainActivity::class.java
                )
                setOnClickPendingIntent(R.id.widget_root, pendingIntent)
            }
            appWidgetManager.updateAppWidget(widgetId, views)
        }
    }
}
