package com.slop.bse

import android.app.NotificationChannel
import android.app.NotificationManager
import android.content.Context
import android.content.pm.ServiceInfo
import android.graphics.Bitmap
import android.os.Build
import android.system.Os
import androidx.core.app.NotificationCompat
import androidx.work.CoroutineWorker
import androidx.work.ForegroundInfo
import androidx.work.WorkerParameters
import androidx.work.workDataOf
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import kotlinx.coroutines.sync.Semaphore
import kotlinx.coroutines.sync.withPermit
import org.json.JSONArray
import org.json.JSONObject
import java.io.File
import java.io.FileOutputStream
import java.nio.ByteBuffer
import java.nio.ByteOrder

private object ClipPreparationLimiter {
    val semaphore = Semaphore(1)
}

private object ClipPreparationCacheBudget {
    private const val MAX_BYTES = 1024L * 1024L * 1024L
    private val lock = Any()
    private val bytesByRoot = mutableMapOf<String, Long>()

    fun reserve(root: File, bytes: Long): Boolean = synchronized(lock) {
        val key = root.canonicalPath
        val used = bytesByRoot.getOrPut(key) {
            root.walkTopDown().filter { it.isFile }.sumOf { it.length() }
        }
        if (bytes < 0L || used + bytes > MAX_BYTES) return@synchronized false
        bytesByRoot[key] = used + bytes
        true
    }

    fun commit(root: File, reservedBytes: Long, actualBytes: Long) = synchronized(lock) {
        val key = root.canonicalPath
        val used = bytesByRoot[key] ?: 0L
        bytesByRoot[key] = (used - reservedBytes + actualBytes).coerceAtLeast(0L)
    }

    fun release(root: File, reservedBytes: Long) = synchronized(lock) {
        val key = root.canonicalPath
        bytesByRoot[key] = ((bytesByRoot[key] ?: 0L) - reservedBytes).coerceAtLeast(0L)
    }
}

