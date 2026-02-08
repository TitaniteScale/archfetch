#!/bin/bash

# archfetch - Check when the last Arch Linux system update was run
# This script checks the pacman log for the last time "yay -Syu" or "sudo pacman -Syu" was executed
# and outputs a color-coded message based on how long ago it was

# ANSI color codes
GREEN="\033[32m"
YELLOW="\033[93m"
ORANGE="\033[38;5;208m"
RED="\033[91m"
RESET="\033[0m"

# Path to pacman log
PACMAN_LOG="/var/log/pacman.log"

# Check if the log file exists
if [ ! -f "$PACMAN_LOG" ]; then
    echo -e "${RED}Pacman log not found${RESET}"
    exit 1
fi

# Find the last full system upgrade in the pacman log
# Look for lines that indicate a sync database upgrade (which happens with -Syu)
LAST_SYNC=$(grep -E "synchronizing package lists|starting full system upgrade" "$PACMAN_LOG" | tail -1)

if [ -z "$LAST_SYNC" ]; then
    echo -e "${RED}No system update found in logs${RESET}"
    exit 1
fi

# Extract the timestamp from the log entry
# Pacman log format: [YYYY-MM-DDTHH:MM:SS-OFFSET]
TIMESTAMP=$(echo "$LAST_SYNC" | grep -oP '\[\K[^\]]+' | head -1)

if [ -z "$TIMESTAMP" ]; then
    echo -e "${RED}Could not parse log timestamp${RESET}"
    exit 1
fi

# Convert timestamp to seconds since epoch
# The timestamp is in ISO 8601 format, which date can parse directly
LAST_UPDATE_EPOCH=$(date -d "$TIMESTAMP" +%s 2>/dev/null)

if [ $? -ne 0 ]; then
    echo -e "${RED}Could not parse date${RESET}"
    exit 1
fi

# Get current time in seconds since epoch
CURRENT_EPOCH=$(date +%s)

# Calculate difference in seconds
DIFF_SECONDS=$((CURRENT_EPOCH - LAST_UPDATE_EPOCH))

# Convert to days
DIFF_DAYS=$((DIFF_SECONDS / 86400))

# Determine color based on how long ago the update was
# < 1 day: Green (fresh)
# 1-3 days: Yellow (getting old)
# 4-7 days: Orange (should update soon)
# > 7 days: Red (needs update!)

if [ $DIFF_DAYS -eq 0 ]; then
    COLOR="$GREEN"
    STATUS="Today"
elif [ $DIFF_DAYS -eq 1 ]; then
    COLOR="$GREEN"
    STATUS="Yesterday"
elif [ $DIFF_DAYS -le 3 ]; then
    COLOR="$YELLOW"
    STATUS="$DIFF_DAYS days ago"
elif [ $DIFF_DAYS -le 7 ]; then
    COLOR="$ORANGE"
    STATUS="$DIFF_DAYS days ago"
else
    COLOR="$RED"
    STATUS="$DIFF_DAYS days ago"
fi

# Output the result
echo -e "${COLOR}Last Update: ${STATUS}${RESET}"
