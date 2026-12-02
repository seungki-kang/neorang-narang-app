package com.jesuslab.neorangnarang

import android.app.Activity
import android.content.pm.ApplicationInfo
import android.util.Base64
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.security.SecureRandom
import java.util.UUID
import java.util.concurrent.Executors
import javax.crypto.Cipher
import javax.crypto.spec.GCMParameterSpec
import javax.crypto.spec.SecretKeySpec

/** New v2 common-account envelopes. No legacy-key fallback, storage or logging. */
object CommonRecordBackupCrypto {
    private val flags = Base64.URL_SAFE or Base64.NO_PADDING or Base64.NO_WRAP
    private val magic = byteArrayOf(0x4e, 0x4e, 0x42, 0x32) // NNB2
    private val worker = Executors.newSingleThreadExecutor()
    private val random = SecureRandom()

    fun install(activity: Activity, engine: FlutterEngine) {
        MethodChannel(engine.dartExecutor.binaryMessenger, "jesuslife/common_record_backup_v2")
            .setMethodCallHandler { call, result ->
                if ((activity.applicationInfo.flags and ApplicationInfo.FLAG_DEBUGGABLE) == 0) {
                    result.error("disabled", "Backup unavailable", null)
                    return@setMethodCallHandler
                }
                if (call.method != "seal" && call.method != "open") {
                    result.notImplemented()
                    return@setMethodCallHandler
                }
                val method = call.method
                val arguments = call.arguments as? Map<*, *>
                val key = arguments?.get("key") as? String
                val account = arguments?.get("account") as? String
                val data = arguments?.get("data") as? String
                worker.execute {
                    try {
                        val answer = crypt(method, requireNotNull(key), requireNotNull(account), requireNotNull(data))
                        activity.runOnUiThread { result.success(answer) }
                    } catch (_: Exception) {
                        activity.runOnUiThread {
                            result.error("backup_crypto_failed", "Backup unavailable", null)
                        }
                    }
                }
            }
    }

    private fun decode(value: String): ByteArray {
        require(Regex("^[A-Za-z0-9_-]+$").matches(value))
        return Base64.decode(value, flags).also {
            require(Base64.encodeToString(it, flags) == value)
        }
    }

    private fun crypt(method: String, key: String, rawAccount: String, data: String): String {
        require(key.length == 43)
        val secret = decode(key)
        try {
            require(secret.size == 32)
            val account = UUID.fromString(rawAccount).toString()
            require(account.equals(rawAccount, ignoreCase = true))
            val aad = "jesuslife/nn/common-backup/v2\u0000$account".toByteArray(Charsets.UTF_8)
            val cipher = Cipher.getInstance("AES/GCM/NoPadding")
            if (method == "seal") {
                require(data.length <= 780000)
                val plaintext = data.toByteArray(Charsets.UTF_8)
                require(plaintext.size <= 780000)
                val nonce = ByteArray(12).also { random.nextBytes(it) }
                cipher.init(Cipher.ENCRYPT_MODE, SecretKeySpec(secret, "AES"), GCMParameterSpec(128, nonce))
                cipher.updateAAD(aad)
                return try {
                    Base64.encodeToString(magic + nonce + cipher.doFinal(plaintext), flags)
                } finally {
                    plaintext.fill(0)
                }
            }
            require(data.length in 43..1048576)
            val envelope = decode(data)
            require(envelope.size in 32..780032 && envelope.copyOfRange(0, 4).contentEquals(magic))
            cipher.init(Cipher.DECRYPT_MODE, SecretKeySpec(secret, "AES"),
                GCMParameterSpec(128, envelope.copyOfRange(4, 16)))
            cipher.updateAAD(aad)
            val plaintext = cipher.doFinal(envelope.copyOfRange(16, envelope.size))
            return try {
                Charsets.UTF_8.newDecoder().decode(java.nio.ByteBuffer.wrap(plaintext)).toString()
            } finally {
                plaintext.fill(0)
            }
        } finally {
            secret.fill(0)
        }
    }
}
