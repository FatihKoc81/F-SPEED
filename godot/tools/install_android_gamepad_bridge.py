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
