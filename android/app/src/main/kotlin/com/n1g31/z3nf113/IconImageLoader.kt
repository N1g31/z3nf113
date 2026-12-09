package com.n1g31.z3nf113

import android.graphics.Bitmap
import android.graphics.BitmapFactory
import java.io.File

/**
 * Loader for custom icon images.
 *
 * Shortcut icons and 1×1 widgets both need a user-imported image turned into
 * a "square + downsampled" bitmap:
 * - Square: the icon container is square, so a non-square image must be
 *   center-cropped or it will be stretched.
 * - Downsampled: do not stuff a multi-tens-of-megapixel original into
 *   RemoteViews / Icon, or the binder transaction limit is exceeded
 *   (TransactionTooLargeException).
 */
object IconImageLoader {

    fun loadSquare(file: File, size: Int): Bitmap? {
        return try {
            if (!file.exists()) return null

            // First pass reads dimensions only, to compute the sample size
            // (pixels are not decoded; this is memory-safe).
            val bounds = BitmapFactory.Options().apply { inJustDecodeBounds = true }
            BitmapFactory.decodeFile(file.absolutePath, bounds)
            if (bounds.outWidth <= 0 || bounds.outHeight <= 0) return null

            var sampleSize = 1
            while (bounds.outWidth / (sampleSize * 2) >= size &&
                bounds.outHeight / (sampleSize * 2) >= size
            ) {
                sampleSize *= 2
            }

            val decodeOptions = BitmapFactory.Options().apply { inSampleSize = sampleSize }
            val decoded = BitmapFactory.decodeFile(file.absolutePath, decodeOptions) ?: return null

            // Center-crop to a square.
            val side = minOf(decoded.width, decoded.height)
            val square = if (decoded.width == decoded.height) {
                decoded
            } else {
                Bitmap.createBitmap(
                    decoded,
                    (decoded.width - side) / 2,
                    (decoded.height - side) / 2,
                    side,
                    side
                ).also { if (it !== decoded) decoded.recycle() }
            }

            if (square.width == size && square.height == size) {
                square
            } else {
                Bitmap.createScaledBitmap(square, size, size, true).also {
                    if (it !== square) square.recycle()
                }
            }
        } catch (e: Exception) {
            e.printStackTrace()
            null
        }
    }
}
