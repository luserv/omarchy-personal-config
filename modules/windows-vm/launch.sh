#!/bin/bash
if ! ss -tlnp | grep -q :5930; then
    ~/.config/windows/start-qemu.sh > /tmp/windows-vm.log 2>&1 &
    until ss -tlnp | grep -q :5930; do
        sleep 0.5
    done
fi
remote-viewer spice://localhost:5930
