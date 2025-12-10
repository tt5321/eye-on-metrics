#!/bin/sh

# Replace the API address placeholder with the value of the environment variable
sed -i "s|%%AGGREGATOR_URL%%|${AGGREGATOR_URL:-http://localhost:8080}|g" /usr/share/nginx/html/index.html

# Start nginx
nginx -g 'daemon off;'