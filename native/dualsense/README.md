# DualSense feedback on Windows

Connect **one DualSense or DualSense Edge by USB** and press a controller button. Enable its Speakers playback device in Windows. In **Settings → Audio Output**, choose the soundbar or headphones for the main game mix. Left and right change the device immediately. Leaving Settings saves the choice. System Default follows Windows and may point to the controller itself.

The game uses standard Godot 4.7.2 and a Windows x64 C++ GDExtension. There is no .NET runtime or external controller service to install. Godot handles input and ordinary rumble on all supported pads. The extension adds Sony HID output and a separate USB audio path.

## How a frame reaches the controller

1. Godot loads [relay_feedback.gdextension](../../addons/dualsense/relay_feedback.gdextension) and calls `relay_feedback_init` in [feedback.cpp](feedback.cpp). It registers `RelayFeedback` as a reference-counted class. [Audio](../../core/audio.gd) creates one instance if available, shared across the title and rooms.
2. Audio tracks the last pad used and recognises the DualSense by name or GUID. Keyboard input clears the active pad. [room_main.gd](../../game/rooms/room_main.gd) reads health, equipment, aim, reload and menu state. The room simulation stays independent of hardware.
3. Audio calls `update_pad(health, mode)`. An atomic value holds the latest request. A changed value wakes the worker. A negative health value releases the triggers, sets dim blue and closes the handles. The destructor signals shutdown and joins the worker.
4. The worker enumerates Windows HID gamepads through SetupAPI. Sony vendor ID is `054c`, with products `0ce6` and `0df2`. It declines ambiguous physical targets. [report.h](report.h) writes 48-byte USB reports or 78-byte Bluetooth reports with a sequence and CRC. Bluetooth hardware behaviour remains unverified.
5. [speaker.h](speaker.h) locates a single WinMM playback endpoint containing DualSense. The native `play_beep` method accepts a short PCM sample, gain and pitch. Acceptance means queued, not proof of audible playback. The latest pending request wins. The worker handles resampling, interrupting the previous sound, writing audio and restoring headset routing. Keep device calls off the game thread. Interrupting playback there previously took up to 8.6 ms in a local stress test.

## Where to tune feedback

| Feature | Implementation |
| --- | --- |
| Lightbar | `compose` in report.h maps 0–100 HP from red through amber to green. |
| Aim | `_gun_feedback` sets mode bit 4 when L2 is bound to aim. The resistance bytes are 15 for handgun and 26 for shotgun. |
| Fire | Mode bits 1 and 2 select handgun and shotgun. R2 breaks at zone 5 or 6. With R2 bound to run, `_trigger_input` requires release below 0.20 while aiming, then a pull to 0.55 or 0.65. This avoids firing when entering aim from a run. The ordinary attack binding still works. |
| Combat | `_rumble` uses Godot vibration for hits, parries, damage and shots. It reserves the motor until the effect ends. |
| Danger | `_heartbeat_interval_ms` and `_heartbeat_tick` schedule a 560 ms double beat every 750 ms at 25 HP down to 600 ms at 1 HP. Low motor pulses at 55 and 305 ms use strengths 0.13 and 0.085 for 55 and 40 ms. Late pulses and pulses overlapping combat rumble are skipped. The red light bar flashes at the same two offsets for 115 and 85 ms, even during combat rumble. Mode bit 8 dims it between flashes. |

## Which sounds go where

- Inventory, map, notes and settings use `Audio.terminal_beep`. The chosen sample falls back to the main mix if the controller path cannot accept it.
- Titles, doors, keypad cursor movement, digits, refusal and unlock use the regular beep pool. Keep new world sounds on this path.
- `Audio.danger_heartbeat` plays [danger_heartbeat.wav](../../assets/sfx/danger_heartbeat.wav) only on the controller. No sound falls back to the main mix. The pulses can still run without speaker audio. Healing above Danger, death, menus, dialogs and room transitions stop scheduling beats.
- Use mono 48 kHz 16-bit PCM WAV files, Godot WAV import compression disabled. The native queue accepts up to two seconds at this rate. Both cues respect SFX and master levels. USB routes the right channel to the built-in speaker during playback, which can briefly interrupt a controller headset.

## Troubleshooting

| Symptom | Check |
| --- | --- |
| Ordinary rumble only | Check that Windows exposes the Sony pad directly. Virtual Xbox input, multiple Sony pads, missing DLLs or an unfocused window can prevent native feedback. |
| Menu sounds stay on the main speakers | Use a USB data cable, enable the controller playback endpoint and check for duplicate DualSense outputs. Test the inventory, not a keypad. |
| All audio goes to the controller | Select another main device in Audio Output. [settings.gd](../../core/settings.gd) falls back to System Default if a saved device is missing. |
| Linker reports LNK1104 on the DLL | Close game instances using the DLL before rebuilding. Restart after a native change. |

## Build and check

From the repository root with Python, Git, VS 2022 C++ Build Tools and the Windows SDK installed, run in PowerShell

    .\native\dualsense\build.cmd
    & ..\Godot\Godot_v4.7.2-stable_win64_console.exe --headless --path . --import
    & ..\Godot\Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tests/dualsense.gd --quit-after 10

The build fetches godot-cpp godot-4.5-stable (e83fd0904c13356ed1d4c3d09f8bb9132bdc6b77) and SCons 4.11.1 into disposable build directories. It runs report assertions before linking. Look for DualSense checks passed without script errors in the last command.

## Hardware checks

- Verify green at full health, amber near half and red at low health. Heal and check the colour recovers.
- Equip the handgun and aim with L2. Release R2 and squeeze to fire once. Keep holding to check it does not repeat. Starting aim while already running must not fire. Square still fires.
- Switch to shotgun and verify a firmer pull and later break. Check trigger release on opening the terminal, switching to fists, alt-tabbing and quitting.
- Check normal hit rumble on another gamepad. Verify R2 runs as before. Repeat on Bluetooth and after reconnecting.

- At 25 HP, verify two gentle pulses per heartbeat. Compare 1 HP, open the terminal, heal and take a hit. Combat impacts should take priority. Test SFX mute and unplug the USB cable to check fallback.
- Verify inventory, map, notes and settings on the speaker. Verify keypad movement and code entry on the main mix.

## Sources

The native implementation uses the output layout described by [godot-dualsense](https://github.com/parrssee/godot-dualsense/tree/fbbba6126cda573ebe80f75da0dc1e5f3c1370e3) and the Bluetooth framing documented in [hid-playstation](https://github.com/torvalds/linux/blob/master/drivers/hid/hid-playstation.c). The DLL links [godot-cpp](https://github.com/godotengine/godot-cpp). MIT notices are included alongside the source.

See [decisions D-526 through D-532](../../docs/DECISIONS.md) and [the Godot integration tests](../../tests/dualsense.gd). The native [report tests](test_reports.cpp) check trigger fields, colours, routing and Bluetooth CRC without a controller.
