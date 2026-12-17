"""Depuis la racine du dépôt, mesurer la progression à contenu constant."""
import argparse
import csv
import hashlib
import json
import subprocess
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

CLASSES = "warlock druid rogue priest warrior hunter mage".split()
PROFILES = "B0 T0 T6 T12 T18 T24 L0 L6 L12 L18 L24".split()
MODES = "normal heroic mythic".split()
UNTARGETED = {"heroic": {"B0", "T0"}, "mythic": {"B0", "T0", "T6"}}
FIELDS = ("mode profile class i seed path spec points won zone cleared epics fatal damage healing wards failed "
          "cards relics played events early_cards early_relics encounters").split()


def rules_hash():
    digest = hashlib.sha256()
    for folder in ("Core", "Data", "Sim"):
        for path in sorted(Path(folder).rglob("*.lua")):
            if folder == "Sim" and path.name.startswith(("tests", "ui_")):
                continue
            digest.update(str(path).encode())
            digest.update(path.read_bytes())
    digest.update(Path("SlayTheDragon.toc").read_bytes())
    return digest.hexdigest()


def validate(row, tasks, runs, base):
    if len(row) != len(FIELDS):
        raise ValueError(f"Ligne incomplète {row[:5]}")
    m, p, c, i, seed, path, _, points, won, zone = row[:10]
    i = int(i)
    if not ((c, m, p) in tasks and 1 <= i <= runs and int(seed) == base * 1000003 + i
            and int(points) == int(p[1:]) and p.startswith("L") == (path != "-")
            and 1 <= int(zone) <= 7 and (won == "0" or (won == "1" and zone == "7"))
            and (p != "B0" or int(row[11]) == 0)):
        raise ValueError(f"Départ incompatible {row[:12]}")
    return c, m, p, i


def resume(paths, tasks, runs, base):
    rows = {}
    for path in paths:
        if not path.exists():
            continue
        # Une interruption peut couper le dernier départ. Le travailleur vide
        # son tampon après chaque ligne et aucune valeur ne contient de saut.
        with path.open("rb+") as f:
            data = f.read()
            f.truncate(data.rfind(b"\n") + 1)
        for row in csv.reader(data.decode().split("\n")[:-1]):
            key = validate(row, tasks, runs, base)
            if key in rows:
                raise ValueError(f"Doublon {key}")
            rows[key] = row
    return rows


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("out", type=Path)
    parser.add_argument("--runs", type=int, default=210, help="Départs par classe, mode et profil")
    parser.add_argument("--seed", type=int, default=944)
    parser.add_argument("--jobs", type=int, choices=range(1, 9), default=8)
    parser.add_argument("--profiles", nargs="+", choices=PROFILES, default=PROFILES)
    parser.add_argument("--classes", nargs="+", choices=CLASSES, default=CLASSES)
    parser.add_argument("--modes", nargs="+", choices=MODES, default=MODES)
    parser.add_argument("--targets", action="store_true", help="Uniquement les 28 cases avec une cible")
    a = parser.parse_args()
    tasks = [(c, m, p) for c in a.classes for m in a.modes for p in a.profiles
             if not (a.targets and p in UNTARGETED.get(m, set()))]
    if a.runs < 1 or not tasks or len(tasks) != len(set(tasks)):
        parser.error("Plan vide, dupliqué ou nombre de départs invalide")
    a.out.mkdir(parents=True, exist_ok=True)
    metadata = a.out / "protocol.json"
    protocol = json.dumps(dict(rules=rules_hash(), seed=a.seed, tasks=tasks, jobs=a.jobs,
                               bot="human", skill=0.5), indent=2)
    if metadata.exists():
        if metadata.read_text() != protocol:
            parser.error("Moteur ou protocole différent, choisir un autre dossier")
    elif any(a.out.glob("part*.csv")):
        parser.error("Impossible de vérifier le protocole précédent")
    else:
        metadata.write_text(protocol)
    paths = [a.out / f"part{i}.csv" for i in range(a.jobs)]
    task_set = set(tasks)
    rows = resume(paths, task_set, a.runs, a.seed)
    jobs = []
    for first in range(1, a.runs + 1, 15):
        for c, m, p in tasks:
            last = min(a.runs, first + 14)
            start = first
            for i in range(first, last + 2):
                if i > last or (c, m, p, i) in rows:
                    if i > start:
                        jobs.append(f"{c} {m} {p} {start} {i - 1} {a.seed}\n")
                    start = i + 1

    def worker(j):
        schedule = paths[j].with_suffix(".txt")
        schedule.write_text("".join(jobs[j::a.jobs]))
        with paths[j].open("a") as f:
            subprocess.run(["luajit", "Sim/progression.lua", str(schedule)], stdout=f, check=True)

    if jobs:
        with ThreadPoolExecutor(a.jobs) as pool:
            list(pool.map(worker, range(a.jobs)))
        rows = resume(paths, task_set, a.runs, a.seed)
    if len(rows) != len(tasks) * a.runs:
        raise RuntimeError("Départs manquants")
    with (a.out / "results.csv").open("w", newline="") as out:
        wr = csv.writer(out)
        wr.writerow(FIELDS)
        for key in sorted(rows):
            wr.writerow(rows[key])
    print(len(rows), "campagnes vérifiées")


if __name__ == "__main__":
    main()
