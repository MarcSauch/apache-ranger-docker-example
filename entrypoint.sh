#!/bin/bash
set -e

# Accept service via env var or first positional arg.
SERVICE="${RANGER_SERVICE:-$1}"

resolve_script() {
    local pattern="$1"
    local script
    script=$(compgen -G "$pattern" | head -n 1 || true)
    if [ -z "$script" ] || [ ! -x "$script" ]; then
        echo "Missing executable script for pattern: $pattern" >&2
        exit 1
    fi
    echo "$script"
}

seed_conf_from_dist() {
    local base_dir="$1"
    local conf_dir="$base_dir/conf"
    local conf_dist_dir="$base_dir/conf.dist"

    if [ ! -d "$conf_dir" ] && [ -d "$conf_dist_dir" ]; then
        mkdir -p "$conf_dir"
        cp -a "$conf_dist_dir/." "$conf_dir/"
    fi
}

apply_demo_config_dir() {
    local source_dir="$1"
    local target_dir="$2"

    if [ -d "$source_dir" ]; then
        mkdir -p "$target_dir"
        cp -a "$source_dir/." "$target_dir/"
    fi
}

set_xml_property_value() {
    local xml_file="$1"
    local property_name="$2"
    local property_value="$3"

    if [ -f "$xml_file" ]; then
        sed -i "/<name>${property_name}<\\/name>/{n;s#<value>.*</value>#<value>${property_value}</value>#;}" "$xml_file"
    fi
}

configure_admin_db_for_demo() {
    local admin_conf_dir="$1"
    local admin_site_file="$admin_conf_dir/ranger-admin-site.xml"
    local db_host="${RANGER_DB_HOST:-ranger-db}"
    local db_port="${RANGER_DB_PORT:-3306}"
    local db_name="${RANGER_DB_NAME:-ranger}"
    local db_user="${RANGER_DB_USER:-ranger}"
    local db_password="${RANGER_DB_PASSWORD:-rangerpass}"
    local db_driver="${RANGER_DB_DRIVER:-net.sf.log4jdbc.DriverSpy}"
    local db_url="${RANGER_DB_URL:-jdbc:log4jdbc:mysql://${db_host}:${db_port}/${db_name}?useSSL=false}"

    set_xml_property_value "$admin_site_file" "ranger.jpa.jdbc.driver" "$db_driver"
    set_xml_property_value "$admin_site_file" "ranger.jpa.jdbc.url" "$db_url"
    set_xml_property_value "$admin_site_file" "ranger.jpa.jdbc.user" "$db_user"
    set_xml_property_value "$admin_site_file" "ranger.jpa.jdbc.password" "$db_password"
}

prepare_admin_layout() {
    local admin_ews_dir
    local admin_conf_dir
    admin_ews_dir=$(dirname "$(resolve_script /opt/ranger/dist/ranger-*-admin/ews/ranger-admin-services.sh)")
    mkdir -p "$admin_ews_dir/logs"
    seed_conf_from_dist "$admin_ews_dir/webapp/WEB-INF/classes"
    admin_conf_dir="$admin_ews_dir/webapp/WEB-INF/classes/conf"
    apply_demo_config_dir /demo-config/admin/conf "$admin_conf_dir"
    configure_admin_db_for_demo "$admin_conf_dir"
}

run_admin_foreground() {
    local admin_script
    local admin_ews_dir
    local admin_log

    admin_script="$(resolve_script /opt/ranger/dist/ranger-*-admin/ews/ranger-admin-services.sh)"
    admin_ews_dir="$(dirname "$admin_script")"
    admin_log="$admin_ews_dir/logs/catalina.out"

    "$admin_script" start

    mkdir -p "$(dirname "$admin_log")"
    touch "$admin_log"

    exec tail -n +1 -F "$admin_log"
}

prepare_usersync_layout() {
    local usersync_script
    local usersync_dir
    local usersync_conf_dir

    usersync_script="$(resolve_script /opt/ranger/dist/ranger-*-usersync/ranger-usersync-services.sh)"
    usersync_dir="$(dirname "$usersync_script")"

    seed_conf_from_dist "$usersync_dir"
    usersync_conf_dir="$usersync_dir/conf"
    apply_demo_config_dir /demo-config/usersync/conf "$usersync_conf_dir"
    mkdir -p "$usersync_dir/logs" /var/run/ranger
}

run_usersync_foreground() {
    local usersync_script
    local usersync_dir
    local usersync_log

    usersync_script="$(resolve_script /opt/ranger/dist/ranger-*-usersync/ranger-usersync-services.sh)"
    usersync_dir="$(dirname "$usersync_script")"
    usersync_log="$usersync_dir/logs/auth.log"

    "$usersync_script" start

    mkdir -p "$(dirname "$usersync_log")"
    touch "$usersync_log"

    exec tail -n +1 -F "$usersync_log"
}

prepare_tagsync_layout() {
    local tagsync_script
    local tagsync_dir
    local tagsync_conf_dir

    tagsync_script="$(resolve_script /opt/ranger/dist/ranger-*-tagsync/ranger-tagsync-services.sh)"
    tagsync_dir="$(dirname "$tagsync_script")"

    seed_conf_from_dist "$tagsync_dir"
    tagsync_conf_dir="$tagsync_dir/conf"
    apply_demo_config_dir /demo-config/tagsync/conf "$tagsync_conf_dir"
    mkdir -p /var/log/ranger/tagsync /var/run/ranger
}

run_tagsync_foreground() {
    local tagsync_script
    local tagsync_log

    tagsync_script="$(resolve_script /opt/ranger/dist/ranger-*-tagsync/ranger-tagsync-services.sh)"
    tagsync_log="/var/log/ranger/tagsync/tagsync.out"

    "$tagsync_script" start

    mkdir -p "$(dirname "$tagsync_log")"
    touch "$tagsync_log"

    exec tail -n +1 -F "$tagsync_log"
}

prepare_kms_layout() {
    local kms_script
    local kms_dir
    local kms_ews_dir
    local kms_conf_dir

    kms_script="$(resolve_script /opt/ranger/dist/ranger-*-kms/ranger-kms)"
    kms_dir="$(dirname "$kms_script")"
    kms_ews_dir="$kms_dir/ews"

    seed_conf_from_dist "$kms_ews_dir/webapp/WEB-INF/classes"
    kms_conf_dir="$kms_ews_dir/webapp/WEB-INF/classes/conf"
    apply_demo_config_dir /demo-config/kms/conf "$kms_conf_dir"
    mkdir -p "$kms_ews_dir/logs" /var/run/ranger_kms
}

run_kms_foreground() {
    local kms_script
    local kms_ews_dir
    local kms_log

    kms_script="$(resolve_script /opt/ranger/dist/ranger-*-kms/ranger-kms)"
    kms_ews_dir="$(dirname "$kms_script")/ews"
    kms_log="$kms_ews_dir/logs/catalina.out"

    "$kms_script" start

    mkdir -p "$(dirname "$kms_log")"
    touch "$kms_log"

    exec tail -n +1 -F "$kms_log"
}

case "$SERVICE" in

admin)

    prepare_admin_layout
    run_admin_foreground
    ;;

usersync)

    prepare_usersync_layout
    run_usersync_foreground
    ;;

tagsync)

    prepare_tagsync_layout
    run_tagsync_foreground
    ;;

kms)

    prepare_kms_layout
    run_kms_foreground
    ;;

*)

    echo "Unknown service: ${SERVICE:-<empty>}"
    echo "Usage: set RANGER_SERVICE or pass one of: admin, usersync, tagsync, kms"

    exit 1

esac