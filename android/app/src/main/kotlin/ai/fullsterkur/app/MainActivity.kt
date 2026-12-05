package ai.fullsterkur.app

import android.Manifest
import android.app.*
import android.content.*
import android.content.pm.PackageManager
import android.location.*
import android.os.*
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var pending: MethodChannel.Result? = null
    private val handler = Handler(Looper.getMainLooper())
    private var locationListener: LocationListener? = null
    private fun finishRequest(value: Any?) {
        handler.removeCallbacksAndMessages(null)
        locationListener?.let { getSystemService(LocationManager::class.java).removeUpdates(it) }
        locationListener = null
        pending?.success(value)
        pending = null
    }
    override fun configureFlutterEngine(engine: FlutterEngine) {
        super.configureFlutterEngine(engine)
        MethodChannel(engine.dartExecutor.binaryMessenger, "fullsterkur/diary").setMethodCallHandler { call, result ->
            when (call.method) {
                "location", "permission" -> {
                    if (pending != null) { result.error("busy", "Permission request in progress", null); return@setMethodCallHandler }
                    pending = result
                    if (call.method == "location") {
                        if (checkSelfPermission(Manifest.permission.ACCESS_COARSE_LOCATION) == PackageManager.PERMISSION_GRANTED) locate()
                        else requestPermissions(arrayOf(Manifest.permission.ACCESS_COARSE_LOCATION), 71)
                    } else if (Build.VERSION.SDK_INT >= 33 && checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED) {
                        requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), 72)
                    } else finishRequest(getSystemService(NotificationManager::class.java).areNotificationsEnabled())
                }
                "sync" -> {
                    val alarm = getSystemService(AlarmManager::class.java)
                    val prefs = getSharedPreferences("diary_alarms", MODE_PRIVATE)
                    val manager = getSystemService(NotificationManager::class.java)
                    val rows = call.argument<List<Map<String, Any>>>("rows").orEmpty()
                    val nextIds = rows.map { it["id"].toString() }.toSet()
                    for (key in prefs.getStringSet("ids", emptySet()).orEmpty() - nextIds) {
                        alarm.cancel(ReminderReceiver.intent(this, key, ""))
                        manager.cancel(key.hashCode())
                    }
                    for (row in rows) {
                        val key = row["id"].toString()
                        val time = (row["at"] as Number).toLong()
                        val slot = row["slot"].toString()
                        if (time > System.currentTimeMillis() && prefs.getString("delivered:$key", null) != slot) {
                            alarm.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, time, ReminderReceiver.intent(this, key, row["title"].toString(), slot))
                        } else {
                            alarm.cancel(ReminderReceiver.intent(this, key, ""))
                        }
                    }
                    prefs.edit().putStringSet("ids", nextIds).apply()
                    result.success(true)
                }
                else -> result.notImplemented()
            }
        }
    }
    override fun onRequestPermissionsResult(code: Int, permissions: Array<out String>, grants: IntArray) {
        super.onRequestPermissionsResult(code, permissions, grants)
        if (code == 71) { if (grants.firstOrNull() == PackageManager.PERMISSION_GRANTED) locate() else finishRequest(null) }
        if (code == 72) finishRequest(grants.firstOrNull() == PackageManager.PERMISSION_GRANTED)
    }
    @Suppress("DEPRECATION", "MissingPermission")
    private fun locate() {
        val manager = getSystemService(LocationManager::class.java)
        val provider = LocationManager.NETWORK_PROVIDER
        try {
            if (!manager.isProviderEnabled(provider)) { finishRequest(null); return }
            val listener = object : LocationListener {
                override fun onLocationChanged(location: Location) {
                    manager.removeUpdates(this)
                    val request = pending
                    Thread {
                        val city = runCatching { Geocoder(this@MainActivity).getFromLocation(location.latitude, location.longitude, 1)?.firstOrNull()?.locality }.getOrNull()
                        runOnUiThread { if (pending === request) finishRequest(city) }
                    }.start()
                }
                override fun onProviderDisabled(provider: String) { finishRequest(null) }
                override fun onProviderEnabled(provider: String) {}
                override fun onStatusChanged(provider: String?, status: Int, extras: Bundle?) {}
            }
            locationListener = listener
            manager.requestSingleUpdate(provider, listener, mainLooper)
            handler.postDelayed({ finishRequest(null) }, 20000)
        } catch (_: Exception) { finishRequest(null) }
    }
    override fun onDestroy() { finishRequest(null); super.onDestroy() }
}

class ReminderReceiver : BroadcastReceiver() {
    companion object {
        fun intent(context: Context, key: String, text: String, slot: String = ""): PendingIntent {
            val intent = Intent(context, ReminderReceiver::class.java).setAction(key).putExtra("title", text).putExtra("slot", slot)
            return PendingIntent.getBroadcast(context, key.hashCode(), intent, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
        }
    }
    override fun onReceive(context: Context, intent: Intent) {
        val manager = context.getSystemService(NotificationManager::class.java)
        val key = intent.action ?: return
        val slot = intent.getStringExtra("slot") ?: return
        val prefs = context.getSharedPreferences("diary_alarms", Context.MODE_PRIVATE)
        if (prefs.getString("delivered:$key", null) == slot) return
        if (!manager.areNotificationsEnabled()) return
        val channel = "athlete_reminders_quiet"
        if (Build.VERSION.SDK_INT >= 26) manager.createNotificationChannel(NotificationChannel(channel, "Training reminders", NotificationManager.IMPORTANCE_LOW))
        val builder = if (Build.VERSION.SDK_INT >= 26) Notification.Builder(context, channel) else Notification.Builder(context)
        val launch = Intent(context, MainActivity::class.java).setFlags(Intent.FLAG_ACTIVITY_SINGLE_TOP)
        val tap = PendingIntent.getActivity(context, 0, launch, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
        manager.notify(key.hashCode(), builder.setOnlyAlertOnce(true).setSmallIcon(android.R.drawable.ic_popup_reminder).setContentTitle("Fullsterkur").setContentText(intent.getStringExtra("title")).setContentIntent(tap).setAutoCancel(true).build())
        prefs.edit().putString("delivered:$key", slot).apply()
    }
}
