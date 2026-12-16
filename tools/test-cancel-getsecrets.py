#!/usr/bin/env python3
"""Unit-level proof for sugar3 patches 0006 and 0007 (D13; A-64, A-79).

Tests the zombie-Key-Dialog fix at unit level with FAKE reply/error
callbacks, per A-64's proof requirement:
  * cancel closes (runs the registered cancel callback) and NEVER
    replies or errors -- NM already dropped the D-Bus call;
  * reply after cancel is a no-op (and cancel after reply is a no-op),
    so _key_dialog_response_cb can never reply twice;
  * SecretAgent._pending bookkeeping: GetSecrets registers, any end
    state (secrets / error / CancelGetSecrets) clears it;
  * CancelGetSecrets finds the pending response for both str and bytes
    connection_path (_pending_key normalization);
  * KeyDialog.__init__ registers the cancel handler that destroys the
    dialog, and the normal (non-cancel) reply path still works.

The real dbus module is used (no bus needed: SecretAgent is built via
__new__ and _bus is faked for the GetSecrets path). gi.repository is
stubbed headless -- no display, no real GTK.

Usage:
    python3 tools/test-cancel-getsecrets.py <sugar-source-root>

<sugar-source-root> must contain src/jarabe/model/network.py and
src/jarabe/desktop/keydialog.py (pristine v0.122 or the tree with
patches 0001-0006 applied; the fix's hunks are independent of 0001-0005).
Exit 0 = all tests pass.
"""

import importlib.util
import inspect
import sys
import types
from unittest.mock import MagicMock

if len(sys.argv) != 2:
    sys.exit(__doc__)
ROOT = sys.argv[1].rstrip('/')


# ----------------------------------------------------------------------
# headless stubs
# ----------------------------------------------------------------------
def make_stub_module(name, **known):
    """Module whose unknown attributes are cached MagicMocks."""
    mod = types.ModuleType(name)
    for k, v in known.items():
        setattr(mod, k, v)

    def _getattr(attr, _mod=mod, _name=name):
        if attr.startswith('__') and attr.endswith('__'):
            raise AttributeError(attr)
        val = MagicMock(name='%s.%s' % (_name, attr))
        setattr(_mod, attr, val)
        return val

    mod.__getattr__ = _getattr
    return mod


class _GObjectBase(object):
    """Stand-in base class for GObject.GObject (AccessPoint/Connection)."""

    def __init__(self, *args, **kwargs):
        pass


class _SignalFlags(object):
    RUN_FIRST = 0
    RUN_LAST = 3


class _Signal(object):
    """Stand-in for sugar3.dispatch.Signal: records sends/connects."""

    def __init__(self, *args, **kwargs):
        self.sent = []
        self.connected = []

    def send(self, sender, **kwargs):
        self.sent.append((sender, kwargs))

    def connect(self, cb, *args, **kwargs):
        self.connected.append(cb)


class _Dialog(object):
    """Stand-in for Gtk.Dialog: records destroy, mocks the container."""

    def __init__(self, *args, **kwargs):
        self.stub_kwargs = kwargs
        self.vbox = MagicMock(name='vbox')
        self.stub_destroyed = False

    def set_title(self, *args):
        pass

    def add_buttons(self, *args):
        pass

    def set_default_response(self, *args):
        pass

    def destroy(self):
        self.stub_destroyed = True


class _ResponseType(object):
    CANCEL = 0
    OK = 1
    NONE = 2
    DELETE_EVENT = 3


class _DialogFlags(object):
    MODAL = 1


gi = types.ModuleType('gi')
gi_repository = make_stub_module(
    'gi.repository',
    GObject=make_stub_module(
        'gi.repository.GObject',
        GObject=_GObjectBase,
        SignalFlags=_SignalFlags,
        TYPE_PYOBJECT=object,
    ),
    Gio=make_stub_module('gi.repository.Gio'),
    Gtk=make_stub_module(
        'gi.repository.Gtk',
        Dialog=_Dialog,
        ResponseType=_ResponseType,
        DialogFlags=_DialogFlags,
    ),
    Gdk=make_stub_module('gi.repository.Gdk'),
)
sys.modules['gi'] = gi
sys.modules['gi.repository'] = gi_repository
gi.repository = gi_repository

