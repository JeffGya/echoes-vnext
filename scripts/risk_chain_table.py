"""Table of the RISK_CHAIN lines in <folder>/*/log.txt. See scripts/risk-chain.sh."""
import glob
import json
import statistics as st
import sys

chains = {}
for path in glob.glob(sys.argv[1] + "/*/log.txt"):
    for line in open(path, errors="replace"):
        if "RISK_CHAIN {" in line:
            r = json.loads(line[line.index("{"):line.rindex("}") + 1])
            cell = "lost starts" if r["realm"] == "lost" else f"{r['realm']} Realm, {r['size']} Echoes"
            chains.setdefault(cell, {}).setdefault(r["seed"], {}).setdefault(r["arm"], []).append(r)


def cut(links, n):
    return sorted(links, key=lambda r: r["link"])[:n]


def spread(values):
    return f"{st.mean(values):.2f} (sd {st.pstdev(values):.2f})"


def won(links):
    return sum(r["win"] for r in links)


for length in (3, 5):
    print(f"\n## Chains of {length} fights\n")
    print("| Case | Health | Chains | All fights won | Fights won per chain | Falls per chain | Refused turns per fight | Fear at the end of a fight | Echoes past the health stop, per chain |")
    print("|---|---|---|---|---|---|---|---|---|")
    for cell in sorted(chains):
        pairs = {s: a for s, a in chains[cell].items() if len(a) == 2}
        for arm in ("full", "lasting"):
            runs = [cut(a[arm], length) for a in pairs.values()]
            fights = [r for run in runs for r in run]
            print(f"| {cell} | {arm} | {len(runs)} | {sum(won(r) == length for r in runs)} | {spread([won(r) for r in runs])} "
                  f"| {spread([sum(r['falls'] for r in run) for run in runs])} | {st.mean(r['refused'] for r in fights):.2f} "
                  f"| {st.mean(r['fear'] for r in fights):.0f} | {st.mean(sum(r['stops'] for r in run) for run in runs):.2f} |")
        diff = [won(cut(a["lasting"], length)) - won(cut(a["full"], length)) for a in pairs.values()]
        falls = [sum(r["falls"] for r in cut(a["lasting"], length)) - sum(r["falls"] for r in cut(a["full"], length)) for a in pairs.values()]
        print(f"| {cell} | **difference** | {len(diff)} | | **{spread(diff)}** | **{spread(falls)}** | | | |")

print("\n## Party health left after each fight (mean, in %, with the number of chains that played it)\n")
print("| Case | Health | 1 | 2 | 3 | 4 | 5 |\n|---|---|---|---|---|---|---|")
for cell in sorted(chains):
    for arm in ("full", "lasting"):
        row = []
        for link in range(1, 6):
            left = [r["left"] * 100 for a in chains[cell].values() for r in a.get(arm, []) if r["link"] == link]
            row.append(f"{st.mean(left):.0f} ({len(left)})" if left else "-")
        print(f"| {cell} | {arm} | " + " | ".join(row) + " |")
print("\nFights in total:", sum(len(l) for c in chains.values() for a in c.values() for l in a.values()))
