# PyGObject: a question, not a patch

Where: https://gitlab.gnome.org/GNOME/pygobject/-/issues

We have a patch that works for us (`patches/perf/python-gobject/0002`), but it swaps a function while classes are being set up.
That is good enough for a test and not something to offer to others. The maintainers may know a better place.

---

**Title:** Importing Gtk makes hundreds of docstrings that nobody reads

**Version:** PyGObject 3.54.5, Python 3.14

`classmethod()` and `staticmethod()` read `__doc__` of the object they wrap. For a GI function that read calls
`generate_doc_string()`. `gi/types.py` wraps every method when a class is set up, so importing GLib and Gtk plus a small program
makes 411 docstrings (counted), and nobody has asked for one.

On a slow computer one can feel it: 0.37 of about 7 seconds of start time on an OLPC XO-1 (433 MHz).

Would you accept a change that makes them only when they are read? Where would be the right place: in `gi/types.py`, or in
`_base_info_getattro()`?

Found with the help of AI tools.
