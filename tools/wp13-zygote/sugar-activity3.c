/* sugar-activity3.c — N67 (A-267): the zygote client as ONE C file.
 *
 * WHY
 * ===
 * The Python client (sugar-activity3, task D26) starts a whole interpreter
 * on every activity launch just to ask the zygote for a fork: ~0.8 s and a
 * few MB for as long as the activity runs (A-267). This client is libc-only
 * C (i586 target, no SSE): it speaks zygote.py's v2 protocol unchanged and
 * costs microseconds. On ANY miss it execs the Python wrapper, kept as
 * sugar-activity3.py, so the fallback stays exactly as it is.
 *
 * CONTRACT (unchanged from the Python client, task D26 / A-98)
 * ============================================================
 * activityfactory._create_activity() spawns this program with
 *     Popen(command, env=get_environment(), cwd=<bundle dir>,
 *           close_fds=True, stdin=/dev/null, stdout=stderr=<launch log>)
 * and watches the spawned PID: a NON-ZERO exit or a signal death is a
 * NotifyLaunchFailure. So the client must live exactly as long as the
 * activity process and terminate with exactly its exit status / signal:
 *   * child exited N    -> exit(N)
 *   * child killed by S -> re-raise S on ourselves (the shell's child_watch
 *                          then sees WIFSIGNALED(S), as for a normal launch)
 *   * SIGTERM/SIGINT/SIGHUP at the CLIENT -> forwarded to the child
 *     (jarabe/view/palettes.py stops activities with os.kill(pid, SIGTERM))
 *
 * PROTOCOL (zygote.py v2, UNCHANGED)
 * ==================================
 *   request : {"v": 2, "argv": [str], "cwd": str, "env": {str: str},
 *              "log_path": str|null}\n
 *             argv = the activity command line AFTER the program name;
 *             log_path = the target of our fd 1 (the shell's per-launch
 *             log), or null when fd 1 is not a plain file path.
 *   reply   : {"status": "ok", "pid": int}\n on the SAME connection, which
 *             STAYS OPEN and carries the exit relay:
 *               {"status": "exited", "pid": int, "exit_code": int}\n
 *             or {"status": "exited", "pid": int, "exit_signal": int}\n
 *             | {"status": "error", "error": str}\n (we fall back)
 *
 * STRING ENCODING (byte-identical results after the zygote's json.loads)
 * =====================================================================
 * The zygote does json.loads(data.decode("utf-8")). We emit:
 *   * valid UTF-8 sequences: as-is (parsed identically to \uXXXX escapes);
 *   * bytes that are NOT valid UTF-8: \udcXX — Python's surrogateescape
 *     maps byte b (0x80..0xFF) to U+DC00+b, json.loads accepts the escape,
 *     and the zygote's child re-encodes it back to byte b (os.environ uses
 *     surrogateescape). Duplicate env keys keep the LAST value, like
 *     dict(os.environ) and the JSON parser both do.
 *   * " \ and control chars < 0x20: \" \\ \n \r \t \b \f, else \u00xx.
 *
 * MISS HANDLING
 * =============
 * On ANY miss — socket missing/refused, send failure, connect+reply timeout
 * (SUGAR_ZYGOTE_TIMEOUT, default 10 s), error or malformed reply — we log a
 * "zygote miss (...)" line into the launch log and execve sugar-activity3.py
 * (next to us via /proc/self/exe, else /usr/bin) with argv/cwd/env/stdio
 * untouched. The wrapper retries the zygote once and then does the stock
 * in-process fallback (sugar3.activity.activityinstance.main()), exactly as
 * before. If NO wrapper can be exec'd, we exit 127 with a log line.
 *
 * CONTACT LOSS (zygote dies after the fork, before the relay)
 * ===========================================================
 * The child is already running and no longer observable through the zygote:
 * we poll kill(child, 0) every second and stay alive exactly as long as the
 * child lives, then exit 0 (the exit STATUS is lost; a child that survived
 * its zygote's death is a successful launch, not a spurious
 * NotifyLaunchFailure — D21 report §4.6, same as the Python client).
 *
 * DIFFERENCES FROM THE PYTHON CLIENT (all strict improvements, documented)
 * ========================================================================
 * 1. The relay wait has NO timeout. The Python client's reply timeout leaks
 *    into its relay read (the socket keeps SUGAR_ZYGOTE_TIMEOUT), so an
 *    activity running longer than the timeout makes it give up on the relay
 *    and fall back to /proc-polling + exit 0 — losing the child's real exit
 *    code. Here the deadline covers connect+reply ONLY; the relay wait
 *    blocks forever (signals still forwarded), so long launches keep their
 *    exit status. (test-n67.py case 17 demonstrates the difference.)
 * 2. getcwd() failure degrades to a miss (the Python client would traceback).
 * 3. Miss-reason wording is ours ("connect: ...", "no reply ..."); the
 *    Python client's are exception names. The "zygote hit"/"zygote miss"
 *    markers the D26 harness greps are unchanged.
 * 4. Relay lines longer than the read buffer are skipped as malformed rather
 *    than accumulated without bound (the Python client accumulates; the
 *    zygote only ever sends small fixed messages).
 *
 * KNOBS (environment) — same as the Python client
 *   SUGAR_ZYGOTE_SOCKET   socket path (default /tmp/sugar-zygote-<euid>.sock)
 *   SUGAR_ZYGOTE_TIMEOUT  connect+reply timeout seconds (default 10)
 *   SUGAR_ZYGOTE_DISABLE  "1" -> skip the zygote, straight to the wrapper
 *
 * BUILD
 * =====
 * One file, libc only, C99 + POSIX.2008; no SSE, no extensions, i586-safe
 * (nothing arch-specific; the i586 buildroot toolchain compiles it as-is).
 * Native test harness: tools/wp13-zygote/n67-native/ (fake zygote + driver).
 * Image integration (package/sugar-zygote/sugar-zygote.mk: compile the .c,
 * install this as /usr/bin/sugar-activity3 and the Python client as
 * /usr/bin/sugar-activity3.py) comes AFTER the D26 nine-activity re-proof on
 * a VM, per the .mk's own rule that a client change invalidates the proof.
 */

