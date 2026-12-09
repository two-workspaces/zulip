"""Railway: Zulip's email backend while no SMTP server is set (SETTING_EMAIL_HOST empty).

Instead of dropping emails (Zulip's default without SMTP), write each one to the log at
WARNING level. Zulip's errors.log takes WARNING and up, and the image's entrypoint tails it
into the deploy log, so sign-up confirmations, invitations and password resets can be read
from Railway's logs and their links passed on by hand.
"""

import logging
from collections.abc import Sequence

from django.core.mail.backends.base import BaseEmailBackend
from django.core.mail.message import EmailMessage

logger = logging.getLogger("railway.email")


class LogEmailBackend(BaseEmailBackend):
    def send_messages(self, email_messages: Sequence[EmailMessage]) -> int:
        for message in email_messages:
            logger.warning(
                "Email not sent (no SMTP server set up), to %s, subject %r:\n%s",
                ", ".join(message.to),
                message.subject,
                message.body,
            )
        return len(email_messages)
