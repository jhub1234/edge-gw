#!/bin/bash
exec python3 -m http.server "${WEB_PORT:-8001}" --directory /web