#define _POSIX_C_SOURCE 200809L

#include <errno.h>
#include <fcntl.h>
#include <limits.h>
#include <poll.h>
#include <signal.h>
#include <stdarg.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/socket.h>
#include <sys/types.h>
#include <sys/un.h>
#include <sys/wait.h>
#include <time.h>
#include <unistd.h>

#define CLIENT_VERSION "0.3-n67"

#define REPLY_BUF 8192
#define DEFAULT_TIMEOUT 10.0
#define MAX_TIMEOUT 86400.0
#define MAX_SIGNAL 64   /* Linux signal numbers are 1..64 (NSIG is not POSIX) */

/* ------------------------------------------------------------------ */
/* diagnostics: one line into the per-launch log (fd 1), like the      */
/* Python client's _log_line: fd 1 first, fd 2 as fallback, never      */
/* raises.                                                             */
/* ------------------------------------------------------------------ */
static void log_line(const char *fmt, ...)
{
    char buf[1024];
    int n;

    /* Mirror the Python client's _log_line: "sugar-activity3: " prefix,
     * one trailing newline supplied by the caller's fmt. */
    n = snprintf(buf, sizeof buf, "sugar-activity3: ");
    if (n < 0 || (size_t) n >= sizeof buf)
        return;
    {
        va_list ap2;
        va_start(ap2, fmt);
        n += vsnprintf(buf + n, sizeof buf - (size_t) n, fmt, ap2);
        va_end(ap2);
    }
    if (n < 0)
        return;
    if (n >= (int) sizeof buf)
        n = (int) sizeof buf - 1;
    if (write(1, buf, (size_t) n) < 0)
        (void) write(2, buf, (size_t) n);
}

