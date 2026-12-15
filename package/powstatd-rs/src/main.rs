// powstatd-rs -- Rust reference implementation of the WP-16 power-state pilot
// daemon (Instruction 43 B9 / Instruction 44 N7; the C twin using libdbus is
// powstatd). Build-only measurement flavour (v01rust): nothing starts this
// automatically -- no init script, no rcS entry. Card measurement comes later
// as a card item, per B9.
//
// The point of the pilot is the comparison: this file talks the D-Bus wire
// protocol BY HAND (std only, zero crates) so the report can weigh "Rust from
// scratch" against "C on libdbus" in source effort and binary size.
//
// Wire format notes (verified byte-for-byte against libdbus on the Pi's bus,
// 2026-12-15, and against the D-Bus specification 0.43):
//   * SASL: a leading NUL byte, then "AUTH EXTERNAL <hex-of-decimal-uid>\r\n"
//     (the credential is the hex encoding of the DECIMAL uid string -- uid
//     1000 -> "31303030" -- NOT the hex of the binary uid), wait for OK, then
//     BEGIN. Omitting the NUL gets the connection reset by dbus-daemon.
//   * Header fields array: ARRAY of STRUCT of (BYTE, VARIANT). Each field is
//     a struct -- ONE BYTE code, then the value marshalled AS A VARIANT
//     ({u8 sig-len}{sig chars}{nul}{value}) -- and every struct starts on an
//     8-byte boundary. The array length lives in the fixed header (bytes
//     12..15) and is NOT repeated on the wire; it excludes padding after the
//     last struct.
//   * SIGNATURE type: same as STRING but the length is ONE byte (max 255),
//     followed by the characters and a terminating nul.
//   * STRING/OBJECT_PATH: {u32 length}{bytes}{nul}, 4-aligned length.
//   * Body starts 8-byte aligned from the message start; dict entries (in
//     a{sv}) are structs and start on 8-byte boundaries too.
//
// Interface (identical wire behaviour to powstatd):
//   name      org.beetx.Powstat            (exits if already owned)
//   path      /org/beetx/Powstat
//   interface org.beetx.Powstat
//   method    GetState() -> a{sv}          keys omitted when unknown:
//             Present(b) State(s) Capacity(u) VoltageNow(i) CurrentNow(i)
//             PowerNow(i) TimeToEmpty(i) TimeToFull(i) Source(s)
//             State values: charging, discharging, fully-charged,
//             pending-charge, unknown (sysfs "status", as-is).
//             Source: ac (a Mains supply is online), battery, unknown.
//   org.freedesktop.DBus.Peer.Ping is answered (empty method_return); any
//   other method on our interface gets UnknownMethod.
//
// Access control: none in the pilot itself -- who may call/own is the bus
// policy's job. The daemon is system-bus-only by construction: it reads
// DBUS_SYSTEM_BUS_ADDRESS / the default system socket and never falls back
// to a session bus.
//
// sysfs units are passed through unchanged: voltage_now uV, current_now uA
// (negative = discharge on most supplies), power_now uW, time_to_*_now s.

use std::env;
use std::fs;
use std::io::{Read, Write};
use std::os::unix::net::UnixStream;
use std::path::{Path, PathBuf};
use std::process;

const BUS_NAME: &str = "org.beetx.Powstat";
const OBJ_PATH: &str = "/org/beetx/Powstat";
const IFACE: &str = "org.beetx.Powstat";
const DBUS_SVC: &str = "org.freedesktop.DBus";
const DBUS_OBJ: &str = "/org/freedesktop/DBus";
const PEER_IFACE: &str = "org.freedesktop.DBus.Peer";
const PS_DIR: &str = "/sys/class/power_supply";

// Message types (byte 1 of the fixed header).
const M_CALL: u8 = 1;
const M_RETURN: u8 = 2;
const M_ERROR: u8 = 3;

// Header-field codes: ONE byte each inside the fields array (see above).
const F_PATH: u8 = 1;
const F_INTERFACE: u8 = 2;
const F_MEMBER: u8 = 3;
const F_ERROR_NAME: u8 = 4;
const F_REPLY_SERIAL: u8 = 5;
const F_DESTINATION: u8 = 6;
const F_SENDER: u8 = 7;
const F_SIGNATURE: u8 = 8;
const F_UNIX_FDS: u8 = 9;

extern "C" {
    fn getuid() -> u32;
}

// ------------------------------------------------------------------ writer

