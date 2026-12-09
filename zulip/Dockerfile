# Thin Railway wrapper around the official Zulip server image (docker-zulip).
FROM ghcr.io/zulip/zulip-server:13.4-0

COPY --chmod=755 railway-entrypoint.sh railway-first-owner.sh /usr/local/share/railway/
COPY railway-notice.py /usr/local/share/railway/

ENTRYPOINT ["/usr/local/share/railway/railway-entrypoint.sh"]
CMD ["app:run"]
