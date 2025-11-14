FROM --platform=linux/amd64 nginx:alpine

# copy static files
COPY dashboard.html /usr/share/nginx/html/
COPY dashboard.js /usr/share/nginx/html/

# copy entrypoint.sh
COPY entrypoint.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh

# start entrypoint script
ENTRYPOINT ["/entrypoint.sh"]