/* ------------------------------------------------------------------ */
/* strict UTF-8: length of the sequence at s, or 0 when CPython's      */
/* strict decoder would reject it (overlong, surrogate ED A0..BF,      */
/* > U+10FFFF, truncated, F5..FF). Rejected bytes become \udcXX via    */
/* surrogateescape, one byte at a time.                                */
/* ------------------------------------------------------------------ */
static int utf8_seq_len(const unsigned char *s, size_t n)
{
    unsigned char c = s[0];

    if (c < 0x80)
        return 1;
    if (c < 0xC2)
        return 0;           /* 0x80..0xC1: continuation or overlong lead */
    if (c < 0xE0) {         /* 2-byte: C2..DF */
        if (n < 2 || (s[1] & 0xC0) != 0x80)
            return 0;
        return 2;
    }
    if (c < 0xF0) {         /* 3-byte: E0..EF */
        unsigned char c1, c2;
        if (n < 3)
            return 0;
        c1 = s[1];
        c2 = s[2];
        if ((c1 & 0xC0) != 0x80 || (c2 & 0xC0) != 0x80)
            return 0;
        if (c == 0xE0 && c1 < 0xA0)
            return 0;       /* overlong */
        if (c == 0xED && c1 >= 0xA0)
            return 0;       /* surrogate U+D800..U+DFFF */
        return 3;
    }
    if (c < 0xF5) {         /* 4-byte: F0..F4 */
        unsigned char c1, c2, c3;
        if (n < 4)
            return 0;
        c1 = s[1];
        c2 = s[2];
        c3 = s[3];
        if ((c1 & 0xC0) != 0x80 || (c2 & 0xC0) != 0x80 ||
            (c3 & 0xC0) != 0x80)
            return 0;
        if (c == 0xF0 && c1 < 0x90)
            return 0;       /* overlong */
        if (c == 0xF4 && c1 >= 0x90)
            return 0;       /* > U+10FFFF */
        return 4;
    }
    return 0;               /* F5..FF */
}

/* ------------------------------------------------------------------ */
/* growable byte buffer                                                */
/* ------------------------------------------------------------------ */
typedef struct {
    char *p;
    size_t len, cap;
} buf_t;

static void buf_reserve(buf_t *b, size_t extra)
{
    size_t need = b->len + extra;
    size_t cap = b->cap ? b->cap : 256;

    if (b->p) {
        if (need <= cap)
            return;
        while (cap < need)
            cap *= 2;
        b->p = (char *) realloc(b->p, cap);
    } else {
        b->p = (char *) malloc(cap);
    }
    if (!b->p) {
        log_line("out of memory building the request\n");
        _exit(1);
    }
    b->cap = cap;
}

static void buf_put(buf_t *b, const char *s, size_t n)
{
    buf_reserve(b, n);
    memcpy(b->p + b->len, s, n);
    b->len += n;
}

static void buf_puts(buf_t *b, const char *s)
{
    buf_put(b, s, strlen(s));
}

/* JSON-string-escape one byte span, quotes included — the encoding rules
 * from the header comment (valid UTF-8 raw, invalid bytes \udcXX, the
 * standard short escapes, other control chars \u00xx). */
static void buf_put_json_string(buf_t *b, const char *s, size_t n)
{
    const unsigned char *u = (const unsigned char *) s;
    size_t i = 0;

    buf_put(b, "\"", 1);
    while (i < n) {
        unsigned char c = u[i];
        if (c == '"') {
            buf_puts(b, "\\\"");
            i++;
            continue;
        }
        if (c == '\\') {
            buf_puts(b, "\\\\");
            i++;
            continue;
        }
        if (c == '\n') { buf_puts(b, "\\n"); i++; continue; }
        if (c == '\r') { buf_puts(b, "\\r"); i++; continue; }
        if (c == '\t') { buf_puts(b, "\\t"); i++; continue; }
        if (c == '\b') { buf_puts(b, "\\b"); i++; continue; }
        if (c == '\f') { buf_puts(b, "\\f"); i++; continue; }
        if (c < 0x20) {
            char esc[8];
            snprintf(esc, sizeof esc, "\\u%04x", (unsigned) c);
            buf_puts(b, esc);
            i++;
            continue;
        }
        {
            int len = utf8_seq_len(u + i, n - i);
            if (len == 0) {
                char esc[8];
                snprintf(esc, sizeof esc, "\\udc%02x", (unsigned) c);
                buf_puts(b, esc);
                i++;
                continue;
            }
            buf_put(b, (const char *) (u + i), (size_t) len);
            i += (size_t) len;
        }
    }
    buf_put(b, "\"", 1);
}

/* Duplicate environ keys keep the LAST value, like dict(os.environ) and
 * the JSON parser both do: an entry is emitted only when its key does not
 * appear again later. O(n^2) on purpose; environ is tiny. Entries without
 * '=' are skipped (CPython cannot put them into os.environ either). */
