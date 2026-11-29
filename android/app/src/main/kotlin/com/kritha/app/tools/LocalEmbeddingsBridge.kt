package com.kritha.app.tools

import android.os.Handler
import android.os.Looper
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import org.tensorflow.lite.Interpreter
import java.io.File
import java.util.concurrent.Executors
import kotlin.math.sqrt

// Runs TFLite inference for EmbeddingGemma seq512 on a background thread.
class LocalEmbeddingsBridge(
    private val messenger: BinaryMessenger,
) : MethodChannel.MethodCallHandler {
    private val channel = MethodChannel(messenger, CHANNEL_NAME)
    private val mainHandler = Handler(Looper.getMainLooper())
    private val executor = Executors.newSingleThreadExecutor()
    private val lock = Any()

    private var cachedPath: String? = null
    private var interpreter: Interpreter? = null

    fun register() {
        channel.setMethodCallHandler(this)
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        if (call.method != "embed") {
            result.notImplemented()
            return
        }
        val modelPath = call.argument<String>("modelPath")
        val inputIds = call.argument<IntArray>("inputIds")
        val attentionMask = call.argument<IntArray>("attentionMask")
        if (modelPath.isNullOrBlank() || inputIds == null || attentionMask == null) {
            result.error("invalid_args", "Missing modelPath, inputIds, or attentionMask.", null)
            return
        }

        executor.execute {
            try {
                val embedding = runInference(modelPath, inputIds, attentionMask)
                mainHandler.post { result.success(embedding) }
            } catch (t: Throwable) {
                mainHandler.post {
                    result.error("tflite_error", t.message ?: "TFLite inference failed.", null)
                }
            }
        }
    }

    private fun getOrLoadInterpreter(modelPath: String): Interpreter {
        synchronized(lock) {
            val existing = interpreter
            if (existing != null && cachedPath == modelPath) {
                return existing
            }
            existing?.close()
            val file = File(modelPath)
            if (!file.exists()) {
                throw IllegalStateException("TFLite model file not found: $modelPath")
            }
            val options = Interpreter.Options().apply {
                setNumThreads(4)
            }
            val loaded = Interpreter(file, options)
            interpreter = loaded
            cachedPath = modelPath
            return loaded
        }
    }

    private fun runInference(
        modelPath: String,
        inputIds: IntArray,
        attentionMask: IntArray,
    ): FloatArray {
        val tflite = getOrLoadInterpreter(modelPath)
        val seqLen = inputIds.size
        val inputCount = tflite.inputTensorCount
        val inputs = Array<Any>(inputCount) { index ->
            when (index) {
                0 -> arrayOf(inputIds)
                1 -> arrayOf(attentionMask)
                else -> arrayOf(IntArray(seqLen))
            }
        }

        val outputShape = tflite.getOutputTensor(0).shape()
        val pooled: FloatArray = when (outputShape.size) {
            2 -> {
                val dim = outputShape[1]
                val out = Array(1) { FloatArray(dim) }
                tflite.runForMultipleInputsOutputs(inputs, mapOf(0 to out))
                out[0]
            }
            3 -> {
                val outSeq = outputShape[1]
                val dim = outputShape[2]
                val out = Array(1) { Array(outSeq) { FloatArray(dim) } }
                tflite.runForMultipleInputsOutputs(inputs, mapOf(0 to out))
                meanPool(out[0], attentionMask, outSeq, dim)
            }
            else -> throw IllegalStateException(
                "Unsupported embedding output shape: ${outputShape.joinToString("x")}",
            )
        }

        return l2Normalize(pooled)
    }

    private fun meanPool(
        tokenVectors: Array<FloatArray>,
        attentionMask: IntArray,
        seqLen: Int,
        dim: Int,
    ): FloatArray {
        val result = FloatArray(dim)
        var activeTokens = 0f
        val limit = minOf(seqLen, attentionMask.size)
        for (i in 0 until limit) {
            if (attentionMask[i] == 0) continue
            activeTokens += 1f
            val vec = tokenVectors[i]
            for (d in 0 until dim) {
                result[d] += vec[d]
            }
        }
        val denom = if (activeTokens > 0f) activeTokens else 1f
        for (d in 0 until dim) {
            result[d] /= denom
        }
        return result
    }

    private fun l2Normalize(vector: FloatArray): FloatArray {
        var sumSq = 0.0
        for (v in vector) {
            sumSq += (v * v).toDouble()
        }
        if (sumSq <= 0.0) return vector
        val inv = (1.0 / sqrt(sumSq)).toFloat()
        return FloatArray(vector.size) { i -> vector[i] * inv }
    }

    companion object {
        const val CHANNEL_NAME = "com.kritha/local_embeddings"
    }
}
