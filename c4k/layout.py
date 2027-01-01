"""Coordinates shared by the Windows code, the installer and the launcher."""

from dataclasses import dataclass
import re

PRESETS = ("800x600", "1024x768", "1280x720", "1280x960", "1366x768",
           "1600x900", "1920x1080", "2560x1440", "3440x1440", "3840x2160")
DEFAULT = "3840x2160"


@dataclass(frozen=True)
class Layout:
    width: int
    height: int

    def __post_init__(self):
        if not (type(self.width) is type(self.height) is int
                and 800 <= self.width <= 3840 and 600 <= self.height <= 2160
                and (self.width | self.height) % 2 == 0):
            raise ValueError("Choose even dimensions from 800x600 through 3840x2160.")

    @classmethod
    def parse(cls, value):
        match = re.fullmatch(r"([1-9][0-9]{2,3})[xX]([1-9][0-9]{2,3})", value)
        if not match:
            raise ValueError("Use WIDTHxHEIGHT, for example 2560x1440.")
        return cls(*map(int, match.groups()))

    def __str__(self):
        return f"{self.width}x{self.height}"

    @property
    def filename(self):
        return self.executable()

    def executable(self, standalone=False):
        size = "" if str(self) == DEFAULT else f"-{self}"
        suffix = "-Standalone" if standalone else ""
        return f"Clash4K{size}{suffix}.exe"

    @property
    def offset(self):
        return (self.width - 640) // 2, (self.height - 480) // 2

    @property
    def tiles(self):
        # The original stone artwork occupies 32 px on each side and 16 above/below.
        return (self.width - 64) // 64, (self.height - 32) // 64

    @property
    def visible(self):
        return (self.width - 1) // 64, (self.height + 31) // 64

    @property
    def pixels(self):
        return self.width * self.height
