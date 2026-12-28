package fr.remiverhaeghe.jalon

import android.os.Build
import android.service.quicksettings.Tile
import android.service.quicksettings.TileService
import androidx.annotation.RequiresApi
import org.json.JSONObject
import java.io.File

/**
 * Tuile des réglages rapides « Masquer les montants ». Un appui écrit la demande dans la boîte de
 * l'appli (reprise à sa prochaine ouverture) et masque tout de suite le cap du widget. L'état se lit
 * dans `cap.json`, où l'appli note `hidden` quand les montants sont masqués.
 */
@RequiresApi(Build.VERSION_CODES.N)
class HideAmountsTileService : TileService() {
    override fun onStartListening() {
        super.onStartListening()
        refresh(isHidden())
    }

    override fun onClick() {
        super.onClick()
        val hide = !isHidden()
        try {
            // Même dossier que getApplicationDocumentsDirectory() côté Flutter
            val folder = File(getDir("flutter", MODE_PRIVATE), "partage").apply { mkdirs() }
            val tmp = File(folder, "en-attente.json.tmp")
            tmp.writeText(JSONObject().put("kind", "hide").put("hidden", hide).toString())
            tmp.renameTo(File(folder, "en-attente.json"))
            // Le widget ne montre plus rien tout de suite ; l'appli réécrit le cap à son ouverture
            val cap = JSONObject().put("v", 1)
            if (hide) {
                cap.put("hidden", true)
            }
            File(getDir("flutter", MODE_PRIVATE), "cap.json").writeText(cap.toString())
        } catch (error: Exception) {
            return
        }
        refresh(hide)
    }

    private fun isHidden(): Boolean {
        val file = File(getDir("flutter", MODE_PRIVATE), "cap.json")
        return try {
            file.exists() && JSONObject(file.readText()).optBoolean("hidden", false)
        } catch (error: Exception) {
            false
        }
    }

    private fun refresh(hidden: Boolean) {
        val tile = qsTile ?: return
        tile.state = if (hidden) Tile.STATE_ACTIVE else Tile.STATE_INACTIVE
        tile.updateTile()
    }
}
