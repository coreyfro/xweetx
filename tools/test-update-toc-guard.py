#!/usr/bin/env python3
"""Unit-level proof for the D16 ask: EvinceViewer.update_toc _model guard.

Tests the Read load-error-path fix at unit level (style of
tools/test-cancel-getsecrets.py), per A-83 D16:

  * WITHOUT a _model (the load failed, so load_document() logged and
    returned without setting one): update_toc() must return False and
    NOT raise. Pre-patch this is exactly K15's crash:
      evinceadapter.py:277 update_toc -> self._model.get_document()
      AttributeError: 'EvinceViewer' object has no attribute '_model'
    which killed the activity with "Read failed to start" instead of
    letting the caller report the failed load.
  * WITH a _model whose document has no links: update_toc() still
    returns False via the existing "does not have a index" branch
    (the guard must not change the happy path).
  * WITH a _model whose document has links: update_toc() returns True
    and schedules the JobLinks indexing job (again, happy path intact).

gi.repository (EvinceDocument/EvinceView/GObject/Gtk/Gdk) and sugar3 are
stubbed headless -- no display, no real Evince, no Sugar. The version
check stub reports Evince 3.5 so _validate_min_version(3, 5) passes
deterministically (pre-patch the crash sits behind that check).

Usage:
    python3 tools/test-update-toc-guard.py <read-activity-source-root>

<read-activity-source-root> must contain evinceadapter.py (pristine v124
-- then this test FAILS on the first case, proving it bites -- or the
tree with the D16 guard patch applied -- then all cases pass).
Exit 0 = all tests pass.
"""

import importlib.util
import sys
import types
from unittest.mock import MagicMock

if len(sys.argv) != 2:
    sys.exit(__doc__)
ROOT = sys.argv[1].rstrip('/')


def stub_modules():
    """Headless stubs for gi.repository + sugar3 (import-time deps only)."""
    gi = types.ModuleType('gi')
    gi.require_version = lambda *a, **k: None

    repo = types.ModuleType('gi.repository')
    repo.GObject = MagicMock(name='GObject')
    repo.Gtk = MagicMock(name='Gtk')
    repo.Gdk = MagicMock(name='Gdk')

    evince_document = MagicMock(name='EvinceDocument')
    evince_document.MAJOR_VERSION = 3   # _validate_min_version(3, 5) -> True
    evince_document.MINOR_VERSION = 5
    evince_view = MagicMock(name='EvinceView')
    repo.EvinceDocument = evince_document
    repo.EvinceView = evince_view

    gi.repository = repo
    sys.modules['gi'] = gi
    sys.modules['gi.repository'] = repo

    sugar3 = types.ModuleType('sugar3')
    sugar3.profile = MagicMock(name='profile')
    activity_mod = types.ModuleType('sugar3.activity')
    activity_inner = types.ModuleType('sugar3.activity.activity')
    activity_inner.get_activity_root = lambda: '/tmp'
    activity_inner.show_object_in_journal = MagicMock()
    activity_mod.activity = activity_inner
    datastore_mod = types.ModuleType('sugar3.datastore')
    datastore_mod.datastore = MagicMock(name='datastore')
    sys.modules['sugar3'] = sugar3
    sys.modules['sugar3.profile'] = sugar3.profile
    sys.modules['sugar3.activity'] = activity_mod
    sys.modules['sugar3.activity.activity'] = activity_inner
    sys.modules['sugar3.datastore'] = datastore_mod
    return evince_view


failures = []


def check(name, fn):
    try:
        fn()
        print(f'ok   {name}')
    except Exception as e:  # noqa: BLE001 - report and continue
        failures.append(name)
        print(f'FAIL {name}: {type(e).__name__}: {e}')


def main():
    evince_view = stub_modules()
    spec = importlib.util.spec_from_file_location(
        'evinceadapter', ROOT + '/evinceadapter.py')
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    EvinceViewer = mod.EvinceViewer

    def fresh():
        # __new__: skip __init__ (it builds a real EvinceView.View()); the
        # methods under test only touch self._model / self._validate_min_version.
        return EvinceViewer.__new__(EvinceViewer)

    # --- the guard: no _model -> clean False, no AttributeError -----------
    def no_model_returns_false():
        v = fresh()
        assert not hasattr(v, '_model'), 'test premise: _model unset'
        result = v.update_toc(MagicMock())
        assert result is False, f'expected False, got {result!r}'
    check('no _model -> returns False without raising (K15 path)',
          no_model_returns_false)

    # --- happy path 1: model present, document has no links --------------
    def model_no_links():
        v = fresh()
        v._model = MagicMock()
        v._model.get_document.return_value.has_document_links.return_value = False
        result = v.update_toc(MagicMock())
        assert result is False, f'expected False, got {result!r}'
        assert v._model.get_document.called, 'get_document must still be called'
    check('with _model, no links -> False via existing branch',
          model_no_links)

    # --- happy path 2: model present, document has links -----------------
    def model_with_links():
        v = fresh()
        v._model = MagicMock()
        v._model.get_document.return_value.has_document_links.return_value = True
        evince_view.JobLinks.new.reset_mock()
        result = v.update_toc(MagicMock())
        assert result is True, f'expected True, got {result!r}'
        assert evince_view.JobLinks.new.called, 'JobLinks job must be created'
        assert evince_view.Job.scheduler_push_job.called, 'job must be scheduled'
    check('with _model, links present -> True and job scheduled',
          model_with_links)

    print()
    if failures:
        print(f'{len(failures)} FAILURE(S): {", ".join(failures)}')
        sys.exit(1)
    print('all tests passed')
    sys.exit(0)


if __name__ == '__main__':
    main()