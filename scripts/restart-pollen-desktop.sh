#!/bin/bash
# Clear systemd's start limit so repeated presses never leave Desktop stopped.
systemctl --user reset-failed pollen-desktop.service
exec systemctl --user restart pollen-desktop.service
