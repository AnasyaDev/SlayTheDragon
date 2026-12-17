"""Contrôles du plan de mesure et de la reprise, sans rejouer la campagne."""
import tempfile
import unittest
from pathlib import Path

from progression import CLASSES, MODES, PROFILES, UNTARGETED, resume, validate
from progression_report import TARGETS, paired


class ProgressionTest(unittest.TestCase):
    def setUp(self):
        self.row = "normal,B0,warrior,1,944002833,-,-,0,0,4,27,0,raptor,0,0,0,0,,,,,,,raptor".split(",")
        self.tasks = {("warrior", "normal", "B0")}

    def test_schedule(self):
        self.assertEqual(len(CLASSES), 7)
        self.assertEqual(len(PROFILES), 11)
        for mode in MODES:
            self.assertEqual(len(TARGETS[mode]), len(PROFILES))
            self.assertEqual({p for p, t in zip(PROFILES, TARGETS[mode]) if t is None},
                             UNTARGETED.get(mode, set()))

    def test_protocol(self):
        validate(self.row, self.tasks, 1, 944)
        for i, bad in [(0, "mythic"), (3, "2"), (4, "1"), (5, "red_tempo"),
                       (7, "6"), (8, "1"), (9, "8"), (11, "1")]:
            row = self.row.copy()
            row[i] = bad
            with self.assertRaises(ValueError):
                validate(row, self.tasks, 1, 944)

    def test_recover(self):
        with tempfile.TemporaryDirectory() as d:
            part = Path(d) / "part0.csv"
            line = ",".join(self.row) + "\n"
            part.write_text(line + "unfinished")
            self.assertEqual(len(resume([part], self.tasks, 1, 944)), 1)
            self.assertEqual(part.read_text(), line)
            part.write_text(line * 2)
            with self.assertRaises(ValueError):
                resume([part], self.tasks, 1, 944)

    def test_pairs(self):
        def result(seed, won, zone):
            return dict(seed=seed, won=str(won), zone=str(zone))
        before = [result(3,0,4), result(1,1,7), result(2,0,7), result(4,0,1)]
        after = [result(1,0,6), result(2,1,7), result(3,0,5)]
        self.assertEqual(paired(before, after), (3,1,1,1,1))


if __name__ == "__main__":
    unittest.main()
