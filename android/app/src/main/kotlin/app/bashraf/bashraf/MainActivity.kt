package app.bashraf.bashraf

import android.content.ContentUris
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.provider.MediaStore
import com.ryanheise.audioservice.AudioServiceActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream

/// AudioServiceActivity rather than FlutterActivity: the notification and the
/// lock screen open the app through the service, which needs this base class.
///
/// The phone's own music is read here, through MediaStore, and nowhere else.
/// Nothing is written, moved or converted: the app is given the content
/// address of each song and plays it from where it lies.
class MainActivity : AudioServiceActivity() {

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "songs" -> {
                        try {
                            result.success(songs())
                        } catch (e: Exception) {
                            result.error("query_failed", e.message, null)
                        }
                    }
                    "artwork" -> {
                        val id = (call.argument<Number>("id"))?.toLong()
                        if (id == null) {
                            result.success(null)
                        } else {
                            try {
                                result.success(artwork(id))
                            } catch (e: Exception) {
                                result.success(null)
                            }
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }

    /// Every audio file the media index knows about, with the fields a list
    /// needs. `IS_MUSIC` keeps out ringtones and notification sounds.
    private fun songs(): List<Map<String, Any?>> {
        val out = ArrayList<Map<String, Any?>>()
        val projection = arrayOf(
            MediaStore.Audio.Media._ID,
            MediaStore.Audio.Media.TITLE,
            MediaStore.Audio.Media.ARTIST,
            MediaStore.Audio.Media.ALBUM,
            MediaStore.Audio.Media.ALBUM_ID,
            MediaStore.Audio.Media.DURATION,
        )
        val selection = "${MediaStore.Audio.Media.IS_MUSIC} != 0"
        val order = "${MediaStore.Audio.Media.TITLE} COLLATE NOCASE ASC"

        contentResolver.query(
            MediaStore.Audio.Media.EXTERNAL_CONTENT_URI,
            projection,
            selection,
            null,
            order,
        )?.use { cursor ->
            val idCol = cursor.getColumnIndexOrThrow(MediaStore.Audio.Media._ID)
            val titleCol = cursor.getColumnIndexOrThrow(MediaStore.Audio.Media.TITLE)
            val artistCol = cursor.getColumnIndexOrThrow(MediaStore.Audio.Media.ARTIST)
            val albumCol = cursor.getColumnIndexOrThrow(MediaStore.Audio.Media.ALBUM)
            val albumIdCol = cursor.getColumnIndexOrThrow(MediaStore.Audio.Media.ALBUM_ID)
            val durationCol = cursor.getColumnIndexOrThrow(MediaStore.Audio.Media.DURATION)
            while (cursor.moveToNext()) {
                val id = cursor.getLong(idCol)
                val uri = ContentUris.withAppendedId(
                    MediaStore.Audio.Media.EXTERNAL_CONTENT_URI,
                    id,
                )
                out.add(
                    mapOf(
                        "id" to id.toString(),
                        "title" to cursor.getString(titleCol),
                        "artist" to cursor.getString(artistCol),
                        "album" to cursor.getString(albumCol),
                        "albumId" to cursor.getLong(albumIdCol).toString(),
                        "duration" to cursor.getLong(durationCol),
                        "uri" to uri.toString(),
                    )
                )
            }
        }
        return out
    }

    /// The artwork the file carries, if it carries any.
    private fun artwork(id: Long): ByteArray? {
        val uri = ContentUris.withAppendedId(
            MediaStore.Audio.Media.EXTERNAL_CONTENT_URI,
            id,
        )
        val bytes = contentResolver.openInputStream(uri)?.use { it.readBytes() } ?: return null
        val bitmap: Bitmap = BitmapFactory.decodeByteArray(bytes, 0, bytes.size) ?: return null
        val stream = ByteArrayOutputStream()
        bitmap.compress(Bitmap.CompressFormat.JPEG, 90, stream)
        return stream.toByteArray()
    }

    companion object {
        private const val CHANNEL = "app.bashraf/device"
    }
}