static int env_is_last(const char **env, int i)
{
    const char *eq = strchr(env[i], '=');
    size_t klen;
    int j;

    if (!eq)
        return 0;
    klen = (size_t) (eq - env[i]);
    for (j = i + 1; env[j]; j++) {
        const char *ej = strchr(env[j], '=');
        if (ej && (size_t) (ej - env[j]) == klen &&
            strncmp(env[j], env[i], klen) == 0)
            return 0;
    }
    return 1;
}

static char *build_request(char **argv, char **environ, const char *cwd,
                           const char *log_path, size_t *out_len)
{
    buf_t b;
    int i, first = 1;
    char **e;

    memset(&b, 0, sizeof b);
    buf_puts(&b, "{\"v\": 2, \"argv\": [");
    for (i = 1; argv[i]; i++) {
        if (i > 1)
            buf_puts(&b, ", ");
        buf_put_json_string(&b, argv[i], strlen(argv[i]));
    }
    buf_puts(&b, "], \"cwd\": ");
    buf_put_json_string(&b, cwd, strlen(cwd));
    buf_puts(&b, ", \"env\": {");
    for (e = environ; *e; e++) {
        const char *eq;
        if (!env_is_last((const char **) environ, (int) (e - environ)))
            continue;
        eq = strchr(*e, '=');
        if (!eq)
            continue;
        if (!first)
            buf_puts(&b, ", ");
        first = 0;
        buf_put_json_string(&b, *e, (size_t) (eq - *e));
        buf_puts(&b, ": ");
        buf_put_json_string(&b, eq + 1, strlen(eq + 1));
    }
    buf_puts(&b, "}, \"log_path\": ");
    if (log_path)
        buf_put_json_string(&b, log_path, strlen(log_path));
    else
        buf_puts(&b, "null");
    buf_puts(&b, "}\n");
    *out_len = b.len;
    return b.p;
}

/* ------------------------------------------------------------------ */
/* minimal JSON reader for the zygote's fixed reply lines              */
/* ------------------------------------------------------------------ */
static const char *skip_ws(const char *p, const char *end)
{
    while (p < end && (*p == ' ' || *p == '\t' || *p == '\r' || *p == '\n'))
        p++;
    return p;
}

/* A JSON string at *p (must point at the opening quote). Returns a pointer
 * past the closing quote, or NULL. With out, writes the minimally unescaped
 * content (\n \r \t \b \f decoded; \" \\ \/ and \uXXXX kept as-is — enough
 * for log lines). */
static const char *json_string(const char *p, const char *end,
                               char *out, size_t outsz)
{
    size_t o = 0;

    if (p >= end || *p != '"')
        return NULL;
    p++;
    while (p < end && *p != '"') {
        char rep;
        if (*p == '\\' && p + 1 < end) {
            switch (p[1]) {
            case 'n': rep = '\n'; break;
            case 'r': rep = '\r'; break;
            case 't': rep = '\t'; break;
            case 'b': rep = '\b'; break;
            case 'f': rep = '\f'; break;
            default:  rep = p[1]; break;
            }
            if (out && o + 1 < outsz)
                out[o++] = rep;
            p += 2;
        } else {
            if (out && o + 1 < outsz)
                out[o++] = *p;
            p++;
        }
    }
    if (p >= end || *p != '"')
        return NULL;
    p++;
    if (out)
        out[o] = '\0';
    return p;
}

/* Find top-level member `key` in the object [p, end). The value's span is
 * returned via vstart/vend (for strings, vstart points at the opening
 * quote). Handles nesting and string escapes; NULL when the key is absent
 * or the text is malformed. */
