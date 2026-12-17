#!/usr/bin/env python3
"""D21 desk-harness fixture: minimal stand-ins for the shell-side D-Bus
services an activity constructor needs but the desk bus does not have
(org.laptop.sugar.DataStore + a zero-account Telepathy AccountManager).

On a real XO the jarabe SHELL owns the DataStore service; the desk proof bus
(dbus-run-session) has no shell, and the activity constructor needs someone
to answer:

    Activity.__init__ -> _initialize_journal_object -> datastore.write
      -> _create_ds_entry -> DataStore.create(a{sv}sb) -> object_id

This stub owns the name and answers create() with a fake object id (the
toolkit only stores it as object_id/uid); update/delete/get_properties are
no-ops. It exists ONLY so the desk proof can reach "Calculate opens"; the
K8 card run uses the real shell's service. NOT part of any image.

Signature note: datastore.write() sends metadata that mixes str values
(title, ...) with an int (timestamp), so dbus-python marshals the dict as
a{sv} (per-entry variants) — that is what create() declares.
"""

import sys

import dbus.service
from dbus.mainloop.glib import DBusGMainLoop

DBusGMainLoop(set_as_default=True)
from gi.repository import GLib  # noqa: E402  (after mainloop integration)

DS_DBUS_SERVICE = 'org.laptop.sugar.DataStore'
DS_DBUS_INTERFACE = 'org.laptop.sugar.DataStore'
DS_DBUS_PATH = '/org/laptop/sugar/DataStore'

# Second shell-side dependency of Activity.__init__: the presence service
# builds a ConnectionManager, which reads ValidAccounts from the Telepathy
# AccountManager. On an XO, mission-control owns that name (the image ships
# it: BR2_PACKAGE_TELEPATHY_MISSION_CONTROL=y + its .service file); the desk
# bus cannot D-Bus-activate it (the daemon reads HOST service dirs, not the
# target tree under qemu-i386). With zero accounts, get_activity() returns
# None and _set_up_sharing() is a no-op — which is what this stub provides.
AM_SERVICE = 'org.freedesktop.Telepathy.AccountManager'
AM_PATH = '/org/freedesktop/Telepathy/AccountManager'
AM_IFACE = 'org.freedesktop.Telepathy.AccountManager'


class AccountManager(dbus.service.Object):
    """Zero-account Telepathy AccountManager (Properties.Get only)."""

    def __init__(self, bus_name, bus):
        dbus.service.Object.__init__(self, bus_name, AM_PATH)

    @dbus.service.method('org.freedesktop.DBus.Properties',
                         in_signature='ss', out_signature='v')
    def Get(self, interface_name, property_name):
        if interface_name == AM_IFACE and property_name == 'ValidAccounts':
            return dbus.Array([], signature='o')
        raise dbus.exceptions.DBusException(
            'No such property %s.%s' % (interface_name, property_name),
            name='org.freedesktop.DBus.Error.InvalidArgs')


class DataStore(dbus.service.Object):

    def __init__(self, bus_name, bus):
        dbus.service.Object.__init__(self, bus_name, DS_DBUS_PATH)
        self._n = 0

    @dbus.service.method(DS_DBUS_INTERFACE, in_signature='a{sv}sb',
                         out_signature='s')
    def create(self, properties, filename, transfer_ownership):
        self._n += 1
        object_id = 'd21stub%04d' % self._n
        sys.stderr.write("[stub] create -> %s (title=%r)\n"
                         % (object_id, properties.get('title')))
        sys.stderr.flush()
        return object_id

    @dbus.service.method(DS_DBUS_INTERFACE, in_signature='sa{sv}sb',
                         out_signature='')
    def update(self, object_id, properties, filename, transfer_ownership):
        sys.stderr.write("[stub] update %s\n" % object_id)
        sys.stderr.flush()

    @dbus.service.method(DS_DBUS_INTERFACE, in_signature='s',
                         out_signature='')
    def delete(self, object_id):
        sys.stderr.write("[stub] delete %s\n" % object_id)
        sys.stderr.flush()

    @dbus.service.method(DS_DBUS_INTERFACE, in_signature='s',
                         out_signature='a{sv}')
    def get_properties(self, object_id):
        return {}

    @dbus.service.method(DS_DBUS_INTERFACE, in_signature='',
                         out_signature='ao')
    def GetObjectList(self):
        return []


def main():
    bus = dbus.SessionBus()
    am_name = dbus.service.BusName(AM_SERVICE, bus=bus)
    AccountManager(am_name, bus)
    bus_name = dbus.service.BusName(DS_DBUS_SERVICE, bus=bus)
    DataStore(bus_name, bus)
    print("STUB-READY data_store=%s account_manager=%s (zero accounts)"
          % (DS_DBUS_SERVICE, AM_SERVICE))
    sys.stdout.flush()
    GLib.MainLoop().run()


if __name__ == '__main__':
    main()
