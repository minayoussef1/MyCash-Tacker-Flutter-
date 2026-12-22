package __PKG__

import android.content.ContentValues
import android.os.Build
import android.os.Environment
import android.provider.MediaStore
import java.io.File

/**
 * (530) حفظ الإيصال في صور الجهاز عن طريق MediaStore.
 *
 * أندرويد ١٠ (Q) وفوق: الإدراج في MediaStore.Images بيعمل ملف في
 * Pictures/MyCash من غير أي صلاحية، ومفيش WRITE_EXTERNAL_STORAGE.
 * أقل من ١٠: الكتابة المباشرة على المسار القديم.
 */
object GalleryBridge {

    fun save(ctx: android.content.Context, path: String): Boolean {
        val src = File(path)
        if (!src.exists()) return false
        val name = "mycash_${System.currentTimeMillis()}.jpg"
        return try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                val values = ContentValues().apply {
                    put(MediaStore.Images.Media.DISPLAY_NAME, name)
                    put(MediaStore.Images.Media.MIME_TYPE, "image/jpeg")
                    put(MediaStore.Images.Media.RELATIVE_PATH,
                        Environment.DIRECTORY_PICTURES + "/MyCash")
                    put(MediaStore.Images.Media.IS_PENDING, 1)
                }
                val uri = ctx.contentResolver.insert(
                    MediaStore.Images.Media.EXTERNAL_CONTENT_URI, values) ?: return false
                ctx.contentResolver.openOutputStream(uri).use { out ->
                    if (out == null) return false
                    src.inputStream().use { it.copyTo(out) }
                }
                values.clear()
                values.put(MediaStore.Images.Media.IS_PENDING, 0)
                ctx.contentResolver.update(uri, values, null, null)
                true
            } else {
                val dir = File(
                    Environment.getExternalStoragePublicDirectory(
                        Environment.DIRECTORY_PICTURES), "MyCash")
                if (!dir.exists()) dir.mkdirs()
                src.copyTo(File(dir, name), overwrite = true)
                true
            }
        } catch (e: Exception) {
            false
        }
    }
}
