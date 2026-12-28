package com.streak.app

import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.os.Build
import java.io.ByteArrayOutputStream

internal object ImageImport {
    @Suppress("DEPRECATION")
    fun encode(bytes: ByteArray): ByteArray? {
        val bitmap = BitmapFactory.decodeByteArray(bytes, 0, bytes.size) ?: return null
        try {
            val format = if (Build.VERSION.SDK_INT >= 30) Bitmap.CompressFormat.WEBP_LOSSY
                else Bitmap.CompressFormat.WEBP
            val stream = ByteArrayOutputStream()
            return if (bitmap.compress(format, 82, stream)) stream.toByteArray() else null
        } finally {
            bitmap.recycle()
        }
    }
}
