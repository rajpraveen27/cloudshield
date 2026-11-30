# =============================================================================
# CloudShield — Hardened Sample Nginx Container Image
# Used for Trivy container image vulnerability & misconfiguration scanning
# =============================================================================
FROM nginx:1.27-alpine

# Create non-root user and set ownership on nginx runtime directories
RUN addgroup -S cloudshield && adduser -S cloudshield -G cloudshield && \
    mkdir -p /var/cache/nginx /var/run/nginx /var/log/nginx && \
    chown -R cloudshield:cloudshield /var/cache/nginx /var/run/nginx /var/log/nginx /etc/nginx/conf.d && \
    touch /var/run/nginx.pid && chown cloudshield:cloudshield /var/run/nginx.pid

# Copy simple healthcheck/landing page
COPY --chown=cloudshield:cloudshield ansible/roles/nginx/templates/index.html.j2 /usr/share/nginx/html/index.html

# Use unprivileged port 8080 when running as non-root
RUN sed -i 's/listen       80;/listen       8080;/g' /etc/nginx/conf.d/default.conf && \
    sed -i 's|/var/run/nginx.pid|/var/run/nginx/nginx.pid|g' /etc/nginx/nginx.conf

USER cloudshield
EXPOSE 8080

HEALTHCHECK --interval=30s --timeout=3s --start-period=5s --retries=3 \
  CMD wget -qO- http://localhost:8080/ >/dev/null 2>&1 || exit 1
