package com.slop.bse

internal object ScClipNative {
    init {
        System.loadLibrary("scflash")
    }

    external fun openDocument(path: String): Long
    external fun movieClipCount(handle: Long, clipIndex: Int): Int
    external fun renderFrame(handle: Long, clipIndex: Int, frameIndex: Int, maxDimension: Int): ByteArray
    external fun closeDocument(handle: Long)
}
