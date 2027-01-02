# SPDX-License-Identifier: GPL-2.0-or-later
# Native test of package/sugar-activity-calculate/0002 (D107, A-316).
# Usage: python3 tools/qol/test-numerals-digit-tables.py PATH/TO/calculate-activity
# Runs the real numerals.py (pure Python, reads LANG at import) under each
# locale: every sign 0-9 both ways, local() then standard() back, plus the
# two named faults. The unpatched v47 fails the ar_EG and kn_IN checks;
# the patched one passes all.
import sys, os, importlib.util

if len(sys.argv) != 2:
    print(__doc__ or 'usage: test-numerals-digit-tables.py PATH/TO/calculate-activity')
    sys.exit(2)
path = os.path.join(sys.argv[1], 'numerals.py')
if not os.path.isfile(path):
    print('no numerals.py under ' + sys.argv[1])
    sys.exit(2)


def load(lang):
    os.environ['LANG'] = lang
    spec = importlib.util.spec_from_file_location('numerals_under_test', path)
    m = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(m)  # reads LANG at import
    return m


ok = True


def expect(name, cond):
    global ok
    print(('PASS ' if cond else 'FAIL ') + name)
    ok &= bool(cond)


ARABIC_INDIC = [chr(0x0660 + i) for i in range(10)]
PERSIAN = [chr(0x06F0 + i) for i in range(10)]
BENGALI = [chr(0x09E6 + i) for i in range(10)]
GUJARATI = [chr(0x0AE6 + i) for i in range(10)]
KANNADA = [chr(0x0CE6 + i) for i in range(10)]
DEVANAGARI = [chr(0x0966 + i) for i in range(10)]
TAMIL = [chr(0x0BE6 + i) for i in range(10)]
MALAYAM = [chr(0x0D66 + i) for i in range(10)]

# every sign to 0-9 and back, for each table the dispatch can pick
for lang, signs in [
        ('ar_EG.utf8', ARABIC_INDIC),   # Egypt: Arabic-Indic signs
        ('ar_SA.utf8', ARABIC_INDIC),   # Gulf: Arabic-Indic signs
        ('fa_IR.utf8', PERSIAN),        # Persian keeps its own signs
        ('bn_BD.utf8', BENGALI),        # Bengali signs, not Hindi's
        ('gu_IN.utf8', GUJARATI),       # Gujarati signs, not Hindi's
        ('kn_IN.utf8', KANNADA),        # Kannada signs
        ('hi_IN.utf8', DEVANAGARI),     # Devanagari signs (regression)
        ('ta_IN.utf8', TAMIL),          # Tamil signs (regression)
        ('ml_IN.utf8', MALAYAM)]:       # Malayalam signs (regression)
    m = load(lang)
    fwd = all(m.standard(signs[i]) == str(i) for i in range(10))
    bwd = all(m.local(str(i)) == signs[i] for i in range(10))
    expect('%s: every sign 0-9 both ways' % lang, fwd and bwd)

# the default stays ASCII
m = load('en_US.utf8')
expect('en_US.utf8: digits stay ASCII both ways',
       all(m.local(str(i)) == str(i) and m.standard(str(i)) == str(i) for i in range(10)))

# the two named faults (A-316 / D107)
m = load('ar_EG.utf8')
expect('ar_EG: U+0664, the sign a child in Egypt writes for 4, is 4',
       m.standard(chr(0x0664)) == '4')
expect('ar_EG: the Persian U+06F0 is left alone (that sign is fa_IR)',
       m.standard(chr(0x06F0)) == chr(0x06F0))
m = load('fa_IR.utf8')
expect('fa_IR: the Persian U+06F0 is 0', m.standard(chr(0x06F0)) == '0')
m = load('kn_IN.utf8')
expect('kn_IN: the Kannada U+0CE7 is 1', m.standard(chr(0x0CE7)) == '1')
expect('kn_IN: the Telugu U+0C67 the old table held is left alone',
       m.standard(chr(0x0C67)) == chr(0x0C67))

print('python', sys.version.split()[0])
sys.exit(0 if ok else 1)