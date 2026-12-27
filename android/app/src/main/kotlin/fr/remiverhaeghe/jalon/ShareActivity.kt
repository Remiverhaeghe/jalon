package fr.remiverhaeghe.jalon

import android.app.Activity
import android.content.Intent
import android.net.Uri
import android.os.Bundle
import android.util.Log
import org.json.JSONObject
import java.io.File

/**
 * Reçoit ce qu'une autre appli partage (texte, PDF, image) : le contenu est rangé dans le dossier
 * de l'appli, puis Jalon s'ouvre et le reprend. Rien ne quitte le téléphone.
 */
class ShareActivity : Activity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        try {
            keep(intent)
        } catch (error: Exception) {
            Log.w("Jalon", "Partage illisible : ${error.javaClass.simpleName}")
        }
        packageManager.getLaunchIntentForPackage(packageName)?.let {
            it.addFlags(
                Intent.FLAG_ACTIVITY_NEW_TASK or
                    Intent.FLAG_ACTIVITY_CLEAR_TOP or
                    Intent.FLAG_ACTIVITY_SINGLE_TOP,
            )
            startActivity(it)
        }
        finish()
    }

    @Suppress("DEPRECATION")
    private fun keep(received: Intent) {
        // Même dossier que getApplicationDocumentsDirectory() côté Flutter
        val folder = File(getDir("flutter", MODE_PRIVATE), "partage").apply { mkdirs() }
        val note = JSONObject()
        // Le raccourci « Ajouter » : rien à copier, l'appli ouvre seulement le formulaire
        if (received.action == ACTION_ADD) {
            write(folder, note.put("kind", "add"))
            return
        }
        val stream = received.getParcelableExtra<Uri>(Intent.EXTRA_STREAM)
        val type = received.type ?: ""
        if (stream != null) {
            val kind = if (type == "application/pdf") "pdf" else "image"
            val target = File(folder, if (kind == "pdf") "fichier.pdf" else "fichier.jpg")
            contentResolver.openInputStream(stream)?.use { input ->
                target.outputStream().use { output -> input.copyTo(output) }
            }
            if (target.length() > MAX_BYTES) {
                target.delete()
                return
            }
            note.put("kind", kind).put("path", target.absolutePath)
        } else {
            val text = received.getStringExtra(Intent.EXTRA_TEXT) ?: return
            note.put("kind", "text").put("text", text)
        }
        write(folder, note)
    }

    private fun write(folder: File, note: JSONObject) {
        val tmp = File(folder, "en-attente.json.tmp")
        tmp.writeText(note.toString())
        tmp.renameTo(File(folder, "en-attente.json"))
    }

    private companion object {
        const val ACTION_ADD = "fr.remiverhaeghe.jalon.ADD"

        const val MAX_BYTES = 25L * 1024 * 1024
    }
}
