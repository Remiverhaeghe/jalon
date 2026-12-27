package fr.remiverhaeghe.jalon

import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.Intent
import android.os.Bundle
import android.speech.RecognizerIntent
import android.util.Log
import org.json.JSONObject
import java.io.File

/**
 * Raccourci « Dicter » : la reconnaissance vocale du système écoute (l'appli n'a pas besoin du
 * micro), et le texte dicté est repris comme un texte partagé. Rien ne quitte le téléphone.
 */
class DictationActivity : Activity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        val ask = Intent(RecognizerIntent.ACTION_RECOGNIZE_SPEECH)
            .putExtra(
                RecognizerIntent.EXTRA_LANGUAGE_MODEL,
                RecognizerIntent.LANGUAGE_MODEL_FREE_FORM,
            )
        try {
            @Suppress("DEPRECATION")
            startActivityForResult(ask, REQUEST)
        } catch (error: ActivityNotFoundException) {
            Log.w("Jalon", "Dictée indisponible : ${error.javaClass.simpleName}")
            finish()
        }
    }

    @Deprecated("Réponse de la reconnaissance vocale du système")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        val said = if (requestCode == REQUEST && resultCode == RESULT_OK) {
            data?.getStringArrayListExtra(RecognizerIntent.EXTRA_RESULTS)?.firstOrNull()
        } else {
            null
        }
        if (!said.isNullOrBlank()) {
            try {
                keep(said)
            } catch (error: Exception) {
                Log.w("Jalon", "Dictée non gardée : ${error.javaClass.simpleName}")
            }
            packageManager.getLaunchIntentForPackage(packageName)?.let {
                it.addFlags(
                    Intent.FLAG_ACTIVITY_NEW_TASK or
                        Intent.FLAG_ACTIVITY_CLEAR_TOP or
                        Intent.FLAG_ACTIVITY_SINGLE_TOP,
                )
                startActivity(it)
            }
        }
        finish()
    }

    private fun keep(text: String) {
        // Même dossier que getApplicationDocumentsDirectory() côté Flutter
        val folder = File(getDir("flutter", MODE_PRIVATE), "partage").apply { mkdirs() }
        val tmp = File(folder, "en-attente.json.tmp")
        tmp.writeText(JSONObject().put("kind", "text").put("text", text).toString())
        tmp.renameTo(File(folder, "en-attente.json"))
    }

    private companion object {
        const val REQUEST = 7
    }
}
