# Deploy and Host Zulip on Railway

[![Deploy on Railway](https://railway.com/button.svg)](https://railway.com/deploy/zulip-server?referralCode=sLjDXb&utm_medium=integration&utm_source=button&utm_campaign=zulip)

[Zulip](https://github.com/zulip/zulip) is an open-source team chat that organizes every conversation into channels and topics, so a team can follow many discussions at once and catch up on what it missed without scrolling one long stream: a Slack alternative with search, threads that stay readable, video-call links, bots and integrations, and apps for desktop and mobile. This template runs the official Zulip server image, pinned to a release, with Postgres, RabbitMQ, Redis and Memcached, and creates your organization and its owner on the first boot.

## About Hosting Zulip

- **Yours from the first second.** The organization and its owner are created from `ZULIP_ADMIN_EMAIL` and the generated `ZULIP_ADMIN_PASSWORD` before the public port opens. Nobody else can create an organization (Zulip's realm creation stays closed) and new members need an invitation from you.
- **The stack upstream runs.** Zulip (Django, Tornado for real-time events, nginx and the queue workers, in the official image), Postgres with Zulip's search dictionaries, RabbitMQ for the queues, Redis for rate limits and Memcached for the cache. Uploads and Zulip's own generated keys sit on a volume; messages, users and settings are in Postgres; everything survives redeploys and upgrades.
- **Secrets generated.** The Django secret key and the Postgres, RabbitMQ, Redis and Memcached passwords are generated at deploy.
- **A clear page instead of a crash loop.** If a variable is malformed, a backing service is unreachable, or the Zulip service has too little memory, it shows a page that says what to fix.

## Common Use Cases

- A self-hosted Slack or Microsoft Teams replacement for a company, club or open-source project
- Teams spread across time zones that need to catch up on many conversations asynchronously
- Communities that want public channels readable without an account and full control of their data
- Engineering teams wiring alerts from GitHub, GitLab, Sentry or CI into topics with Zulip's integrations

## Dependencies for Zulip Hosting

- Postgres, RabbitMQ, Redis and Memcached (all included)

### Deployment Dependencies

- [Zulip on GitHub](https://github.com/zulip/zulip)
- [Zulip's Docker image](https://github.com/zulip/docker-zulip)
- [Zulip documentation](https://zulip.readthedocs.io/en/latest/)
- [Template source on GitHub](https://github.com/two-workspaces/zulip)

### Implementation Details

**Sign in.** Wait for the first deploy (the first boot configures Zulip and builds the database, a few minutes), open the Zulip service's domain, and log in with `ZULIP_ADMIN_EMAIL` and `ZULIP_ADMIN_PASSWORD` from its **Variables** tab. Change the password in **Personal settings**: editing the variable later has no effect. Rename the organization and upload its logo in **Organization settings**.

**Invite your team.** Use **Invite users > Invitation link** and share the link. Whoever opens it enters their email address, and Zulip sends a confirmation email before the account is made. Until email is set up (below), nothing is sent: every email Zulip would send, that confirmation included, is written to the Zulip service's **Deploy Logs** instead, so copy the confirmation link from there and pass it on. Who may join, and whether an invitation is required, is in **Organization settings > Organization permissions**.

**Email (optional).** Set `SETTING_EMAIL_HOST`, `SETTING_EMAIL_HOST_USER`, `SECRETS_email_password` and, if needed, `SETTING_EMAIL_PORT` on the Zulip service and redeploy; from then on Zulip sends its emails (confirmations, password resets, notifications) instead of logging them. Railway opens outbound SMTP on the Pro plan only; any SMTP relay works.

**Mobile push notifications.** The Zulip mobile apps connect to your server as is. Notifications to phones go through Zulip's push service (free for small teams): set `SETTING_ZULIP_SERVICE_PUSH_NOTIFICATIONS=True` on the Zulip service, redeploy, then register the server once from a shell on the service (`railway ssh`): `su zulip -c '/home/zulip/deployments/current/manage.py register_server'`, as Zulip's mobile push notification docs describe.

**Custom domain.** Add it to the Zulip service, set `SETTING_EXTERNAL_HOST` to the bare domain (no https://), and redeploy.

**Any Zulip setting.** Every `SETTING_NAME` variable on the Zulip service becomes `NAME` in Zulip's settings.py, and `CONFIG_section__key` sets zulip.conf, the way Zulip's Docker image documents them.

**Memory.** Measured on Railway: the Zulip service uses about 1.25 GB at rest (two Django workers, Tornado, the queue workers as threads in one process, nginx and helpers), Postgres about 0.14 GB, RabbitMQ about 0.1 GB, Redis and Memcached under 0.03 GB each, so the whole stack sits near 1.5 GB. The Zulip service needs at least 1.5 GB and is happier with 2 GB as the team grows, so it doesn't fit Railway's Free or Trial plan limits (0.5 GB and 1 GB per service); below 1.4 GB it shows a page saying so instead of being killed mid-request. Each extra `CONFIG_application_server__uwsgi_processes` worker adds about 0.27 GB. Zulip's incoming email server (for posting to channels by email) is left off to save about 0.25 GB; `ZULIP_EMAIL_GATEWAY=true` starts it, and it then needs a TCP proxy to port 25 and Zulip's email gateway settings.

**Upgrades.** The template pins a Zulip release. Each new release is tested and pushed to the template's repository, and Railway offers it to your deploys as an update; Zulip runs its database migrations on the next boot before it opens the port.

## Why Deploy Zulip on Railway?

Railway is a singular platform to deploy your infrastructure stack. Railway will host your infrastructure so you don't have to deal with configuration, while allowing you to vertically and horizontally scale it.

By deploying Zulip on Railway, you are one step closer to supporting a complete full-stack application with minimal burden. Host your servers, databases, AI agents, and more on Railway.

---

Zulip is a trademark of Kandra Labs, Inc.; this is an independent community template, not an official Zulip product. Zulip is licensed under Apache-2.0; the template's own files are MIT.
