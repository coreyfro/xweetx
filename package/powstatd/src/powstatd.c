/*
 * powstatd -- C reference implementation of the WP-16 power-state pilot daemon
 * (Instruction 43 B9 / Instruction 44 N7; the Rust twin is powstatd-rs).
 *
 * Reads /sys/class/power_supply and exports the state on the D-Bus system bus
 * via libdbus. Build-only measurement flavour (v01rust): nothing starts this
 * automatically -- no init script, no rcS entry (an image change would be the
 * architect's call; the pilot ships the package only). Card measurement comes
 * later as a card item, per B9.
 *
 * Interface (identical wire behaviour to powstatd-rs -- that parity IS the
 * pilot's comparison point):
 *   name      org.beetx.Powstat            (exits if already owned)
 *   path      /org/beetx/Powstat
 *   interface org.beetx.Powstat
 *   method    GetState() -> a{sv}          keys omitted when unknown:
 *             Present(b) State(s) Capacity(u) VoltageNow(i) CurrentNow(i)
 *             PowerNow(i) TimeToEmpty(i) TimeToFull(i) Source(s)
 *             State values: charging, discharging, fully-charged,
 *             pending-charge, unknown (sysfs "status", lowercased as-is).
 *             Source: ac (a Mains supply is online), battery, unknown.
 *   org.freedesktop.DBus.Peer.Ping is answered (empty method_return); any
 *   other method on our interface gets UnknownMethod.
 *
 * sysfs units are passed through unchanged: voltage_now uV, current_now uA
 * (negative = discharge on most supplies), power_now uW, time_to_*_now s.
 */
#include <dbus/dbus.h>
#include <ctype.h>
#include <dirent.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>

#define BUS_NAME "org.beetx.Powstat"
#define OBJ_PATH "/org/beetx/Powstat"
#define IFACE    "org.beetx.Powstat"
#define PS_DIR   "/sys/class/power_supply"

typedef struct {
    int any_supply;
    /* first Battery-typed supply wins */
    int have_batt, present, have_capacity, have_state;
    long capacity;
    char state[32];
    int have_v, have_i, have_p, have_tte, have_ttf;
    long voltage, current, power, tte, ttf;
    /* Mains: any supply online => "ac" */
    int mains_online;
} supplies_t;

/* Read a sysfs file, strip whitespace; 0 on success. */
static int read_line(const char *dir, const char *file, char *out, size_t n)
{
    char path[512];
    FILE *f;
    snprintf(path, sizeof(path), "%s/%s", dir, file);
    f = fopen(path, "r");
    if (!f)
        return -1;
    if (!fgets(out, (int)n, f)) {
        fclose(f);
        return -1;
    }
    fclose(f);
    out[strcspn(out, "\r\n")] = '\0';
    return out[0] ? 0 : -1;
}

/* Read a sysfs file as a decimal integer; 0 on success. */
static int read_int(const char *dir, const char *file, long *out)
{
    char buf[64];
    char *end;
    long v;
    if (read_line(dir, file, buf, sizeof(buf)) != 0)
        return -1;
    v = strtol(buf, &end, 10);
    if (end == buf)
        return -1;
    *out = v;
    return 0;
}

static void scan_supplies(supplies_t *si)
{
    DIR *d;
    struct dirent *e;

    memset(si, 0, sizeof(*si));
    strcpy(si->state, "unknown");
    d = opendir(PS_DIR);
    if (!d)
        return;
    while ((e = readdir(d)) != NULL) {
        char dir[512], type[32];
        long v;
        if (e->d_name[0] == '.')
            continue;
        snprintf(dir, sizeof(dir), "%s/%s", PS_DIR, e->d_name);
        if (read_line(dir, "type", type, sizeof(type)) != 0)
            continue;
        si->any_supply = 1;
        if (strcmp(type, "Mains") == 0) {
            if (read_int(dir, "online", &v) == 0 && v != 0)
                si->mains_online = 1;
        } else if (strcmp(type, "Battery") == 0 && !si->have_batt) {
            si->have_batt = 1;
            /* No "present" file => assume present (most supplies lack it). */
            si->present = 1;
            if (read_int(dir, "present", &v) == 0)
                si->present = (v != 0);
            if (read_line(dir, "status", si->state, sizeof(si->state)) == 0)
                si->have_state = 1;
            if (read_int(dir, "capacity", &v) == 0) {
                si->capacity = v;
                si->have_capacity = 1;
            }
            if (read_int(dir, "voltage_now", &v) == 0) { si->voltage = v; si->have_v = 1; }
            if (read_int(dir, "current_now", &v) == 0) { si->current = v; si->have_i = 1; }
            if (read_int(dir, "power_now", &v) == 0)   { si->power = v;   si->have_p = 1; }
            if (read_int(dir, "time_to_empty_now", &v) == 0) { si->tte = v; si->have_tte = 1; }
            if (read_int(dir, "time_to_full_now", &v) == 0)  { si->ttf = v; si->have_ttf = 1; }
        }
    }
    closedir(d);
}

