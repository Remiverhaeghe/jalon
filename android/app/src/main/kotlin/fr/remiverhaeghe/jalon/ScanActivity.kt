package fr.remiverhaeghe.jalon

import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.ClipData
import android.content.Intent
import android.os.Bundle
import android.provider.MediaStore
import android.util.Log
import androidx.core.content.FileProvider
import org.json.JSONObject
import java.io.File

/**
 * Raccourci « Scanner » : l'appareil photo du système photographie un ticket ou une facture, la
 * photo est reprise comme une image partagée (lue par reconnaissance de texte sur le téléphone).
 * L'appli n'a pas besoin de la permission caméra et la photo ne quitte pas le téléphone.
 */
class ScanActivity : Activity() {
    private lateinit var photo: File

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        photo = File(File(cacheDir, "scan").apply { mkdirs() }, "ticket.jpg")
        val uri = FileProvider.getUriForFile(this, "$packageName.scanprovider", photo)
        val ask = Intent(MediaStore.ACTION_IMAGE_CAPTURE)
            .putExtra(MediaStore.EXTRA_OUTPUT, uri)
            .addFlags(Intent.FLAG_GRANT_WRITE_URI_PERMISSION or Intent.FLAG_GRANT_READ_URI_PERMISSION)
        ask.clipData = ClipData.newRawUri("", uri)
        try {
            @Suppress("DEPRECATION")
            startActivityForResult(ask, REQUEST)
        } catch (error: ActivityNotFoundException) {
            Log.w("Jalon", "Appareil photo indisponible : ${error.javaClass.simpleName}")
            finish()
        }
    }

    @Deprecated("Réponse de l'appareil photo du système")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode == REQUEST && resultCode == RESULT_OK && photo.exists()) {
            try {
                keep()
            } catch (error: Exception) {
                Log.w("Jalon", "Photo non gardée : ${error.javaClass.simpleName}")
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
        photo.delete()
        finish()
    }

    private fun keep() {
        // Même dossier que getApplicationDocumentsDirectory() côté Flutter
        val folder = File(getDir("flutter", MODE_PRIVATE), "partage").apply { mkdirs() }
        val target = File(folder, "fichier.jpg")
        if (photo.length() > MAX_BYTES) {
            return
        }
        photo.copyTo(target, overwrite = true)
        val tmp = File(folder, "en-attente.json.tmp")
        tmp.writeText(JSONObject().put("kind", "image").put("path", target.absolutePath).toString())
        tmp.renameTo(File(folder, "en-attente.json"))
    }

    private companion object {
        const val REQUEST = 8
        const val MAX_BYTES = 25L * 1024 * 1024
    }
}
