package com.lktk.assetpicker

import android.app.Activity
import android.content.Intent
import android.net.Uri
import org.godotengine.godot.Godot
import org.godotengine.godot.plugin.GodotPlugin
import org.godotengine.godot.plugin.SignalInfo
import org.godotengine.godot.plugin.UsedByGodot
import java.io.File
import java.io.FileOutputStream

class AssetPickerPlugin(godot: Godot) : GodotPlugin(godot) {
    companion object {
        private const val REQUEST_PICK_PNG = 7412
        private val IMAGE_SELECTED = SignalInfo("image_selected", String::class.java)
        private val PICKER_ERROR = SignalInfo("picker_error", String::class.java)
    }

    override fun getPluginName() = "AssetPicker"

    override fun getPluginSignals() = mutableSetOf(IMAGE_SELECTED, PICKER_ERROR)

    @UsedByGodot
    fun openPngPicker() {
        runOnUiThread {
            try {
                val intent = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
                    addCategory(Intent.CATEGORY_OPENABLE)
                    type = "image/png"
                    addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                }
                getActivity()?.startActivityForResult(intent, REQUEST_PICK_PNG)
                    ?: throw IllegalStateException("Không truy cập được Android Activity.")
            } catch (error: Exception) {
                emitSignal(PICKER_ERROR.name, error.message ?: "Không mở được trình chọn ảnh.")
            }
        }
    }

    override fun onMainActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onMainActivityResult(requestCode, resultCode, data)
        if (requestCode != REQUEST_PICK_PNG) return
        if (resultCode != Activity.RESULT_OK || data?.data == null) return

        try {
            val uri: Uri = data.data!!
            val hostActivity = getActivity()
                ?: throw IllegalStateException("Android Activity não còn hoạt động.")
            val resolver = hostActivity.contentResolver
            val destinationDir = File(hostActivity.filesDir, "png_imports")
            if (!destinationDir.exists() && !destinationDir.mkdirs()) {
                throw IllegalStateException("Không tạo được thư mục ảnh tạm.")
            }
            val destination = File(destinationDir, "picked_${System.currentTimeMillis()}.png")
            resolver.openInputStream(uri).use { input ->
                if (input == null) throw IllegalStateException("Không đọc được ảnh đã chọn.")
                FileOutputStream(destination).use { output -> input.copyTo(output) }
            }
            if (!destination.isFile || destination.length() == 0L) {
                throw IllegalStateException("Ảnh được chọn rỗng hoặc không hợp lệ.")
            }
            emitSignal(IMAGE_SELECTED.name, destination.absolutePath)
        } catch (error: Exception) {
            emitSignal(PICKER_ERROR.name, error.message ?: "Không thể nhập ảnh PNG.")
        }
    }
}
