#!/usr/bin/env bash
set -euo pipefail

AUTH_DIR="/etc/httpd/auth"
HTPASSWD_FILE="${AUTH_DIR}/webdav.htpasswd"
GROUP_FILE="${AUTH_DIR}/groups"
TEMPLATE_FILE="/etc/httpd/templates/webdav.conf.template"
TARGET_FILE="/etc/httpd/conf.d/webdav.conf"
LDAP_FILE="/etc/httpd/conf.d/webdav-ldap.conf"

mkdir -p "${AUTH_DIR}" /var/lib/dav /var/www/dav /run/httpd
chown -R apache:apache /var/lib/dav /var/www/dav

: > "${GROUP_FILE}"
rm -f "${HTPASSWD_FILE}"

readonly_users=()
readwrite_users=()
first_user=true

add_users() {
    local list="$1"
    local role="$2"

    [[ -z "${list}" ]] && return 0

    IFS=',' read -r -a entries <<< "${list}"
    for entry in "${entries[@]}"; do
        [[ -z "${entry}" ]] && continue

        local username="${entry%%:*}"
        local password="${entry#*:}"

        if [[ -z "${username}" || "${password}" == "${username}" ]]; then
            echo "Skipping malformed user entry: ${entry}" >&2
            continue
        fi

        if [[ "${first_user}" == true ]]; then
            htpasswd -bc "${HTPASSWD_FILE}" "${username}" "${password}"
            first_user=false
        else
            htpasswd -b "${HTPASSWD_FILE}" "${username}" "${password}"
        fi

        if [[ "${role}" == "readonly" ]]; then
            readonly_users+=("${username}")
        else
            readwrite_users+=("${username}")
        fi
    done
}

add_users "${READ_ONLY_USERS:-}" "readonly"
add_users "${READ_WRITE_USERS:-}" "readwrite"

if (( ${#readonly_users[@]} > 0 )); then
    echo "readonly: ${readonly_users[*]}" >> "${GROUP_FILE}"
fi

if (( ${#readwrite_users[@]} > 0 )); then
    echo "readwrite: ${readwrite_users[*]}" >> "${GROUP_FILE}"
fi

read_require="Require valid-user"
if (( ${#readonly_users[@]} > 0 )) && (( ${#readwrite_users[@]} > 0 )); then
    read_require="Require group readonly readwrite"
elif (( ${#readonly_users[@]} > 0 )); then
    read_require="Require group readonly"
elif (( ${#readwrite_users[@]} > 0 )); then
    read_require="Require group readwrite"
fi

write_require="Require all denied"
if (( ${#readwrite_users[@]} > 0 )); then
    write_require="Require group readwrite"
fi

ldap_block=""
if [[ "${LDAP_ENABLED:-false}" == "true" ]] && [[ -n "${LDAP_SERVER:-}" ]] && [[ -n "${LDAP_BASE_DN:-}" ]]; then
    ldap_url="ldap://${LDAP_SERVER}/${LDAP_BASE_DN}?uid?sub?(objectClass=*)"
    {
        echo '<Directory "/var/www/dav">'
        echo '    AuthBasicProvider file ldap'
        echo "    AuthLDAPURL \"${ldap_url}\""

        if [[ -n "${LDAP_BIND_DN:-}" ]]; then
            echo "    AuthLDAPBindDN \"${LDAP_BIND_DN}\""
        fi

        if [[ -n "${LDAP_BIND_PASSWORD:-}" ]]; then
            echo "    AuthLDAPBindPassword \"${LDAP_BIND_PASSWORD}\""
        fi

        echo '</Directory>'
    } > "${LDAP_FILE}"
else
    : > "${LDAP_FILE}"
fi

escape_sed() {
    printf '%s' "$1" | sed -e 's/[\\/&|]/\\&/g'
}

read_esc=$(escape_sed "${read_require}")
write_esc=$(escape_sed "${write_require}")

sed \
    -e "s|__READ_REQUIRE__|${read_esc}|g" \
    -e "s|__WRITE_REQUIRE__|${write_esc}|g" \
    "${TEMPLATE_FILE}" > "${TARGET_FILE}"

exec /usr/sbin/httpd -D FOREGROUND
