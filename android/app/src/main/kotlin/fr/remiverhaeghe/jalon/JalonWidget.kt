package fr.remiverhaeghe.jalon

import android.app.AlarmManager
import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.graphics.Color
import android.os.SystemClock
import android.text.SpannableStringBuilder
import android.text.Spanned
import android.text.style.ForegroundColorSpan
import android.view.View
import android.widget.RemoteViews
import org.json.JSONObject
import java.io.File
import java.time.LocalDate
import java.time.temporal.ChronoUnit
import java.util.Locale

/**
 * Widget d'écran d'accueil : les prochaines échéances, avec le temps restant.
 *
 * Il ne lit que `widget.json`, écrit par l'appli dans son dossier de documents : aucun réseau.
 * Le fichier porte des dates, le « J-3 » est calculé ici à chaque rafraîchissement, donc il
 * reste juste sans rouvrir l'appli. Android ne rafraîchit un widget que toutes les 30 minutes au
 * mieux : une alarme inexacte, reprogrammée à chaque passage, le relit tous les quarts d'heure
 * tant qu'un widget est posé.
 */
class JalonWidget : AppWidgetProvider() {

    override fun onEnabled(context: Context) {
        scheduleRefresh(context)
    }

    override fun onDisabled(context: Context) {
        alarmManager(context).cancel(refreshIntent(context))
    }

    override fun onReceive(context: Context, intent: Intent) {
        super.onReceive(context, intent)
        if (intent.action == ACTION_REFRESH) {
            val manager = AppWidgetManager.getInstance(context)
            val ids = manager.getAppWidgetIds(ComponentName(context, JalonWidget::class.java))
            if (ids.isNotEmpty()) {
                onUpdate(context, manager, ids)
            }
        }
    }

    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) {
        val lines = readLines(context)
        val cap = readCap(context)
        val open = context.packageManager.getLaunchIntentForPackage(context.packageName)?.let {
            PendingIntent.getActivity(context, 0, it, PendingIntent.FLAG_IMMUTABLE)
        }
        val slots = intArrayOf(
            R.id.jalon_line1, R.id.jalon_line2, R.id.jalon_line3, R.id.jalon_line4, R.id.jalon_line5,
        )
        for (id in ids) {
            val views = RemoteViews(context.packageName, R.layout.jalon_widget)
            if (cap == null) {
                views.setViewVisibility(R.id.jalon_cap, View.GONE)
            } else {
                views.setTextViewText(R.id.jalon_cap, cap)
                views.setViewVisibility(R.id.jalon_cap, View.VISIBLE)
            }
            for ((index, slot) in slots.withIndex()) {
                val line = lines.getOrNull(index)
                if (line == null) {
                    views.setViewVisibility(slot, View.GONE)
                } else {
                    views.setTextViewText(slot, line)
                    views.setViewVisibility(slot, View.VISIBLE)
                }
            }
            if (open != null) {
                views.setOnClickPendingIntent(R.id.jalon_root, open)
            }
            manager.updateAppWidget(id, views)
        }
        scheduleRefresh(context)
    }

    private fun french(): Boolean = Locale.getDefault().language == "fr"

    /**
     * Le cap du mois, lu dans `cap.json` : ce qu'on peut encore dépenser par jour. Rien quand le
     * fichier manque, que le mois n'est plus le bon ou que les montants sont masqués (l'appli n'écrit
     * alors aucun montant).
     */
    private fun readCap(context: Context): String? {
        val file = File(context.dataDir, "app_flutter/cap.json")
        if (!file.exists()) {
            return null
        }
        return try {
            val json = JSONObject(file.readText())
            if (!json.has("perDayCents") || !json.has("month")) {
                return null
            }
            val now = LocalDate.now()
            val month = "%04d-%02d".format(now.year, now.monthValue)
            if (json.getString("month") != month) {
                return null
            }
            val euros = String.format(Locale.getDefault(), "%.2f", json.getLong("perDayCents") / 100.0)
            if (french()) "$euros € par jour" else "€$euros per day"
        } catch (e: Exception) {
            null
        }
    }

    /** Une ligne par échéance : forme et couleur de la famille, temps restant, nom. */
    private fun readLines(context: Context): List<CharSequence> {
        val file = File(context.dataDir, "app_flutter/widget.json")
        if (!file.exists()) {
            return listOf(if (french()) "Ouvre Jalon une fois" else "Open Jalon once")
        }
        return try {
            val entries = JSONObject(file.readText()).getJSONArray("echeances")
            if (entries.length() == 0) {
                return listOf(if (french()) "Rien à venir" else "Nothing coming up")
            }
            val today = LocalDate.now()
            (0 until entries.length()).map {
                val entry = entries.getJSONObject(it)
                val days = ChronoUnit.DAYS.between(today, LocalDate.parse(entry.getString("date")))
                line(entry.getString("type"), days, entry.getString("nom"))
            }
        } catch (e: Exception) {
            listOf(if (french()) "Données illisibles" else "Unreadable data")
        }
    }

    private fun line(type: String, days: Long, name: String): CharSequence {
        val (shape, color) = when (type) {
            "renewal", "notice" -> "●" to Color.parseColor("#E0B24A")
            "expiry" -> "■" to Color.parseColor("#8EB8FF")
            else -> "◆" to Color.parseColor("#44C2B2")
        }
        val prefix = if (french()) "J" else "D"
        val left = when {
            days == 0L -> if (french()) "Aujourd'hui" else "Today"
            days > 0 -> "$prefix-$days"
            else -> "$prefix+${-days}"
        }
        val text = SpannableStringBuilder("$shape  $left  $name")
        text.setSpan(
            ForegroundColorSpan(color), 0, shape.length, Spanned.SPAN_EXCLUSIVE_EXCLUSIVE,
        )
        return text
    }

    private fun alarmManager(context: Context) =
        context.getSystemService(Context.ALARM_SERVICE) as AlarmManager

    private fun refreshIntent(context: Context): PendingIntent {
        val intent = Intent(context, JalonWidget::class.java).setAction(ACTION_REFRESH)
        return PendingIntent.getBroadcast(context, 1, intent, PendingIntent.FLAG_IMMUTABLE)
    }

    /** Alarme inexacte, sans permission particulière : elle peut glisser quand le téléphone dort. */
    private fun scheduleRefresh(context: Context) {
        alarmManager(context).setAndAllowWhileIdle(
            AlarmManager.ELAPSED_REALTIME,
            SystemClock.elapsedRealtime() + REFRESH_MILLIS,
            refreshIntent(context),
        )
    }

    private companion object {
        const val ACTION_REFRESH = "fr.remiverhaeghe.jalon.WIDGET_REFRESH"
        const val REFRESH_MILLIS = 15 * 60 * 1000L
    }
}