static const char *json_member(const char *p, const char *end,
                               const char *key,
                               const char **vstart, const char **vend)
{
    char kbuf[128];

    p = skip_ws(p, end);
    if (p >= end || *p != '{')
        return NULL;
    p++;
    for (;;) {
        const char *kend, *vs, *ve;

        p = skip_ws(p, end);
        if (p >= end)
            return NULL;
        if (*p == '}')
            return NULL;
        kend = json_string(p, end, kbuf, sizeof kbuf);
        if (!kend)
            return NULL;
        p = skip_ws(kend, end);
        if (p >= end || *p != ':')
            return NULL;
        p = skip_ws(p + 1, end);
        vs = p;
        if (p < end && *p == '"') {
            ve = json_string(p, end, NULL, 0);
        } else if (p < end && (*p == '{' || *p == '[')) {
            char open = *p;
            char close = (open == '{') ? '}' : ']';
            int depth = 0;

            ve = p;
            while (ve < end) {
                if (*ve == '"') {
                    ve = json_string(ve, end, NULL, 0);
                    if (!ve)
                        return NULL;
                    continue;
                }
                if (*ve == open)
                    depth++;
                else if (*ve == close) {
                    depth--;
                    if (depth == 0) {
                        ve++;
                        break;
                    }
                }
                ve++;
            }
            if (!ve || ve > end)
                return NULL;
        } else {
            ve = p;
            while (ve < end && *ve != ',' && *ve != '}' && *ve != ']' &&
                   *ve != ' ' && *ve != '\t' && *ve != '\r' && *ve != '\n')
                ve++;
        }
        if (!ve)
            return NULL;
        if (strcmp(kbuf, key) == 0) {
            *vstart = vs;
            *vend = ve;
            return ve;
        }
        p = skip_ws(ve, end);
        if (p < end && *p == ',') {
            p++;
            continue;
        }
        return NULL;
    }
}

static int json_int(const char *s, const char *e, long long *out)
{
    char *endp;
    long long v;

    errno = 0;
    v = strtoll(s, &endp, 10);
    if (endp == s)
        return 0;
    endp = (char *) skip_ws((const char *) endp, e);
    if (endp != e || errno == ERANGE)
        return 0;
    *out = v;
    return 1;
}

typedef struct {
    char status[32];
    int has_status;
    char error[256];
    int has_error;
    long long pid, exit_code, exit_signal;
    int has_pid, has_exit_code, has_exit_signal;
} reply_t;

static void parse_reply(const char *line, size_t len, reply_t *r)
{
    const char *end = line + len;
    const char *vs, *ve;

    memset(r, 0, sizeof *r);
    /* json_member returns the value end on success (NULL on failure) and
     * writes the value span via vstart/vend — the return value must NOT
     * be assigned to vs, or the span start is lost. */
    if (json_member(line, end, "status", &vs, &ve)) {
        if (*vs == '"' && ve > vs + 1) {
            size_t n = (size_t) (ve - vs - 2);
            if (n >= sizeof r->status)
                n = sizeof r->status - 1;
            memcpy(r->status, vs + 1, n);
            r->status[n] = '\0';
            r->has_status = 1;
        }
    }
    if (json_member(line, end, "pid", &vs, &ve)
        && json_int(vs, ve, &r->pid))
        r->has_pid = 1;
    if (json_member(line, end, "exit_code", &vs, &ve)
        && json_int(vs, ve, &r->exit_code))
        r->has_exit_code = 1;
    if (json_member(line, end, "exit_signal", &vs, &ve)
        && json_int(vs, ve, &r->exit_signal))
        r->has_exit_signal = 1;
    if (json_member(line, end, "error", &vs, &ve) && *vs == '"') {
        /* vs points at the opening quote, ve past the closing one. */
        json_string(vs, ve, r->error, sizeof r->error);
        r->has_error = 1;
    }
}

/* ------------------------------------------------------------------ */
/* socket I/O: one deadline covers connect + send + first reply; the   */
/* relay wait afterwards blocks forever (differences list, item 1).    */
/* The fd stays non-blocking; every wait is a poll().                  */
/* ------------------------------------------------------------------ */
static double now_mono(void)
{
    struct timespec ts;

    clock_gettime(CLOCK_MONOTONIC, &ts);
    return (double) ts.tv_sec + (double) ts.tv_nsec / 1e9;
}

