"""Clash4K graphical builder. Launch only the selected, verified copy."""

import os
from pathlib import Path
import subprocess
import sys

from .__main__ import find_game
from .install import install, regular
from .layout import DEFAULT, PRESETS, Layout


def best_fit(width, height):
    """Use physical pixels, limited to the engine's even dimensions."""
    return Layout(min(3840, width & ~1), min(2160, height & ~1))


def desktop():
    if os.name == "nt":
        import ctypes
        user = ctypes.windll.user32
        user.SetProcessDPIAware()
        return user.GetSystemMetrics(0), user.GetSystemMetrics(1)
    return None


def run_action(folder, size, action, replace=False, saves=False, standalone=False):
    if not folder.strip():
        raise ValueError("Choose the folder containing clash95.exe.")
    game = Path(folder).expanduser().resolve()
    layout = Layout.parse(size.strip())
    if action not in ("build", "verify", "play"):
        raise ValueError("Choose a build or verification action.")
    if action == "play":
        if sys.platform != "win32":
            raise ValueError("Start the game on Windows.")
        if not regular(game / "DATA", True) or not regular(game / "DATA" / "GFX3.RES"):
            raise ValueError("Select the installed GOG game. DATA\\GFX3.RES is missing.")

    name = layout.executable(standalone)
    if action == "verify":
        install(game, [layout], verify=True, standalone=standalone)
        extra = "" if standalone else " and Clash4K.dll"
        return f"Verified {name}{extra}."
    install(game, [layout], replace=replace, import_saves=saves, standalone=standalone)
    if action == "play":
        subprocess.Popen([str(game / name)], cwd=game)
        return f"Started {name}."
    return f"{name} is ready in the game folder."


class Launcher:
    def __init__(self, window, screen=None):
        import tkinter as tk
        from tkinter import ttk

        self.window = window
        self.screen = screen
        self.folder = tk.StringVar(window, str(find_game()))
        self.resolution = tk.StringVar(window, DEFAULT)
        self.load_dll = tk.BooleanVar(window, True)
        self.saves = tk.BooleanVar(window)
        self.replace = tk.BooleanVar(window)
        self.summary = tk.StringVar(window)
        self.status = tk.StringVar(window, "Your original game and saves stay in place.")
        window.title("Clash4K")
        window.columnconfigure(0, weight=1)
        window.resizable(True, False)
        panel = ttk.Frame(window, padding=(22, 16, 22, 18))
        panel.grid(sticky="nsew")
        panel.columnconfigure(0, weight=1)

        ttk.Label(panel, text="Clash4K", font=("Segoe UI", 19, "bold")).grid(sticky="w")
        ttk.Label(panel, text="English GOG edition  /  Windows").grid(sticky="w", pady=(0, 16))
        ttk.Label(panel, text="Game folder").grid(sticky="w")
        path = ttk.Frame(panel)
        path.grid(sticky="ew", pady=(4, 12))
        path.columnconfigure(0, weight=1)
        ttk.Entry(path, textvariable=self.folder, width=54).grid(row=0, column=0, sticky="ew")
        ttk.Button(path, text="Browse…", command=self.browse).grid(row=0, column=1, padx=(8, 0))

        ttk.Label(panel, text="Resolution in pixels").grid(sticky="w")
        settings = ttk.Frame(panel)
        settings.grid(sticky="ew", pady=(4, 5))
        self.choices = ttk.Combobox(settings, textvariable=self.resolution, values=PRESETS,
                                    width=17)
        self.choices.grid(row=0, column=0, sticky="w")
        if screen:
            ttk.Button(settings, text="Best fit", command=self.fit).grid(row=0, column=1,
                                                                        padx=(8, 12))
            ttk.Label(settings, text=f"Desktop   {screen[0]} × {screen[1]}").grid(row=0, column=2)
        ttk.Label(panel, textvariable=self.summary).grid(sticky="w", pady=(0, 14))
        ttk.Checkbutton(panel, text="Load Clash4K.dll at startup",
                        variable=self.load_dll).grid(sticky="w", pady=(0, 4))
        ttk.Checkbutton(panel, text="Copy original saves into empty Clash4K slots",
                        variable=self.saves).grid(sticky="w")
        ttk.Checkbutton(panel, text="Update older copies if their files are unchanged",
                        variable=self.replace).grid(sticky="w", pady=(4, 0))
        ttk.Separator(panel).grid(sticky="ew", pady=14)
        actions = ttk.Frame(panel)
        actions.grid(sticky="ew")
        actions.columnconfigure(3, weight=1)
        self.buttons = {}
        options = [("build", "Build copy"), ("verify", "Verify")]
        if sys.platform == "win32":
            options.insert(0, ("play", "Build and play"))
        for i, (name, title) in enumerate(options):
            button = ttk.Button(actions, text=title, command=lambda key=name: self.execute(key))
            button.grid(row=0, column=i, padx=(0, 8))
            self.buttons[name] = button
        self.message = ttk.Label(panel, textvariable=self.status, wraplength=480)
        self.message.grid(sticky="ew", pady=(12, 0))
        self.resolution.trace_add("write", self.preview)
        self.load_dll.trace_add("write", self.preview)
        if screen:
            self.fit()
        self.preview()
        window.update_idletasks()
        window.minsize(window.winfo_reqwidth(), window.winfo_reqheight())

    def preview(self, *_):
        try:
            layout = Layout.parse(self.resolution.get().strip())
        except ValueError:
            self.summary.set("Use an even size from 800x600 through 3840x2160.")
            return
        cols, rows = layout.tiles
        name = layout.executable(standalone=not self.load_dll.get())
        self.summary.set(f"{cols} × {rows} full map tiles    /    {name}")

    def browse(self):
        from tkinter.filedialog import askdirectory
        folder = askdirectory(parent=self.window, title="Choose the folder with clash95.exe",
                              initialdir=self.folder.get(), mustexist=True)
        if folder:
            self.folder.set(folder)

    def fit(self):
        try:
            self.resolution.set(str(best_fit(*self.screen)))
        except ValueError as error:
            self.resolution.set("")
            self.status.set(str(error))

    def execute(self, action):
        self.status.set("Checking the original and the selected files…")
        self.message.configure(foreground="")
        for button in self.buttons.values():
            button.state(["disabled"])
        self.window.update_idletasks()
        try:
            result = run_action(self.folder.get(), self.resolution.get(), action,
                                self.replace.get(), self.saves.get(), not self.load_dll.get())
        except (OSError, ValueError) as error:
            self.message.configure(foreground="#922b1e")
            self.status.set(str(error))
        else:
            self.status.set(result)
            if action == "play":
                self.window.iconify()
        finally:
            for button in self.buttons.values():
                button.state(["!disabled"])


def main():
    import tkinter as tk

    screen = desktop()
    root = tk.Tk()
    Launcher(root, screen)
    root.mainloop()
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