# sugar3: dispatch.Signal + env + graphics.style (all we touch)
sugar3 = types.ModuleType('sugar3')
sugar3.__path__ = []
sugar3_dispatch = types.ModuleType('sugar3.dispatch')
sugar3_dispatch.Signal = _Signal
sugar3_env = types.ModuleType('sugar3.env')
sugar3_graphics = types.ModuleType('sugar3.graphics')
sugar3_graphics.__path__ = []
sugar3_style = types.ModuleType('sugar3.graphics.style')
sugar3_style.GRID_CELL_SIZE = 4
sugar3.dispatch = sugar3_dispatch
sugar3.env = sugar3_env
sugar3.graphics = sugar3_graphics
sys.modules['sugar3'] = sugar3
sys.modules['sugar3.dispatch'] = sugar3_dispatch
sys.modules['sugar3.env'] = sugar3_env
sys.modules['sugar3.graphics'] = sugar3_graphics
sys.modules['sugar3.graphics.style'] = sugar3_style

# jarabe chain: only model.network, model.update.updater, desktop.keydialog
jarabe = types.ModuleType('jarabe')
jarabe.__path__ = []
jarabe_model = types.ModuleType('jarabe.model')
jarabe_model.__path__ = []
jarabe_model_update = types.ModuleType('jarabe.model.update')
jarabe_model_update.__path__ = []
jarabe_updater = types.ModuleType('jarabe.model.update.updater')
jarabe_updater.check_urgent_update = lambda: None
jarabe_desktop = types.ModuleType('jarabe.desktop')
jarabe_desktop.__path__ = []
jarabe.model = jarabe_model
jarabe.desktop = jarabe_desktop
jarabe_model.update = jarabe_model_update
jarabe_model_update.updater = jarabe_updater
sys.modules['jarabe'] = jarabe
sys.modules['jarabe.model'] = jarabe_model
sys.modules['jarabe.model.update'] = jarabe_model_update
sys.modules['jarabe.model.update.updater'] = jarabe_updater
sys.modules['jarabe.desktop'] = jarabe_desktop


def load(modname, relpath):
    spec = importlib.util.spec_from_file_location(
        modname, '%s/%s' % (ROOT, relpath))
    mod = importlib.util.module_from_spec(spec)
    sys.modules[modname] = mod
    spec.loader.exec_module(mod)
    return mod


network = load('jarabe.model.network', 'src/jarabe/model/network.py')
keydialog = load('jarabe.desktop.keydialog', 'src/jarabe/desktop/keydialog.py')

PASS = []
FAIL = []


def check(name, cond, detail=''):
    (PASS if cond else FAIL).append(name)
    print('%s %s%s' % ('PASS' if cond else 'FAIL', name,
                       (' -- ' + detail) if detail and not cond else ''))


# ----------------------------------------------------------------------
# 1. SecretsResponse: cancel closes, never replies (A-64 core)
# ----------------------------------------------------------------------
replies, errors, closed = [], [], []
resp = network.SecretsResponse(replies.append, errors.append)
resp.connect_cancel(lambda: closed.append(1))
resp.cancel()
check('cancel runs the cancel callback exactly once', closed == [1])
check('cancel never replies', replies == [])
check('cancel never errors', errors == [])
resp.cancel()
check('second cancel is a no-op', closed == [1])

# ----------------------------------------------------------------------
# 2. reply after cancel is a no-op; cancel after reply is a no-op
# ----------------------------------------------------------------------
replies, errors, closed = [], [], []
resp = network.SecretsResponse(replies.append, errors.append)
resp.connect_cancel(lambda: closed.append(1))
resp.cancel()
resp.set_secrets({'802-11-wireless-security': {'psk': b'x' * 16}})
resp.set_error(ValueError('late'))
check('set_secrets after cancel is a no-op', replies == [])
check('set_error after cancel is a no-op', errors == [])

replies, errors, closed = [], [], []
resp = network.SecretsResponse(replies.append, errors.append)
resp.connect_cancel(lambda: closed.append(1))
resp.set_secrets({'a': 1})
resp.set_secrets({'b': 2})          # double reply: ignored
resp.set_error(ValueError('after ok'))
resp.cancel()                        # cancel after a real reply: ignored
check('first set_secrets replies once', replies == [{'a': 1}])
check('second set_secrets is a no-op', len(replies) == 1)
check('set_error after set_secrets is a no-op', errors == [])
check('cancel after reply does not run cancel cbs', closed == [])

# error path is one-shot too
replies, errors = [], []
resp = network.SecretsResponse(replies.append, errors.append)
e1 = ValueError('first')
resp.set_error(e1)
resp.set_error(ValueError('second'))
check('first set_error errors once', errors == [e1])
check('second set_error is a no-op', len(errors) == 1)

# finished callbacks run exactly once, on every end state
for outcome in ('secrets', 'error', 'cancel'):
    n = []
    resp = network.SecretsResponse(lambda s: None, lambda e: None)
    resp.connect_finished(lambda: n.append(1))
    if outcome == 'secrets':
        resp.set_secrets({})
    elif outcome == 'error':
        resp.set_error(ValueError())
    else:
        resp.cancel()
    resp.set_secrets({})             # late answer must not re-run
    resp.cancel()                    # late cancel must not re-run
    check('finished cb runs once (end=%s)' % outcome, n == [1])

