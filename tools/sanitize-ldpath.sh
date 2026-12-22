# tools/sanitize-ldpath.sh -- sourced by the build entry points (A-189, 2026-12-22).
# smarty's /etc/profile.d/rocm-meta.sh does LD_LIBRARY_PATH=$LD_LIBRARY_PATH:/opt/rocm/..., which from an
# empty variable leaves a LEADING colon: an empty element, i.e. the current directory, for the dynamic
# linker. Buildroot's dependency check refuses that (N40, N22 both died on it). Drop empty and "." elements,
# keep the rest in order; unset the variable if nothing is left. smarty's own files are never edited.
sanitize_ldpath() {
  _in=${LD_LIBRARY_PATH-}; _out=
  _old_ifs=$IFS; IFS=:
  for _e in $_in; do
    case $_e in ''|.) ;; *) _out=${_out:+$_out:}$_e ;; esac
  done
  IFS=$_old_ifs
  if [ -n "$_out" ]; then export LD_LIBRARY_PATH="$_out"; else unset LD_LIBRARY_PATH; fi
  unset _in _out _e _old_ifs
}
sanitize_ldpath