// Little-endian wire writer with the D-Bus alignment rules. All buffers this
// module composes start on 8-byte boundaries (message bodies and the fields
// array do), so alignment relative to a buffer's start equals alignment
// relative to the message start.
struct W {
    v: Vec<u8>,
}

impl W {
    fn new() -> W {
        W { v: Vec::new() }
    }
    fn align(&mut self, n: usize) {
        while self.v.len() % n != 0 {
            self.v.push(0);
        }
    }
    fn u32(&mut self, x: u32) {
        self.align(4);
        self.v.extend_from_slice(&x.to_le_bytes());
    }
    // STRING / OBJECT_PATH: u32 length + bytes + terminating nul.
    fn s(&mut self, s: &str) {
        self.u32(s.len() as u32);
        self.v.extend_from_slice(s.as_bytes());
        self.v.push(0);
    }
    // SIGNATURE: same as STRING but the length is ONE byte (spec: "the same
    // as STRING except the length is a single byte"); alignment 1.
    fn sig(&mut self, s: &str) {
        debug_assert!(s.len() < 256);
        self.v.push(s.len() as u8);
        self.v.extend_from_slice(s.as_bytes());
        self.v.push(0);
    }

    // --- header-fields-array helpers ------------------------------------
    // Every field struct starts on an 8-byte boundary; the first one needs
    // no padding (the array starts at message offset 16).
    fn field_start(&mut self) {
        if !self.v.is_empty() {
            self.align(8);
        }
    }
    // String-valued field; PATH carries an OBJECT_PATH ('o') variant, the
    // rest a STRING ('s') variant.
    fn field_str(&mut self, code: u8, val: &str) {
        self.field_start();
        self.v.push(code);
        self.sig(if code == F_PATH { "o" } else { "s" });
        self.s(val);
    }
    // UINT32-valued field (REPLY_SERIAL, UNIX_FDS index).
    fn field_u32(&mut self, code: u8, val: u32) {
        self.field_start();
        self.v.push(code);
        self.sig("u");
        self.u32(val);
    }
    // SIGNATURE field: the value's own type is 'g'.
    fn field_signature(&mut self, val: &str) {
        self.field_start();
        self.v.push(F_SIGNATURE);
        self.sig("g");
        self.sig(val);
    }
}

fn le_u32(b: &[u8], off: usize) -> u32 {
    ((b[off] as u32)) | ((b[off + 1] as u32) << 8) | ((b[off + 2] as u32) << 16)
        | ((b[off + 3] as u32) << 24)
}

fn align4_pos(p: usize) -> usize {
    (p + 3) & !3
}

fn align8_pos(p: usize) -> usize {
    (p + 7) & !7
}

// Assemble one message: fixed 16-byte header, header-fields array (its byte
// length goes in the fixed header; it is not repeated on the wire), body
// (8-byte aligned from the message start).
fn message(mtype: u8, flags: u8, serial: u32, fields: &W, body: Option<&[u8]>) -> Vec<u8> {
    let mut out = W::new();
    out.v.push(b'l'); // endian
    out.v.push(mtype);
    out.v.push(flags);
    out.v.push(1); // version
    out.u32(body.map(|b| b.len() as u32).unwrap_or(0));
    out.u32(serial);
    out.u32(fields.v.len() as u32);
    out.v.extend_from_slice(&fields.v);
    out.align(8);
    if let Some(b) = body {
        out.v.extend_from_slice(b);
    }
    out.v
}

// a{sv} body from (key, value) pairs, in order.
enum Val {
    B(bool),
    U(u32),
    I(i32),
    S(String),
}

fn body_a_sv(entries: &[(String, Val)]) -> Vec<u8> {
    let mut inner = W::new();
    for (k, val) in entries {
        if !inner.v.is_empty() {
            inner.align(8); // dict entries are structs: 8-byte boundaries
        }
        inner.s(k); // key: 's'
        match val {
            // BOOLEAN marshals as UINT32 (0/1 only).
            Val::B(b) => {
                inner.sig("b");
                inner.u32(*b as u32);
            }
            Val::U(x) => {
                inner.sig("u");
                inner.u32(*x);
            }
            Val::I(x) => {
                inner.sig("i");
                inner.u32(*x as u32);
            }
            Val::S(s) => {
                inner.sig("s");
                inner.s(s);
            }
        }
    }
    let mut out = W::new();
    out.u32(inner.v.len() as u32); // array data length (no trailing padding)
    out.align(8); // padding to the element (struct) alignment
    out.v.extend_from_slice(&inner.v);
    out.v
}

