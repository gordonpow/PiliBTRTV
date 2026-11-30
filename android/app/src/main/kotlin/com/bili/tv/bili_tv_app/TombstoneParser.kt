package com.bili.tv.bili_tv_app

/**
 * 把 Android 12 以上原生崩潰的 tombstone（ApplicationExitInfo.traceInputStream，
 * protobuf 格式）轉成簡短文字：訊號、abort 訊息、原因與崩潰執行緒的 backtrace。
 *
 * 欄位編號依 AOSP system/core/debuggerd/proto/tombstone.proto。
 * 不引入 protobuf 函式庫，只實作需要的最小解碼；格式不符時回傳 null。
 */
object TombstoneParser {
    private const val MAX_FRAMES = 40

    // Tombstone
    private const val T_TID = 6
    private const val T_SIGNAL = 10
    private const val T_ABORT = 14
    private const val T_CAUSES = 15
    private const val T_THREADS = 16

    // Signal
    private const val S_NUMBER = 1
    private const val S_NAME = 2
    private const val S_CODE_NAME = 4
    private const val S_HAS_FAULT = 8
    private const val S_FAULT_ADDR = 9

    // Thread
    private const val TH_ID = 1
    private const val TH_NAME = 2
    private const val TH_BACKTRACE = 4

    // BacktraceFrame
    private const val F_REL_PC = 1
    private const val F_FUNC = 4
    private const val F_FUNC_OFF = 5
    private const val F_FILE = 6

    private class Field(val number: Int, val varint: Long, val bytes: ByteArray?)

    /**
     * 逐一讀出一個 message 的欄位；格式錯誤時丟出例外。
     * [lenient] 為 true 時改為回傳錯誤前已讀到的欄位（最上層資料可能被截斷）。
     */
    private fun fields(data: ByteArray, lenient: Boolean = false): List<Field> {
        val out = ArrayList<Field>()
        var i = 0
        fun varint(): Long {
            var result = 0L
            var shift = 0
            while (true) {
                if (i >= data.size || shift > 63) throw IllegalArgumentException("varint")
                val b = data[i++].toInt() and 0xFF
                result = result or ((b and 0x7F).toLong() shl shift)
                if (b and 0x80 == 0) return result
                shift += 7
            }
        }
        while (i < data.size) {
          try {
            val key = varint()
            val number = (key ushr 3).toInt()
            when ((key and 7).toInt()) {
                0 -> out.add(Field(number, varint(), null))
                1 -> { if (i + 8 > data.size) throw IllegalArgumentException("fixed64"); i += 8 }
                2 -> {
                    val len = varint()
                    if (len < 0 || i + len > data.size) throw IllegalArgumentException("len")
                    out.add(Field(number, 0, data.copyOfRange(i, i + len.toInt())))
                    i += len.toInt()
                }
                5 -> { if (i + 4 > data.size) throw IllegalArgumentException("fixed32"); i += 4 }
                else -> throw IllegalArgumentException("wire type")
            }
          } catch (e: IllegalArgumentException) {
            if (lenient) break else throw e
          }
        }
        return out
    }

    private fun List<Field>.str(n: Int): String? =
        firstOrNull { it.number == n && it.bytes != null }?.bytes?.toString(Charsets.UTF_8)

    private fun List<Field>.num(n: Int): Long? = firstOrNull { it.number == n && it.bytes == null }?.varint

    private fun hex(v: Long): String = "0x" + java.lang.Long.toHexString(v)

    /** 路徑只保留檔名：安裝路徑含隨機字串，不需要。 */
    private fun baseName(path: String): String = path.substringAfterLast('/')

    fun parse(data: ByteArray): String? {
        return try {
            val top = fields(data, lenient = true)
            val lines = ArrayList<String>()

            top.firstOrNull { it.number == T_SIGNAL && it.bytes != null }?.bytes?.let { raw ->
                val s = fields(raw)
                val sb = StringBuilder("signal ${s.num(S_NUMBER) ?: "?"} (${s.str(S_NAME) ?: "?"})")
                s.str(S_CODE_NAME)?.let { sb.append(", code $it") }
                if (s.num(S_HAS_FAULT) == 1L) {
                    sb.append(", fault addr ${hex(s.num(S_FAULT_ADDR) ?: 0)}")
                }
                lines.add(sb.toString())
            }
            top.str(T_ABORT)?.takeIf { it.isNotBlank() }?.let { lines.add("abort: ${it.take(500)}") }
            for (c in top.filter { it.number == T_CAUSES && it.bytes != null }) {
                fields(c.bytes!!).str(1)?.takeIf { it.isNotBlank() }?.let { lines.add("cause: $it") }
            }

            val tid = top.num(T_TID)
            var crashThread: List<Field>? = null
            for (entry in top.filter { it.number == T_THREADS && it.bytes != null }) {
                val e = fields(entry.bytes!!)
                val value = e.firstOrNull { it.number == 2 && it.bytes != null }?.bytes ?: continue
                val th = fields(value)
                if (crashThread == null || th.num(TH_ID) == tid) crashThread = th
                if (th.num(TH_ID) == tid) break
            }
            crashThread?.let { th ->
                lines.add("thread: ${th.str(TH_NAME) ?: "?"} (tid ${th.num(TH_ID) ?: "?"})")
                val frames = th.filter { it.number == TH_BACKTRACE && it.bytes != null }
                for ((idx, f) in frames.take(MAX_FRAMES).withIndex()) {
                    val fr = fields(f.bytes!!)
                    val sb = StringBuilder("#%02d pc %s %s".format(
                        idx, hex(fr.num(F_REL_PC) ?: 0), baseName(fr.str(F_FILE) ?: "?")))
                    fr.str(F_FUNC)?.takeIf { it.isNotEmpty() }?.let {
                        sb.append(" ($it+${fr.num(F_FUNC_OFF) ?: 0})")
                    }
                    lines.add(sb.toString())
                }
                if (frames.size > MAX_FRAMES) lines.add("... ${frames.size - MAX_FRAMES} more frames")
            }
            if (lines.isEmpty()) null else lines.joinToString("\n")
        } catch (_: Exception) {
            null
        }
    }
}

/** 最多讀 [limit] bytes（InputStream.readNBytes 需要 API 33）。 */
internal fun java.io.InputStream.readNBytesCompat(limit: Int): ByteArray {
    val out = java.io.ByteArrayOutputStream()
    val buf = ByteArray(64 * 1024)
    while (out.size() < limit) {
        val n = read(buf, 0, minOf(buf.size, limit - out.size()))
        if (n < 0) break
        out.write(buf, 0, n)
    }
    return out.toByteArray()
}