static int connect_deadline(const char *path, double deadline)
{
    struct sockaddr_un addr;
    struct pollfd pfd;
    socklen_t slen;
    int soerr = 0, fd, r;
    size_t pl;

    fd = socket(AF_UNIX, SOCK_STREAM, 0);
    if (fd < 0)
        return -1;
    memset(&addr, 0, sizeof addr);
    addr.sun_family = AF_UNIX;
    pl = strlen(path);
    if (pl >= sizeof addr.sun_path) {
        close(fd);
        errno = ENAMETOOLONG;
        return -1;
    }
    memcpy(addr.sun_path, path, pl);
    r = fcntl(fd, F_GETFL, 0);
    if (r >= 0)
        (void) fcntl(fd, F_SETFL, r | O_NONBLOCK);
    r = connect(fd, (struct sockaddr *) &addr, sizeof addr);
    if (r < 0) {
        if (errno != EINPROGRESS) {
            close(fd);
            return -1;
        }
        for (;;) {
            double rem = deadline - now_mono();
            int pr;

            if (rem <= 0.0) {
                close(fd);
                errno = ETIMEDOUT;
                return -1;
            }
            pfd.fd = fd;
            pfd.events = POLLOUT;
            pfd.revents = 0;
            pr = poll(&pfd, 1, (int) (rem * 1000.0));
            if (pr < 0) {
                if (errno == EINTR)
                    continue;
                close(fd);
                return -1;
            }
            if (pr == 0) {
                close(fd);
                errno = ETIMEDOUT;
                return -1;
            }
            break;
        }
        slen = sizeof soerr;
        if (getsockopt(fd, SOL_SOCKET, SO_ERROR, &soerr, &slen) < 0 ||
            soerr != 0) {
            int e = (soerr != 0) ? soerr : errno;
            close(fd);
            errno = e;
            return -1;
        }
    }
    return fd;
}

static int send_all_deadline(int fd, const char *buf, size_t len,
                             double deadline)
{
    size_t off = 0;

    while (off < len) {
        struct pollfd pfd;
        ssize_t w;
        double rem;
        int pr;

        rem = deadline - now_mono();
        if (rem <= 0.0) {
            errno = ETIMEDOUT;
            return -1;
        }
        pfd.fd = fd;
        pfd.events = POLLOUT;
        pfd.revents = 0;
        pr = poll(&pfd, 1, (int) (rem * 1000.0));
        if (pr < 0) {
            if (errno == EINTR)
                continue;
            return -1;
        }
        if (pr == 0) {
            errno = ETIMEDOUT;
            return -1;
        }
        w = send(fd, buf + off, len - off, 0);
        if (w < 0) {
            if (errno == EINTR || errno == EAGAIN || errno == EWOULDBLOCK)
                continue;
            return -1;   /* EPIPE and friends: a miss, the wrapper takes over */
        }
        off += (size_t) w;
    }
    return 0;
}

/* One '\n'-terminated line into buf (NUL-terminated), within the deadline.
 * 0 on success (*len = line length without the newline), -1 on timeout,
 * EOF, error or buffer overflow (a reply line is a few dozen bytes; the
 * overflow guard only fires on garbage). */
static int read_line_deadline(int fd, char *buf, size_t cap, size_t *len,
                              double deadline)
{
    size_t n = 0;

    for (;;) {
        const char *nl;
        struct pollfd pfd;
        ssize_t r;
        double rem;
        int pr;

        nl = (const char *) memchr(buf, '\n', n);
        if (nl) {
            *len = (size_t) (nl - buf);
            buf[*len] = '\0';
            return 0;
        }
        if (n + 1 >= cap)
            return -1;   /* overflow: treat as no usable reply */
        rem = deadline - now_mono();
        if (rem <= 0.0) {
            errno = ETIMEDOUT;
            return -1;
        }
        pfd.fd = fd;
        pfd.events = POLLIN;
        pfd.revents = 0;
        pr = poll(&pfd, 1, (int) (rem * 1000.0));
        if (pr < 0) {
            if (errno == EINTR)
                continue;
            return -1;
        }
        if (pr == 0) {
            errno = ETIMEDOUT;
            return -1;
        }
        r = recv(fd, buf + n, cap - n - 1, 0);
        if (r > 0) {
            n += (size_t) r;
            continue;
        }
        if (r == 0)
            return -1;   /* EOF before a full line */
        if (errno == EINTR || errno == EAGAIN || errno == EWOULDBLOCK)
            continue;
        return -1;
    }
}

/* One '\n'-terminated line, blocking forever (the relay wait). 0 on
 * success, -1 on EOF/error: contact with the zygote is lost. */
static int read_line_blocking(int fd, char *buf, size_t cap, size_t *len)
{
    size_t n = 0;

    for (;;) {
        const char *nl;
        struct pollfd pfd;
        ssize_t r;
        int pr;

        nl = (const char *) memchr(buf, '\n', n);
        if (nl) {
            *len = (size_t) (nl - buf);
            buf[*len] = '\0';
            return 0;
        }
        if (n + 1 >= cap) {
            /* Unreachable with the real zygote (fixed small relay lines);
             * drop the garbage and resync rather than grow without bound. */
            n = 0;
            continue;
        }
        pfd.fd = fd;
        pfd.events = POLLIN;
        pfd.revents = 0;
        pr = poll(&pfd, 1, -1);
        if (pr < 0) {
            if (errno == EINTR)
                continue;
            return -1;
        }
        r = recv(fd, buf + n, cap - n - 1, 0);
        if (r > 0) {
            n += (size_t) r;
            continue;
        }
        if (r == 0)
            return -1;
        if (errno == EINTR || errno == EAGAIN || errno == EWOULDBLOCK)
            continue;
        return -1;
    }
}