// ------------------------------------------------------------------- reader

struct Msg {
    typ: u8,
    serial: u32,
    #[allow(dead_code)]
    reply_serial: Option<u32>,
    path: String,
    iface: String,
    member: String,
    sender: String,
    #[allow(dead_code)]
    error_name: String,
    body: Vec<u8>,
}

// Skip one BASIC-type value (signature char c) at pos. The bus never puts
// containers in header fields; anything unknown or overrunning yields None
// and the caller drops the connection (safe pilot behaviour).
fn skip_basic(buf: &[u8], pos: usize, c: u8) -> Option<usize> {
    match c {
        b'y' => Some(pos + 1),
        b'b' | b'u' | b'i' => {
            let p = align4_pos(pos);
            if p + 4 > buf.len() {
                None
            } else {
                Some(p + 4)
            }
        }
        b'x' | b't' | b'd' => {
            let p = (pos + 7) & !7;
            if p + 8 > buf.len() {
                None
            } else {
                Some(p + 8)
            }
        }
        b's' | b'o' => {
            let p = align4_pos(pos);
            if p + 4 > buf.len() {
                return None;
            }
            let n = le_u32(buf, p) as usize;
            let e = p + 4 + n + 1;
            if e > buf.len() {
                None
            } else {
                Some(e)
            }
        }
        b'g' => {
            if pos >= buf.len() {
                return None;
            }
            let n = buf[pos] as usize;
            let e = pos + 1 + n + 1; // length byte + chars + nul
            if e > buf.len() {
                None
            } else {
                Some(e)
            }
        }
        _ => None,
    }
}

// Walk one header field (struct: u8 code + variant) at pos. Returns the new
// position plus captured text/number for the fields the pilot cares about.
fn walk_field(buf: &[u8], pos: usize) -> Option<(usize, u8, Option<String>, Option<u32>)> {
    if pos >= buf.len() {
        return None;
    }
    let code = buf[pos];
    let mut p = pos + 1;
    if p >= buf.len() {
        return None;
    }
    let sl = buf[p] as usize; // variant signature length (u8)
    p += 1;
    if p + sl + 1 > buf.len() {
        return None;
    }
    let vsig = buf[p];
    p += sl + 1; // chars + nul
    let np = skip_basic(buf, p, vsig)?;
    let str_fields = matches!(
        code,
        F_PATH | F_INTERFACE | F_MEMBER | F_ERROR_NAME | F_DESTINATION | F_SENDER
    );
    let mut text = None;
    let mut num = None;
    if str_fields && (vsig == b's' || vsig == b'o') {
        let p4 = align4_pos(p);
        if p4 + 4 <= buf.len() {
            let n = le_u32(buf, p4) as usize;
            if p4 + 4 + n <= buf.len() {
                text = Some(String::from_utf8_lossy(&buf[p4 + 4..p4 + 4 + n]).into_owned());
            }
        }
    } else if (code == F_REPLY_SERIAL || code == F_UNIX_FDS) && vsig == b'u' {
        let p4 = align4_pos(p);
        if p4 + 4 <= buf.len() {
            num = Some(le_u32(buf, p4));
        }
    }
    // Field structs sit on 8-byte boundaries: pad past the value's end so
    // the next field (or the body) starts aligned. Trailing padding after
    // the LAST field is excluded from fields_len but present in the buffer,
    // so aligning here is always safe.
    Some((align8_pos(np), code, text, num))
}

// Parse a complete message buffer; None when malformed. NOTE: the fixed
// header carries the fields array's BYTE LENGTH, not a field count -- the
// reader walks fields until fields_len bytes are consumed.
fn parse_msg(buf: &[u8]) -> Option<Msg> {
    if buf.len() < 16 || buf[0] != b'l' || buf[3] != 1 {
        return None;
    }
    let body_len = le_u32(buf, 4) as usize;
    let serial = le_u32(buf, 8);
    let fields_end = 16 + le_u32(buf, 12) as usize;
    let mut pos = 16usize;
    let mut m = Msg {
        typ: buf[1],
        serial,
        reply_serial: None,
        path: String::new(),
        iface: String::new(),
        member: String::new(),
        sender: String::new(),
        error_name: String::new(),
        body: Vec::new(),
    };
    while pos < fields_end {
        let (np, code, text, num) = walk_field(buf, pos)?;
        if let Some(t) = text {
            match code {
                F_PATH => m.path = t,
                F_INTERFACE => m.iface = t,
                F_MEMBER => m.member = t,
                F_ERROR_NAME => m.error_name = t,
                F_SENDER => m.sender = t,
                _ => {}
            }
        }
        if code == F_REPLY_SERIAL {
            m.reply_serial = num;
        }
        pos = np;
    }
    pos = align8_pos(pos);
    if pos + body_len > buf.len() {
        return None;
    }
    m.body = buf[pos..pos + body_len].to_vec();
    Some(m)
}

