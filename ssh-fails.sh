#!/bin/sh
# Count failed SSH password logins per IP

# Pick whatever log source this system has
get_logs() {
    if [ -r /var/log/auth.log ]; then
        cat /var/log/auth.log
    elif command -v logread >/dev/null 2>&1; then
        logread
    elif command -v journalctl >/dev/null 2>&1; then
        journalctl -q --no-pager
    else
        echo "No readable log source found" >&2
    fi
}

get_logs | awk '
    # OpenSSH and Dropbear use different messages
    /sshd.*Failed password|dropbear.*Bad password attempt/ {
        # The last "from" wins, so a fake username cannot spoof the IP
        for (i = 1; i < NF; i++)
            if ($i == "from") ip = $(i + 1)
        # Dropbear appends the port as ip:port
        if (/dropbear/) sub(/:[0-9]+$/, "", ip)
        count[ip]++
    }
    END { for (ip in count) print count[ip], ip }
' | sort -rn | head -n 10