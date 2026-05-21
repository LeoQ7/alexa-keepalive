# Alexa Keepalive for macOS

Some Echo/Alexa devices announce "playing from ..." when a Mac sends audio after the Bluetooth connection has been idle for about 10 minutes. This project keeps that macOS Bluetooth audio path warm by briefly playing a very quiet 20Hz tone every 9 minutes, so normal audio can resume without the announcement.

This repo installs a user LaunchAgent that runs every 9 minutes and plays a 1 second, very quiet 20Hz WAV through the current default output device.

## Install

First make sure the Alexa/Echo is selected as the Mac's output device in Control Center or System Settings.

```sh
chmod +x install.sh uninstall.sh alexa-keepalive.sh
./install.sh
```

The first run can still trigger the Alexa announcement if the Bluetooth audio path has already gone idle. After that, the 9 minute keepalive should prevent the 10 minute idle case.

## Uninstall

```sh
./uninstall.sh
```

## Tune

The default interval is 540 seconds. To use a shorter interval, reinstall with:

```sh
ALEXA_KEEPALIVE_INTERVAL=480 ./install.sh
```

The Linux/SoX version of this workaround often looks like this:

```sh
*/9 * * * * XDG_RUNTIME_DIR=/run/user/1000 /usr/bin/play -n synth 1 sin 20
```

The macOS version here does the same kind of thing, but uses `launchd` plus a generated WAV because macOS does not ship SoX's `play` command.

Credit: this workaround is based on a Reddit reply by `u/victoryoiti` in `r/amazonecho`: <https://www.reddit.com/r/amazonecho/comments/egy57z/comment/i8tqzts/>.

The default generated tone is 20Hz with a tiny amplitude. To make it stronger if your Echo still announces after idle:

```sh
ALEXA_KEEPALIVE_AMPLITUDE=0.01 ./install.sh
```

To try pure digital silence instead:

```sh
ALEXA_KEEPALIVE_MODE=silence ./install.sh
```

## Notes

- The keepalive only affects the current default macOS output. If the Mac switches back to built-in speakers, select the Alexa/Echo again.
- LaunchAgents run while you are logged in. They do not run while the Mac is asleep.
- Logs are written to `~/Library/Logs/alexa-keepalive/`.
- Installed files live under `~/Library/Application Support/alexa-keepalive/` and `~/Library/LaunchAgents/local.alexa-keepalive.plist`.