/* --- a{sv} append helpers -------------------------------------------- */

static void append_s(DBusMessageIter *arr, const char *key, const char *val)
{
    DBusMessageIter ent, var;
    dbus_message_iter_open_container(arr, DBUS_TYPE_DICT_ENTRY, NULL, &ent);
    dbus_message_iter_append_basic(&ent, DBUS_TYPE_STRING, &key);
    dbus_message_iter_open_container(&ent, DBUS_TYPE_VARIANT, "s", &var);
    dbus_message_iter_append_basic(&var, DBUS_TYPE_STRING, &val);
    dbus_message_iter_close_container(&ent, &var);
    dbus_message_iter_close_container(arr, &ent);
}

static void append_u(DBusMessageIter *arr, const char *key, dbus_uint32_t val)
{
    DBusMessageIter ent, var;
    dbus_message_iter_open_container(arr, DBUS_TYPE_DICT_ENTRY, NULL, &ent);
    dbus_message_iter_append_basic(&ent, DBUS_TYPE_STRING, &key);
    dbus_message_iter_open_container(&ent, DBUS_TYPE_VARIANT, "u", &var);
    dbus_message_iter_append_basic(&var, DBUS_TYPE_UINT32, &val);
    dbus_message_iter_close_container(&ent, &var);
    dbus_message_iter_close_container(arr, &ent);
}

static void append_i(DBusMessageIter *arr, const char *key, dbus_int32_t val)
{
    DBusMessageIter ent, var;
    dbus_message_iter_open_container(arr, DBUS_TYPE_DICT_ENTRY, NULL, &ent);
    dbus_message_iter_append_basic(&ent, DBUS_TYPE_STRING, &key);
    dbus_message_iter_open_container(&ent, DBUS_TYPE_VARIANT, "i", &var);
    dbus_message_iter_append_basic(&var, DBUS_TYPE_INT32, &val);
    dbus_message_iter_close_container(&ent, &var);
    dbus_message_iter_close_container(arr, &ent);
}

static void append_b(DBusMessageIter *arr, const char *key, dbus_bool_t val)
{
    DBusMessageIter ent, var;
    dbus_message_iter_open_container(arr, DBUS_TYPE_DICT_ENTRY, NULL, &ent);
    dbus_message_iter_append_basic(&ent, DBUS_TYPE_STRING, &key);
    dbus_message_iter_open_container(&ent, DBUS_TYPE_VARIANT, "b", &var);
    dbus_message_iter_append_basic(&var, DBUS_TYPE_BOOLEAN, &val);
    dbus_message_iter_close_container(&ent, &var);
    dbus_message_iter_close_container(arr, &ent);
}

/* --- the object ------------------------------------------------------- */

