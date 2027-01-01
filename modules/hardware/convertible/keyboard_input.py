"""The Wayland side of the on-screen keyboard.

Quickshell cannot speak the input-method protocol, so it runs this and talks to
it in lines of JSON.

Printed here:
    {"event": "ready"}
    {"event": "focus", "active": true, "purpose": 0, "hint": 0}
    {"event": "unavailable"}        another input method is already running
Read from stdin:
    {"down": 30, "mods": 1}         press a key (Linux key code, modifier mask)
    {"up": 30}
    {"text": "é"}                   type text that has no key
"""

import json
import os
import select
import sys
import time

from pywayland.client import Display

from keyboard_protocols.input_method_unstable_v2 import ZwpInputMethodManagerV2
from keyboard_protocols.virtual_keyboard_unstable_v1 import ZwpVirtualKeyboardManagerV1
from keyboard_protocols.wayland import WlSeat

KEYMAP_FORMAT_XKB_V1 = 1
RELEASED, PRESSED = 0, 1


def tell(**message):
    print(json.dumps(message), flush=True)


class Connection:
    """A Wayland connection, with the seat and one manager bound."""

    def __init__(self, kind):
        self.display = Display()
        self.display.connect()
        self.found = {}
        self.kinds = (WlSeat, kind)
        registry = self.display.get_registry()
        registry.dispatcher["global"] = self.on_global
        self.display.roundtrip()
        for wanted in self.kinds:
            if wanted.name not in self.found:
                sys.exit(f"the compositor lacks {wanted.name}")
        self.seat = self.found[WlSeat.name]
        self.manager = self.found[kind.name]

    def on_global(self, registry, name, interface, _version):
        for kind in self.kinds:
            if interface == kind.name:
                self.found[interface] = registry.bind(name, kind, 1)


class Keyboard:
    def __init__(self, keymap_path):
        self.running = True

        # Keys get a connection of their own. Umbriel takes keys on the input
        # method's connection for echoes, and then a tap on Super does nothing.
        self.typing = Connection(ZwpVirtualKeyboardManagerV1)
        self.keys = self.typing.manager.create_virtual_keyboard(self.typing.seat)
        self.send_keymap(keymap_path)
        self.held = {}  # key code -> modifier mask it was pressed with

        self.focus = Connection(ZwpInputMethodManagerV2)
        # Changes arrive one by one and only count once "done" is sent.
        self.pending = {"active": False, "purpose": 0, "hint": 0}
        self.current = dict(self.pending)
        self.serial = 0
        self.method = self.focus.manager.get_input_method(self.focus.seat)
        self.method.dispatcher["activate"] = self.on_activate
        self.method.dispatcher["deactivate"] = self.on_deactivate
        self.method.dispatcher["content_type"] = self.on_content_type
        self.method.dispatcher["done"] = self.on_done
        self.method.dispatcher["unavailable"] = self.on_unavailable
        self.focus.display.roundtrip()
        if self.running:
            tell(event="ready")

    def send_keymap(self, path):
        with open(path, "rb") as file:
            keymap = file.read() + b"\0"
        fd = os.memfd_create("keymap", os.MFD_CLOEXEC)
        os.write(fd, keymap)
        self.keys.keymap(KEYMAP_FORMAT_XKB_V1, fd, len(keymap))
        self.typing.display.flush()
        os.close(fd)

    def on_activate(self, _method):
        self.pending = {"active": True, "purpose": 0, "hint": 0}

    def on_deactivate(self, _method):
        self.pending["active"] = False

    def on_content_type(self, _method, hint, purpose):
        self.pending.update(hint=int(hint), purpose=int(purpose))

    def on_done(self, _method):
        self.serial += 1
        if self.pending != self.current:
            self.current = dict(self.pending)
            tell(event="focus", **self.current)

    def on_unavailable(self, _method):
        tell(event="unavailable")
        self.running = False

    def key(self, code, state):
        milliseconds = time.monotonic_ns() // 1_000_000 & 0xFFFFFFFF
        self.keys.key(milliseconds, code, state)

    def press(self, code, mods):
        self.release(code)
        self.held[code] = mods
        self.keys.modifiers(mods, 0, 0, 0)
        self.key(code, PRESSED)

    def release(self, code):
        if code not in self.held:
            return
        del self.held[code]
        self.key(code, RELEASED)
        # Another finger may still be down.
        self.keys.modifiers(next(reversed(self.held.values()), 0), 0, 0, 0)

    def type_text(self, text):
        if self.current["active"]:
            self.method.commit_string(text)
            self.method.commit(self.serial)

    def handle(self, line):
        try:
            message = json.loads(line)
            if "down" in message:
                self.press(int(message["down"]), int(message.get("mods", 0)))
            elif "up" in message:
                self.release(int(message["up"]))
            elif "text" in message:
                self.type_text(str(message["text"]))
        except (ValueError, TypeError, AttributeError) as error:
            print(f"ignored {line!r}: {error}", file=sys.stderr, flush=True)

    def run(self):
        displays = {c.display.get_fd(): c.display for c in (self.typing, self.focus)}
        buffer = b""
        while self.running:
            for display in displays.values():
                display.flush()
            ready, _, _ = select.select([*displays, 0], [], [])
            for fd in ready:
                if fd in displays:
                    displays[fd].dispatch(block=True)
            if 0 in ready:
                data = os.read(0, 65536)
                if not data:  # the keyboard has gone away
                    break
                *lines, buffer = (buffer + data).split(b"\n")
                for line in filter(None, lines):
                    self.handle(line)
        for code in list(self.held):
            self.release(code)
        for display in displays.values():
            display.roundtrip()
            display.disconnect()


if __name__ == "__main__":
    Keyboard(os.environ["KEYBOARD_KEYMAP"]).run()
