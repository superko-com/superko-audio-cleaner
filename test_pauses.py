import unittest
import numpy as np
from test_audio import Tests as Base
from worker import quiet_core

class Cases(unittest.TestCase):
    def test_noise(self):
        self.assertEqual(Base.example(self,1.1,6.9,.0006)[2:],(1,0))
    setUp=Base.setUp
    def test_noisy_speech(self):
        signal = .005*np.sin(np.arange(44100)*2*np.pi*220/44100)
        self.assertIsNone(quiet_core(signal[:,None],44100,4410))
    def test_stereo(self):
        z=np.zeros((44100,2))
        z[:,1]=.2
        self.assertIsNone(quiet_core(z,44100,4410))
