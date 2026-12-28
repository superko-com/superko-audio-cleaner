"""Superko 5.5.0. All edit coordinates are source frames."""

import sys, os, json, subprocess, tempfile, logging, re, unicodedata, shutil, bisect
from pathlib import Path
from importlib import metadata
import numpy as np
import soundfile as sf
from praatio import textgrid

BASE = Path.home() / "Superko-Audio-Cleaner"
RATE = 16000
BLOCK = 65536


def event(k, v):
    print(json.dumps([k, v]), flush=True)


def tokens(s):
    return re.findall(
        r"[^\W_]+(?:'[^\W_]+)*",
        unicodedata.normalize("NFC", s).casefold().replace("’", "'"),
    )


def parse(s):
    # A blank line separates paragraphs. With no blank lines, one line per paragraph.
    s = s.strip().replace("\r\n", "\n").replace("\r", "\n").replace("\u2029", "\n\n")
    parts = re.split(r"\n[ \t]*\n+", s)
    if len(parts) == 1:
        parts = s.splitlines()
    words = []
    boundaries = set()
    for part in parts:
        w = tokens(part)
        if not w:
            continue
        if words:
            boundaries.add(len(words))
        words.extend(w)
    if not words:
        raise ValueError("No transcript words.")
    return words, boundaries


def copy_frames(src, out, n):
    while n:
        buf = src.read(min(BLOCK, n), dtype="float32", always_2d=True)
        if not len(buf):
            raise EOFError("Truncated audio")
        out.write(buf)
        n -= len(buf)


def compact(path, proxy, pad=3200):
    # Retain both acoustic edges. No alteration of the export source.
    cuts = []
    last = None
    offset = 0
    with sf.SoundFile(path) as src:
        for x in src.blocks(blocksize=BLOCK, dtype="int16"):
            ix = np.flatnonzero((x > 1) | (x < -1)) + offset
            offset += len(x)
            if not len(ix):
                continue
            if last is not None:
                ix = np.r_[last, ix]
            for i in np.flatnonzero(np.diff(ix) > RATE):
                cuts.append((int(ix[i]) + pad, int(ix[i + 1]) - pad))
            last = int(ix[-1])
        if last is None:
            raise ValueError("No signal in mono analysis track.")
        src.seek(0)
        seams = []
        removed = [0]
        with sf.SoundFile(proxy, "w", RATE, 1, subtype="PCM_16") as out:
            for a, b in cuts:
                copy_frames(src, out, a - src.tell())
                seams.append(out.tell())
                removed.append(removed[-1] + b - a)
                src.seek(b)
            copy_frames(src, out, len(src) - src.tell())
    return seams, removed


def grid_words(grid, expected, mapping, duration):
    tg = textgrid.openTextgrid(str(grid), includeEmptyIntervals=True)
    if abs(tg.maxTimestamp - duration) > 0.06:
        raise ValueError("Wrong TextGrid duration")
    tier = next(n for n in tg.tierNames if n.lower().split()[-1] == "words")
    entries = [
        (a, b, l.strip())
        for a, b, l in tg.getTier(tier).entries
        if l.strip() not in ("", "<eps>", "<sil>")
    ]
    seams, removed = mapping

    def back(t):
        i = round(t * RATE)
        return (i + removed[bisect.bisect_right(seams, i)]) / RATE

    result = []
    idx = 0
    for a, b, label in entries:
        unknown = label.lower() in ("<unk>", "<oov>", "[unk]", "<spn>")
        fields = [None] if unknown else tokens(label)
        if not fields or idx + len(fields) > len(expected):
            raise ValueError("Extra word in alignment")
        if not unknown and fields != expected[idx : idx + len(fields)]:
            raise ValueError(f"TextGrid mismatch at word {idx+1}")
        if not 0 <= a < b <= duration + 0.02 or (
            result and back(a) < result[-1][1] - 0.001
        ):
            raise ValueError("Invalid interval")
        if back(b) - back(a) > max(2.5, 0.30 * len(label)):
            raise ValueError(f"Unreliable alignment at word {idx+1}")
        if len(fields) != 1:
            raise ValueError("Ambiguous multiword label")
        result.append((back(a), back(b), unknown))
        idx += 1
    if idx != len(expected) or all(x[2] for x in result):
        raise ValueError("Incomplete word coverage")
    for a, b, _ in entries:
        i = bisect.bisect_right(seams, a * RATE)
        if i < len(seams) and seams[i] < b * RATE:
            raise ValueError("Word straddles removed silence")
    return result


