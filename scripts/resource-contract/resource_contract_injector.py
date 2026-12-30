# SPDX-FileCopyrightText: 2025-2026 rezky_nightky (oxyzenQ)
# SPDX-License-Identifier: AGPL-3.0-only OR Commercial
# OS: Linux only — zylaxion is a Linux eBPF tool; no other OS is supported.
#
# The uinput injector of the realtime resource contract harness, split
# from resource_contract.py when the ruff format pass grew that file past
# the scripts LOC cap (one stage family per module, the cap's own policy).
# One uinput virtual keyboard typing at a wall-clock rate until stopped —
# the proven storm shape the active phase drives.
#
# Usage: imported by resource_contract.py (a same-directory sibling; no
# package). Nothing here runs on its own.

from __future__ import annotations

import os
import threading

# The same-directory siblings (no package): the proc family's clock.
from resource_contract_proc import now  # noqa: E402

UI_SET_EVBIT = 0x40045564
UI_SET_KEYBIT = 0x40045565
UI_DEV_CREATE = 0x5501
UI_DEV_DESTROY = 0x5502
EV_SYN = 0x00
EV_KEY = 0x01
INJECT_KEYS = (30, 31, 32, 33, 34, 35, 36)  # KEY_A..KEY_G


class Injector:
    """One uinput virtual keyboard typing at a wall-clock rate until
    stopped. The setup and event formats are the exact bytes the
    supermassive storm verified live, carried here so the resource
    contract drives the same kernel input path the E2E drives."""

    def __init__(self, name: str, rate_per_writer: float) -> None:
        self.name = name
        self.period = 1.0 / rate_per_writer if rate_per_writer > 0 else 0.2
        self.fd = -1
        self.stop = threading.Event()
        self.thread: threading.Thread | None = None
        self.error = ""
        self.presses = 0

    def start(self) -> bool:
        try:
            import fcntl

            self.fd = os.open("/dev/uinput", os.O_WRONLY | os.O_NONBLOCK)
            for label, req, arg in (
                ("UI_SET_EVBIT EV_KEY", UI_SET_EVBIT, EV_KEY),
                ("UI_SET_EVBIT EV_SYN", UI_SET_EVBIT, EV_SYN),
            ):
                try:
                    fcntl.ioctl(self.fd, req, arg)
                except OSError as exc:
                    raise OSError(f"{label}: {exc}") from exc
            for key in INJECT_KEYS:
                try:
                    fcntl.ioctl(self.fd, UI_SET_KEYBIT, key)
                except OSError as exc:
                    raise OSError(f"UI_SET_KEYBIT {key}: {exc}") from exc
            os.write(self.fd, self._user_dev())
            fcntl.ioctl(self.fd, UI_DEV_CREATE)
        except (OSError, ImportError) as exc:
            self.error = f"{type(exc).__name__}: {exc}"
            if self.fd >= 0:
                os.close(self.fd)
                self.fd = -1
            return False
        self.thread = threading.Thread(target=self._type_loop, daemon=True)
        self.thread.start()
        return True

    @staticmethod
    def _user_dev() -> bytes:
        """struct uinput_user_dev — 1116 bytes exact, the shape the
        first live injection validated."""
        import struct

        setup = struct.pack(
            "80sHHHHI" + "64I" * 4,
            b"zylaxion-resource-contract",
            0x06,  # BUS_VIRTUAL
            0x1A,  # id.vendor
            0x5A,  # id.product
            0x01,  # id.version
            0,  # ff_effects_max
            *([0] * 256),
        )
        assert len(setup) == 1116, f"uinput_user_dev is {len(setup)} bytes"
        return setup

    @staticmethod
    def _emit(fd: int, ev_type: int, code: int, value: int) -> None:
        """struct input_event, 64-bit shape — 24 bytes, the kernel
        timestamps it on write."""
        import struct

        os.write(fd, struct.pack("qqHHi", 0, 0, ev_type, code, value))

    def _type_loop(self) -> None:
        """The deadline-scheduled writer: the next press lands on the
        wall-clock grid (never sleep-accumulated drift), each press
        and release rides one SYN frame."""
        idx = 0
        while not self.stop.is_set():
            nxt = now() + self.period
            try:
                self._emit(self.fd, EV_KEY, INJECT_KEYS[idx % len(INJECT_KEYS)], 1)
                self._emit(self.fd, EV_SYN, 0, 0)
                self.presses += 1
                rel_deadline = now() + self.period / 4.0
                rest = rel_deadline - now()
                if rest > 0:
                    self.stop.wait(rest)
                self._emit(self.fd, EV_KEY, INJECT_KEYS[idx % len(INJECT_KEYS)], 0)
                self._emit(self.fd, EV_SYN, 0, 0)
            except OSError as exc:
                self.error = f"{type(exc).__name__}: {exc}"
                return
            idx += 1
            rest = nxt - now()
            if rest > 0:
                self.stop.wait(rest)

    def shutdown(self) -> None:
        self.stop.set()
        if self.thread is not None:
            self.thread.join(timeout=5)
        if self.fd >= 0:
            try:
                import fcntl

                fcntl.ioctl(self.fd, UI_DEV_DESTROY)
                os.close(self.fd)
            except OSError:
                pass
            self.fd = -1