# ----------------------------------------------------------------------
# 3. SecretAgent._pending lifecycle through the REAL GetSecrets path
# ----------------------------------------------------------------------
CP = '/org/freedesktop/NetworkManager/Settings/Connections/abc'
SN = '802-11-wireless-security'


def make_agent():
    agent = network.SecretAgent.__new__(network.SecretAgent)
    agent._pending = {}
    agent.secrets_request = _Signal()   # __init__ bypassed (no bus)
    agent._bus = MagicMock(name='bus')
    agent._bus.get_unix_user.return_value = 0
    return agent


replies, errors, closed = [], [], []
agent = make_agent()
agent.GetSecrets({}, CP, SN, [], False,
                 replies.append, errors.append, sender=':1.99')
check('GetSecrets registers the pending response',
      len(agent._pending) == 1 and
      network._pending_key(CP, SN) in agent._pending)
pending_resp = agent._pending[network._pending_key(CP, SN)]
check('GetSecrets emitted secrets_request with the response',
      len(agent.secrets_request.sent) == 1 and
      agent.secrets_request.sent[0][1].get('response') is pending_resp)
check('pending response carries the cancel API',
      hasattr(pending_resp, 'connect_cancel') and
      hasattr(pending_resp, 'cancel'))

# NM times out at 120 s -> CancelGetSecrets: dialog closes, no reply
pending_resp.connect_cancel(lambda: closed.append(1))
agent.CancelGetSecrets(CP, SN)
check('CancelGetSecrets clears _pending', agent._pending == {})
check('CancelGetSecrets closed the response (cancel cb ran)', closed == [1])
check('CancelGetSecrets never replies/errors', replies == [] and errors == [])
agent.CancelGetSecrets(CP, SN)       # duplicate cancel: harmless
check('duplicate CancelGetSecrets is harmless', closed == [1])

# bytes connection_path (byte_arrays defensiveness): same entry found
replies, errors, closed = [], [], []
agent = make_agent()
agent.GetSecrets({}, b'/some/bytes/path', SN, [], False,
                 replies.append, errors.append, sender=':1.99')
key_str = network._pending_key('/some/bytes/path', SN)
check('bytes path registers under the normalized key',
      key_str in agent._pending)
agent._pending[key_str].connect_cancel(lambda: closed.append(1))
agent.CancelGetSecrets('/some/bytes/path', SN)   # str at cancel time
check('CancelGetSecrets with str finds a bytes-registered entry',
      agent._pending == {} and closed == [1])

# answered request: _pending cleared, a later cancel finds nothing
replies, errors = [], []
agent = make_agent()
agent.GetSecrets({}, CP, SN, [], False,
                 replies.append, errors.append, sender=':1.99')
agent._pending[network._pending_key(CP, SN)].set_secrets({'x': 1})
check('set_secrets clears _pending via the finished cb',
      agent._pending == {})
agent.CancelGetSecrets(CP, SN)       # must not raise
check('CancelGetSecrets after reply does not raise', True)

# a newer request for the same key survives the older one finishing (A-66)
replies, errors = [], []
agent = make_agent()
agent.GetSecrets({}, CP, SN, [], False,
                 replies.append, errors.append, sender=':1.99')
older = agent._pending[network._pending_key(CP, SN)]
agent.GetSecrets({}, CP, SN, [], True,
                 replies.append, errors.append, sender=':1.99')
newer = agent._pending[network._pending_key(CP, SN)]
older.set_error(Exception('old'))
check('older response finishing keeps the newer pending entry',
      agent._pending.get(network._pending_key(CP, SN)) is newer)
newer.set_secrets({'x': 1})
check('newer response finishing clears it', agent._pending == {})

# ----------------------------------------------------------------------
# 4. KeyDialog: cancel destroys without replying; normal path intact
# ----------------------------------------------------------------------
replies, errors = [], []
resp = network.SecretsResponse(replies.append, errors.append)
dlg = keydialog.KeyDialog(b'TestNet', 0, 0, 0, [], resp)
resp.cancel()                        # simulate NM's 120 s cancel
check('cancel destroys the KeyDialog', dlg.stub_destroyed is True)
check('cancel left the dialog un-answered', replies == [] and errors == [])
# a stray 'response' signal after destroy must not answer either:
keydialog._key_dialog_response_cb(dlg, _ResponseType.CANCEL)
check('stray response signal after cancel does not reply',
      replies == [] and errors == [])

