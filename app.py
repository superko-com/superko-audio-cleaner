import gi

gi.require_version("Gtk", "3.0")
from gi.repository import Gtk, GLib, Gdk
from pathlib import Path
import subprocess, threading, tempfile, json, time, shutil

BASE = Path.home() / "Superko-Audio-Cleaner"
BASE.mkdir(exist_ok=True)
CFG = BASE / "settings_v5.json"
HERE = Path(__file__).resolve().parent
PROFILES = {
    "Gentle": (120, 250, 20, 25),
    "Standard": (80, 250, 40, 25),
    "Aggressive": (50, 250, 60, 25),
}


class App(Gtk.Window):
    def __init__(self):
        super().__init__(title="Superko Audio Cleaner · 5.4.0")
        self.set_default_size(900, 680)
        self.set_border_width(20)
        self.set_icon_from_file(str(HERE / "icon.svg"))
        self.set_wmclass(
            "superko-audio-cleaner-v5", "superko-audio-cleaner-v5"
        )
        self.src = None
        self.result = None
        self.busy = False
        self.player = None
        self.position = 0
        self.duration = 0
        self.playpath = None
        self.jobs = []
        self.batchdir = None
        self.tmp = tempfile.TemporaryDirectory(prefix="superko-v5-")
        try:
            self.cfg = json.loads(CFG.read_text())
        except Exception:
            self.cfg = {}
        self.lastdir = self.cfg.get("lastdir", str(Path.home() / "Downloads"))
        box = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=7)
        self.add(box)
        title = Gtk.Label()
        title.set_markup(
            '<span size="xx-large" weight="bold">Superko Audio Cleaner</span>'
        )
        title.set_xalign(0)
        box.pack_start(title, False, False, 0)
        row = self.row(box)
        self.label(row, "Local voice cleanup · Superko / Juperko")
        self.button(row, "About & Credits", self.about)
        row = self.row(box)
        self.file = Gtk.Entry()
        self.file.set_editable(False)
        self.file.set_placeholder_text("Choose or drop an audio file")
        row.pack_start(self.file, True, True, 0)
        self.button(row, "Choose audio", self.choose)
        row = self.row(box)
        self.label(row, "Language")
        self.lang = Gtk.ComboBoxText()
        [self.lang.append_text(x) for x in ("Czech", "English")]
        self.lang.set_active(1 if self.cfg.get("lang") == "English" else 0)
        row.pack_start(self.lang, False, False, 0)
        self.label(row, "Profile")
        self.profile = Gtk.ComboBoxText()
        [self.profile.append_text(x) for x in (*PROFILES, "Custom")]
        self.profile.set_active(1)
        row.pack_start(self.profile, False, False, 0)
        row = self.row(box)
        self.label(row, "Original transcript")
        self.button(row, "Load text file", self.loadtext)
        sc = Gtk.ScrolledWindow()
        sc.set_shadow_type(Gtk.ShadowType.IN)
        self.text = Gtk.TextView()
        self.text.set_wrap_mode(Gtk.WrapMode.WORD_CHAR)
        self.text.set_left_margin(12)
        self.text.set_right_margin(12)
        self.text.set_top_margin(10)
        sc.add(self.text)
        box.pack_start(sc, True, True, 0)
        grid = Gtk.Grid(column_spacing=12, row_spacing=6)
        box.pack_start(grid, False, False, 0)
        self.params = []
        for i, (name, v, lo, hi) in enumerate(
            zip(
                (
                    "Word protection (ms)",
                    "Minimum pause (ms)",
                    "Reduction (dB)",
                    "Fade (ms)",
                ),
                self.cfg.get("params", PROFILES["Standard"]),
                (0, 50, 0, 0),
                (500, 5000, 100, 500),
            )
        ):
            l = Gtk.Label(label=name)
            l.set_xalign(0)
            grid.attach(l, i, 0, 1, 1)
            spin = Gtk.SpinButton.new_with_range(lo, hi, 1)
            spin.set_value(v)
            spin.set_hexpand(True)
            grid.attach(spin, i, 1, 1, 1)
            self.params.append(spin)
        self.profile.set_active(
            next(
                (
                    i
                    for i, v in enumerate(PROFILES.values())
                    if list(v) == [x.get_value() for x in self.params]
                ),
                3,
            )
        )
        self.profile.connect("changed", self.preset)
        for x in self.params:
            x.connect("value-changed", self.custom)
        row = self.row(box)
        self.keep = Gtk.CheckButton.new_with_label("Keep original pauses")
        self.keep.set_active(self.cfg.get("keep", True))
        row.pack_start(self.keep, False, False, 0)
        self.label(row, "Paragraph pause duration")
        self.seconds = Gtk.SpinButton.new_with_range(1, 10, 0.1)
        self.seconds.set_digits(1)
        self.seconds.set_value(self.cfg.get("seconds", 3))
        row.pack_start(self.seconds, False, False, 0)
        self.label(row, "s")
        self.seconds.set_sensitive(not self.keep.get_active())
        self.keep.connect(
            "toggled", lambda w: self.seconds.set_sensitive(not w.get_active())
        )
        self.text.set_tooltip_text(
            "Separate paragraphs with blank lines. Without blank lines each line is a paragraph."
        )
        self.inside=Gtk.CheckButton.new_with_label("In-sentence breath reduction")
        self.inside.set_active(self.cfg.get("inside",True))
        self.inside.set_tooltip_text("Short gaps use a separate margin (25 ms at Standard, increasing above 80 ms Word protection). Maximum reduction 22 dB. Turn off to use the 5.3 algorithm.")
        row=self.row(box)
        row.pack_start(self.inside,False,False,0)
        self.label(row,"Short gaps · 25 ms minimum protection · up to 22 dB")
        self.summary = []
        self.reports = self.button(row, "Logs", self.logs)
        row = self.row(box)
        self.run = self.button(row, "Process audio", self.start)
        self.run.get_style_context().add_class("suggested-action")
        self.button(row, "Play original", lambda *_: self.play(self.src))
        self.button(row, "Play cleaned", lambda *_: self.play(self.result))
        self.button(row, "Stop", lambda *_: self.stop())
        self.seek = Gtk.Scale.new_with_range(Gtk.Orientation.HORIZONTAL, 0, 1, 0.1)
        self.seek.set_draw_value(False)
        self.seek.connect("button-release-event", self.seek_to)
        box.pack_start(self.seek, False, False, 0)
        self.clock = self.label(box, "0:00 / 0:00")
        row = self.row(box)
        self.button(row, "Export WAV", lambda *_: self.export("wav"))
        self.button(row, "Export MP3", lambda *_: self.export("mp3"))
        self.button(row, "Batch processing", self.batch)
        self.status = self.label(box, "Ready")
        self.status.set_line_wrap(True)
        self.bar = Gtk.ProgressBar()
        box.pack_start(self.bar, False, False, 0)
        self.drag_dest_set(
            Gtk.DestDefaults.ALL,
            [Gtk.TargetEntry.new("text/uri-list", 0, 0)],
            Gdk.DragAction.COPY,
        )
        self.connect("drag-data-received", self.drop)
        self.connect("delete-event", self.close)
        GLib.timeout_add(150, self.tick)

    def about(self, *_):
        d = Gtk.Dialog(title="About & Credits", transient_for=self, modal=True)
        d.add_button("Close", Gtk.ResponseType.CLOSE)
        b = d.get_content_area()
        b.set_spacing(10)
        b.set_border_width(16)
        self.label(b, "Superko Audio Cleaner · 5.4.0")
        self.label(b, "Powered by Montreal Forced Aligner and open-source libraries.")
        for name, url in [
            ("Superko Website (Czech)", "https://www.superko.com"),
            ("Juperko Website (English)", "https://www.juperko.com"),
            ("Superko YouTube (Czech)", "https://www.youtube.com/@Superko-com"),
            ("Juperko YouTube (English)", "https://www.youtube.com/@juperko"),
            ("Source code", "https://github.com/superko-com/superko-audio-cleaner"),
        ]:
            b.pack_start(Gtk.LinkButton.new_with_label(url, name), False, False, 0)
        d.show_all()
        d.run()
        d.destroy()

    def row(self, b):
        r = Gtk.Box(spacing=8)
        b.pack_start(r, False, False, 0)
        return r

    def label(self, b, t):
        l = Gtk.Label(label=t)
        l.set_xalign(0)
        b.pack_start(l, False, False, 0)
        return l

    def button(self, r, t, fn):
        b = Gtk.Button(label=t)
        b.connect("clicked", fn)
        r.pack_start(b, False, False, 0)
        return b

    def msg(self, t):
        d = Gtk.MessageDialog(
            transient_for=self,
            modal=True,
            message_type=Gtk.MessageType.INFO,
            buttons=Gtk.ButtonsType.OK,
            text=str(t),
        )
        d.run()
        d.destroy()

    def dialog(self, title, action, patterns=(), name=None):
        d = Gtk.FileChooserDialog(title=title, parent=self, action=action)
        d.add_buttons(
            "Cancel",
            Gtk.ResponseType.CANCEL,
            "Select" if action != Gtk.FileChooserAction.SAVE else "Save",
            Gtk.ResponseType.OK,
        )
        d.set_show_hidden(False)
        d.set_current_folder(self.lastdir)
        if name:
            d.set_current_name(name)
        if patterns:
            f = Gtk.FileFilter()
            f.set_name("Supported files")
            [f.add_pattern(p) for p in patterns]
            d.add_filter(f)
        p = d.get_filename() if d.run() == Gtk.ResponseType.OK else None
        d.destroy()
        if p:
            self.lastdir = str(
                Path(p)
                if action == Gtk.FileChooserAction.SELECT_FOLDER
                else Path(p).parent
            )
        return p

    def choose(self, *_):
        if not self.busy:
            p = self.dialog(
                "Choose audio",
                Gtk.FileChooserAction.OPEN,
                ("*.mp3", "*.wav", "*.MP3", "*.WAV"),
            )
            if p:
                self.set_source(p)

    def set_source(self, p):
        if self.busy:
            return
        self.stop()
        self.src = Path(p)
        self.playpath = self.src
        self.result = None
        self.file.set_text(str(p))
        self.position = 0
        self.duration = self.probe(p)
        self.seek.set_range(0, max(1, self.duration))
        self.seek.set_value(0)

    def drop(self, w, c, x, y, data, info, t):
        from urllib.parse import urlparse, unquote

        uris = data.get_uris()
        p = unquote(urlparse(uris[0]).path) if uris else ""
        ok = (
            not self.busy
            and Path(p).is_file()
            and Path(p).suffix.lower() in (".wav", ".mp3")
        )
        if ok:
            self.set_source(p)
        c.finish(ok, False, t)

    def loadtext(self, *_):
        p = self.dialog(
            "Load transcript", Gtk.FileChooserAction.OPEN, ("*.txt", "*.lab")
        )
        if p:
            try:
                self.text.get_buffer().set_text(Path(p).read_text(encoding="utf-8-sig"))
            except Exception as e:
                self.msg(e)

    def logs(self, *_):
        d = BASE / "logs"
        d.mkdir(exist_ok=True)
        subprocess.Popen(["xdg-open", str(d)])

    def save(self):
        self.seconds.update()
        data = dict(
            lang=self.lang.get_active_text(),
            params=[s.get_value() for s in self.params],
            lastdir=self.lastdir,
            keep=self.keep.get_active(), inside=self.inside.get_active(),
            seconds=round(self.seconds.get_value(), 1),
        )
        with tempfile.NamedTemporaryFile(dir=BASE, mode="w", delete=False) as fp:
            json.dump(data, fp)
        Path(fp.name).replace(CFG)

    def custom(self, *_):
        if not getattr(self, "setting", False):
            self.profile.set_active(3)

    def preset(self, *_):
        self.setting = True
        for spin, v in zip(
            self.params, PROFILES.get(self.profile.get_active_text(), ())
        ):
            spin.set_value(v)
        self.setting = False

    def start(self, *_):
        if self.busy:
            return
        b = self.text.get_buffer()
        txt = b.get_text(b.get_start_iter(), b.get_end_iter(), True).strip()
        if not self.src or not txt:
            self.msg("Choose audio and enter its exact transcript.")
            return
        try:
            self.save()
        except Exception as e:
            self.msg(e)
            return
        self.stop()
        self.result = None
        self.busy = True
        self.run.set_sensitive(False)
        self.status.set_text("Preparing audio…")
        self.bar.set_fraction(0)
        p, g, r, f = [s.get_value() for s in self.params]
        lang = self.lang.get_active_text()
        model = "english_mfa" if lang == "English" else "czech_mfa"
        target = (
            "0" if self.keep.get_active() else str(round(self.seconds.get_value(), 1))
        )
        transcript = Path(self.tmp.name) / "transcript.txt"
        transcript.write_text(txt)
        dest = Path(self.tmp.name) / "preview.wav"
        dest.unlink(missing_ok=True)
        src = self.src

        inside="1" if self.inside.get_active() else "0"
        def work():
            try:
                proc = subprocess.Popen(
                    [
                        str(HERE / "run-worker"),
                        str(src),
                        str(transcript),
                        model,
                        *map(str, (p / 1000, g / 1000, r, f / 1000)),
                        str(dest),
                        target, inside,
                    ],
                    stdout=subprocess.PIPE,
                    stderr=subprocess.STDOUT,
                    text=True,
                )
                last = ""
                final = None
                for line in proc.stdout:
                    last = line
                    try:
                        k, v = json.loads(line)
                    except Exception:
                        continue
                    if k == "status":
                        GLib.idle_add(self.status.set_text, v)
                    else:
                        final = (k, v)
                proc.wait()
                GLib.idle_add(
                    self.done, *(final or ("error", last or "Worker failed."))
                )
            except Exception as e:
                GLib.idle_add(self.done, "error", str(e))

        threading.Thread(target=work, daemon=True).start()

    def done(self, k, v):
        self.busy = False
        self.run.set_sensitive(True)
        self.bar.set_fraction(1 if k == "done" else 0)
        if k != "done":
            self.jobs = []
            self.batchdir = None
            self.status.set_text("Processing failed")
            self.msg(v)
            return False
        self.result = Path(v[0])
        self.position = 0
        self.playpath = self.result
        self.duration = self.probe(self.result)
        self.seek.set_range(0, max(self.duration, 1))
        self.seek.set_value(0)
        self.status.set_text(
            f"Attenuated {v[1]} gaps ({v[6]} in-sentence) · Paragraphs adjusted {v[3]} · Skipped {v[4]} · See Logs for details."
        )
        if self.batchdir:
            self.summary.append((self.src.name, v[4]))
        if self.batchdir:
            try:
                dest = self.batchdir / (self.src.name + "_cleaned.wav")
                i = 1
                while dest.exists():
                    dest = self.batchdir / (self.src.name + f"_cleaned_{i}.wav")
                    i += 1
                with self.result.open("rb") as fi, dest.open("xb") as fo:
                    shutil.copyfileobj(fi, fo)
                self.next_batch()
            except Exception as e:
                self.jobs = []
                self.batchdir = None
                self.msg(e)
        return False

    def batch(self, *_):
        if self.busy:
            return
        a = self.dialog(
            "Folder with matching audio and TXT files",
            Gtk.FileChooserAction.SELECT_FOLDER,
        )
        if not a:
            return
        jobs = [
            p
            for p in sorted(Path(a).iterdir())
            if p.suffix.lower() in (".wav", ".mp3") and p.with_suffix(".txt").is_file()
        ]
        if not jobs:
            self.msg("No matching audio and TXT pairs.")
            return
        b = self.dialog("Output folder", Gtk.FileChooserAction.SELECT_FOLDER)
        if b:
            self.summary = []
            self.jobs = jobs
            self.batchdir = Path(b)
            self.next_batch()

    def next_batch(self):
        if not self.jobs:
            self.batchdir = None
            self.status.set_text(
                f"Batch complete · {len(self.summary)} files · {sum(n for _,n in self.summary)} paragraph changes skipped · See Logs"
            )
            return
        p = self.jobs.pop(0)
        try:
            self.set_source(p)
            text = p.with_suffix(".txt").read_text(encoding="utf-8-sig")
            if not text.strip():
                raise ValueError("Empty transcript")
            self.text.get_buffer().set_text(text)
            self.start()
        except Exception as e:
            self.jobs = []
            self.batchdir = None
            self.msg(str(p) + " — " + str(e))

    def probe(self, p):
        try:
            return float(
                subprocess.check_output(
                    [
                        "ffprobe",
                        "-v",
                        "error",
                        "-show_entries",
                        "format=duration",
                        "-of",
                        "default=nw=1:nk=1",
                        str(p),
                    ],
                    text=True,
                )
            )
        except Exception:
            return 0

    def play(self, p):
        if not p or self.busy:
            self.msg("Choose or process audio first.")
            return
        self.stop()
        if self.playpath != p:
            self.position = 0
            self.seek.set_value(0)
        self.duration = self.probe(p)
        self.seek.set_range(0, max(1, self.duration))
        self.playpath = p
        self.started = time.monotonic()
        self.player = subprocess.Popen(
            [
                "ffplay",
                "-nodisp",
                "-autoexit",
                "-loglevel",
                "error",
                "-ss",
                str(self.position),
                str(p),
            ],
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
        )

    def stop(self):
        if self.player and self.player.poll() is None:
            self.position = min(
                self.duration, self.position + time.monotonic() - self.started
            )
            self.player.terminate()
        self.player = None

    def seek_to(self, *_):
        pos = self.seek.get_value()
        active = self.player is not None
        self.stop()
        self.position = pos
        if active:
            self.play(self.playpath)
        return False

    def tick(self):
        if self.busy:
            self.bar.pulse()
        if self.player:
            if self.player.poll() is None:
                self.seek.set_value(
                    min(self.duration, self.position + time.monotonic() - self.started)
                )
            else:
                self.player = None
                self.position = 0
                self.seek.set_value(0)
        fmt = lambda x: f"{int(x)//60}:{int(x)%60:02d}"
        self.clock.set_text(fmt(self.seek.get_value()) + " / " + fmt(self.duration))
        return True

    def export(self, fmt):
        if self.busy or not self.result:
            self.msg("Process audio first.")
            return
        p = self.dialog(
            "Export " + fmt.upper(),
            Gtk.FileChooserAction.SAVE,
            name=self.src.stem + "_cleaned." + fmt,
        )
        if not p:
            return
        p = Path(p)
        p = p if p.suffix.lower() == "." + fmt else p.with_name(p.name + "." + fmt)
        if p.exists() or p.is_symlink():
            self.msg("Choose a new filename. Existing files are protected.")
            return
        if p.resolve() in (self.src.resolve(), self.result.resolve()):
            self.msg("Choose a different output file.")
            return
        try:
            if fmt == "wav":
                with self.result.open("rb") as fi, p.open("xb") as fo:
                    shutil.copyfileobj(fi, fo)
            else:
                subprocess.run(
                    [
                        "ffmpeg",
                        "-v",
                        "error",
                        "-n",
                        "-i",
                        str(self.result),
                        "-c:a",
                        "libmp3lame",
                        "-q:a",
                        "0",
                        str(p),
                    ],
                    check=True,
                )
            self.status.set_text("Saved: " + str(p))
        except Exception as e:
            self.msg(e)

    def close(self, *_):
        if self.busy:
            self.msg("Wait for processing to finish.")
            return True
        self.save()
        self.stop()
        self.tmp.cleanup()
        Gtk.main_quit()
        return False


if __name__ == "__main__":
    GLib.set_prgname("superko-audio-cleaner-v5")
    GLib.set_application_name("Superko Audio Cleaner")
    a = App()
    a.show_all()
    Gtk.main()