class ClipPrepareWorker(
    appContext: Context,
    params: WorkerParameters,
) : CoroutineWorker(appContext, params) {

    override suspend fun doWork(): Result = ClipPreparationLimiter.semaphore.withPermit {
        withContext(Dispatchers.IO) {
            val sourcePath = inputData.getString(KEY_SOURCE_PATH)
                ?: return@withContext Result.failure()
            val cacheRootPath = inputData.getString(KEY_CACHE_ROOT)
                ?: return@withContext Result.failure()
            val fingerprint = inputData.getString(KEY_FINGERPRINT)
                ?: return@withContext Result.failure()
            val clips = inputData.getIntArray(KEY_CLIPS)?.toList().orEmpty()
            val maxDimension = inputData.getInt(KEY_MAX_DIMENSION, DEFAULT_MAX_DIMENSION)
                .coerceIn(64, 2048)
            if (clips.isEmpty()) return@withContext Result.success()

            val source = File(sourcePath)
            if (!source.isFile || !source.canRead()) return@withContext Result.failure()
            val cacheRoot = File(cacheRootPath)
            if (!cacheRoot.exists() && !cacheRoot.mkdirs()) return@withContext Result.failure()

            var handle = 0L
            val notificationClip = clips.firstOrNull() ?: 0
            try {
                setForeground(createForegroundInfo(0, clips.size, notificationClip))
                handle = ScClipNative.openDocument(source.absolutePath)
                if (handle == 0L) return@withContext Result.failure()

                val frameCounts = clips.associateWith { clipIndex ->
                    ScClipNative.movieClipCount(handle, clipIndex).coerceAtLeast(0)
                }
                val totalFrames = frameCounts.values.sum().coerceAtLeast(1)
                setForeground(createForegroundInfo(0, totalFrames, notificationClip))

                var completedFrames = 0
                for (clipIndex in clips) {
                    if (isStopped) return@withContext Result.failure()
                    val frameCount = frameCounts[clipIndex] ?: 0
                    if (frameCount <= 1) continue

                    val outputDirectory = File(
                        cacheRoot,
                        "${fingerprint}_c${clipIndex}_d${maxDimension}",
                    )
                    val manifestFile = File(outputDirectory, "manifest.json")
                    if (isComplete(manifestFile, frameCount, maxDimension)) {
                        completedFrames += frameCount
                        setProgress(workDataOf(KEY_DONE to completedFrames, KEY_TOTAL to totalFrames))
                        continue
                    }
                    if (!outputDirectory.exists() && !outputDirectory.mkdirs()) {
                        throw IllegalStateException("Cannot create clip cache directory")
                    }
                    var clipCompletedFrames = 0

                    for (frameIndex in 0 until frameCount) {
                        if (isStopped) return@withContext Result.failure()
                        if (isFrameComplete(outputDirectory, frameIndex)) {
                            clipCompletedFrames++
                            completedFrames++
                        } else {
                            File(outputDirectory, "frame_${frameIndex}.meta.json").delete()
                            File(outputDirectory, "frame_${frameIndex}.png").delete()
                            File(outputDirectory, "frame_${frameIndex}.png.partial").delete()
                            val packed = ScClipNative.renderFrame(handle, clipIndex, frameIndex, maxDimension)
                            val reservedBytes = packed.size.toLong()
                            if (!ClipPreparationCacheBudget.reserve(cacheRoot, reservedBytes)) {
                                throw IllegalStateException("MovieClip cache exceeds 1 GiB")
                            }
                            try {
                                writeFrame(outputDirectory, frameIndex, packed)
                                val writtenBytes =
                                    (File(outputDirectory, "frame_${frameIndex}.png").takeIf { it.isFile }?.length() ?: 0L) +
                                    (File(outputDirectory, "frame_${frameIndex}.meta.json").takeIf { it.isFile }?.length() ?: 0L)
                                ClipPreparationCacheBudget.commit(cacheRoot, reservedBytes, writtenBytes)
                            } catch (error: Exception) {
                                ClipPreparationCacheBudget.release(cacheRoot, reservedBytes)
                                throw error
                            }
                            clipCompletedFrames++
                            completedFrames++
                        }
                        writeManifest(manifestFile, frameCount, maxDimension, false, clipCompletedFrames)
                        setProgress(workDataOf(KEY_DONE to completedFrames, KEY_TOTAL to totalFrames))
                        if (completedFrames == 1 || completedFrames % 2 == 0 || completedFrames == totalFrames) {
                            setForeground(createForegroundInfo(completedFrames, totalFrames, notificationClip))
                        }
                    }
                    writeManifest(manifestFile, frameCount, maxDimension, true, frameCount)
                }
                Result.success(workDataOf(KEY_DONE to completedFrames, KEY_TOTAL to totalFrames))
            } catch (_: OutOfMemoryError) {
                Result.failure()
            } catch (error: Exception) {
                if (runAttemptCount < 2 && !isStopped) Result.retry() else Result.failure()
            } finally {
                if (handle != 0L) {
                    try {
                        ScClipNative.closeDocument(handle)
                    } catch (_: Exception) {
                    }
                }
            }
        }
    }

    private fun writeFrame(directory: File, frameIndex: Int, packed: ByteArray) {
        val headerBytes = HEADER_INTS * Int.SIZE_BYTES
        if (packed.size < headerBytes) throw IllegalStateException("Invalid native frame buffer")
        val header = ByteBuffer.wrap(packed, 0, headerBytes).order(ByteOrder.LITTLE_ENDIAN)
        val width = header.int
        val height = header.int
        val scale = Float.fromBits(header.int)
        val originX = Float.fromBits(header.int)
        val originY = Float.fromBits(header.int)
        val diagnostics = IntArray(8) { header.int }
        val hasImage = width > 0 && height > 0
        val expectedBytes = if (hasImage) width.toLong() * height.toLong() * 4L else 0L
        if (expectedBytes > Int.MAX_VALUE || packed.size != headerBytes + expectedBytes.toInt()) {
            throw IllegalStateException("Native frame buffer has an invalid size")
        }

        if (hasImage) {
            val argb = IntArray(width * height)
            var pixelOffset = headerBytes
            for (pixelIndex in argb.indices) {
                val red = packed[pixelOffset++].toInt() and 0xff
                val green = packed[pixelOffset++].toInt() and 0xff
                val blue = packed[pixelOffset++].toInt() and 0xff
                val alpha = packed[pixelOffset++].toInt() and 0xff
                argb[pixelIndex] = (alpha shl 24) or (red shl 16) or (green shl 8) or blue
            }
            val bitmap = Bitmap.createBitmap(width, height, Bitmap.Config.ARGB_8888)
            try {
                bitmap.setPixels(argb, 0, width, 0, 0, width, height)
                val imageFile = File(directory, "frame_${frameIndex}.png")
                val temporary = File(directory, "frame_${frameIndex}.png.partial")
                FileOutputStream(temporary).use { output ->
                    if (!bitmap.compress(Bitmap.CompressFormat.PNG, 100, output)) {
                        throw IllegalStateException("Could not encode cached MovieClip frame")
                    }
                    output.fd.sync()
                }
                Os.rename(temporary.absolutePath, imageFile.absolutePath)
            } finally {
                bitmap.recycle()
            }
        }

        val diagnosticJson = JSONArray()
        diagnostics.forEach { diagnosticJson.put(it) }
        val metadata = JSONObject()
            .put("hasImage", hasImage)
            .put("width", width)
            .put("height", height)
            .put("scale", scale.toDouble())
            .put("originX", originX.toDouble())
            .put("originY", originY.toDouble())
            .put("diagnostics", diagnosticJson)
        writeAtomic(File(directory, "frame_${frameIndex}.meta.json"), metadata.toString())
    }

    private fun writeManifest(
        file: File,
        frameCount: Int,
        maxDimension: Int,
        complete: Boolean,
        completedFrames: Int,
    ) {
        val manifest = JSONObject()
            .put("complete", complete)
            .put("frameCount", frameCount)
            .put("maxDimension", maxDimension)
            .put("completedFrames", completedFrames)
            .put("version", CACHE_VERSION)
        writeAtomic(file, manifest.toString())
    }

    private fun isFrameComplete(directory: File, frameIndex: Int): Boolean {
        return try {
            val metadataFile = File(directory, "frame_${frameIndex}.meta.json")
            if (!metadataFile.isFile) return false
            val metadata = JSONObject(metadataFile.readText())
            !metadata.optBoolean("hasImage") || File(directory, "frame_${frameIndex}.png").isFile
        } catch (_: Exception) {
            false
        }
    }

    private fun isComplete(file: File, expectedFrames: Int, maxDimension: Int): Boolean {
        if (!file.isFile) return false
        return try {
            val manifest = JSONObject(file.readText())
            manifest.optBoolean("complete") &&
                manifest.optInt("frameCount") == expectedFrames &&
                manifest.optInt("maxDimension") == maxDimension &&
                manifest.optInt("version") == CACHE_VERSION &&
                (0 until expectedFrames).all { frame -> isFrameComplete(file.parentFile, frame) }
        } catch (_: Exception) {
            false
        }
    }

    private fun writeAtomic(target: File, contents: String) {
        val temporary = File(target.parentFile, target.name + ".partial")
        FileOutputStream(temporary).use { output ->
            output.write(contents.toByteArray(Charsets.UTF_8))
            output.fd.sync()
        }
        Os.rename(temporary.absolutePath, target.absolutePath)
    }

    private fun createForegroundInfo(done: Int, total: Int, clipIndex: Int): ForegroundInfo {
        val channelId = "sc_clip_preparation"
        val manager = applicationContext.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            manager.createNotificationChannel(
                NotificationChannel(channelId, "Clip preparation", NotificationManager.IMPORTANCE_LOW),
            )
        }
        val notification = NotificationCompat.Builder(applicationContext, channelId)
            .setSmallIcon(android.R.drawable.stat_sys_download)
            .setContentTitle("Preparing MovieClip ${clipIndex + 1}")
            .setContentText("$done / $total frames")
            .setOnlyAlertOnce(true)
            .setOngoing(true)
            .setProgress(total, done, false)
            .build()
        return ForegroundInfo(NOTIFICATION_ID + clipIndex, notification, ServiceInfo.FOREGROUND_SERVICE_TYPE_DATA_SYNC)
    }

    companion object {
        const val KEY_SOURCE_PATH = "source_path"
        const val KEY_CACHE_ROOT = "cache_root"
        const val KEY_FINGERPRINT = "fingerprint"
        const val KEY_CLIPS = "clips"
        const val KEY_MAX_DIMENSION = "max_dimension"
        const val KEY_DONE = "done"
        const val KEY_TOTAL = "total"
        private const val DEFAULT_MAX_DIMENSION = 2048
        private const val HEADER_INTS = 13
        private const val NOTIFICATION_ID = 40821
        private const val CACHE_VERSION = 1
    }
}
