package com.slop.bse

import android.content.Intent
import android.net.Uri
import android.os.Bundle
import androidx.documentfile.provider.DocumentFile
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {

    companion object {
        private const val CHANNEL = "workspace_fs"
        private const val PICK_DIRECTORY = 1001
    }

    private var directoryResult: MethodChannel.Result? = null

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

                        val directory = getDirectory(uri)

                        val files = directory.listFiles()
                            .map {
                                mapOf(
                                    "uri" to it.uri.toString(),
                                    "name" to (it.name ?: ""),
                                    "isDir" to it.isDirectory
                                )
                            }
                        result.success(files)
                    }

                    "mkdir" -> {
                        val parent = call.argument<String>("parent")!!
                        val name = call.argument<String>("name")!!

                        val folder = getDirectory(parent).createDirectory(name)

                        result.success(folder?.uri?.toString())
                    }

                    "exists" -> {
                        val parent = call.argument<String>("parent")!!
                        val name = call.argument<String>("name")!!

                        result.success(findFile(parent, name) != null)
                    }

                    "read" -> {
                        val parent = call.argument<String>("parent")!!
                        val name = call.argument<String>("name")!!

                        val file = findFile(parent, name)
                            ?: throw Exception("File not found: $name")

                        val bytes = contentResolver.openInputStream(file.uri)
                            ?.use { it.readBytes() }
                            ?: ByteArray(0)

                        result.success(bytes)
                    }

                    "write" -> {
                        val parent = call.argument<String>("parent")!!
                        val name = call.argument<String>("name")!!
                        val data = call.argument<ByteArray>("data") ?: ByteArray(0)

                        val directory = getDirectory(parent)

                        val file = directory.findFile(name)
                            ?: directory.createFile("application/octet-stream", name)
                            ?: throw Exception("Cannot create $name")

                        contentResolver.openOutputStream(file.uri, "rwt")
                            ?.use { it.write(data) }

                        result.success(null)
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
}