// First element helper for the replies we parse (RequestName -> u32).
fn body_first_u32(body: &[u8]) -> Option<u32> {
    if body.len() < 4 {
        return None;
    }
    Some(le_u32(body, 0))
}

// Read messages until the reply or error for `serial` arrives. The bus
// broadcasts signals (NameOwnerChanged & co.) to every connection and a
// busy bus interleaves them with replies; libdbus filters by reply serial,
// so a hand-rolled client must too -- otherwise a signal can be mistaken
// for the pending reply (observed 2026-12-15: NameAcquired arrived in the
// same read as the Hello reply and broke name acquisition).
fn expect_reply(bus: &mut Bus, serial: u32) -> std::io::Result<Msg> {
    loop {
        let m = bus.read_msg()?;
        if m.reply_serial == Some(serial) && (m.typ == M_RETURN || m.typ == M_ERROR) {
            return Ok(m);
        }
    }
}

// --------------------------------------------------------------- bus client

struct Bus {
    s: UnixStream,
    buf: Vec<u8>,
}

impl Bus {
    fn fill(&mut self, want: usize) -> std::io::Result<()> {
        while self.buf.len() < want {
            let mut tmp = [0u8; 4096];
            let k = self.s.read(&mut tmp)?;
            if k == 0 {
                return Err(std::io::Error::new(
                    std::io::ErrorKind::UnexpectedEof,
                    "system bus closed the connection",
                ));
            }
            self.buf.extend_from_slice(&tmp[..k]);
        }
        Ok(())
    }

    fn send(&mut self, bytes: &[u8]) -> std::io::Result<()> {
        self.s.write_all(bytes)?;
        self.s.flush()
    }

    // One framed message, or blocking until one arrives.
    fn read_msg(&mut self) -> std::io::Result<Msg> {
        self.fill(16)?;
        if self.buf[0] != b'l' || self.buf[3] != 1 {
            return Err(std::io::Error::new(
                std::io::ErrorKind::InvalidData,
                "bad message header",
            ));
        }
        let body_len = le_u32(&self.buf, 4) as usize;
        let fields_end = 16 + le_u32(&self.buf, 12) as usize;
        let mut pos = 16usize;
        while pos < fields_end {
            let (np, _, _, _) = walk_field(&self.buf, pos)
                .ok_or_else(|| std::io::Error::new(std::io::ErrorKind::InvalidData, "bad header field"))?;
            pos = np;
        }
        pos = align8_pos(pos);
        self.fill(pos + body_len)?;
        let total = pos + body_len;
        let msg = parse_msg(&self.buf[..total]).ok_or_else(|| {
            std::io::Error::new(std::io::ErrorKind::InvalidData, "malformed message")
        })?;
        self.buf.drain(..total);
        Ok(msg)
    }
}

