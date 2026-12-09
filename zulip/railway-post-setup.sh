#!/bin/bash
# Railway: installed into /data/post-setup.d/ by railway-entrypoint.sh on every boot. Upstream's
# entrypoint runs it as root after puppet and the database migrations, before supervisord.
# 1. Leaves Zulip's incoming-email server (an SMTP listener on port 25 for the email gateway,
#    ~0.24 GB) stopped unless ZULIP_EMAIL_GATEWAY=true: Railway gives it no public port 25.
# 2. On the first boot, creates the organization (on the root domain) and its owner from
#    ZULIP_ORG_NAME, ZULIP_ADMIN_EMAIL and ZULIP_ADMIN_PASSWORD. Later boots leave both alone.
set -u
touch /run/railway-zulip-ready

conf=/etc/supervisor/conf.d/zulip/email-mirror.conf
case "${ZULIP_EMAIL_GATEWAY:-false}" in
  true|True|1|yes) echo "railway: incoming email server on (ZULIP_EMAIL_GATEWAY)" ;;
  *) [ -f "$conf" ] && sed -i 's/^autostart=true/autostart=false/' "$conf" ;;
esac
DATA="${DATA_DIR:-/data}"
MARK="$DATA/.railway-organization-created"
[ -e "$MARK" ] && exit 0

M=/home/zulip/deployments/current/manage.py
cd /home/zulip/deployments/current || exit 1
count=$(su zulip -s /bin/bash -c "$M shell -c 'from zerver.models import Realm; print(\"REALMS\", Realm.objects.exclude(string_id=\"zulipinternal\").count())'" 2>/dev/null | awk '/^REALMS /{print $2}')
if [ "${count:-x}" != 0 ]; then
  # An organization already exists (or the count failed): never create a second one.
  [ -n "${count:-}" ] && touch "$MARK"
  echo "railway: organization count is '${count:-unknown}', not creating one"
  exit 0
fi

pwfile=$(mktemp)
printf '%s' "$ZULIP_ADMIN_PASSWORD" > "$pwfile"
chown zulip "$pwfile"; chmod 600 "$pwfile"
args=$(printf '%q ' "${ZULIP_ORG_NAME:-Zulip}" "$ZULIP_ADMIN_EMAIL" "${ZULIP_ADMIN_NAME:-Owner}" --password-file "$pwfile")
if su zulip -s /bin/bash -c "$M create_realm $args"; then
  touch "$MARK"
  echo "railway: created the organization and its owner $ZULIP_ADMIN_EMAIL"
else
  echo "railway: creating the organization failed; the lines above say why" >&2
fi
rm -f "$pwfile"
