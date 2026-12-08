#!/bin/sh
# Renders s3.json.template with the S3_ACCESS_KEY / S3_SECRET_KEY environment
# variables, then hands off to the image's normal entrypoint.
# SeaweedFS reads its S3 identity file literally, so "${S3_ACCESS_KEY}" in the
# JSON would otherwise become the access key itself.
set -eu
: "${S3_ACCESS_KEY:?S3_ACCESS_KEY is not set}"
: "${S3_SECRET_KEY:?S3_SECRET_KEY is not set}"

esc() { printf '%s' "$1" | sed -e 's/[\\/&|]/\\&/g'; }

sed -e "s|\${S3_ACCESS_KEY}|$(esc "$S3_ACCESS_KEY")|g" \
    -e "s|\${S3_SECRET_KEY}|$(esc "$S3_SECRET_KEY")|g" \
    /etc/seaweedfs/s3.json.template > /tmp/s3.json

exec /entrypoint.sh "$@" -config=/tmp/s3.json
