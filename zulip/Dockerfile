# Thin Railway wrapper around the official Zulip server image (docker-zulip).
FROM ghcr.io/zulip/zulip-server:13.4-0

COPY --chmod=755 railway-entrypoint.sh railway-first-owner.sh /usr/local/share/railway/
COPY railway-notice.py railway_email.py /usr/local/share/railway/
# The log-only email backend, importable as zproject.railway_email (current is a symlink to
# the dated deployment directory, so link into the real one).
RUN ln -s /usr/local/share/railway/railway_email.py "$(readlink -f /home/zulip/deployments/current)/zproject/railway_email.py"

ENTRYPOINT ["/usr/local/share/railway/railway-entrypoint.sh"]
CMD ["app:run"]
