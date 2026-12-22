/*
 * xo-power -- bus-activated poweroff/reboot D-Bus service for busybox-init
 * images (N50 / A-202 Option A; wiring twin: powstatd).
 *
 * Why this exists: Sugar's session manager powers the machine off through
 * logind or ConsoleKit. This image runs busybox init with neither, so
 * jarabe's shutdown path used to end in a silent dead end (the hang N50
 * reproduced on both kernels). jarabe patch 0012 tries logind, then
 * ConsoleKit, then this service; if all three fail it logs and alerts the
 * user instead of hanging.
 *
 * Interface (A-202's limits, verbatim where it counts):
 *   name      org.beetx.XoPower            (exits if already owned)
 *   path      /org/beetx/XoPower
 *   interface org.beetx.XoPower
 *   method    PowerOff()  -> (nothing)     execs /sbin/poweroff
 *   method    Reboot()    -> (nothing)     execs /sbin/reboot
 *   org.freedesktop.DBus.Peer.Ping is answered (empty method_return); any
 *   other method on our interface gets UnknownMethod.
 *
 * Both methods take NO arguments and the helper execs ONLY the busybox
 * poweroff/reboot applet -- no -f, no direct reboot() syscall from here.
 * Without -f the applet signals PID 1 (busybox init), which runs the
 * inittab ::shutdown: actions (rcK, swapoff -a, umount -a -r) before the
 * low-level poweroff/reboot, so filesystems are synced and unmounted by
 * the normal init path (busybox 1.37 init/halt.c + init/init.c).
 *
 * Callers: the system bus default policy denies method calls
 * ("<deny send_type="method_call"/>"), and the image's policy file
 * (rootfs-overlay /usr/share/dbus-1/system.d/beetx-xo-power.conf) punches
 * holes for root and user olpc ONLY. Everyone else -- tested as nobody via
 * dbus-send (A-202 section 2) -- gets
 * org.freedesktop.DBus.Error.AccessDenied at the bus; their messages never
 * reach this process.
 *
 * Activation: bus-activated (system-services/org.beetx.XoPower.service,
 * User=root). Nothing runs at boot; dbus-daemon starts this helper on the
 * first call. The reply goes out BEFORE the exec, so the caller sees a
 * successful method return and quits GTK itself.
 *
 * Logging: syslog (LOG_DAEMON) -- under dbus activation stderr goes nowhere
 * useful, and the image runs busybox syslogd (D86).
 */
#include <dbus/dbus.h>
#include <errno.h>
#include <string.h>
#include <syslog.h>
#include <unistd.h>

#define BUS_NAME "org.beetx.XoPower"
#define OBJ_PATH "/org/beetx/XoPower"
#define IFACE    "org.beetx.XoPower"

static DBusHandlerResult msg_handler(DBusConnection *conn, DBusMessage *msg, void *user)
{
    const char *iface, *member;
    DBusMessage *reply;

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

    if (strcmp(member, "PowerOff") != 0 && strcmp(member, "Reboot") != 0) {
        reply = dbus_message_new_error(msg,
                    "org.freedesktop.DBus.Error.UnknownMethod", "no such method");
        if (reply) {
            dbus_connection_send(conn, reply, NULL);
            dbus_connection_flush(conn);
            dbus_message_unref(reply);
        }
        return DBUS_HANDLER_RESULT_HANDLED;
    }

    /* Reply first: the caller (jarabe) must see a successful method return
     * and quit GTK itself before the machine starts going down. */
    reply = dbus_message_new_method_return(msg);
    if (!reply)
        return DBUS_HANDLER_RESULT_NEED_MEMORY;
    dbus_connection_send(conn, reply, NULL);
    dbus_connection_flush(conn);
    dbus_message_unref(reply);

    syslog(LOG_INFO, "xo-power: %s requested; execing the busybox applet", member);
    if (strcmp(member, "PowerOff") == 0)
        execl("/sbin/poweroff", "poweroff", (char *)NULL);
    else
        execl("/sbin/reboot", "reboot", (char *)NULL);

    /* exec failed: the caller already has its reply; report and stay alive
     * so a later attempt can still work. */
    syslog(LOG_ERR, "xo-power: exec of %s failed: %s", member, strerror(errno));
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

    openlog("xo-power", LOG_PID, LOG_DAEMON);
    dbus_error_init(&err);
    conn = dbus_bus_get_private(DBUS_BUS_SYSTEM, &err);
    if (!conn) {
        syslog(LOG_ERR, "cannot connect to the system bus: %s", err.message);
        dbus_error_free(&err);
        return 1;
    }
    dbus_connection_set_exit_on_disconnect(conn, FALSE);

    reply = dbus_bus_request_name(conn, BUS_NAME, 0, &err);
    if (dbus_error_is_set(&err)) {
        syslog(LOG_ERR, "RequestName failed: %s", err.message);
        dbus_error_free(&err);
        dbus_connection_close(conn);
        dbus_connection_unref(conn);
        return 1;
    }
    if (reply != DBUS_REQUEST_NAME_REPLY_PRIMARY_OWNER) {
        syslog(LOG_ERR, "%s is already owned (reply %d) -- exiting", BUS_NAME, reply);
        dbus_connection_close(conn);
        dbus_connection_unref(conn);
        return 1;
    }

    dbus_connection_register_object_path(conn, OBJ_PATH, &vtable, NULL);
    syslog(LOG_INFO, "owning %s at %s (PowerOff/Reboot); pid %ld",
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