def command(cmd, log, env=None):
    logging.info("command %s", cmd)
    with open(log, "ab") as stream:
        subprocess.run(
            list(map(str, cmd)),
            stdout=stream,
            stderr=subprocess.STDOUT,
            env=env,
            check=True,
        )


def align(tmp, logs, model, words):
    mfa = Path(sys.executable).parent / "mfa"
    models = (
        Path(os.environ.get("MFA_ROOT_DIR", "~/Documents/MFA")).expanduser()
        / "pretrained_models"
    )
    env = dict(
        os.environ,
        OPENBLAS_NUM_THREADS="1",
        OMP_NUM_THREADS="1",
        MKL_NUM_THREADS="1",
        HF_HUB_OFFLINE="1",
    )
    if not models.is_dir():
        raise ValueError("Local MFA models not found")
    for kind in ("acoustic", "dictionary", "g2p"):
        for path in (models / kind).glob(model + ".*"):
            logging.info("%s %d bytes", path, path.stat().st_size)
            if kind == "acoustic" and path.suffix == ".zip":
                import zipfile

                with zipfile.ZipFile(path) as z:
                    for n in z.namelist():
                        if Path(n).name in ("meta.json", "meta.yaml"):
                            logging.info(
                                "Acoustic metadata: %s", z.read(n).decode()[:3500]
                            )
    inp = tmp / "corpus"
    inp.mkdir()
    wav = inp / "audio.wav"
    lab = inp / "audio.lab"
    lab.write_text(" ".join(words), encoding="utf8")
    mapping = compact(tmp / "mono.wav", wav)
    duration = sf.info(wav).duration
    (logs / "mapping.json").write_text(json.dumps(mapping))
    cfg = tmp / "config.yaml"
    cfg.write_text("beam: 30\nretry_beam: 100\n")
    results = []
    for mode in ("align_one", "align", "rescue"):
        if len(results) == 2:
            break
        if mode == "rescue":
            if not results:
                break
            wav.unlink()
            mapping = compact(tmp / "mono.wav", wav, pad=1900)
            (logs / "rescue-map.json").write_text(json.dumps(mapping))
            duration = sf.info(wav).duration
            cfg.write_text("beam: 36\nretry_beam: 120\nacoustic_scale: 0.065\n")
        event("status", "Checking speech · " + mode + " · " + logs.name)
        root = tmp / mode
        root.mkdir()
        (root / "pretrained_models").symlink_to(
            models.resolve(), target_is_directory=True
        )
        env["MFA_ROOT_DIR"] = str(root)
        out = tmp / "out"
        if mode != "align":
            grid = tmp / (mode + ".TextGrid")
            cmd = [mfa, "align_one", wav, lab, model, model, grid, "--no_tokenization"]
        else:
            grid = out / "audio.TextGrid"
            cmd = [mfa, mode, inp, model, model, out, "--num_jobs", "1"]
        try:
            command(
                cmd + ["--clean", "--config_path", cfg], logs / (mode + ".log"), env
            )
            shutil.copyfile(grid, logs / (mode + ".TextGrid"))
            result = grid_words(grid, words, mapping, duration)
            logging.info(
                "%s accepted %d words %d unknown",
                mode,
                len(result),
                sum(x[2] for x in result),
            )
            results.append(result)
        except Exception:
            logging.exception("Rejected %s", mode)
        finally:
            for p in root.rglob("*.log"):
                dest = logs / mode / p.relative_to(root)
                dest.parent.mkdir(parents=True, exist_ok=True)
                shutil.copyfile(p, dest)
    if not results:
        raise ValueError("No verified word alignment. No audio exported.")
    return results


