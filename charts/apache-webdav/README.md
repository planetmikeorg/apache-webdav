# apache-webdav Helm Chart

This chart deploys Apache WebDAV and mounts an Apache WebDAV configuration from a ConfigMap.

## Key capabilities

- WebDAV config is provided by ConfigMap (`webdav.conf`)
- LDAP server and base DN are configurable
- Read-only and read-write access support multiple LDAP groups and user DNs
- Uses existing PVCs for storage mounts
- Optional `ServiceAccount` template
- Optional `cis.f5.com/v1` `VirtualServer` and `TLSProfile` templates
- Optional `CiliumNetworkPolicy` template

## Values

### LDAP settings

- `ldap.enabled`: enable LDAP-based auth config (default `true`)
- `ldap.server`: LDAP host (for example `ldap.example.com`)
- `ldap.baseDN`: LDAP base DN (for example `dc=example,dc=com`)
- `ldap.userAttribute`: LDAP login attribute (default `uid`)
- `ldap.bindDN`: optional bind DN
- `ldap.bindPassword`: optional bind password

### Access control (DN format)

- `access.readOnlyGroupsDN`: list of group DNs with read-only access
- `access.readWriteGroupsDN`: list of group DNs with read-write access
- `access.readOnlyUsersDN`: list of user DNs with read-only access
- `access.readWriteUsersDN`: list of user DNs with read-write access

Read methods are: `GET`, `HEAD`, `OPTIONS`, `PROPFIND`.

Write methods are all non-read methods handled by `LimitExcept`.

### Storage mounts

Use `storage.mounts` to define existing PVCs and mount paths. Defaults include claims named `priomary` and `eom`.

Example:

```yaml
storage:
  mounts:
    - name: primary
      existingClaim: priomary
      mountPath: /var/www/dav/primary
    - name: eom
      existingClaim: eom
      mountPath: /var/www/dav/eom
```

## Example values

```yaml
ldap:
  enabled: true
  server: ldap.internal.example.com
  baseDN: dc=internal,dc=example,dc=com
  userAttribute: uid
  bindDN: cn=svc-webdav,ou=service,dc=internal,dc=example,dc=com
  bindPassword: change-me

access:
  readOnlyGroupsDN:
    - cn=webdav-ro,ou=groups,dc=internal,dc=example,dc=com
  readWriteGroupsDN:
    - cn=webdav-rw,ou=groups,dc=internal,dc=example,dc=com
    - cn=ops-rw,ou=groups,dc=internal,dc=example,dc=com
  readOnlyUsersDN:
    - uid=auditor1,ou=users,dc=internal,dc=example,dc=com
  readWriteUsersDN:
    - uid=editor1,ou=users,dc=internal,dc=example,dc=com

storage:
  mounts:
    - name: primary
      existingClaim: priomary
      mountPath: /var/www/dav/primary
    - name: eom
      existingClaim: eom
      mountPath: /var/www/dav/eom
```

## Install

```bash
helm install webdav ./charts/apache-webdav -f my-values.yaml
```

## Optional F5 CIS resources

Set `f5.virtualServer.enabled=true` to create a `VirtualServer`.

Set `f5.tlsProfile.enabled=true` to create a `TLSProfile` and attach it to the `VirtualServer`.

## Optional Cilium policy

Set `ciliumNetworkPolicy.enabled=true` to create a `CiliumNetworkPolicy` allowing ingress on the service port.

## Upgrade

```bash
helm upgrade webdav ./charts/apache-webdav -f my-values.yaml
```
