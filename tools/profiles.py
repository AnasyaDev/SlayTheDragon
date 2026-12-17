"""Comparer des campagnes à graines identiques. Depuis la racine de l'addon, voir docs/profils.md."""
import argparse
import csv
import subprocess
from collections import Counter, defaultdict
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("profile", choices=["career", "fresh", "normal", "bare", "mid", "veteran", "mythic"])
    parser.add_argument("--runs", type=int, default=35)
    parser.add_argument("--seed", type=int, default=1)
    parser.add_argument("--jobs", type=int, choices=range(1, 9), default=7)
    parser.add_argument("--only", default="all", help="Classes ou voies séparées par une virgule")
    parser.add_argument("--bosses", choices=["classic", "alternate", "mixed"], default="mixed")
    parser.add_argument("--omit", default="-", help="Talent retiré sans réaffectation des points")
    parser.add_argument("--without", action="store_true",
                        help="Ajouter un témoin sans légendaire par spécialisation sélectionnée (none_<spec>)")
    parser.add_argument("--output", type=Path, required=True)
    args = parser.parse_args()
    if args.runs < 1:
        parser.error("--runs doit être positif")

    def worker(first):
        last = min(first + size - 1, args.runs)
        cmd = ["luajit", "Sim/profiles.lua", args.profile, args.only, args.bosses, args.omit,
               str(first), str(last), str(args.seed), "without" if args.without else "-"]
        return subprocess.check_output(cmd, text=True).splitlines()

    size = (args.runs + args.jobs - 1) // args.jobs
    rows = defaultdict(Counter)
    with ThreadPoolExecutor(max_workers=args.jobs) as pool:
        for lines in pool.map(worker, range(1, args.runs + 1, size)):
            for line in lines:
                cls, path, kind, key, total = line.split("\t")
                rows[cls, path][kind, key] += int(total)
    if args.only != "all":
        missing = set(args.only.split(",")) - {key for row in rows for key in row}
        if missing:
            parser.error(f"Classes ou voies inconnues {sorted(missing)}")

    args.output.parent.mkdir(exist_ok=True, parents=True)
    wins = 0
    with args.output.open("w", newline="") as stream:
        writer = csv.writer(stream)
        writer.writerow(["profile", "seed", "bosses", "omit", "class", "path", "metric", "key", "n"])
        for (cls, path), stats in sorted(rows.items()):
            assert stats["runs", "all"] == args.runs
            won = stats["result", "won"]
            wins += won
            print(f"{cls:10} {path:24} {won:4}/{args.runs} {100*won/args.runs:5.1f} %")
            for (kind, key), total in sorted(stats.items()):
                writer.writerow([args.profile, args.seed, args.bosses, args.omit, cls, path, kind, key, total])
    count = args.runs * len(rows)
    print(f"Total {wins}/{count} ({100*wins/count:.1f} %)")


if __name__ == "__main__":
    main()
