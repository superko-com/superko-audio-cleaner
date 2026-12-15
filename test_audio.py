import unittest, tempfile
from pathlib import Path
import numpy as np
import soundfile as sf
from worker import sentence_air, isolated_air, parse, render, compact, risky, grid_words
from praatio import textgrid


class Tests(unittest.TestCase):
    def setUp(self):
        self.d = tempfile.TemporaryDirectory()
        self.addCleanup(self.d.cleanup)
        self.a = Path(self.d.name) / "a.wav"
        self.b = Path(self.d.name) / "b.wav"

    def example(self, gap, target, noise=0, uncertain=False, bounds=True, sr=44100):
        rng = np.random.default_rng(9)
        n = round(sr * gap)
        voice = rng.uniform(-0.3, 0.3, (sr, 2)).astype("float32")
        x = np.concatenate([voice, np.full((n, 2), noise, dtype="float32"), voice])
        sf.write(self.a, x, sr, subtype="FLOAT")
        v = [(0, 1, False), (1 + gap, 2 + gap, False)]
        w = [(0, 1, False), (1 + gap + 0.2, 2 + gap, False)] if uncertain else v
        result = render(
            self.a,
            self.b,
            [v, w],
            {1} if bounds else set(),
            target,
            [0.08, 0.25, 40, 0.025],
            [],
        )
        y, r = sf.read(self.b, dtype="float32")
        self.assertEqual(r, sr)
        self.assertTrue(
            np.array_equal(y[:sr], voice) and np.array_equal(y[-sr:], voice)
        )
        wanted = target if result[2] else gap
        self.assertEqual(len(y), sr * 2 + round(wanted * sr))
        return result

    def test_local(self):
        sr = 16000
        x = np.zeros((sr * 2, 2), dtype="float32")
        x[:2000, 0] = 0.2 * np.sin(np.arange(2000) * 0.07)
        x[5000:9000, 1] = np.random.default_rng(2).normal(0, 0.006, 4000)
        a, b = isolated_air(x, sr)
        self.assertTrue(2000 < a < 5000 and b > 9000)
        x[5000:9000, 0] = 0.02 * np.sin(np.arange(4000) * 0.07)
        self.assertIsNone(isolated_air(x, sr))

    def test_touching(self):
        sr = 16000
        x = np.zeros((sr * 3, 1), dtype="float32")
        x[:9000, 0] = 0.01 * np.sin(np.arange(9000) * 0.08)
        self.assertIsNone(isolated_air(x, sr))

    def test_vocal_veto(self):
        for hz in [145,260,6700]:
            t=np.arange(16000)/16000
            y=.017*np.sin(2*np.pi*hz*t)*np.hanning(len(t))
            self.assertFalse(sentence_air(y[:,None],16000))

    def test_quiet_and_loud(self):
        for v in [0,.002,.3]:
            self.assertFalse(sentence_air(np.full((18000,2),v),44100))

    def test_breath_switch(self):
        sr=16000
        n=sr//2
        noise=np.random.default_rng(53).normal(0,.01,n)
        noise=np.convolve(noise,[.25,.5,.25],mode="same")*np.hanning(n)
        x=np.r_[np.full(sr,.25),noise,np.full(sr,.25)].astype("float32")
        sf.write(self.a,x,sr,subtype="FLOAT")
        seq=[(0,1,False),(1.5,2.5,False)]
        uncertain=[(0,1,True),seq[1]]
        for variants,enabled,expect in [([seq,seq],True,True),([seq,uncertain],True,False)]:
            rows=[]
            render(self.a,self.b,variants,set(),0,[.08,.25,40,.025],rows,enabled)
            y,_=sf.read(self.b)
            self.assertEqual(any(k.get("in_sentence") for k in rows),expect)
            np.testing.assert_array_equal(y[:sr+400],x[:sr+400])
            np.testing.assert_array_equal(y[-sr-400:],x[-sr-400:])

    def test_extend(self):
        self.assertEqual(self.example(1.5, 5)[2:], (1, 0))

    def test_shorten(self):
        self.assertEqual(self.example(7, 3)[2:], (1, 0))

    def test_keep(self):
        self.assertEqual(self.example(1.5, 0)[2:], (0, 0))

    def test_inner(self):
        self.assertEqual(self.example(7, 3, bounds=False)[2:], (0, 0))

    def test_mismatch(self):
        self.assertEqual(self.example(7, 3, uncertain=True)[3], 1)

    def test_no_room(self):
        self.assertEqual(self.example(0.06, 3)[3], 1)

    def test_loud(self):
        self.assertEqual(self.example(7, 3, 0.2)[3], 1)

    def test_tenths(self):
        for t in (1, 2.7, 10):
            self.assertEqual(self.example(2, t, sr=48000)[2], 1)

    def test_structure(self):
        self.assertEqual(
            parse("Žít!\r\n dál.\r\n\r\nI’m here. "),
            (["žít", "dál", "i'm", "here"], {2}),
        )
        self.assertEqual(parse("Mír.\nLáska.")[1], {1})

    def test_voice(self):
        for hz in [160, 300, 6200]:
            self.assertTrue(
                risky(
                    (0.01 * np.sin(np.arange(44100) * hz * 2 * np.pi / 44100))[:, None],
                    44100,
                )
            )

    def test_map(self):
        x = np.r_[np.ones(16000) * 0.2, np.zeros(48000), np.ones(16000) * 0.3]
        sf.write(self.a, x, 16000)
        seams, offset = compact(self.a, self.b)
        self.assertEqual(len(seams), 1)
        self.assertEqual(sf.info(self.b).frames + offset[-1], len(x))

    def test_multiple(self):
        s = 16000
        v = np.random.default_rng(2).normal(0, 0.1, s).astype("float32")
        sf.write(
            self.a, np.r_[v, np.zeros(7 * s), v, np.zeros(2 * s), v], s, subtype="FLOAT"
        )
        seq = [(0, 1, False), (8, 9, False), (11, 12, False)]
        edits = []
        render(self.a, self.b, [seq, seq], {1, 2}, 3, [0.08, 0.25, 40, 0.025], edits)
        y, _ = sf.read(self.b)
        self.assertEqual(len(y), 9 * s)
        for i in [0, 4, 8]:
            self.assertTrue(np.array_equal(y[i * s : (i + 1) * s], v))
        self.assertEqual([r["output_end"] for r in edits], [4 * s, 8 * s])

    def test_wrong_text(self):
        tg = textgrid.Textgrid()
        tg.addTier(textgrid.IntervalTier("words", [(0, 1, "one")], 0, 1))
        p = str(self.a) + ".TextGrid"
        tg.save(p, format="long_textgrid", includeBlankSpaces=True)
        with self.assertRaises(ValueError):
            grid_words(p, ["two"], ([], [0]), 1)


if __name__ == "__main__":
    unittest.main()
