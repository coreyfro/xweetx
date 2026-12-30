#!/usr/bin/env python3
"""Headless test for the D29 brightness-key binding (patches/global/sugar3/0009).

Loads extensions/globalkey/brightness.py from a given path with a stubbed
jarabe.model.brightness module and exercises handle_key_press for the two
sun keysyms (F9 down, F10 up) plus regression on the XF86MonBrightness*
keysyms the extension always bound.

Usage:
  test-brightness-f9f10.py --ext PATH --mode patched            # all cases must pass
  test-brightness-f9f10.py --ext PATH --mode pristine-failures  # F9/F10 binding +
                                                                # F10 routing must fail
Exit 0 iff the observed results match the mode's expectation.
"""
import argparse
import importlib.util
import sys
import types

CASES = [
    # (name, keysym, setup, expected)
    # setup: dict(path=..., value=..., step=..., max=...)
    ("f10 raises brightness",      "F10",                     {"value": 8},  9),
    ("f9 lowers brightness",       "F9",                      {"value": 8},  7),
    ("XF86 up still raises",       "XF86MonBrightnessUp",     {"value": 8},  9),
    ("XF86 down still lowers",     "XF86MonBrightnessDown",   {"value": 8},  7),
    ("f10 clamps at max",          "F10",                     {"value": 15, "max": 15},  None),
    ("f9 clamps at zero",          "F9",                      {"value": 0},  None),
    ("step size honoured",         "F10",                     {"value": 8, "step": 3},  11),
    ("no device path: no write",   "F10",                     {"value": 8, "path": None}, None),
]


class FakeModel:
    def __init__(self, **kw):
        self.path = kw.get("path", "/sys/class/backlight/dcon-backlight")
        self.value = kw.get("value", 8)
        self.step = kw.get("step", 1)
        self.max = kw.get("max", 15)
        self.calls = []

    def get_path(self):
        return self.path

    def get_brightness(self):
        return self.value

    def get_step_amount(self):
        return self.step

    def get_max_brightness(self):
        return self.max

    def set_brightness(self, v):
        self.calls.append(v)


def load_extension(ext_path, model_kw):
    """Load the extension module with jarabe.model.brightness stubbed."""
    fake_mod = types.ModuleType("jarabe.model.brightness")
    fake_model = FakeModel(**model_kw)
    fake_mod.get_instance = lambda: fake_model
    jarabe = types.ModuleType("jarabe")
    jarabe_model = types.ModuleType("jarabe.model")
    jarabe_model.brightness = fake_mod
    sys.modules["jarabe"] = jarabe
    sys.modules["jarabe.model"] = jarabe_model
    sys.modules["jarabe.model.brightness"] = fake_mod

    spec = importlib.util.spec_from_file_location("brightness_ext", ext_path)
    assert spec is not None and spec.loader is not None, f"cannot load {ext_path}"
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    return mod, fake_model


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--ext", required=True, help="path to brightness.py")
    ap.add_argument("--mode", choices=["patched", "pristine-failures"], required=True)
    args = ap.parse_args()

    failures = []          # cases that did NOT behave as the mode expects
    observations = []

    # --- structural case: BOUND_KEYS membership (checked once) ---
    mod0, _ = load_extension(args.ext, {})
    bound = list(getattr(mod0, "BOUND_KEYS", []))
    needed = ["XF86MonBrightnessUp", "XF86MonBrightnessDown", "F10", "F9"]
    struct_ok = all(k in bound for k in needed)
    observations.append(f"BOUND_KEYS = {bound}  -> all-four-present: {struct_ok}")

    # --- behavioural cases ---
    for name, keysym, setup, expected in CASES:
        mod, model = load_extension(args.ext, setup)
        mod.handle_key_press(keysym)
        got = model.calls[-1] if model.calls else None
        ok = (got == expected)
        observations.append(f"{name}: keysym={keysym} setup={setup} -> "
                            f"expected {expected!r}, got {got!r}  [{'ok' if ok else 'FAIL'}]")
        if not ok:
            failures.append(name)

    # structure must match the mode's expectation
    want_struct = (args.mode == "patched")
    if struct_ok != want_struct:
        failures.append("BOUND_KEYS membership")

    print(f"mode={args.mode} ext={args.ext}")
    for o in observations:
        print("  " + o)

    if args.mode == "patched":
        expect_all_pass = not failures
    else:
        # pristine: every F10 case fails (it is not bound, and the pristine
        # else-branch misroutes it DOWNWARD), while F9 lowering happens to
        # work by accident and the XF86 keys are unaffected. The BOUND_KEYS
        # structure is checked separately (want_struct above), not here.
        expect_fail_set = {"f10 raises brightness", "f10 clamps at max",
                           "step size honoured"}
        expect_all_pass = (set(failures) == expect_fail_set)

    if expect_all_pass:
        print(f"RESULT: PASS ({len(CASES) + 1} observations consistent with {args.mode})")
        return 0
    print(f"RESULT: FAIL (unexpected failures: {failures})")
    return 1


if __name__ == "__main__":
    sys.exit(main())
