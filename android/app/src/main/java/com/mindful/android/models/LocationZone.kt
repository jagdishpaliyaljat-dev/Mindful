package com.mindful.android.models

import org.json.JSONArray
import org.json.JSONObject

/**
 * A saved place used by the location based lock system.
 *
 * When the device enters (or leaves, depending on [lockOnEnter]) the circular
 * region defined by the zone, every app in [apps] gets paused by the tracker.
 */
data class LocationZone(
    val id: String,
    val name: String,
    val latitude: Double,
    val longitude: Double,
    val radiusMeters: Float,
    val apps: Set<String>,
    val enabled: Boolean,
    val lockOnEnter: Boolean,
) {
    fun toJsonObject(): JSONObject = JSONObject().apply {
        put("id", id)
        put("name", name)
        put("latitude", latitude)
        put("longitude", longitude)
        put("radiusMeters", radiusMeters.toDouble())
        put("apps", JSONArray(apps))
        put("enabled", enabled)
        put("lockOnEnter", lockOnEnter)
    }

    companion object {
        fun fromJsonObject(json: JSONObject): LocationZone? {
            return try {
                val apps = mutableSetOf<String>()
                json.optJSONArray("apps")?.let { array ->
                    for (i in 0 until array.length()) {
                        array.optString(i).takeIf { it.isNotBlank() }?.let(apps::add)
                    }
                }

                LocationZone(
                    id = json.getString("id"),
                    name = json.optString("name", "Saved place"),
                    latitude = json.getDouble("latitude"),
                    longitude = json.getDouble("longitude"),
                    radiusMeters = json.optDouble("radiusMeters", 300.0).toFloat(),
                    apps = apps,
                    enabled = json.optBoolean("enabled", true),
                    lockOnEnter = json.optBoolean("lockOnEnter", true),
                )
            } catch (e: Exception) {
                null
            }
        }

        fun listFromJson(json: String?): MutableList<LocationZone> {
            val zones = mutableListOf<LocationZone>()
            if (json.isNullOrBlank()) return zones

            try {
                val array = JSONArray(json)
                for (i in 0 until array.length()) {
                    array.optJSONObject(i)?.let { fromJsonObject(it)?.let(zones::add) }
                }
            } catch (ignored: Exception) {
            }

            return zones
        }
    }
}