def silent_span(x, sr, need):
    # Require a contiguous very quiet region in every channel, before reduction.
    q = max(1, round(0.005 * sr))
    n = len(x) // q
    if not n:
        return None
    peaks = np.abs(x[: n * q].reshape(n, -1)).max(axis=1)
    edges = np.flatnonzero(np.diff(np.r_[False, peaks <= 0.0001, False].astype(int)))
    spans = [
        (a * q, b * q) for a, b in edges.reshape(-1, 2) if (b - a) * q >= need + 4 * q
    ]
    if not spans:
        return None
    a, b = max(spans, key=lambda e: e[1] - e[0])
    return (a + b - need) // 2


def risky(x, sr):
    """Conservative veto on loud, periodic or sibilant material in a proposed gap."""
    if np.max(np.abs(x)) >= 0.1:
        return True
    n = round(sr * 0.032)
    if len(x) < n:
        return True
    win = np.hanning(n)
    freq = np.fft.rfftfreq(n, 1 / sr)
    for ch in x.T:
        frames = np.lib.stride_tricks.sliding_window_view(ch, n)[:: n // 2]
        active = frames[np.max(np.abs(frames), axis=1) > 0.002]
        for frame in active:
            power = np.abs(np.fft.rfft(frame * win)) ** 2
            energy = power.sum()
            if energy <= 1e-12:
                continue
            if power[freq > 4800].sum() > 0.58 * energy:
                return True
            corr = np.fft.irfft(power, n=n)
            if np.max(corr[round(sr / 420) : round(sr / 85)]) > 0.55 * corr[0]:
                return True
    return False


def isolated_air(x, sr):
    """Only isolated low-energy unvoiced tails that lead into long silence."""
    step = round(0.01 * sr)
    blocks = x[: len(x) // step * step].reshape(-1, step, x.shape[1])
    rms = np.sqrt(np.mean(blocks**2, axis=1).max(axis=1))
    peaks = np.max(np.abs(blocks), axis=(1, 2))
    edges = np.flatnonzero(np.diff(np.r_[False, peaks < 0.00015, False].astype(int)))
    for end, stop in edges.reshape(-1, 2):
        if stop - end < 45 or end < 12:
            continue
        valleys = np.flatnonzero(rms[:end] < 0.0012)
        valleys = valleys[valleys < end - 8]
        if not len(valleys):
            continue
        start = int(valleys[-1])
        if not 10 <= end - start <= 85:
            continue
        if max(rms[start:end]) > 0.032 or max(rms[start:end]) < 0.0018:
            continue
        if max(peaks[start:end]) > 0.115:
            continue
        lo = max(0, start - 3) * step
        hi = int(end + 4) * step
        if np.max(rms[lo // step : start + 1]) > 0.003:
            continue
        n = round(0.032 * sr)
        win = np.hanning(n)
        hz = np.fft.rfftfreq(n, 1 / sr)
        unsafe = False
        for channel in x[lo:hi].T:
            frames = np.lib.stride_tricks.sliding_window_view(channel, n)[::step]
            streak = 0
            for frame in frames:
                if np.mean(frame**2) < 0.001**2:
                    streak = 0
                    continue
                power = abs(np.fft.rfft(frame * win)) ** 2
                corr = np.fft.irfft(power, n=n)
                harmonic = max(corr[round(sr / 420) : round(sr / 85)]) / max(
                    corr[0], 1e-15
                )
                streak = streak + 1 if harmonic > 0.55 else 0
                if (
                    streak >= 3
                    or harmonic > 0.75
                    or power[hz > 4800].sum() > 0.58 * power.sum()
                ):
                    unsafe = True
                    break
            if unsafe:
                break
        if not unsafe:
            return lo, hi
    return None


def sentence_air(signal, sr):
    """Check a whole interword gap before reducing any of it."""
    if sr < 12000 or len(signal)<.21*sr or len(signal)>1.15*sr:
        return False
    step=round(.01*sr)
    blocks=signal[:len(signal)//step*step].reshape(-1,step,signal.shape[1])
    level=np.sqrt(np.mean(blocks**2,axis=1)).max(axis=1)
    peak=float(level.max())
    if not .002<peak<.032 or np.abs(signal).max()>.11:
        return False
    # Require a rise and fall. Reject sustained noise and multiple events.
    if min(level[:5])>peak*.45 or min(level[-3:])>peak*.65:
        return False
    smooth=np.median(np.lib.stride_tricks.sliding_window_view(level,3),axis=1)
    active=np.flatnonzero(smooth>max(.001,peak*.30))
    if len(active)<8 or np.max(np.diff(active))>5:
        return False
    n=round(.032*sr)
    win=np.hanning(n)
    hz=np.fft.rfftfreq(n,1/sr)
    for ch in signal.T:
        frames=np.lib.stride_tricks.sliding_window_view(ch,n)[::step]
        streak=0
        for frame in frames:
            if np.mean(frame**2)<.0015**2:continue
            power=np.abs(np.fft.rfft(frame*win))**2
            energy=power.sum()
            if energy<=1e-12:continue
            if power[hz>4600].sum()>.40*energy:
                return False
            corr=np.fft.irfft(power,n=n)
            h=max(corr[round(sr/440):round(sr/85)])/max(corr[0],1e-14)
            streak=streak+1 if h>.52 or (h>.38 and power[hz<330].sum()>.65*energy) else 0
            if streak>=3 or h>.72:return False
    return True


def quiet_core(x, sr, margin):
    """Find a long low-energy valley and protect voiced edges on every channel."""
    step = round(sr * .01)
    n = len(x)//step
    if n < 28 or sr < 12000 or n > 6000:
        return None
    z = x[:n*step].reshape(n, step, -1)
    rms = np.sqrt(np.mean(z*z, axis=1)).max(axis=1)
    peaks = np.max(np.abs(z), axis=(1,2))
    quiet = (rms < .018) & (peaks < .085)
    edges = np.flatnonzero(np.diff(np.r_[False,quiet,False].astype(int)))
    a,b = max(edges.reshape(-1,2), key=lambda ab: ab[1]-ab[0], default=(0,0))
    a,b = int(a),int(b)
    if b-a < 27:
        return None
    lo = max(margin, (a+4)*step)
    hi = min(len(x)-margin, (b-4)*step)
    if hi-lo < 10*step:
        return None
    # Five consecutive quiet frames, away from the protected ends.
    scores = np.convolve(rms[lo//step+1:hi//step], np.ones(5)/5, 'valid')
    k = int(scores.argmin())
    if scores[k] > .0045:
        return None
    pos = (lo//step+1+k)*step+step*5//2
    if not safe_air(x[pos-2*step:pos+2*step], sr):
        return None
    return lo, hi, pos


def safe_air(x, sr):
    # Veto sustained pitches and sibilants, including quiet speech.
    n = round(sr*.032)
    win = np.hanning(n)
    hz = np.fft.rfftfreq(n, 1/sr)
    for ch in x.T:
        streak = 0
        for frame in np.lib.stride_tricks.sliding_window_view(ch,n)[::round(.01*sr)]:
            if np.mean(frame**2) < .002**2:
                streak = 0
                continue
            power = abs(np.fft.rfft(frame*win))**2
            corr = np.fft.irfft(power,n=n)
            h = np.max(corr[round(sr/440):round(sr/85)])/max(corr[0],1e-15)
            streak = streak+1 if h > .52 else 0
            if streak >= 3 or h > .78 or power[hz>4700].sum() > .55*power.sum():
                return False
    return True


def render(path, dest, results, boundaries, target, params, report, inside=False):
    p, g, r, f = params
    if target and not 1 <= target <= 10:
        raise ValueError("Invalid target")
    edited = skipped = count = shift = total = 0
    with sf.SoundFile(path) as src:
        sr = src.samplerate
        fmt = (
            "RF64"
            if (len(src) + len(boundaries) * target * sr) * src.channels * 4
            > 4200000000
            else "WAV"
        )
        with sf.SoundFile(
            dest, "w", sr, src.channels, format=fmt, subtype="FLOAT"
        ) as out:
            primary = results[0]
            for i in range(1, len(primary)):
                pairs = [(v[i - 1], v[i]) for v in results]
                left, right = pairs[0]
                start = round(left[1] * sr)
                end = round(right[0] * sr)
                change = bool(target and i in boundaries)
                if not change and end - start < g * sr:
                    continue
                unknown = any(l[2] or h[2] for l, h in pairs)
                spread = max(
                    max(abs(l[1] - left[1]), abs(h[0] - right[0])) for l, h in pairs
                )
                certain = len(results) > 1 and spread <= 0.120001 and not unknown
                guard = round(max(p, 0.1 if certain else 0.20) * sr)
                a = round(max(l[1] for l, h in pairs) * sr) + guard
                b = round(min(h[0] for l, h in pairs) * sr) - guard
                short = inside and i not in boundaries and end-start<=1.15*sr
                if short:
                    if not certain or spread>.09 or r<=0:continue
                    # Require both alignments and inspect the unmodified gap.
                    first=round(max(l[1] for l,h in pairs)*sr)
                    last=round(min(h[0] for l,h in pairs)*sr)
                    if first<src.tell() or last-first<g*sr or last>len(src):continue
                    here=src.tell()
                    src.seek(first)
                    gap=src.read(last-first,dtype="float32",always_2d=True)
                    src.seek(here)
                    if not sentence_air(gap,sr):continue
                    # Separate short-gap margin. Expand when protection is raised.
                    pad=round(max(.025,p-.055)*sr)
                    a,b=first+pad,last-pad
                row = dict(
                    word=i,
                    start=start,
                    end=end,
                    output_start=start + shift,
                    spread=spread,
                    unknown=unknown,
                )
                core = None
                # Extensions only. Never discard source audio on this route.
                if change and len(pairs)>=2 and target*sr > end-start:
                    options = [(start,end)]
                    if end-start < .25*sr:
                        options += [(round(l[1]*sr),round(h[0]*sr)) for l,h in pairs[1:]
                                    if abs(l[1]-left[1])<=2 and abs(h[0]-right[0])<=2]
                    for u,v in options:
                        if not (src.tell()<=u<v<=len(src) and .35*sr<=v-u<min(target,60)*sr):
                            continue
                        here = src.tell()
                        src.seek(u)
                        probe = src.read(v-u,dtype="float32",always_2d=True)
                        src.seek(here)
                        if not np.isfinite(probe).all():
                            raise ValueError("Invalid samples")
                        core = quiet_core(probe,sr,round(max(.10,p)*sr))
                        if core is not None:
                            start,end = u,v
                            a,b = u+core[0],u+core[1]
                            row.update(start=u,end=v,output_start=u+shift,method="quiet_core",
                                       alternate=(u,v)!=options[0])
                            break
                if (
                    b - a < round(0.025 * sr)
                    or b - a > sr * 60
                    or (core is None and spread > 0.300001)
                    or a < src.tell()
                    or b > len(src)
                ):
                    skipped += int(change)
                    row["skip"] = "uncertain boundaries or no room"
                    report.append(row)
                    continue
                copy_frames(src, out, a - src.tell())
                x = src.read(b - a, dtype="float32", always_2d=True)
                if not np.isfinite(x).all():
                    raise ValueError("Invalid audio samples")
                delta = round(target * sr) - (end - start) if change else 0
                pos = silent_span(x, sr, max(0, -delta)) if delta else None
                # A wide confirmed digital silence permits a silent splice even by an
                # unknown token. Never reduce the gain of that uncertain region.
                verified_silence = (
                    len(results) > 1
                    and spread <= 0.120001
                    and len(x) > sr
                    and silent_span(x, sr, max(0, -delta) + round(0.45 * sr))
                    is not None
                )
                if core is not None:
                    pos = core[2]-core[0]
                elif delta and (pos is None or not (certain or verified_silence)):
                    skipped += 1
                    row["skip"] = "insufficient silence or uncertain word"
                    delta = 0
                if change and "skip" not in row:
                    edited += 1
                region = None
                if core is not None:
                    if r>0 and end-start>=g*sr and safe_air(x,sr):
                        region = (0,len(x))
                elif short:
                    row["in_sentence"]=True
                    region=(0,len(x))
                elif r > 0 and end - start >= g * sr and len(results) >= 2:
                    if len(x) > sr and not (certain and not risky(x, sr)):
                        region = isolated_air(x, sr)
                    if region is None and certain and not risky(x, sr):
                        # Do not truncate a breath that crosses the protected margin.
                        edge = round(0.012 * sr)
                        if (
                            len(x) > sr
                            or max(
                                np.sqrt(np.mean(part**2, axis=0)).max()
                                for part in (x[:edge], x[-edge:])
                            )
                            < 0.003
                        ):
                            region = (0, len(x))
                if region is not None:
                    lo, hi = region
                    part = x[lo:hi]
                    fade = min(max(round(f * sr), round(0.005 * sr)), len(part) // 2)
                    gain = 10 ** (-(min(r,22) if short else r) / 20)
                    ramp = np.linspace(1, gain, fade, dtype="float32")[:, None]
                    part[:fade] *= ramp
                    part[-fade:] *= ramp[::-1]
                    part[fade:-fade] *= gain
                    total += len(part)
                    count += 1
                    row["attenuation"] = [int(a + lo), int(a + hi)]
                if delta:
                    j = pos + max(0, -delta)
                    n = round(0.004 * sr)
                    ramp = np.linspace(1, 0, n, dtype="float32")[:, None]
                    x[pos - n : pos] *= ramp
                    x[j : j + n] *= ramp[::-1]
                    out.write(x[:pos])
                    if delta > 0:
                        out.write(np.zeros((delta, src.channels), dtype="float32"))
                    out.write(x[j:])
                    row["splice"] = [int(a + pos), int(a + j), delta]
                    shift += delta
                else:
                    out.write(x)
                row["output_end"] = end + shift
                report.append(row)
            copy_frames(src, out, len(src) - src.tell())
            if out.tell() != len(src) + shift:
                raise ValueError("Output frame count mismatch")
    return count, total / sr, edited, skipped


def main():
    os.umask(0o077)
    root = BASE / "logs"
    root.mkdir(parents=True, exist_ok=True)
    import datetime

    logs = Path(
        tempfile.mkdtemp(
            prefix=datetime.datetime.now().strftime("%Y%m%d-%H%M%S-"), dir=root
        )
    )
    logging.basicConfig(
        filename=logs / "run.log", level=logging.INFO, format="%(asctime)s %(message)s"
    )
    try:
        src, txt, model = sys.argv[1:4]
        dest = Path(sys.argv[8])
        if dest.exists() or dest.is_symlink():
            raise ValueError("Output already exists")
        for name in (
            "montreal-forced-aligner",
            "kalpy",
            "numpy",
            "soundfile",
            "praatio",
        ):
            try:
                logging.info("%s %s", name, metadata.version(name))
            except metadata.PackageNotFoundError:
                records = list((Path(sys.prefix) / "conda-meta").glob(name + "-*.json"))
                logging.info("%s conda: %s", name, [p.stem for p in records])
        words, bounds = parse(Path(txt).read_text(encoding="utf-8-sig"))
        params = list(map(float, sys.argv[4:8]))
        target = float(sys.argv[9])
        logging.info(
            "params %s target %s boundaries %s", params, target, sorted(bounds)
        )
        with tempfile.TemporaryDirectory(dir=dest.parent) as folder:
            tmp = Path(folder)
            original = tmp / "original.wav"
            tmpout = tmp / "ready.wav"
            common = [
                "ffmpeg",
                "-nostdin",
                "-v",
                "error",
                "-xerror",
                "-i",
                src,
                "-map",
                "0:a:0",
            ]
            command(
                common
                + ["-ar", "16000", "-ac", "1", "-c:a", "pcm_s16le", tmp / "mono.wav"],
                logs / "decode.log",
            )
            results = align(tmp, logs, model, words)
            if len(results) < 2:
                raise ValueError("Only one alignment passed. No edits made.")
            event("status", "Verifying pauses and rendering…")
            command(
                common + ["-c:a", "pcm_f32le", "-rf64", "auto", original],
                logs / "decode.log",
            )
            if (
                abs(sf.info(original).duration - sf.info(tmp / "mono.wav").duration)
                > 0.005
            ):
                raise ValueError("Audio duration mismatch")
            report = []
            stats = render(original, tmpout, results, bounds, target, params, report, sys.argv[10:11]==["1"])
            (logs / "edits.json").write_text(json.dumps(report, indent=2))
            os.link(tmpout, dest)
            event("done", [str(dest), *stats, str(logs), sum(bool(row.get("in_sentence")) for row in report)])
    except Exception as exc:
        logging.exception("Processing failed")
        event("error", str(exc)[:220] + "\nLogs: " + str(logs))
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
