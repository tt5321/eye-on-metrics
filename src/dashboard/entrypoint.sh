#!/bin/sh

# generate config.js, read environment variable `AGGREGATOR_URL`
cat <<EOF > /usr/share/nginx/html/config.js
window.DASHBOARD_CONFIG = {
  aggregatorUrl: "${AGGREGATOR_URL}"
};
EOF

# start nginx
nginx -g 'daemon off;'