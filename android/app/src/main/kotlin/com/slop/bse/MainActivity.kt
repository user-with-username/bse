package com.slop.bse

import android.content.Intent
import android.net.Uri
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import androidx.documentfile.provider.DocumentFile
import androidx.work.Data
import androidx.work.ExistingWorkPolicy
import androidx.work.OneTimeWorkRequestBuilder
import androidx.work.OutOfQuotaPolicy
import androidx.work.WorkManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.IOException
import java.util.concurrent.Executors
import java.security.MessageDigest

class MainActivity : FlutterActivity() {

    companion object {
        private const val CHANNEL = "workspace_fs"
        private const val PICK_DIRECTORY = 1001
    }

    private var directoryResult: MethodChannel.Result? = null
    private val executor = Executors.newSingleThreadExecutor()
    private val clipPreparationExecutor = Executors.newSingleThreadExecutor()
    private val mainHandler = Handler(Looper.getMainLooper())

    override fun configureFlutterEngine(
        flutterEngine: FlutterEngine
    ) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            CHANNEL
        ).setMethodCallHandler { call, result ->

            try {
                when (call.method) {
                    "pickDirectory" -> {
                        directoryResult = result

                        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT_TREE)

                        intent.addFlags(
                            Intent.FLAG_GRANT_READ_URI_PERMISSION or
                                    Intent.FLAG_GRANT_WRITE_URI_PERMISSION or
                                    Intent.FLAG_GRANT_PERSISTABLE_URI_PERMISSION
                        )

                        startActivityForResult(
                            intent,
                            PICK_DIRECTORY
                        )
                    }

                    "list" -> {
                        val uri = call.argument<String>("uri")!!
                        executor.execute {
                            try {
                                val directory = getDirectory(uri)
                                val files = directory.listFiles()
                                    .map {
                                        mapOf(
                                            "uri" to it.uri.toString(),
                                            "name" to (it.name ?: ""),
                                            "isDir" to it.isDirectory
                                        )
                                    }
                                mainHandler.post { result.success(files) }
                            } catch (e: Exception) {
                                mainHandler.post { 
                                    result.error("WORKSPACE_ERROR", e.message, null) 
                                }
                            }
                        }
                    }

                    "mkdir" -> {
                        val parent = call.argument<String>("parent")!!
                        val name = call.argument<String>("name")!!
                        executor.execute {
                            try {
                                val folder = getDirectory(parent).createDirectory(name)
                                mainHandler.post { result.success(folder?.uri?.toString()) }
                            } catch (e: Exception) {
                                mainHandler.post { 
                                    result.error("WORKSPACE_ERROR", e.message, null) 
                                }
                            }
                        }
                    }

                    "exists" -> {
                        val parent = call.argument<String>("parent")!!
                        val name = call.argument<String>("name")!!
                        executor.execute {
                            try {
                                val exists = findFile(parent, name) != null
                                mainHandler.post { result.success(exists) }
                            } catch (e: Exception) {
                                mainHandler.post { 
                                    result.error("WORKSPACE_ERROR", e.message, null) 
                                }
                            }
                        }
                    }

                    "read" -> {
                        val parent = call.argument<String>("parent")!!
                        val name = call.argument<String>("name")!!
                        executor.execute {
                            try {
                                val file = findFile(parent, name)
                                    ?: throw Exception("File not found: $name")
                                val bytes = contentResolver.openInputStream(file.uri)
                                    ?.use { it.readBytes() }
                                    ?: ByteArray(0)
                                mainHandler.post { result.success(bytes) }
                            } catch (e: Exception) {
                                mainHandler.post { 
                                    result.error("WORKSPACE_ERROR", e.message, null) 
                                }
                            }
                        }
                    }

                    "readFile" -> {
                        val parent = call.argument<String>("parent")
                        val name = call.argument<String>("name")
                        val targetPath = call.argument<String>("targetPath")

                        if (parent.isNullOrBlank() || name.isNullOrBlank() || targetPath.isNullOrBlank()) {
                            result.error("INVALID_ARGUMENTS", "Missing parent, name or targetPath", null)
                        } else {
                            executor.execute {
                                try {
                                    readWorkspaceFileToLocal(parent, name, targetPath)
                                    mainHandler.post { result.success(null) }
                                } catch (e: Exception) {
                                    mainHandler.post {
                                        result.error("WORKSPACE_ERROR", e.message, null)
                                    }
                                }
                            }
                        }
                    }

                    "write" -> {
                        val parent = call.argument<String>("parent")!!
                        val name = call.argument<String>("name")!!
                        val data = call.argument<ByteArray>("data") ?: ByteArray(0)
                        executor.execute {
                            try {
                                val directory = getDirectory(parent)
                                val file = directory.findFile(name)
                                    ?: directory.createFile("application/octet-stream", name)
                                    ?: throw Exception("Cannot create $name")
                                contentResolver.openOutputStream(file.uri, "rwt")
                                    ?.use { it.write(data) }
                                    ?: throw IOException("Cannot open workspace file: $name")
                                mainHandler.post { result.success(null) }
                            } catch (e: Exception) {
                                mainHandler.post {
                                    result.error("WORKSPACE_ERROR", e.message, null)
                                }
                            }
                        }
                    }

                    "writeFile" -> {
                        val parent = call.argument<String>("parent")
                        val name = call.argument<String>("name")
                        val sourcePath = call.argument<String>("sourcePath")

                        if (parent.isNullOrBlank() || name.isNullOrBlank() || sourcePath.isNullOrBlank()) {
                            result.error(
                                "INVALID_ARGUMENTS",
                                "Missing parent, name or sourcePath",
                                null
                            )
                        } else {
                            executor.execute {
                                try {
                                    writeLocalFileToWorkspace(parent, name, sourcePath)
                                    mainHandler.post { result.success(null) }
                                } catch (e: Exception) {
                                    mainHandler.post {
                                        result.error("WORKSPACE_ERROR", e.message, null)
                                    }
                                }
                            }
                        }
                    }

                    "delete" -> {
                        val parent = call.argument<String>("parent")
                        val name = call.argument<String>("name")

                        if (parent.isNullOrBlank() || name.isNullOrBlank() ||
                            name == "." || name == ".." ||
                            name.contains('/') || name.contains('\\')
                        ) {
                            result.error("INVALID_ARGUMENTS", "Missing or invalid parent/name", null)
                        } else {
                            executor.execute {
                                try {
                                    val target = findFile(parent, name)
                                    val deleted = target?.delete() ?: false
                                    mainHandler.post { result.success(deleted) }
                                } catch (e: Exception) {
                                    mainHandler.post {
                                        result.error("WORKSPACE_ERROR", e.message, null)
                                    }
                                }
                            }
                        }
                    }

                    else -> {
                        result.notImplemented()
                    }
                }

            } catch (e: Exception) {
                result.error(
                    "WORKSPACE_ERROR",
                    e.message,
                    null
                )
            }
        }
        configureClipPreparationChannel(flutterEngine)
    }

    private fun configureClipPreparationChannel(flutterEngine: FlutterEngine) {
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "sc_clip_preparation",
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "scheduleDocument" -> {
                    val sourcePath = call.argument<String>("sourcePath")
                    val cacheRoot = call.argument<String>("cacheRoot")
                    val clipIndices = call.argument<List<Int>>("clipIndices")
                    val maxDimension = (call.argument<Int>("maxDimension") ?: 2048).coerceIn(64, 2048)
                    if (sourcePath.isNullOrBlank() || cacheRoot.isNullOrBlank() || clipIndices.isNullOrEmpty()) {
                        result.error("INVALID_ARGUMENTS", "Missing .sc path, cache root or clip indices", null)
                        return@setMethodCallHandler
                    }

                    val appContext = applicationContext
                    clipPreparationExecutor.execute {
                        try {
                            val source = File(sourcePath).canonicalFile
                            if (!source.isFile || !source.canRead()) {
                                mainHandler.post {
                                    result.error("SOURCE_UNAVAILABLE", "The local .sc file is not readable", null)
                                }
                                return@execute
                            }
                            val fingerprintInput = "${source.path}|${source.length()}|${source.lastModified()}"
                            val fingerprint = MessageDigest.getInstance("SHA-256")
                                .digest(fingerprintInput.toByteArray(Charsets.UTF_8))
                                .joinToString("") { byte -> "%02x".format(byte) }
                                .take(32)
                            val workManager = WorkManager.getInstance(appContext)
                            var enqueuedCount = 0
                            clipIndices.distinct().forEachIndexed { _, clipIndex ->
                                val cacheManifest = File(
                                    cacheRoot,
                                    "${fingerprint}_c${clipIndex}_d${maxDimension}/manifest.json",
                                )
                                if (cacheManifest.isFile) {
                                    try {
                                        val saved = org.json.JSONObject(cacheManifest.readText())
                                        val cachedFrameCount = saved.optInt("frameCount")
                                        val cacheIsValid = saved.optBoolean("complete") &&
                                            saved.optInt("version") == 1 &&
                                            saved.optInt("maxDimension") == maxDimension &&
                                            cachedFrameCount > 1 &&
                                            (0 until cachedFrameCount).all { frameIndex ->
                                                val metadataFile = File(cacheManifest.parentFile, "frame_${frameIndex}.meta.json")
                                                if (!metadataFile.isFile) return@all false
                                                val metadata = org.json.JSONObject(metadataFile.readText())
                                                !metadata.optBoolean("hasImage") ||
                                                    File(cacheManifest.parentFile, "frame_${frameIndex}.png").isFile
                                            }
                                        if (cacheIsValid) return@forEachIndexed
                                    } catch (_: Exception) {}
                                }
                                val uniqueName = "sc_clip_prepare_${fingerprint}_c${clipIndex}_d${maxDimension}"
                                val input = Data.Builder()
                                    .putString(ClipPrepareWorker.KEY_SOURCE_PATH, source.path)
                                    .putString(ClipPrepareWorker.KEY_CACHE_ROOT, cacheRoot)
                                    .putString(ClipPrepareWorker.KEY_FINGERPRINT, fingerprint)
                                    .putIntArray(ClipPrepareWorker.KEY_CLIPS, intArrayOf(clipIndex))
                                    .putInt(ClipPrepareWorker.KEY_MAX_DIMENSION, maxDimension)
                                    .build()
                                val requestBuilder = OneTimeWorkRequestBuilder<ClipPrepareWorker>()
                                    .setInputData(input)
                                    .addTag(uniqueName)
                                if (enqueuedCount < 2) {
                                    requestBuilder.setExpedited(
                                        OutOfQuotaPolicy.RUN_AS_NON_EXPEDITED_WORK_REQUEST,
                                    )
                                }
                                val request = requestBuilder.build()
                                workManager.enqueueUniqueWork(
                                    uniqueName,
                                    ExistingWorkPolicy.KEEP,
                                    request,
                                )
                                enqueuedCount++
                            }
                            mainHandler.post { result.success(fingerprint) }
                        } catch (error: Exception) {
                            mainHandler.post {
                                result.error("CLIP_PREPARE_ERROR", error.message, null)
                            }
                        }
                    }
                }
                else -> result.notImplemented()
            }
        }
    }

    override fun onActivityResult(
        requestCode: Int,
        resultCode: Int,
        data: Intent?
    ) {
        super.onActivityResult(requestCode, resultCode, data)

        if (requestCode != PICK_DIRECTORY) return

        if (resultCode == RESULT_OK) {
            val uri = data?.data

            if (uri != null) {
                contentResolver.takePersistableUriPermission(
                    uri,
                    Intent.FLAG_GRANT_READ_URI_PERMISSION or
                            Intent.FLAG_GRANT_WRITE_URI_PERMISSION
                )

                directoryResult?.success(uri.toString())
            } else {
                directoryResult?.success(null)
            }
        } else {
            directoryResult?.success(null)
        }

        directoryResult = null
    }


    /**
     * Copies a SAF file to a local cache path with bounded memory. The temporary
     * file is renamed only after a complete copy, so a failed read never leaves
     * a truncated .sc at the path passed to the native parser.
     */
    private fun readWorkspaceFileToLocal(
        parentUri: String,
        name: String,
        targetPath: String
    ) {
        require(name.isNotBlank() && name != "." && name != ".." &&
            !name.contains('/') && !name.contains('\\')) {
            "Invalid workspace file name: $name"
        }

        val source = findFile(parentUri, name)
            ?: throw IOException("Workspace file not found: $name")
        if (source.isDirectory) throw IOException("Workspace entry is a directory: $name")

        val target = File(targetPath)
        val targetDirectory = target.parentFile
            ?: throw IOException("Invalid cache target path: $targetPath")
        if (!targetDirectory.exists() && !targetDirectory.mkdirs()) {
            throw IOException("Cannot create cache directory: ${targetDirectory.path}")
        }
        val temporary = File(targetDirectory, target.name + ".partial")
        if (temporary.exists() && !temporary.delete()) {
            throw IOException("Cannot clear temporary cache file: ${temporary.path}")
        }

        val expectedLength = source.length()
        val sourceModified = source.lastModified()
        if (target.isFile && expectedLength > 0L && sourceModified > 0L &&
            target.length() == expectedLength && target.lastModified() == sourceModified) {
            return
        }

        val bufferSize = 512 * 1024
        val copied = contentResolver.openInputStream(source.uri)?.use { rawInput ->
            rawInput.buffered(bufferSize).use { input ->
                temporary.outputStream().buffered(bufferSize).use { output ->
                    val count = input.copyTo(output, bufferSize)
                    output.flush()
                    count
                }
            }
        } ?: throw IOException("Cannot open Workspace input stream: $name")

        if (expectedLength > 0L && copied != expectedLength) {
            temporary.delete()
            throw IOException("Incomplete Workspace read for $name: $copied of $expectedLength bytes")
        }
        if (target.exists() && !target.delete()) {
            temporary.delete()
            throw IOException("Cannot replace cache file: ${target.path}")
        }
        if (!temporary.renameTo(target)) {
            temporary.delete()
            throw IOException("Cannot finalize cache file: ${target.path}")
        }
        if (sourceModified > 0L) target.setLastModified(sourceModified)
    }

    /**
     * Copies a local file into a SAF document without creating a large
     * MethodChannel ByteArray. The copy runs on the existing single-thread
     * executor, so it never blocks Flutter's UI thread and remains ordered
     * with the other Workspace filesystem operations.
     */
    private fun writeLocalFileToWorkspace(
        parentUri: String,
        name: String,
        sourcePath: String
    ) {
        require(name.isNotBlank() && name != "." && name != ".." &&
            !name.contains('/') && !name.contains('\\')) {
            "Invalid workspace file name: $name"
        }

        val source = File(sourcePath)
        if (!source.isFile || !source.canRead()) {
            throw IOException("Source file does not exist or is not readable: $sourcePath")
        }
        val expectedLength = source.length()

        val directory = getDirectory(parentUri)
        val target = directory.findFile(name)?.also {
            if (it.isDirectory) {
                throw IOException("Workspace target is a directory: $name")
            }
        } ?: directory.createFile("application/octet-stream", name)
            ?: throw IOException("Cannot create workspace file: $name")

        val rawOutput = contentResolver.openOutputStream(target.uri, "rwt")
            ?: throw IOException("Cannot open workspace output stream: $name")

        val bufferSize = 256 * 1024
        source.inputStream().buffered(bufferSize).use { input ->
            rawOutput.buffered(bufferSize).use { output ->
                val copied = input.copyTo(output, bufferSize)
                output.flush()
                if (copied != expectedLength) {
                    throw IOException(
                        "Incomplete Workspace copy for $name: $copied of $expectedLength bytes"
                    )
                }
            }
        }
    }

    private fun getDirectory(uri: String): DocumentFile {
        return DocumentFile.fromTreeUri(
            this,
            Uri.parse(uri)
        ) ?: throw Exception("Invalid directory uri")
    }

    private fun findFile(
        parent: String,
        name: String
    ): DocumentFile? {
        return getDirectory(parent).findFile(name)
    }

    override fun onDestroy() {
        super.onDestroy()
        executor.shutdown()
    }
}