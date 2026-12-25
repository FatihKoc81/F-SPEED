package fk.update;

import android.app.Activity;
import org.godotengine.godot.Godot;
import org.godotengine.godot.plugin.GodotPlugin;
import org.godotengine.godot.plugin.UsedByGodot;

public final class FSpeedUpdater extends GodotPlugin {
    private OneTapUpdater updater;
    public FSpeedUpdater(Godot godot) { super(godot); }
    @Override public String getPluginName() { return "FSpeedUpdater"; }
    @UsedByGodot public void check() {
        Activity activity = getActivity();
        if (activity == null) return;
        activity.runOnUiThread(() -> {
            if (updater == null) updater = new OneTapUpdater(activity, "F-SPEED", "rivals-test-latest", "F-SPEED-Test.apk", true);
            updater.check();
        });
    }
    @Override public void onMainResume() {
        Activity activity = getActivity();
        if (activity != null) activity.runOnUiThread(() -> { if (updater != null) updater.resume(); });
    }
}
