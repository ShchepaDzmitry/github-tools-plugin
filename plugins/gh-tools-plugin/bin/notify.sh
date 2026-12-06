#!/usr/bin/env bash
# Desktop notification hook for Claude Code.
# Registered in hooks/hooks.json for:
#   Stop          -> Claude finished responding / the task is done
#   Notification  -> Claude needs you: permission request, question, idle prompt
# Reads the hook payload (JSON) from stdin. Never blocks Claude: always exits 0.
# Works on Windows (Git Bash -> PowerShell toast), macOS (osascript), Linux (notify-send).

set -u

payload=$(cat 2>/dev/null || true)

# Extract a top-level string field from the JSON payload without jq.
json_field() {
  printf '%s' "$payload" \
    | tr -d '\n' \
    | sed -n "s/.*\"$1\"[[:space:]]*:[[:space:]]*\"\(\([^\"\\\\]\|\\\\.\)*\)\".*/\1/p" \
    | sed 's/\\n/ /g; s/\\"/"/g; s/\\\\/\\/g'
}

event=$(json_field hook_event_name)
cwd=$(json_field cwd)
project=$(basename "${cwd:-$PWD}" 2>/dev/null)
title="Claude Code${project:+ - $project}"

case "$event" in
  Stop)
    message="Claude has finished the task."
    ;;
  Notification)
    message=$(json_field message)
    case "$(json_field notification_type)" in
      permission_prompt)  message=${message:-"Claude needs your permission."} ;;
      idle_prompt)        message=${message:-"Claude is waiting for your input."} ;;
      elicitation_dialog) message=${message:-"Claude has a question for you."} ;;
      *)                  message=${message:-"Claude needs your attention."} ;;
    esac
    ;;
  *)
    message="Claude needs your attention."
    ;;
esac

notify_windows() {
  NOTIFY_TITLE="$title" NOTIFY_MESSAGE="$message" powershell.exe -NoProfile -NonInteractive -ExecutionPolicy Bypass -Command '
    $ErrorActionPreference = "Stop"
    $t = [Security.SecurityElement]::Escape($env:NOTIFY_TITLE)
    $m = [Security.SecurityElement]::Escape($env:NOTIFY_MESSAGE)
    try {
      [Windows.UI.Notifications.ToastNotificationManager, Windows.UI.Notifications, ContentType = WindowsRuntime] | Out-Null
      [Windows.Data.Xml.Dom.XmlDocument, Windows.Data.Xml.Dom.XmlDocument, ContentType = WindowsRuntime] | Out-Null
      $xml = New-Object Windows.Data.Xml.Dom.XmlDocument
      $xml.LoadXml("<toast><visual><binding template=`"ToastGeneric`"><text>$t</text><text>$m</text></binding></visual><audio src=`"ms-winsoundevent:Notification.Default`"/></toast>")
      $appId = "{1AC14E77-02E7-4E5D-B744-2EB1AE5198B7}\WindowsPowerShell\v1.0\powershell.exe"
      [Windows.UI.Notifications.ToastNotificationManager]::CreateToastNotifier($appId).Show([Windows.UI.Notifications.ToastNotification]::new($xml))
    } catch {
      Add-Type -AssemblyName System.Windows.Forms
      $n = New-Object System.Windows.Forms.NotifyIcon
      $n.Icon = [System.Drawing.SystemIcons]::Information
      $n.Visible = $true
      $n.ShowBalloonTip(5000, $env:NOTIFY_TITLE, $env:NOTIFY_MESSAGE, "Info")
      Start-Sleep -Seconds 5
      $n.Dispose()
    }
  ' >/dev/null 2>&1
}

notify_macos() {
  osascript - "$title" "$message" >/dev/null 2>&1 <<'EOF'
on run argv
  display notification (item 2 of argv) with title (item 1 of argv) sound name "Glass"
end run
EOF
}

notify_linux() {
  if command -v notify-send >/dev/null 2>&1; then
    notify-send "$title" "$message" >/dev/null 2>&1
  else
    printf '\a' >/dev/tty 2>/dev/null
  fi
}

case "$(uname -s 2>/dev/null)" in
  MINGW*|MSYS*|CYGWIN*) notify_windows ;;
  Darwin)               notify_macos ;;
  Linux)
    if grep -qi microsoft /proc/version 2>/dev/null && command -v powershell.exe >/dev/null 2>&1; then
      notify_windows   # WSL
    else
      notify_linux
    fi
    ;;
esac

exit 0