/* ------------------------------------------------------------------ */
/* signal forwarding (the shell's stop vocabulary) and the contact-loss */
/* degraded path.                                                      */
/* ------------------------------------------------------------------ */
static volatile sig_atomic_t g_child_pid = 0;

static void on_stop_signal(int sig)
{
    pid_t p = g_child_pid;

    if (p > 0)
        (void) kill(p, sig);   /* ESRCH: child gone; the relay ends us */
}

static void install_forwarders(void)
{
    struct sigaction sa;
    static const int signs[3] = { SIGTERM, SIGINT, SIGHUP };
    size_t i;

    memset(&sa, 0, sizeof sa);
    sa.sa_handler = on_stop_signal;
    sigemptyset(&sa.sa_mask);
    sa.sa_flags = SA_RESTART;
    for (i = 0; i < 3; i++)
        sigaction(signs[i], &sa, NULL);
}

/* Poll until the child disappears, then we are done (exit status lost —
 * see the header comment). Mirrors the Python client's _wait_proc_gone:
 * ANY failure of kill(pid, 0) counts as gone. */
static void wait_proc_gone(pid_t pid)
{
    for (;;) {
        struct timespec ts;

        if (kill(pid, 0) != 0)
            return;
        ts.tv_sec = 1;
        ts.tv_nsec = 0;
        while (nanosleep(&ts, &ts) < 0 && errno == EINTR)
            ;
    }
}

/* ------------------------------------------------------------------ */
/* the fallback stays as it is: exec the Python wrapper with            */
/* argv/cwd/env/stdio untouched. Sidecar next to us first (tests),     */
/* then /usr/bin. Returns only when NO wrapper could be exec'd.        */
/* ------------------------------------------------------------------ */
static int exec_wrapper(char **argv, char **environ)
{
    char exe[PATH_MAX];
    char cand[PATH_MAX];
    ssize_t n;
    char *slash;
    int e;

    n = readlink("/proc/self/exe", exe, sizeof exe - 1);
    if (n > 0 && (size_t) n < sizeof exe - 1) {
        exe[n] = '\0';
        slash = strrchr(exe, '/');
        if (slash) {
            snprintf(cand, sizeof cand, "%.*s/sugar-activity3.py",
                     (int) (slash - exe), exe);
            execve(cand, argv, environ);
        }
    }
    execve("/usr/bin/sugar-activity3.py", argv, environ);
    e = errno;
    log_line("cannot exec sugar-activity3.py (%s) — no fallback available\n",
             strerror(e));
    _exit(127);
}

