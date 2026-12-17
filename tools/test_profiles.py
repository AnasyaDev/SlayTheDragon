"""Vérifie les comparaisons du bot avec une campagne par voie."""
import csv
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path


class ProfileSelection(unittest.TestCase):
    def paths(self, only, without=True):
        with tempfile.TemporaryDirectory() as work:
            output = Path(work) / "profiles.csv"
            command = [sys.executable, "tools/profiles.py", "mythic", "--runs", "1",
                       "--seed", "944", "--only", only, "--output", str(output)]
            if without:
                command.append("--without")
            subprocess.run(command, cwd=Path(__file__).resolve().parents[1], check=True,
                           stdout=subprocess.DEVNULL)
            with output.open(newline="") as stream:
                rows = [r for r in csv.DictReader(stream) if r["metric"] == "runs"]
            for row in rows:
                self.assertEqual((row["seed"], row["n"]), ("944", "1"))
            return sorted(row["path"] for row in rows)

    def test_one_legendary(self):
        self.assertEqual(self.paths("legion_call"), ["legion_call", "none_demonology"])
        self.assertEqual(self.paths("legion_call", without=False), ["legion_call"])

    def test_shared_specialization(self):
        self.assertEqual(self.paths("druid_of_the_claw,druid_of_the_fang,druid_of_the_moon"),
                         ["druid_of_the_claw", "druid_of_the_fang", "druid_of_the_moon",
                          "none_balance", "none_feral"])

    def test_whole_class(self):
        self.assertEqual(self.paths("warlock"),
                         ["black_sun", "everlasting_affliction", "legion_call",
                          "none_affliction", "none_demonology", "none_destruction"])


if __name__ == "__main__":
    unittest.main()
