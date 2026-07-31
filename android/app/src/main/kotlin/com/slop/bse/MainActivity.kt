package com.slop.bse

import android.content.Intent
import android.net.Uri
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import androidx.documentfile.provider.DocumentFile
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.Executors

class MainActivity : FlutterActivity() {

    companion object {
        private const val CHANNEL = "workspace_fs"
        private const val PICK_DIRECTORY = 1001
    }

    private var directoryResult: MethodChannel.Result? = null
    private val executor = Executors.newSingleThreadExecutor()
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
                                mainHandler.post { result.success(null) }
                            } catch (e: Exception) {
                                mainHandler.post { 
                                    result.error("WORKSPACE_ERROR", e.message, null) 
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