# normal (no-cancel) path still answers and destroys:
replies, errors = [], []
resp = network.SecretsResponse(replies.append, errors.append)
dlg = keydialog.KeyDialog(b'TestNet', 0, 0, 0, [], resp)
keydialog._key_dialog_response_cb(dlg, _ResponseType.CANCEL)
check('normal CANCEL reply still reaches NM', len(errors) == 1 and
      isinstance(errors[0], keydialog.CanceledKeyRequestError))
check('normal CANCEL still destroys the dialog', dlg.stub_destroyed is True)

# both WEP/WPA subclasses route through KeyDialog.__init__ (where the
# connect_cancel registration lives):
for cls_name in ('WEPKeyDialog', 'WPAKeyDialog'):
    src = inspect.getsource(getattr(keydialog, cls_name).__init__)
    check('%s calls KeyDialog.__init__' % cls_name,
          'KeyDialog.__init__(self' in src)

# ----------------------------------------------------------------------
# 5. Self-timeout (patch 0007, A-79): NM 1.52 never sends CancelGetSecrets
#    on its 120 s timeout, so the agent gives up first, while the call is
#    still open -- answer it with an error AND close the dialog.
#    Only runs on a tree with 0007 (SECRETS_TIMEOUT present).
# ----------------------------------------------------------------------
if hasattr(network, 'SECRETS_TIMEOUT'):
    class _FakeGLib(object):
        def __init__(self):
            self.timers = {}
            self.removed = []
            self._next = 1

        def timeout_add_seconds(self, secs, cb, *args):
            tid = self._next
            self._next += 1
            self.timers[tid] = (secs, cb, args)
            return tid

        def source_remove(self, tid):
            self.removed.append(tid)
            self.timers.pop(tid, None)

        def fire(self, tid):
            secs, cb, args = self.timers[tid]
            return cb(*args)

    check('SECRETS_TIMEOUT is under NM\'s 120 s',
          0 < network.SECRETS_TIMEOUT < 120)

    fake = _FakeGLib()
    network.GLib = fake
    replies, errors = [], []
    agent = make_agent()
    agent.GetSecrets({}, CP, SN, [], False,
                     replies.append, errors.append, sender=':1.99')
    resp = agent._pending[network._pending_key(CP, SN)]
    dlg = keydialog.KeyDialog(b'TestNet', 0, 0, 0, [], resp)
    check('GetSecrets arms one timer of SECRETS_TIMEOUT',
          len(fake.timers) == 1 and
          list(fake.timers.values())[0][0] == network.SECRETS_TIMEOUT)
    tid = list(fake.timers)[0]
    ret = fake.fire(tid)
    check('the fired timer is not removed again', tid not in fake.removed)
    check('timeout answers NM with exactly one error',
          replies == [] and len(errors) == 1)
    check('timeout error is SecretAgent.UserCanceled',
          errors and errors[0].get_dbus_name() ==
          'org.freedesktop.NetworkManager.SecretAgent.UserCanceled')
    check('timeout destroys the KeyDialog', dlg.stub_destroyed is True)
    check('timeout clears _pending', agent._pending == {})
    check('timeout callback does not repeat', ret is False)
    resp.set_secrets({'late': 1})
    keydialog._key_dialog_response_cb(dlg, _ResponseType.CANCEL)
    check('late answers after timeout answer nothing',
          replies == [] and len(errors) == 1)

    # answered in time: the timer is removed and never answers again
    fake = _FakeGLib()
    network.GLib = fake
    replies, errors = [], []
    agent = make_agent()
    agent.GetSecrets({}, CP, SN, [], False,
                     replies.append, errors.append, sender=':1.99')
    tid = list(fake.timers)[0]
    agent._pending[network._pending_key(CP, SN)].set_secrets({'x': 1})
    check('answer in time removes the timer',
          tid in fake.removed and fake.timers == {})
    check('answer in time replies once, no error',
          replies == [{'x': 1}] and errors == [])

    # NM cancel (if a future NM does send it) also removes the timer
    fake = _FakeGLib()
    network.GLib = fake
    agent = make_agent()
    agent.GetSecrets({}, CP, SN, [], False,
                     lambda s: None, lambda e: None, sender=':1.99')
    tid = list(fake.timers)[0]
    agent.CancelGetSecrets(CP, SN)
    check('CancelGetSecrets removes the timer', tid in fake.removed)

    # expire after an answer is a no-op
    replies, errors, closed = [], [], []
    resp = network.SecretsResponse(replies.append, errors.append)
    resp.connect_cancel(lambda: closed.append(1))
    resp.set_secrets({'a': 1})
    resp.expire(ValueError('late'))
    check('expire after an answer is a no-op',
          errors == [] and closed == [])

# ----------------------------------------------------------------------
print()
print('%d passed, %d failed' % (len(PASS), len(FAIL)))
sys.exit(1 if FAIL else 0)