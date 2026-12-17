"""Rapport comparatif des campagnes jouées par tools/progression.py."""
import argparse
import csv
from collections import Counter, defaultdict
from pathlib import Path
from statistics import mean

from progression import CLASSES, MODES, PROFILES

TARGETS = {
    "normal": [(0,5),(5,10),(15,25),(30,45),(50,65),(70,80),(25,40),(40,55),(60,75),(80,90),(95,100)],
    "heroic": [None,None,(0,10),(10,20),(20,35),(40,55),(10,20),(20,35),(40,55),(65,80),(85,95)],
    "mythic": [None,None,None,(0,5),(5,10),(10,20),(0,5),(5,10),(10,20),(20,30),(30,45)],
}


def metric(rows, field):
    return mean(int(r[field]) for r in rows)


def summary(rows):
    return (len(rows), sum(int(r["won"]) for r in rows),
            100 * metric(rows,"won"), metric(rows,"zone"))


def read_rows(directory):
    with (directory / "results.csv").open() as f:
        yield from csv.DictReader(f)


def paired(before, after):
    """Rejouer les mêmes départs peut changer les deux issues dans les deux sens."""
    old = {r["seed"]: r for r in before}
    new = {r["seed"]: r for r in after}
    common = old.keys() & new.keys()
    wins = losses = farther = earlier = 0
    for seed in common:
        first, last = old[seed], new[seed]
        wins += int(last["won"]) > int(first["won"])
        losses += int(last["won"]) < int(first["won"])
        farther += int(last["zone"]) > int(first["zone"])
        earlier += int(last["zone"]) < int(first["zone"])
    return len(common), wins, losses, farther, earlier


def comparisons(directory, groups):
    with (directory / "pairs.csv").open("w") as f:
        wr = csv.writer(f)
        wr.writerow(["mode","class","from","to","pairs","new_wins","lost_wins","farther","earlier"])
        for (mode, profile, cls), data in sorted(groups.items()):
            index = PROFILES.index(profile)
            bases = [PROFILES[index - 1]] if profile not in ("B0", "L0") else []
            if profile.startswith("L"):
                bases.append("T" + profile[1:])
            for base in bases:
                before = groups.get((mode, base, cls))
                if before:
                    wr.writerow([mode, cls, base, profile, *paired(before, data)])


def associations(directory, groups):
    """Comparer à difficulté, classe et profil identiques parmi les arrivées en zone 4."""
    counts = defaultdict(Counter)
    for (mode, profile, cls), data in groups.items():
        reached = [r for r in data if r.get("early_cards")]
        wins = sum(int(r["won"]) for r in reached)
        if not reached:
            continue
        for field in ("early_cards", "early_relics"):
            totals = Counter()
            victories = Counter()
            for r in reached:
                items = set(r[field].split())
                totals.update(items)
                if r["won"] == "1":
                    victories.update(items)
            for item, yes in totals.items():
                no = len(reached) - yes
                if min(yes, no) < 3:
                    continue
                # Pondération par le nombre de comparaisons dans chaque strate.
                weight = yes * no / len(reached)
                stats = counts[cls, field, item]
                stats["yes"] += yes
                stats["no"] += no
                stats["weight"] += weight
                stats["with"] += weight * victories[item] / yes
                stats["without"] += weight * (wins - victories[item]) / no
    with (directory / "associations.csv").open("w") as f:
        wr = csv.writer(f)
        wr.writerow(["class", "source", "id", "with", "without", "difference_pp"])
        for key, s in sorted(counts.items()):
            wr.writerow([*key, s["yes"], s["no"], 100 * (s["with"] - s["without"]) / s["weight"]])


def report(directory, rows):
    groups = defaultdict(list)
    paths = defaultdict(list)
    deaths = Counter()
    encounters = Counter()
    for r in rows:
        mode, profile, cls = r["mode"], r["profile"], r["class"]
        groups[mode, profile, cls].append(r)
        paths[mode, profile, cls, r["path"]].append(r)
        for fight in r.get("encounters", "").split():
            encounters[mode, profile, cls, fight] += 1
        if r["won"] == "0":
            deaths[mode, profile, cls, r["fatal"]] += 1
    comparisons(directory, groups)
    associations(directory, groups)
    with (directory / "encounters.csv").open("w") as f:
        wr = csv.writer(f)
        wr.writerow(["mode","profile","class","encounter","deaths","fights"])
        for key in sorted(encounters.keys() | deaths.keys()):
            wr.writerow([*key, deaths[key], encounters.get(key, "")])
    with (directory / "paths.csv").open("w") as f:
        wr = csv.writer(f)
        wr.writerow(["mode","profile","class","path","runs","wins","rate","zone"])
        for key,data in sorted(paths.items()):
            wr.writerow([*key, *summary(data)])
    with (directory / "stages.csv").open("w") as f:
        wr = csv.writer(f)
        wr.writerow(["mode","profile","class","runs","wins","rate","zone","low","high","spread",
                     "gain","zone_gain","legend_gain","legend_zone_gain"])
        for m in MODES:
            print(m, "   N     %   zone  cible  écart ", *(s[:4] for s in CLASSES))
            for i,p in enumerate(PROFILES):
                present = [c for c in CLASSES if groups[m,p,c]]
                if not present:
                    continue
                rates = [100 * metric(groups[m,p,c],"won") for c in present]
                total = [r for c in present for r in groups[m,p,c]]
                n,won,rate,zone = summary(total)
                spread = max(rates)-min(rates)
                target = TARGETS[m][i]
                goal = "%d-%d"%target if target else "-"
                outside = target and not target[0] <= rate <= target[1]
                print(f"{p:<4} {n:4} {rate:5.1f} {zone:5.2f} {goal:>6}{'*' if outside else ' '} {spread:4.1f}  ",
                      *(f"{v:4.0f}" for v in rates))
                groups[m,p,"all"] = total
                for c in [*present,"all"]:
                    now = summary(groups[m,p,c])
                    prev = groups[m,PROFILES[i-1],c] if i not in (0,6) else []
                    gain = [now[k]-summary(prev)[k] for k in (2,3)] if prev else ["",""]
                    base = groups[m, "T" + p[1:], c] if p.startswith("L") else []
                    legend = [now[k]-summary(base)[k] for k in (2,3)] if base else ["",""]
                    wr.writerow([m,p,c,*now,*(target or ("","")),spread if c=="all" else "",*gain,*legend])


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("directory",type=Path)
    args = parser.parse_args()
    report(args.directory, read_rows(args.directory))
