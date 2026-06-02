FROM registry.access.redhat.com/ubi9/ubi

ARG DAV_USER=webdav
ARG DAV_PASSWORD=webdavpass
ENV READ_ONLY_USERS=""
ENV READ_WRITE_USERS="${DAV_USER}:${DAV_PASSWORD}"

COPY conf/webdav.conf.template /etc/httpd/templates/webdav.conf.template
COPY scripts/entrypoint.sh /usr/local/bin/entrypoint.sh

RUN dnf -y update \
    && dnf -y install httpd httpd-tools mod_ldap \
    && dnf clean all \
    && rm -rf /var/cache/dnf \
    && mkdir -p /var/www/dav /var/lib/dav /run/httpd /etc/httpd/templates /etc/httpd/auth \
    && chown -R apache:apache /var/www/dav /var/lib/dav \
    && sed -ri 's/^Listen 80$/Listen 8080/' /etc/httpd/conf/httpd.conf \
    && chmod 755 /usr/local/bin/entrypoint.sh

EXPOSE 8080

ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]
