package com.theodore.craftmycv

import android.graphics.pdf.PdfRenderer
import android.os.Build
import android.os.ParcelFileDescriptor
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterActivity() {
    // The method handler and result callbacks are on Android's main thread.
    private var pdfImportBusy = false

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "craftmycv/cv_import")
            .setMethodCallHandler { call, result ->
                val path = (call.arguments as? Map<*, *>)?.get("path") as? String
                when {
                    call.method != "readPdf" -> result.notImplemented()
                    path.isNullOrBlank() || pdfImportBusy ->
                        result.error("document_unreadable", null, null)
                    Build.VERSION.SDK_INT < 35 ->
                        result.error("document_unsupported", null, null)
                    else -> {
                        pdfImportBusy = true
                        Thread {
                            try {
                                val text = readPdf(path)
                                runOnUiThread {
                                    pdfImportBusy = false
                                    result.success(text)
                                }
                            } catch (failure: Exception) {
                                val code = when (failure) {
                                    is PdfImportFailure -> failure.code
                                    is SecurityException -> "document_locked"
                                    else -> "document_unreadable"
                                }
                                runOnUiThread {
                                    pdfImportBusy = false
                                    result.error(code, null, null)
                                }
                            }
                        }.start()
                    }
                }
            }
    }

    @android.annotation.TargetApi(35)
    private fun readPdf(path: String): String {
        val file = File(path)
        if (!file.isFile || file.length() <= 0) throw PdfImportFailure("document_unreadable")
        if (file.length() > 12L * 1024 * 1024) throw PdfImportFailure("document_too_long")
        val fd = ParcelFileDescriptor.open(file, ParcelFileDescriptor.MODE_READ_ONLY)
        val renderer = try {
            PdfRenderer(fd)
        } catch (failure: Exception) {
            fd.close()
            throw failure
        }
        renderer.use { pdf ->
            if (pdf.pageCount > 20) throw PdfImportFailure("document_too_long")
            val text = StringBuilder()
            for (index in 0 until pdf.pageCount) {
                pdf.openPage(index).use { page ->
                    for (block in page.textContents) {
                        val part = block.text.trim()
                        if (part.isEmpty()) continue
                        val separator = if (text.isEmpty()) "" else "\n"
                        if (part.length > 32000 - text.length - separator.length) {
                            throw PdfImportFailure("document_too_long")
                        }
                        text.append(separator).append(part)
                    }
                }
            }
            if (text.isEmpty()) throw PdfImportFailure("document_empty")
            return text.toString()
        }
    }

    private class PdfImportFailure(val code: String) : Exception()
}