// SASL EXTERNAL handshake on the system bus (unix socket only -- the pilot's
// bus; DBUS_SYSTEM_BUS_ADDRESS is honoured when it names a unix:path=).
fn connect_and_auth() -> std::io::Result<Bus> {
    let addr = env::var("DBUS_SYSTEM_BUS_ADDRESS")
        .unwrap_or_else(|_| "unix:path=/var/run/dbus/system_bus_socket".to_string());
    let path = match addr.strip_prefix("unix:path=") {
        Some(p) => p.to_string(),
        None => {
            return Err(std::io::Error::new(
                std::io::ErrorKind::InvalidInput,
                "only unix:path= system-bus addresses are supported",
            ))
        }
    };
    let mut s = UnixStream::connect(path)?;
    // Leading NUL byte BEFORE the AUTH line: libdbus sends it and
    // dbus-daemon's auth state machine requires it (verified against the
    // Pi's bus 2026-12-15 -- omitting it gets the connection reset).
    s.write_all(b"\0")?;
    // SASL EXTERNAL credential = hex encoding of the DECIMAL uid string
    // (libdbus wire format: uid 1000 -> "31303030"; NOT the hex of the
    // binary uid -- dbus-daemon hex-decodes then parses as decimal).
    let uid_hex: String = unsafe { getuid() }
        .to_string()
        .bytes()
        .map(|b| format!("{:02x}", b))
        .collect();
    let cred = format!("AUTH EXTERNAL {}\r\n", uid_hex);
    s.write_all(cred.as_bytes())?;
    s.flush()?;
    // Read server verdict lines. A leading bare "AUTH" is the server prompt;
    // answer it with the same credential line.
    let mut pending: Vec<u8> = Vec::new();
    loop {
        // extract a full line
        let line = loop {
            if let Some(idx) = pending.iter().position(|&b| b == b'\n') {
                let l: Vec<u8> = pending.drain(..=idx).collect();
                break String::from_utf8_lossy(&l).trim().to_string();
            }
            let mut tmp = [0u8; 256];
            let k = s.read(&mut tmp)?;
            if k == 0 {
                return Err(std::io::Error::new(
                    std::io::ErrorKind::UnexpectedEof,
                    "bus closed during auth",
                ));
            }
            pending.extend_from_slice(&tmp[..k]);
        };
        if line.starts_with("OK") {
            break;
        }
        if line.starts_with("REJECTED") {
            return Err(std::io::Error::new(
                std::io::ErrorKind::PermissionDenied,
                format!("SASL rejected: {}", line),
            ));
        }
        if line.starts_with("AUTH") {
            s.write_all(cred.as_bytes())?;
            s.flush()?;
        }
        // other lines (DATA, ERROR, ...) are not expected here; ignore
    }
    s.write_all(b"BEGIN\r\n")?;
    s.flush()?;
    Ok(Bus { s, buf: Vec::new() })
}

// ------------------------------------------------------------------- /sys

fn read_i64(dir: &Path, file: &str) -> Option<i64> {
    fs::read_to_string(dir.join(file))
        .ok()
        .and_then(|v| v.trim().parse::<i64>().ok())
}

// Same keys, same order, same omission rules as the C daemon.
fn scan_power() -> Vec<(String, Val)> {
    let mut out: Vec<(String, Val)> = Vec::new();
    let rd = match fs::read_dir(PS_DIR) {
        Ok(r) => r,
        Err(_) => {
            out.push(("Source".to_string(), Val::S("unknown".to_string())));
            return out;
        }
    };
    let mut batt: Option<PathBuf> = None;
    let mut mains_online = false;
    for e in rd.flatten() {
        let p = e.path();
        let ty = match fs::read_to_string(p.join("type")) {
            Ok(t) => t.trim().to_string(),
            Err(_) => continue,
        };
        if ty == "Mains" {
            if read_i64(&p, "online").unwrap_or(0) != 0 {
                mains_online = true;
            }
        } else if ty == "Battery" && batt.is_none() {
            batt = Some(p);
        }
    }
    let have_batt = batt.is_some();
    if let Some(bp) = batt {
        // No "present" file => assume present (most supplies lack it).
        let present = read_i64(&bp, "present").map(|v| v != 0).unwrap_or(true);
        out.push(("Present".to_string(), Val::B(present)));
        let state = fs::read_to_string(bp.join("status"))
            .ok()
            .map(|v| v.trim().to_string())
            .filter(|v| !v.is_empty())
            .unwrap_or_else(|| "unknown".to_string());
        out.push(("State".to_string(), Val::S(state)));
        if let Some(c) = read_i64(&bp, "capacity") {
            out.push(("Capacity".to_string(), Val::U(c as u32)));
        }
        if let Some(v) = read_i64(&bp, "voltage_now") {
            out.push(("VoltageNow".to_string(), Val::I(v as i32)));
        }
        if let Some(v) = read_i64(&bp, "current_now") {
            out.push(("CurrentNow".to_string(), Val::I(v as i32)));
        }
        if let Some(v) = read_i64(&bp, "power_now") {
            out.push(("PowerNow".to_string(), Val::I(v as i32)));
        }
        if let Some(v) = read_i64(&bp, "time_to_empty_now") {
            out.push(("TimeToEmpty".to_string(), Val::I(v as i32)));
        }
        if let Some(v) = read_i64(&bp, "time_to_full_now") {
            out.push(("TimeToFull".to_string(), Val::I(v as i32)));
        }
    }
    let src = if mains_online {
        "ac"
    } else if have_batt {
        "battery"
    } else {
        "unknown"
    };
    out.push(("Source".to_string(), Val::S(src.to_string())));
    out
}