static DBusHandlerResult msg_handler(DBusConnection *conn, DBusMessage *msg, void *user)
{
    const char *iface, *member;
    DBusMessage *reply;
    DBusMessageIter iter, arr;
    supplies_t si;

    (void)user;
    if (dbus_message_get_type(msg) != DBUS_MESSAGE_TYPE_METHOD_CALL)
        return DBUS_HANDLER_RESULT_NOT_YET_HANDLED;
    iface = dbus_message_get_interface(msg);
    member = dbus_message_get_member(msg);
    if (!iface || !member)
        return DBUS_HANDLER_RESULT_NOT_YET_HANDLED;

    if (strcmp(iface, "org.freedesktop.DBus.Peer") == 0 && strcmp(member, "Ping") == 0) {
        reply = dbus_message_new_method_return(msg);
        if (reply) {
            dbus_connection_send(conn, reply, NULL);
            dbus_connection_flush(conn);
            dbus_message_unref(reply);
        }
        return DBUS_HANDLER_RESULT_HANDLED;
    }
    if (strcmp(iface, IFACE) != 0)
        return DBUS_HANDLER_RESULT_NOT_YET_HANDLED;

    if (strcmp(member, "GetState") != 0) {
        reply = dbus_message_new_error(msg,
                    "org.freedesktop.DBus.Error.UnknownMethod", "no such method");
        if (reply) {
            dbus_connection_send(conn, reply, NULL);
            dbus_connection_flush(conn);
            dbus_message_unref(reply);
        }
        return DBUS_HANDLER_RESULT_HANDLED;
    }

    scan_supplies(&si);
    reply = dbus_message_new_method_return(msg);
    if (!reply)
        return DBUS_HANDLER_RESULT_NEED_MEMORY;
    dbus_message_iter_init_append(reply, &iter);
    dbus_message_iter_open_container(&iter, DBUS_TYPE_ARRAY, "{sv}", &arr);

    if (si.have_batt) {
        append_b(&arr, "Present", si.present ? TRUE : FALSE);
        append_s(&arr, "State", si.state);
        if (si.have_capacity)
            append_u(&arr, "Capacity", (dbus_uint32_t)si.capacity);
        if (si.have_v)
            append_i(&arr, "VoltageNow", (dbus_int32_t)si.voltage);
        if (si.have_i)
            append_i(&arr, "CurrentNow", (dbus_int32_t)si.current);
        if (si.have_p)
            append_i(&arr, "PowerNow", (dbus_int32_t)si.power);
        if (si.have_tte)
            append_i(&arr, "TimeToEmpty", (dbus_int32_t)si.tte);
        if (si.have_ttf)
            append_i(&arr, "TimeToFull", (dbus_int32_t)si.ttf);
    }
    append_s(&arr, "Source",
             si.mains_online ? "ac" : (si.have_batt ? "battery" : "unknown"));

    dbus_message_iter_close_container(&iter, &arr);
    dbus_connection_send(conn, reply, NULL);
    dbus_connection_flush(conn);
    dbus_message_unref(reply);
    return DBUS_HANDLER_RESULT_HANDLED;
}

static const DBusObjectPathVTable vtable = {
    .message_function = msg_handler
};

int main(void)
{
    DBusError err;
    DBusConnection *conn;
    int reply;

    dbus_error_init(&err);
    conn = dbus_bus_get_private(DBUS_BUS_SYSTEM, &err);
    if (!conn) {
        fprintf(stderr, "powstatd: cannot connect to the system bus: %s\n", err.message);
        dbus_error_free(&err);
        return 1;
    }
    dbus_connection_set_exit_on_disconnect(conn, FALSE);

    reply = dbus_bus_request_name(conn, BUS_NAME, 0, &err);
    if (dbus_error_is_set(&err)) {
        fprintf(stderr, "powstatd: RequestName failed: %s\n", err.message);
        dbus_error_free(&err);
        dbus_connection_close(conn);
        dbus_connection_unref(conn);
        return 1;
    }
    if (reply != DBUS_REQUEST_NAME_REPLY_PRIMARY_OWNER) {
        fprintf(stderr, "powstatd: %s is already owned (reply %d) -- exiting\n", BUS_NAME, reply);
        dbus_connection_close(conn);
        dbus_connection_unref(conn);
        return 1;
    }

    dbus_connection_register_object_path(conn, OBJ_PATH, &vtable, NULL);
    fprintf(stderr, "powstatd: owning %s at %s (GetState -> a{sv}); pid %ld\n",
            BUS_NAME, OBJ_PATH, (long)getpid());

    /* Method-only service: block on the bus. Exit only on disconnect or I/O
     * error (read_write_dispatch also returns FALSE on an idle timeout, so
     * check the connection state before leaving the loop). */
    for (;;) {
        if (!dbus_connection_read_write_dispatch(conn, 30000)) {
            if (!dbus_connection_get_is_connected(conn))
                break;
        }
    }
    dbus_connection_close(conn);
    dbus_connection_unref(conn);
    return 0;
}