#!/bin/bash
# Used by .github/workflows/voice_phone.yml: the app from its folder $1 on a phone, and the
# game on this computer, talk to each other (see online_voice.gd). The microphone of
# a phone that isn't real is silent, so only this side has something to say.
app=com.backyardpetrumble.game
adb install -g "$1/app.apk"
adb logcat -c
adb shell am start -n $app/com.godot.game.GodotAppLauncher
sleep 6
for _ in $(seq 1 15); do paplay -d mouth "$1/words.wav"; done &
PULSE_SINK=ears PULSE_SOURCE=mouth.monitor timeout 90 godot --headless --audio-driver PulseAudio \
	res://tests/online_voice.tscn -- server=ws://127.0.0.1:8787 room=12345 quiet_friend > computer.log 2>&1
sleep 5
echo "== Computer"; tail -30 computer.log
echo "== Phone"; adb logcat -d -v time -s godot AndroidRuntime | cut -c1-260 | tail -60
echo "== Phone, voice"; adb logcat -d -v time | grep -iE "livekit|webrtc|DEBUG  *:" | grep -viE "codec|options|parameters|video|RecvStream|SendBitrate|RTCP mode|webrtc_sdp" | cut -c1-260 | tail -40
echo "== Voice server"; grep -E "WARN|ERROR" "$1/livekit.log" | cut -c1-300 | tail -10
tail -1 computer.log | grep -q " 0 failed" && adb logcat -d -s godot | grep -q "checks, 0 failed"