// -------------------------------------------------------------------- main

fn main() {
    let mut bus = match connect_and_auth() {
        Ok(b) => b,
        Err(e) => {
            eprintln!("powstatd-rs: system bus: {}", e);
            process::exit(1);
        }
    };
    let mut serial: u32 = 1;

    // Hello (mandatory before any other method).
    serial += 1;
    let mut f = W::new();
    f.field_str(F_PATH, DBUS_OBJ);
    f.field_str(F_INTERFACE, DBUS_SVC);
    f.field_str(F_MEMBER, "Hello");
    f.field_str(F_DESTINATION, DBUS_SVC);
    if bus.send(&message(M_CALL, 0, serial, &f, None)).is_err() {
        eprintln!("powstatd-rs: cannot send Hello");
        process::exit(1);
    }
    match expect_reply(&mut bus, serial) {
        Ok(m) if m.typ == M_RETURN => {}
        Ok(m) => {
            eprintln!("powstatd-rs: Hello rejected: {}", m.error_name);
            process::exit(1);
        }
        Err(e) => {
            eprintln!("powstatd-rs: Hello failed: {}", e);
            process::exit(1);
        }
    }

    // RequestName(name, flags=0). Reply 1 = primary owner.
    serial += 1;
    let mut body = W::new();
    body.s(BUS_NAME);
    body.u32(0);
    let mut f = W::new();
    f.field_str(F_PATH, DBUS_OBJ);
    f.field_str(F_INTERFACE, DBUS_SVC);
    f.field_str(F_MEMBER, "RequestName");
    f.field_str(F_DESTINATION, DBUS_SVC);
    f.field_signature("su");
    if bus.send(&message(M_CALL, 0, serial, &f, Some(&body.v))).is_err() {
        eprintln!("powstatd-rs: cannot send RequestName");
        process::exit(1);
    }
    match expect_reply(&mut bus, serial) {
        Ok(m) if m.typ == M_RETURN => {
            let r = body_first_u32(&m.body).unwrap_or(0);
            if r != 1 {
                eprintln!(
                    "powstatd-rs: {} is already owned (reply {}) -- exiting",
                    BUS_NAME, r
                );
                process::exit(1);
            }
        }
        Ok(m) => {
            eprintln!("powstatd-rs: RequestName rejected: {}", m.error_name);
            process::exit(1);
        }
        Err(e) => {
            eprintln!("powstatd-rs: RequestName failed: {}", e);
            process::exit(1);
        }
    }

    eprintln!(
        "powstatd-rs: owning {} at {} (GetState -> a{{sv}}); pid {}",
        BUS_NAME,
        OBJ_PATH,
        process::id()
    );

    // Method-only service: serve until the bus goes away.
    loop {
        let m = match bus.read_msg() {
            Ok(m) => m,
            Err(_) => break, // EOF / I/O error: the bus is gone
        };
        if m.typ != M_CALL {
            continue; // signals and stray replies: nothing subscribed, ignore
        }
        // Every reply/error carries REPLY_SERIAL = the call's serial, so
        // clients can correlate (a reply without it leaves them hanging).
        let mut f = W::new();
        f.field_str(F_DESTINATION, &m.sender);
        f.field_u32(F_REPLY_SERIAL, m.serial);
        let reply: Vec<u8> = if m.iface == PEER_IFACE && m.member == "Ping" {
            message(M_RETURN, 1, { serial += 1; serial }, &f, None)
        } else if m.iface == IFACE && m.member == "GetState" {
            let body = body_a_sv(&scan_power());
            f.field_str(F_PATH, OBJ_PATH);
            f.field_str(F_INTERFACE, IFACE);
            f.field_str(F_MEMBER, "GetState");
            f.field_signature("a{sv}");
            message(M_RETURN, 1, { serial += 1; serial }, &f, Some(&body))
        } else {
            // Unknown method: named error reply WITH a message body, so
            // clients see the same text libdbus sends ("no such method")
            // instead of just the bare error name.
            f.field_str(F_ERROR_NAME, "org.freedesktop.DBus.Error.UnknownMethod");
            f.field_signature("s");
            let mut body = W::new();
            body.s("no such method");
            serial += 1;
            message(M_ERROR, 1, serial, &f, Some(&body.v))
        };
        if bus.send(&reply).is_err() {
            break;
        }
    }
}