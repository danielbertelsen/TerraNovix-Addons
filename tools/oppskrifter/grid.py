"""The crafting grid (punkt 889): which recipes cannot be laid in it, and which two take the same cells.
Follows find_craft in the game's recipes.gd: a pattern may stand anywhere and be mirrored, a shapeless recipe is one thing a cell."""
import itertools


def _cells(r, expand):
    """shaped: (w, h, [set or None per cell]); shapeless: [set per cell]"""
    if r["type"] == "shaped":
        key = {c: expand(v) for c, v in r["key"].items()}
        return len(r["pattern"][0]), len(r["pattern"]), [key.get(c) for row in r["pattern"] for c in row]
    return [expand(g["item"]) for g in r["ingredients"] for _ in range(g.get("count", 1))]


def _pairing(a, b):
    """can every cell of a be paired with its own cell of b that takes a common thing?"""
    if not a:
        return True
    return any(a[0] & b[j] and _pairing(a[1:], b[:j] + b[j + 1:]) for j in range(len(b)))


def _same(a, b):
    sa, sb = isinstance(a, tuple), isinstance(b, tuple)
    if sa and sb:
        if a[:2] != b[:2]:
            return False
        w = a[0]
        mirrored = [c for y in range(a[1]) for c in reversed(b[2][y * w:(y + 1) * w])]
        return any(all((x is None) == (y is None) and (x is None or x & y) for x, y in zip(a[2], m)) for m in (b[2], mirrored))
    la = [c for c in (a[2] if sa else a) if c is not None]
    lb = [c for c in (b[2] if sb else b) if c is not None]
    return len(la) == len(lb) and _pairing(la, lb)


def check(recipes, tags):
    """recipes as tnx.recipes.get gives them. -> {"not_in_grid": [...], "clashes": [...]}"""
    expand = lambda sel: frozenset(tags.get(sel, [])) if sel.startswith("#") else frozenset([sel])
    bench = lambda r: r.get("station") in ("hand", "base:workbench")
    not_in_grid = [{"id": r["id"], "why": "process" if r["type"] == "process" else "time"} for r in recipes
                   if bench(r) and not r.get("locked") and (r["type"] == "process" or r["type"] in ("shaped", "shapeless") and r.get("time"))]
    # the game matches the pattern against the cells in use, so a pattern with an empty outer row or column never fits
    edge = lambda p: not "".join(p[0] + p[-1]).strip(" .") or not "".join(x[0] for x in p).strip(" .") or not "".join(x[-1] for x in p).strip(" .")
    not_in_grid += [{"id": r["id"], "why": "empty edge"} for r in recipes if r["type"] == "shaped" and not r.get("locked") and edge(r["pattern"])]
    grid = [(r, _cells(r, expand)) for r in recipes if r["type"] in ("shaped", "shapeless") and not r.get("time") and not r.get("locked")]
    by_size = {}
    for r, c in grid:
        by_size.setdefault(sum(x is not None for x in (c[2] if isinstance(c, tuple) else c)), []).append((r, c))
    clashes = []
    for group in by_size.values():
        for (r1, c1), (r2, c2) in itertools.combinations(group, 2):
            together = r1["station"] == r2["station"] or "hand" in (r1["station"], r2["station"])
            if together and r1["result"]["item"] != r2["result"]["item"] and _same(c1, c2):
                clashes.append([r1["id"], r2["id"]])
    return {"not_in_grid": not_in_grid, "clashes": clashes}
