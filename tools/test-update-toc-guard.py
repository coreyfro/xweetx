#!/usr/bin/env python3
"""Unit-level proof for the D16/D18 asks: EvinceViewer load-error guards.

Tests the Read load-error-path fix at unit level (style of
tools/test-cancel-getsecrets.py), per A-83 D16 + A-85 D18. The failed
load flows through FOUR _model/_document touch sites in
evinceadapter.py, each guarded (site 1 by patch 0001, sites 2-4 by
patch 0002):

  1. update_toc (:274)                  -- patch 0001
  2. connect_page_changed_handler (:271) -- patch 0002
  3. load_metadata (:142)                -- patch 0002
  4. get_current_page (:109) /
     set_current_page (:112)             -- patch 0002

  * WITHOUT a _model (the load failed, so load_document() logged and
    returned without setting one): each guarded method must return its
    safe default and NOT raise. Pre-patch these are exactly K15's
    crash and its three identical follow-ons (D16 scope finding):
      evinceadapter.py:277 update_toc -> self._model.get_document()
      AttributeError: 'EvinceViewer' object has no attribute '_model'
    which killed the activity with "Read failed to start" instead of
    letting the caller report the failed load.
  * WITH a _model (and _document where the method needs one): the
    happy paths must be unchanged (update_toc False/True + job
    scheduling, page-changed connect, sizing-mode apply, page
    get/set/clamp).

gi.repository (EvinceDocument/EvinceView/GObject/Gtk/Gdk) and sugar3 are
stubbed headless -- no display, no real Evince, no Sugar. The version
check stub reports Evince 3.5 so _validate_min_version(3, 5) passes
deterministically (pre-patch the crash sits behind that check).

Usage:
    python3 tools/test-update-toc-guard.py <read-activity-source-root>

<read-activity-source-root> must contain evinceadapter.py (pristine v124
-- then the no-model cases FAIL, proving the test bites -- a tree with
only patch 0001 -- then site 1 passes and sites 2-4 fail -- or the tree
with BOTH guard patches applied -- then all cases pass).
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

    # --- D18 site 2: connect_page_changed_handler --------------------------
    def no_model_connect_page_changed():
        v = fresh()
        assert not hasattr(v, '_model'), 'test premise: _model unset'
        result = v.connect_page_changed_handler(MagicMock())
        assert result is None, f'expected None, got {result!r}'
    check('site 2: no _model -> connect_page_changed_handler returns None without raising',
          no_model_connect_page_changed)

    def with_model_connect_page_changed():
        v = fresh()
        v._model = MagicMock()
        handler = MagicMock(name='handler')
        v.connect_page_changed_handler(handler)
        v._model.connect.assert_called_once_with('page-changed', handler)
    check('site 2 happy: with _model -> page-changed connect intact',
          with_model_connect_page_changed)

    # --- D18 site 3: load_metadata ------------------------------------------
    def no_model_load_metadata():
        v = fresh()
        assert not hasattr(v, '_model'), 'test premise: _model unset'
        activity = MagicMock()
        activity.metadata = {'title_set_by_user': '0'}
        result = v.load_metadata(activity)
        assert result is None, f'expected None, got {result!r}'
        assert v.metadata is activity.metadata, 'metadata must still be set'
    check('site 3: no _model -> load_metadata sets metadata, returns None without raising',
          no_model_load_metadata)

    def with_model_load_metadata():
        v = fresh()
        v._model = MagicMock()
        v._document = MagicMock()
        # __init__ always sets these before any load; fresh() skips it
        v._view = MagicMock()
        v._scrolled = MagicMock()
        activity = MagicMock()
        activity.metadata = {'title_set_by_user': '1',
                             'Read_sizing_mode': 'fit-width'}
        v.load_metadata(activity)
        v._model.set_sizing_mode.assert_called_once()
    check('site 3 happy: with _model -> sizing mode still applied',
          with_model_load_metadata)

    # --- D18 site 4: get_current_page / set_current_page --------------------
    def no_model_get_current_page():
        v = fresh()
        assert not hasattr(v, '_model'), 'test premise: _model unset'
        result = v.get_current_page()
        assert result == 0, f'expected 0, got {result!r}'
    check('site 4: no _model -> get_current_page returns 0 without raising',
          no_model_get_current_page)

    def no_model_set_current_page():
        v = fresh()
        assert not hasattr(v, '_model'), 'test premise: _model unset'
        result = v.set_current_page(3)
        assert result is None, f'expected None, got {result!r}'
    check('site 4: no _model -> set_current_page returns None without raising',
          no_model_set_current_page)

    def with_model_pages():
        v = fresh()
        v._model = MagicMock()
        v._model.props.page = 7
        assert v.get_current_page() == 7, 'get_current_page must read the model page'
        v._document = MagicMock()
        v._document.get_n_pages.return_value = 10
        v.set_current_page(3)
        assert v._model.props.page == 3, 'in-range page must be set'
        v.set_current_page(99)
        assert v._model.props.page == 9, 'out-of-range page must clamp to n_pages-1'
    check('site 4 happy: with _model -> page get/set/clamp intact',
          with_model_pages)

    print()
    if failures:
        print(f'{len(failures)} FAILURE(S): {", ".join(failures)}')
        sys.exit(1)
    print('all tests passed')
    sys.exit(0)


if __name__ == '__main__':
    main()