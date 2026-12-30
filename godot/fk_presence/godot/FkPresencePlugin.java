package com.fk.presence;

import android.app.Activity;
import android.view.View;
import java.lang.ref.WeakReference;
import org.godotengine.godot.Godot;
import org.godotengine.godot.plugin.GodotPlugin;
import org.godotengine.godot.plugin.UsedByGodot;

/** Godot V2 singleton. Only the optional test metric settings call crosses into native. */
public final class FkPresencePlugin extends GodotPlugin {
    private static final String SLUG = "__SLUG__";
    private WeakReference<Activity> host = new WeakReference<>(null);
    public FkPresencePlugin(Godot godot) { super(godot); }
    @Override public String getPluginName() { return "FkPresence"; }
    @Override public View onMainCreate(Activity activity) {
        if (activity != null) {
            host = new WeakReference<>(activity);
            RestPresenceAndroid.install(activity, SLUG);
        }
        return null;
    }
    @Override public void onMainResume() { RestPresenceAndroid.foreground(true); }
    @Override public void onMainPause() { RestPresenceAndroid.foreground(false); }
    @Override public void onMainDestroy() { RestPresenceAndroid.foreground(false); host.clear(); }
    @UsedByGodot public boolean available() { return RestPresenceAndroid.available(); }
    @UsedByGodot public void showConsent() {
        Activity a=host.get();
        if(a!=null && !a.isFinishing() && !a.isDestroyed()) a.runOnUiThread(() -> {
            if (!a.isFinishing() && !a.isDestroyed() && RestPresenceAndroid.available()) RestPresenceAndroid.showConsent(a);
        });
    }
}