/* ------------------------------------------------------------------ */
int main(int argc, char **argv, char **environ)
{
    const char *sock_env, *to_env, *dis;
    char sockbuf[64];
    char cwd[PATH_MAX];
    char target[PATH_MAX];
    char line[REPLY_BUF];
    double timeout = DEFAULT_TIMEOUT;
    double deadline;
    const char *sock = NULL;
    const char *log_path = NULL;
    char *req;
    size_t reqlen, len;
    reply_t r;
    pid_t child;
    int fd;

    (void) argc;   /* argv is walked to the NULL terminator, like execve */

    /* CPython ignores SIGPIPE; mirror it so a dead zygote surfaces as EPIPE
     * (a miss) instead of killing us. */
    signal(SIGPIPE, SIG_IGN);

    dis = getenv("SUGAR_ZYGOTE_DISABLE");
    if (dis && strcmp(dis, "1") == 0) {
        log_line("zygote miss (disabled by SUGAR_ZYGOTE_DISABLE) — normal launch\n");
        return exec_wrapper(argv, environ);
    }

    to_env = getenv("SUGAR_ZYGOTE_TIMEOUT");
    if (to_env) {
        char *endp;
        double v;

        errno = 0;
        v = strtod(to_env, &endp);
        if (endp != to_env && *endp == '\0' && !(errno == ERANGE) &&
            v > 0.0 && v <= MAX_TIMEOUT)
            timeout = v;
        /* anything else (garbage, 0, negative, NaN/inf, absurd) -> default,
         * like the Python client's ValueError -> 10 */
    }

    sock_env = getenv("SUGAR_ZYGOTE_SOCKET");
    if (sock_env && sock_env[0])
        sock = sock_env;
    else {
        snprintf(sockbuf, sizeof sockbuf, "/tmp/sugar-zygote-%d.sock",
                 (int) geteuid());
        sock = sockbuf;
    }

    /* fd 1's target: the shell's per-launch log (plain file paths only;
     * /dev/null, pipes, sockets and devices give null — the child then
     * keeps the zygote's stdio). Mirrors the Python client's _fd_target. */
    {
        ssize_t n = readlink("/proc/self/fd/1", target, sizeof target - 1);

        if (n > 0 && (size_t) n < sizeof target - 1) {
            target[n] = '\0';
            if (target[0] == '/' && strcmp(target, "/dev/null") != 0)
                log_path = target;
        }
    }

    if (!getcwd(cwd, sizeof cwd)) {
        log_line("zygote miss (getcwd: %s) — normal launch\n",
                 strerror(errno));
        return exec_wrapper(argv, environ);
    }

    deadline = now_mono() + timeout;
    fd = connect_deadline(sock, deadline);
    if (fd < 0) {
        int e = errno;
        log_line("zygote miss (connect: %s) — normal launch\n", strerror(e));
        return exec_wrapper(argv, environ);
    }

    req = build_request(argv, environ, cwd, log_path, &reqlen);
    if (send_all_deadline(fd, req, reqlen, deadline) < 0) {
        int e = errno;
        free(req);
        close(fd);
        log_line("zygote miss (send: %s) — normal launch\n", strerror(e));
        return exec_wrapper(argv, environ);
    }
    free(req);

    if (read_line_deadline(fd, line, sizeof line, &len, deadline) < 0) {
        close(fd);
        log_line("zygote miss (no reply from zygote: timeout/EOF) — normal launch\n");
        return exec_wrapper(argv, environ);
    }

    parse_reply(line, len, &r);
    if (strcmp(r.status, "ok") != 0) {
        close(fd);
        log_line("zygote miss (zygote error: %s) — normal launch\n",
                 r.has_error ? r.error : "none");
        return exec_wrapper(argv, environ);
    }
    if (!r.has_pid || r.pid <= 0 || r.pid > 0x7FFFFFFFLL) {
        close(fd);
        log_line("zygote miss (malformed reply: no pid) — normal launch\n");
        return exec_wrapper(argv, environ);
    }

    /* Hit: the connection now carries the exit relay. The marker line is
     * what the D26 harness (and build.sh's probe) grep for — keep its
     * shape. */
    child = (pid_t) r.pid;
    log_line("zygote hit, child pid %d (client %s)\n", (int) child,
             CLIENT_VERSION);
    g_child_pid = child;
    install_forwarders();

    for (;;) {
        reply_t m;

        if (read_line_blocking(fd, line, sizeof line, &len) < 0)
            break;   /* EOF/error: contact lost, the child is out there */
        parse_reply(line, len, &m);
        if (strcmp(m.status, "exited") != 0)
            continue;    /* defensive: skip anything else, like the client */

        if (m.has_exit_signal) {
            /* Faithful signal relay: die of the SAME signal the child died
             * of, so the shell's child_watch sees WIFSIGNALED(sig) exactly
             * as it would for a normally-launched activity. */
            int sig = (int) m.exit_signal;

            if (sig > 0 && sig <= MAX_SIGNAL) {
                struct sigaction dfl;

                memset(&dfl, 0, sizeof dfl);
                dfl.sa_handler = SIG_DFL;
                sigemptyset(&dfl.sa_mask);
                sigaction(sig, &dfl, NULL);
                (void) kill(getpid(), sig);
            }
            _exit(128 + sig);   /* reached only if delivery failed */
        }
        if (m.has_exit_code)
            _exit((int) m.exit_code);
        _exit(0);
    }

    /* Contact lost after a successful fork: stay alive exactly as long as
     * the child lives, then exit 0 (D21 §4.6, same as the Python client). */
    close(fd);
    wait_proc_gone(child);
    return 0;
}