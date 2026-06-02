# apache-webdav

Container and Helm chart for Apache WebDAV on RHEL UBI9.

## Container image

- Base image: `registry.access.redhat.com/ubi9/ubi`
- Installs Apache `httpd`, `httpd-tools`, and `mod_ldap`
- Exposes `8080`

Build:

```bash
docker build -t apache-webdav .
```

Run:

```bash
docker run --rm -p 8080:8080 apache-webdav
```

## Helm chart

Chart path: `charts/apache-webdav`

The chart:

- Mounts `webdav.conf` from a ConfigMap
- Supports LDAP auth with configurable server and base DN
- Supports multiple RO and RW LDAP groups and users in DN format
- Mounts existing PVCs for WebDAV storage, with claim names and mount paths configurable via values
- Optionally creates `ServiceAccount`
- Optionally creates `cis.f5.com/v1` `VirtualServer` and `TLSProfile`
- Optionally creates `CiliumNetworkPolicy`

See chart details in `charts/apache-webdav/README.md`.
