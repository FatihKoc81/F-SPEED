#!/usr/bin/env python3
"""Install a narrowly patched stock Godot 4.3 Activity for the permanent Test APK.
No vendored engine/graphics changes; exact official export template is the input.
"""
from pathlib import Path
import sys
import zipfile

project = Path(sys.argv[1]).resolve()
template = Path(sys.argv[2]).resolve()
android = project / "android"
build = android / "build"
if build.exists():
    raise SystemExit("Refusing to modify an existing Android build tree")
build.mkdir(parents=True)
(android / ".build_version").write_text("4.3.stable\n")
with zipfile.ZipFile(template) as archive:
    for item in archive.infolist():
        destination = (build / item.filename).resolve()
        if destination != build and build not in destination.parents:
            raise SystemExit("Unsafe path in export template")
    archive.extractall(build)
(build / ".gdignore").write_text("")
wrapper = build / "gradlew"
wrapper.chmod(wrapper.stat().st_mode | 0o111)

apps = list(build.rglob("GodotApp.java"))
if len(apps) != 1:
    raise SystemExit("Exact stock GodotApp.java not uniquely found")
app = apps[0]
source = app.read_text()
marker = "public class GodotApp extends GodotActivity {"
if source.count(marker) != 1:
    raise SystemExit("Unexpected exact stock GodotApp.java structure")
