#!/bin/bash

get_ticktick_count() {
  lsappinfo -all info -only StatusLabel "TickTick" | awk -F'"' '/StatusLabel/ { gsub(",", "", $6); print $6 }'
}

get_dock_badge() {
	/usr/bin/lsappinfo -all info -only StatusLabel "$1" | sed -nE 's/.*"StatusLabel"=\{ "label"="([^"]*)".*/\1/p'
}

# Spark caps its Dock badge at 99+, so count from its local database instead:
# unread inbox conversations in the accounts its badge counts (Settings → Badge).
get_spark_unread() {
  local dir="$HOME/Library/Application Support/Spark Desktop/core-data"
  [[ -r "$dir/messages.sqlite" ]] || return
  /usr/bin/sqlite3 -readonly "file:$dir/messages.sqlite?mode=ro" "
    attach 'file:$dir/settings.sqlite?mode=ro' as s;
    select count(distinct m.conversationPk) from messages m join accounts a on a.pk = m.accountPk
    where m.inInbox = 1 and m.unseen = 1
      and coalesce(json_extract(a.additionalInfo, '\$.accountAddress'), '') not in (
        select value from s.settings, json_each(s.settings.itemValue)
        where itemKey = 'applicationBadgeDisabledMailAccountIdentifiers');" 2>/dev/null
}

notification_counter_update() {
  local beeper_count=$(get_dock_badge com.automattic.beeper.desktop)
  local beeper_count_clean=${beeper_count//,/}
  local ticktick_count=$(get_ticktick_count)
  # Whichever mail client is running and showing a badge (trying a few).
  local mail_count="" app
  # Spark Desktop first, while it's running; then whichever client shows a badge.
  if [[ -n "$(get_dock_badge com.readdle.SparkDesktop)" ]]; then
    mail_count=$(get_spark_unread)
    [[ "$mail_count" == 0 ]] && mail_count=""
  fi
  [[ -z "$mail_count" ]] && for app in com.flectar.mail com.deanoss.comail com.apple.mail; do
    mail_count=$(get_dock_badge "$app")
    [[ -n "$mail_count" ]] && break
  done
  local mail_count_clean=${mail_count//,/}

  local label=""

  [ "$ticktick_count" -gt 0 ] 2>/dev/null && label+="${label:+ } ${ticktick_count}"
  if [[ "$beeper_count_clean" =~ ^[1-9][0-9]*[+]?$ ]]; then
    label+="${label:+ }󰭹 ${beeper_count}"
  fi
  if [[ "$mail_count_clean" =~ ^[1-9][0-9]*$ ]]; then
    mail_count=$(printf '%s\n' "$mail_count_clean" | /usr/bin/sed -E \
      -e ':group' -e 's/^([0-9]+)([0-9]{3})(,|$)/\1,\2\3/' -e 't group')
    label+="${label:+ } ${mail_count}"
  fi

  [[ -z $label ]] && label=" •"

  sketchybar --set notification_counter label="${label}"
}

# Initial update
notification_counter_update
