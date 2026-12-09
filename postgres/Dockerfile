# Postgres for Zulip: the official image plus the English hunspell dictionary and Zulip's
# stop words, which Zulip's first migration uses for full-text search stemming (the same
# files zulip/zulip-postgresql adds, on a supported Postgres instead of its 14).
FROM postgres:17.12-alpine

RUN apk add --no-cache hunspell-en \
 && ln -sf /usr/share/hunspell/en_US.dic /usr/local/share/postgresql/tsearch_data/en_us.dict \
 && ln -sf /usr/share/hunspell/en_US.aff /usr/local/share/postgresql/tsearch_data/en_us.affix

# From zulip/zulip puppet/zulip/files/postgresql/zulip_english.stop (Apache-2.0).
COPY zulip_english.stop /usr/local/share/postgresql/tsearch_data/zulip_english.stop
