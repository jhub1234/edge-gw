#!/bin/bash
# shellcheck disable=SC2086
exec /usr/local/bin/nezha-agent -s "$NZ_SERVER" -p "$NZ_CLIENT_SECRET" $NZ_AGENT_EXTRA
