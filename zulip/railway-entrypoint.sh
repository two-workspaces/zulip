#!/bin/bash
# Railway wrapper for the official Zulip image (ghcr.io/zulip/zulip-server).
# - checks the variables and the four backing services before Zulip starts, and shows a page
#   that says what to fix instead of crash-looping (upstream exits after 60 s without a database);
# - creates the organization and its owner on the first boot, from ZULIP_ADMIN_EMAIL and the
#   generated ZULIP_ADMIN_PASSWORD, so nobody else can claim the server (no realm-creation link
#   is ever left open: OPEN_REALM_CREATION stays False and new users need an invitation);
# - then runs upstream's entrypoint unchanged (puppet, settings from SETTING_*, secrets from
#   SECRETS_*, migrations, supervisord with nginx on $PORT).
set -u
SHARE=/usr/local/share/railway
DATA="${DATA_DIR:-/data}"
LISTEN_PORT="${PORT:-80}"

notice() {
  echo "zulip (railway): $1" >&2
  PORT="$LISTEN_PORT" exec python3 "$SHARE/railway-notice.py" "$1"
}

# Memory: at 1 GB Tornado, the event queue workers and the email server are OOM-killed in a loop;
# 1.5 GB runs (1.33 GB anonymous at idle, 2026-12-09). Railway puts the limit in memory.max.
MIN_MB="${ZULIP_MIN_MEMORY_MB:-1400}"
if [ -r /sys/fs/cgroup/memory.max ]; then
  max=$(cat /sys/fs/cgroup/memory.max)
  if [ "$max" != max ] && [ "$max" -lt $((MIN_MB * 1024 * 1024)) ]; then
    notice "This service has $((max / 1024 / 1024)) MB of memory; Zulip needs at least $MIN_MB MB. Raise it in the service's Settings > Resources (Railway's Free plan stops at 512 MB per service; Hobby has room)."
  fi
fi

# Railway sets PORT; Zulip's nginx listens on it (http only: Railway's edge terminates TLS).
export CONFIG_application_server__nginx_listen_port="$LISTEN_PORT"

host="${SETTING_EXTERNAL_HOST:-}"
case "$host" in
  "") notice "SETTING_EXTERNAL_HOST is empty. It should be the public domain without https://, e.g. \${{RAILWAY_PUBLIC_DOMAIN}}: generate a domain under Settings > Networking first." ;;
  *://*|*/*) notice "SETTING_EXTERNAL_HOST must be a bare host name like chat.example.com, without https:// or a path (got \"$host\")." ;;
esac
printf '%s' "${ZULIP_ADMIN_EMAIL:-}" | grep -Eq '^[^@[:space:]]+@[^@[:space:]]+\.[^@[:space:]]+$' \
  || notice "ZULIP_ADMIN_EMAIL must be an email address: it is the owner's login (got \"${ZULIP_ADMIN_EMAIL:-}\")."
pw="${ZULIP_ADMIN_PASSWORD:-}"
[ "${#pw}" -ge 12 ] || notice "ZULIP_ADMIN_PASSWORD must be at least 12 characters (the template generates one)."
sk="${SECRETS_secret_key:-}"; [ "${#sk}" -ge 32 ] || notice "SECRETS_secret_key must be at least 32 random characters (the template generates one). Changing it later signs everyone out."
for v in SECRETS_postgres_password SECRETS_rabbitmq_password SECRETS_redis_password SECRETS_memcached_password \
         SETTING_REMOTE_POSTGRES_HOST SETTING_RABBITMQ_HOST SETTING_REDIS_HOST SETTING_MEMCACHED_LOCATION; do
  [ -n "${!v:-}" ] || notice "$v is empty: it should point at the bundled service (the template wires it with \${{Service.VARIABLE}} references)."
done

# Without SMTP Zulip drops every email, sign-up confirmations included; log them instead.
if [ -z "${SETTING_EMAIL_HOST:-}" ] && [ -z "${SETTING_EMAIL_BACKEND:-}" ]; then
  export SETTING_EMAIL_BACKEND=zproject.railway_email.LogEmailBackend
  echo "zulip (railway): no SETTING_EMAIL_HOST, so emails go to this log instead of being sent"
fi

# The backing services start in parallel with this one; give them a few minutes.
wait_tcp() { # name host port seconds
  local i
  for ((i = 0; i < $4; i += 3)); do
    timeout 3 bash -c "exec 3<>/dev/tcp/$2/$3" 2>/dev/null && return 0
    sleep 3
  done
  notice "Can't reach $1 at $2:$3 after $(($4 / 60)) minutes. Check that the $1 service is running and that the variables pointing at it are right."
}
wait_tcp Postgres "$SETTING_REMOTE_POSTGRES_HOST" "${SETTING_REMOTE_POSTGRES_PORT:-5432}" 300
wait_tcp RabbitMQ "$SETTING_RABBITMQ_HOST" 5672 300
wait_tcp Redis "$SETTING_REDIS_HOST" 6379 300
wait_tcp Memcached "${SETTING_MEMCACHED_LOCATION%:*}" "${SETTING_MEMCACHED_LOCATION##*:}" 300
for ((i = 0; i < 120; i += 3)); do
  PGPASSWORD="$SECRETS_postgres_password" pg_isready -q -h "$SETTING_REMOTE_POSTGRES_HOST" \
    -p "${SETTING_REMOTE_POSTGRES_PORT:-5432}" -U "${CONFIG_postgresql__database_user:-zulip}" \
    -d "${CONFIG_postgresql__database_name:-zulip}" -t 2 && break
  sleep 3
done

# First owner (and the email server switch): upstream runs $DATA/post-setup.d/* after the
# migrations, before supervisord.
mkdir -p "$DATA/post-setup.d"
install -m 755 "$SHARE/railway-post-setup.sh" "$DATA/post-setup.d/10-railway"
rm -f /run/railway-zulip-ready

# Upstream warns about any unknown variable; PORT is ours (already passed to nginx above).
unset PORT
child=
trap '[ -n "$child" ] && kill -TERM "$child" 2>/dev/null; wait "$child"; exit 0' TERM INT
/sbin/entrypoint.sh "${@:-app:run}" &
child=$!
wait "$child"
code=$?
# Exited after setup finished: Zulip itself stopped, so let Railway restart it.
[ -e /run/railway-zulip-ready ] && exit "$code"
notice "Zulip's setup stopped with exit code $code before it started serving. The deploy log above says why (a wrong password or host in a SETTING_ or SECRETS_ variable is the usual cause)."