body = r'''

    // Official Godot 4.3 engine map: never infer seat from native device ID or name.
    private static java.lang.reflect.Field padIdsField;
    private static boolean padIdsLookedUp;
    private static int registeredGodotId(org.godotengine.godot.input.GodotInputHandler handler, int deviceId) {
        try {
            if (!padIdsLookedUp) {
                padIdsLookedUp = true;
                padIdsField = org.godotengine.godot.input.GodotInputHandler.class.getDeclaredField("mJoystickIds");
                padIdsField.setAccessible(true);
            }
            if (padIdsField == null) return -1;
            return ((android.util.SparseIntArray) padIdsField.get(handler)).get(deviceId, -1);
        } catch (ReflectiveOperationException | RuntimeException e) {
            android.util.Log.w("FSpeedPadRoute", "Godot device registration map unavailable; using stock route", e);
            return -1;
        }
    }
    private static int standardizedDirectionalOrTrigger(int key) {
        switch (key) {
            case android.view.KeyEvent.KEYCODE_DPAD_UP: return 11;
            case android.view.KeyEvent.KEYCODE_DPAD_DOWN: return 12;
            case android.view.KeyEvent.KEYCODE_DPAD_LEFT: return 13;
            case android.view.KeyEvent.KEYCODE_DPAD_RIGHT: return 14;
            case android.view.KeyEvent.KEYCODE_BUTTON_L2: return 15;
            case android.view.KeyEvent.KEYCODE_BUTTON_R2: return 16;
            default: return -1;
        }
    }

    public static final class FSpeedPadPlugin extends org.godotengine.godot.plugin.GodotPlugin {
        private volatile boolean ready;
        private static final org.godotengine.godot.plugin.SignalInfo PAD =
            new org.godotengine.godot.plugin.SignalInfo("nativePadControl",
                Integer.class, Integer.class, Boolean.class);
        public FSpeedPadPlugin(org.godotengine.godot.Godot engine) { super(engine); }
        @Override public String getPluginName() { return "FSpeedPadBridge"; }
        @Override public java.util.Set<org.godotengine.godot.plugin.SignalInfo> getPluginSignals() {
            return java.util.Collections.singleton(PAD);
        }
        @org.godotengine.godot.plugin.UsedByGodot public void enableNativePadBridge() { ready = true; }
        @Override public void onMainDestroy() { ready = false; }
        boolean emitCanonical(int device, int button, boolean pressed) {
            if (!ready) return false;
            emitSignal("nativePadControl", device, button, pressed);
            return true;
        }
    }
    private volatile FSpeedPadPlugin padPlugin;
    @Override public java.util.Set<org.godotengine.godot.plugin.GodotPlugin>
        getHostPlugins(org.godotengine.godot.Godot engine) {
        padPlugin = new FSpeedPadPlugin(engine);
        return java.util.Collections.singleton(padPlugin);
    }

    // Some Android Bluetooth HID pads register as joystick devices but send
    // discrete keys with SOURCE_KEYBOARD (analog MotionEvents still work).
    // Godot 4.3 gates joystick keys by event source, not the registered device.
    // Normalize only canonical pad keys from a real GAMEPAD/JOYSTICK device,
    // keeping its Android ID, timing, repeat count, flags, and release event.
    // Do not steal hardware/system Back, volume, keyboard keys or TV remote keys.
    private static boolean canonicalPadKey(int code) {
        switch (code) {
            case android.view.KeyEvent.KEYCODE_BUTTON_A:
            case android.view.KeyEvent.KEYCODE_BUTTON_B:
            case android.view.KeyEvent.KEYCODE_BUTTON_C:
            case android.view.KeyEvent.KEYCODE_BUTTON_X:
            case android.view.KeyEvent.KEYCODE_BUTTON_Y:
            case android.view.KeyEvent.KEYCODE_BUTTON_Z:
            case android.view.KeyEvent.KEYCODE_BUTTON_L1:
            case android.view.KeyEvent.KEYCODE_BUTTON_R1:
            case android.view.KeyEvent.KEYCODE_BUTTON_L2:
            case android.view.KeyEvent.KEYCODE_BUTTON_R2:
            case android.view.KeyEvent.KEYCODE_BUTTON_THUMBL:
            case android.view.KeyEvent.KEYCODE_BUTTON_THUMBR:
            case android.view.KeyEvent.KEYCODE_BUTTON_SELECT:
            case android.view.KeyEvent.KEYCODE_BUTTON_START:
            case android.view.KeyEvent.KEYCODE_DPAD_UP:
            case android.view.KeyEvent.KEYCODE_DPAD_DOWN:
            case android.view.KeyEvent.KEYCODE_DPAD_LEFT:
            case android.view.KeyEvent.KEYCODE_DPAD_RIGHT:
            case android.view.KeyEvent.KEYCODE_DPAD_CENTER:
                return true;
            default:
                return false;
        }
    }

    @Override
    public boolean dispatchKeyEvent(android.view.KeyEvent event) {
        final int action = event.getAction();
        final android.view.InputDevice device = event.getDevice();
        if ((action != android.view.KeyEvent.ACTION_DOWN
                && action != android.view.KeyEvent.ACTION_UP)
                || device == null
                || !(device.supportsSource(android.view.InputDevice.SOURCE_GAMEPAD)
                  || device.supportsSource(android.view.InputDevice.SOURCE_JOYSTICK))
                || !canonicalPadKey(event.getKeyCode())) {
            return super.dispatchKeyEvent(event);
        }
        final org.godotengine.godot.Godot godot = getGodot();
        if (godot == null || godot.getRenderView() == null) {
            return super.dispatchKeyEvent(event);
        }
        final org.godotengine.godot.input.GodotInputHandler input =
            godot.getRenderView().getInputHandler();
        if (input == null) {
            return super.dispatchKeyEvent(event);
        }
        // The engine's public device-registration hook is idempotent. It
        // assigns the same per-device joy index used by the analog events.
        input.onInputDeviceAdded(event.getDeviceId());
        final int code = event.getKeyCode() == android.view.KeyEvent.KEYCODE_DPAD_CENTER
            ? android.view.KeyEvent.KEYCODE_BUTTON_A : event.getKeyCode();
        final android.view.KeyEvent normalized = new android.view.KeyEvent(
            event.getDownTime(), event.getEventTime(), action, code,
            event.getRepeatCount(), event.getMetaState(), event.getDeviceId(),
            event.getScanCode(), event.getFlags(), android.view.InputDevice.SOURCE_GAMEPAD);
        // Device-local Test-build diagnostic, restricted to canonical pad keys.
        if (new java.io.File(getFilesDir(), "fspeed_native_input_audit.enabled").isFile()) android.util.Log.d("FSpeedPadRoute", "device=" + event.getDeviceId()
            + " key=" + event.getKeyCode() + " canonical=" + code
            + " originalSource=" + event.getSource()
            + " normalizedSource=" + normalized.getSource() + " action=" + action);
        // A HAT-mapped controller's SDL profile drops raw D-pad key buttons; similarly
        // an axis-trigger controller can send actual L2/R2 keys which raw SDL drops.
        // Bypass remapping only for these six key controls. Actual analog/hat MotionEvents
        // and all other buttons continue unchanged through the stock engine path.
        final int standard = standardizedDirectionalOrTrigger(code);
        final FSpeedPadPlugin bridge = padPlugin;
        if (standard >= 0 && bridge != null) {
            if (action == android.view.KeyEvent.ACTION_DOWN && event.getRepeatCount() > 0) return true;
            final int godotId = registeredGodotId(input, event.getDeviceId());
            if (godotId >= 0 && bridge.emitCanonical(godotId, standard, action == android.view.KeyEvent.ACTION_DOWN)) {
                if (new java.io.File(getFilesDir(), "fspeed_native_input_audit.enabled").isFile())
                    android.util.Log.d("FSpeedPadRoute", "canonicalDevice=" + godotId + " standardizedButton=" + standard);
                return true;
            }
        }
        // Direct once: returning consumed prevents a second dispatch through
        // Activity/view. Stock Godot suppresses key repeat for gamepad buttons.
        if (action == android.view.KeyEvent.ACTION_DOWN) {
            return input.onKeyDown(code, normalized);
        }
        return input.onKeyUp(code, normalized);
    }
'''
app.write_text(source.replace(marker, marker + "\n" + body))
print("F-SPEED stock Godot 4.3 native gamepad bridge installed:", app.relative_to(project))
