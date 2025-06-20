package com.isis.regimen.data

/**
 * In-memory [KeyValueStore] for JVM tests. Mirrors SharedPreferences semantics
 * closely enough for repository behaviour: missing keys return the caller's
 * default and string sets are copied on read and write.
 */
class InMemoryKeyValueStore : KeyValueStore {

    private val values = mutableMapOf<String, Any>()

    override fun contains(key: String): Boolean = values.containsKey(key)

    override fun getString(key: String, defaultValue: String?): String? =
        values[key] as? String ?: defaultValue

    override fun putString(key: String, value: String) {
        values[key] = value
    }

    override fun getStringSet(key: String, defaultValue: Set<String>): Set<String> =
        (values[key] as? Set<*>)?.filterIsInstance<String>()?.toSet() ?: defaultValue

    override fun putStringSet(key: String, value: Set<String>) {
        values[key] = value.toSet()
    }

    override fun getBoolean(key: String, defaultValue: Boolean): Boolean =
        values[key] as? Boolean ?: defaultValue

    override fun putBoolean(key: String, value: Boolean) {
        values[key] = value
    }

    override fun getInt(key: String, defaultValue: Int): Int = values[key] as? Int ?: defaultValue

    override fun putInt(key: String, value: Int) {
        values[key] = value
    }

    override fun remove(key: String) {
        values.remove(key)
    }
}
