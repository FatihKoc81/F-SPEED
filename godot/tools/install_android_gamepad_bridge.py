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
# Match original 8.8 phone APK: compressed native libs, Android extracts them.
# Avoid the Gradle template's uncompressed .so size increase and installer-mode change.
gradle_files = [p for p in build.rglob("build.gradle") if "useLegacyPackaging shouldUseLegacyPackaging()" in p.read_text()]
if len(gradle_files) != 1:
    raise SystemExit("Expected exact Godot 4.3 native packaging option")
gp = gradle_files[0]
gp.write_text(gp.read_text().replace("useLegacyPackaging shouldUseLegacyPackaging()", "useLegacyPackaging true"))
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
    private static int standardizedDrivingOrDirectional(int key) {
        switch (key) {
            case android.view.KeyEvent.KEYCODE_BUTTON_L1: return 9;
            case android.view.KeyEvent.KEYCODE_BUTTON_R1: return 10;
            case android.view.KeyEvent.KEYCODE_DPAD_UP: return 11;
            case android.view.KeyEvent.KEYCODE_DPAD_DOWN: return 12;
            case android.view.KeyEvent.KEYCODE_DPAD_LEFT: return 13;
            case android.view.KeyEvent.KEYCODE_DPAD_RIGHT: return 14;
            case android.view.KeyEvent.KEYCODE_BUTTON_L2: return 15;
            case android.view.KeyEvent.KEYCODE_BUTTON_R2: return 16;
            default: return -1;
        }
    }

    // Exact Godot 4.3 private raw-axis cache. Mark only explicitly identified
    // Android trigger aliases as already observed before forwarding the real
    // MotionEvent; this suppresses their lossy SDL remap without changing axis
    // slots or the processing of either stick, HAT, or other motion axes.
    private static java.lang.reflect.Field joystickDevicesField;
    private static java.lang.reflect.Field joystickAxisValuesField;
    @SuppressWarnings("unchecked")
    private static android.util.SparseArray<Float> axisCache(
        org.godotengine.godot.input.GodotInputHandler handler, int deviceId) {
        try {
            if (joystickDevicesField == null) {
                joystickDevicesField = org.godotengine.godot.input.GodotInputHandler.class.getDeclaredField("mJoysticksDevices");
                joystickDevicesField.setAccessible(true);
            }
            android.util.SparseArray<?> joysticks = (android.util.SparseArray<?>) joystickDevicesField.get(handler);
            Object joystick = joysticks.get(deviceId);
            if (joystick == null) return null;
            if (joystickAxisValuesField == null) {
                joystickAxisValuesField = joystick.getClass().getDeclaredField("axesValues");
                joystickAxisValuesField.setAccessible(true);
            }
            return (android.util.SparseArray<Float>) joystickAxisValuesField.get(joystick);
        } catch (ReflectiveOperationException | RuntimeException e) {
            android.util.Log.w("FSpeedPadRoute", "Pinned raw-axis cache unavailable; using stock motion route", e);
            return null;
        }
    }

    private static android.view.InputDevice.MotionRange checkedTriggerRange(
        android.view.InputDevice d, int axis) {
        android.view.InputDevice.MotionRange r = d.getMotionRange(axis, android.view.InputDevice.SOURCE_JOYSTICK);
        if (r == null) r = d.getMotionRange(axis);
        if (r == null || (!(r.isFromSource(android.view.InputDevice.SOURCE_JOYSTICK))
                        && !(r.isFromSource(android.view.InputDevice.SOURCE_GAMEPAD)))) return null;
        final float lo = r.getMin(), hi = r.getMax();
        if (Float.isNaN(lo) || Float.isNaN(hi) || Float.isInfinite(lo) || Float.isInfinite(hi) || hi <= lo) return null;
        return r;
    }

    private static final class TriggerState {
        final String descriptor;
        float left = Float.NaN, right = Float.NaN;
        TriggerState(String descriptor) { this.descriptor = descriptor; }
    }
    private final android.util.SparseArray<TriggerState> triggerStates = new android.util.SparseArray<>();
    private android.hardware.input.InputManager triggerInputManager;
    private final android.hardware.input.InputManager.InputDeviceListener triggerDeviceListener =
        new android.hardware.input.InputManager.InputDeviceListener() {
            @Override public void onInputDeviceAdded(int id) { triggerStates.remove(id); }
            @Override public void onInputDeviceRemoved(int id) { triggerStates.remove(id); }
            @Override public void onInputDeviceChanged(int id) { triggerStates.remove(id); }
        };
    @Override public void onWindowFocusChanged(boolean focused) {
        super.onWindowFocusChanged(focused);
        if (!focused) triggerStates.clear();
    }
    @Override public void onDestroy() {
        if (triggerInputManager != null) triggerInputManager.unregisterInputDeviceListener(triggerDeviceListener);
        triggerStates.clear();
        super.onDestroy();
    }
    private boolean canonicalTrigger(android.view.MotionEvent event, android.view.InputDevice device,
        android.util.SparseArray<Float> cache, FSpeedPadPlugin bridge, TriggerState state,
        int godotId, int primary, int alias, int godotAxis) {
        android.view.InputDevice.MotionRange range = checkedTriggerRange(device, primary);
        android.view.InputDevice.MotionRange other = checkedTriggerRange(device, alias);
        if (range == null) range = other;
        if (range == null) return false;
        final float raw = event.getAxisValue(range.getAxis());
        if (Float.isNaN(raw) || Float.isInfinite(raw)) return false;
        final float value = Math.max(0f, Math.min(1f, (raw - range.getMin()) / (range.getMax() - range.getMin())));
        final float last = godotAxis == 4 ? state.left : state.right;
        if (Float.isNaN(last) || value != last) {
            if (!bridge.emitCanonicalAxis(godotId, godotAxis, value)) return false;
            if (godotAxis == 4) state.left = value; else state.right = value;
            if (new java.io.File(getFilesDir(), "fspeed_native_input_audit.enabled").isFile())
                android.util.Log.d("FSpeedPadRoute", "canonicalAxisDevice=" + godotId + " axis=" + godotAxis
                    + " actualNativeAxis=" + range.getAxis() + " raw=" + raw + " min=" + range.getMin()
                    + " max=" + range.getMax() + " normalized=" + value);
        }
        // Android commonly duplicates LTRIGGER as BRAKE and RTRIGGER as GAS.
        // Consume only the explicitly reported matching aliases, not Z/RZ
        // (which might be the right stick) or any other axes.
        if (checkedTriggerRange(device, primary) != null) cache.put(primary, event.getAxisValue(primary));
        if (other != null) cache.put(alias, event.getAxisValue(alias));
        return true;
    }

    @Override public boolean dispatchGenericMotionEvent(android.view.MotionEvent event) {
        final android.view.InputDevice device = event.getDevice();
        final FSpeedPadPlugin bridge = padPlugin;
        if (device == null || bridge == null || !bridge.ready
            || event.getActionMasked() != android.view.MotionEvent.ACTION_MOVE
            || !event.isFromSource(android.view.InputDevice.SOURCE_JOYSTICK)
            || !(device.supportsSource(android.view.InputDevice.SOURCE_GAMEPAD)
              || device.supportsSource(android.view.InputDevice.SOURCE_JOYSTICK))) {
            return super.dispatchGenericMotionEvent(event);
        }
        final org.godotengine.godot.Godot godot = getGodot();
        if (godot == null || godot.getRenderView() == null || godot.getRenderView().getInputHandler() == null)
            return super.dispatchGenericMotionEvent(event);
        final org.godotengine.godot.input.GodotInputHandler input = godot.getRenderView().getInputHandler();
        input.onInputDeviceAdded(event.getDeviceId());
        final int godotId = registeredGodotId(input, event.getDeviceId());
        final android.util.SparseArray<Float> cache = axisCache(input, event.getDeviceId());
        if (godotId < 0 || cache == null) return super.dispatchGenericMotionEvent(event);
        TriggerState state = triggerStates.get(event.getDeviceId());
        if (state == null || !state.descriptor.equals(device.getDescriptor())) {
            state = new TriggerState(device.getDescriptor());
            triggerStates.put(event.getDeviceId(), state);
        }
        boolean left = canonicalTrigger(event, device, cache, bridge, state, godotId,
            android.view.MotionEvent.AXIS_LTRIGGER, android.view.MotionEvent.AXIS_BRAKE, 4);
        boolean right = canonicalTrigger(event, device, cache, bridge, state, godotId,
            android.view.MotionEvent.AXIS_RTRIGGER, android.view.MotionEvent.AXIS_GAS, 5);
        if (!left && !right) return super.dispatchGenericMotionEvent(event);
        return input.onGenericMotionEvent(event);
    }

    public static final class FSpeedPadPlugin extends org.godotengine.godot.plugin.GodotPlugin {
        private volatile boolean ready;
        private static final org.godotengine.godot.plugin.SignalInfo PAD =
            new org.godotengine.godot.plugin.SignalInfo("nativePadControl",
                Integer.class, Integer.class, Boolean.class);
        private static final org.godotengine.godot.plugin.SignalInfo AXIS =
            new org.godotengine.godot.plugin.SignalInfo("nativePadAxis",
                Integer.class, Integer.class, Float.class);
        public FSpeedPadPlugin(org.godotengine.godot.Godot engine) { super(engine); }
        @Override public String getPluginName() { return "FSpeedPadBridge"; }
        @Override public java.util.Set<org.godotengine.godot.plugin.SignalInfo> getPluginSignals() {
            java.util.Set<org.godotengine.godot.plugin.SignalInfo> signals = new java.util.HashSet<>();
            signals.add(PAD);
            signals.add(AXIS);
            return signals;
        }
        @org.godotengine.godot.plugin.UsedByGodot public void enableNativePadBridge() { ready = true; }
        @Override public void onMainDestroy() { ready = false; }
        boolean emitCanonicalAxis(int device, int axis, float value) {
            if (!ready) return false;
            emitSignal("nativePadAxis", device, axis, value);
            return true;
        }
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
        // Bypass remapping only for the eight driving and directional key controls. Actual analog/hat MotionEvents
        // and all other buttons continue unchanged through the stock engine path.
        final int standard = standardizedDrivingOrDirectional(code);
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
source = source.replace("super.onCreate(savedInstanceState);",
    "super.onCreate(savedInstanceState);\n"
    "        triggerInputManager = (android.hardware.input.InputManager)getSystemService(android.content.Context.INPUT_SERVICE);\n"
    "        if (triggerInputManager != null) triggerInputManager.registerInputDeviceListener(triggerDeviceListener, new android.os.Handler(android.os.Looper.getMainLooper()));")
app.write_text(source.replace(marker, marker + "\n" + body))
print("F-SPEED stock Godot 4.3 native gamepad bridge installed:", app.relative_to(project))
