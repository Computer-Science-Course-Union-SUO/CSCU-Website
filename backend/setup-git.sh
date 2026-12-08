#!/bin/bash
# This script sets up the local git filter to prevent leaking secrets.
# The clean filter replaces any hard-coded password/secret value in
# application.properties with PLACEHOLDER when you stage it. Values that are
# environment references (e.g. ${POSTGRES_PASSWORD}) are kept, because the
# real secrets live in .env (see .env.example), never in the properties file.
# Re-run this script if you set up the filter before this change.
git config filter.placeholder-filter.clean "sed -E 's/^([^=#]*(password|secret)[^=]*)=([^$].*)?$/\1=PLACEHOLDER/I'"
git config filter.placeholder-filter.smudge "cat"
echo "Git filters configured successfully!"
