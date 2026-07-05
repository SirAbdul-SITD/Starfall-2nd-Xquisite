#!/usr/bin/env python3
"""
Star Battle (1-star variant) generator with unique-solution verification.

Rules:
- N x N grid divided into N connected regions.
- Place exactly 1 star in every row, every column, and every region.
- No two stars may be orthogonally or diagonally adjacent.
"""

import random
import sys
from collections import deque


def neighbors4(r, c, N):
    for dr, dc in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        nr, nc = r + dr, c + dc
        if 0 <= nr < N and 0 <= nc < N:
            yield nr, nc


def gen_star_placement(N, rng, tries=300):
    cols = list(range(N))
    for _ in range(tries):
        rng.shuffle(cols)
        ok = True
        for r in range(N):
            for r2 in range(r + 1, N):
                if abs(cols[r] - cols[r2]) <= 1 and abs(r - r2) <= 1:
                    ok = False
                    break
            if not ok:
                break
        if ok:
            return [(r, cols[r]) for r in range(N)]
    return None


def grow_regions(stars, N, rng, tries=100):
    for _ in range(tries):
        owner = [[-1] * N for _ in range(N)]
        frontiers = []
        for i, (r, c) in enumerate(stars):
            owner[r][c] = i
            frontiers.append([(r, c)])
        remaining = N * N - N
        active = list(range(N))
        stalled = set()
        while remaining > 0 and len(stalled) < N:
            rng.shuffle(active)
            progressed = False
            for i in active:
                if i in stalled:
                    continue
                if not frontiers[i]:
                    stalled.add(i)
                    continue
                fr, fc = rng.choice(frontiers[i])
                opts = [(nr, nc) for nr, nc in neighbors4(fr, fc, N)
                        if owner[nr][nc] == -1]
                if not opts:
                    frontiers[i].remove((fr, fc))
                    if not frontiers[i]:
                        stalled.add(i)
                    continue
                nr, nc = rng.choice(opts)
                owner[nr][nc] = i
                frontiers[i].append((nr, nc))
                remaining -= 1
                progressed = True
            if not progressed and remaining > 0:
                break
        if remaining == 0:
            return owner
    return None


def count_solutions(N, owner, cap=2, node_limit=300000):
    region_of = {}
    for r in range(N):
        for c in range(N):
            region_of[(r, c)] = owner[r][c]

    col_used = [False] * N
    region_used = [False] * N
    placed = []

    solutions = [0]
    nodes = [0]
    aborted = [False]

    def adjacent_to_any(r, c):
        for pr, pc in placed:
            if abs(pr - r) <= 1 and abs(pc - c) <= 1:
                return True
        return False

    def bt(row):
        if solutions[0] >= cap or aborted[0]:
            return
        nodes[0] += 1
        if nodes[0] > node_limit:
            aborted[0] = True
            return
        if row == N:
            solutions[0] += 1
            return
        for c in range(N):
            if col_used[c]:
                continue
            reg = region_of[(row, c)]
            if region_used[reg]:
                continue
            if adjacent_to_any(row, c):
                continue
            col_used[c] = True
            region_used[reg] = True
            placed.append((row, c))
            bt(row + 1)
            placed.pop()
            region_used[reg] = False
            col_used[c] = False
            if solutions[0] >= cap or aborted[0]:
                return

    bt(0)
    if aborted[0]:
        return cap + 1
    return solutions[0]


def _find_two_solutions(N, owner, cap=2, node_limit=200000):
    """Return up to `cap` distinct star placements (each a list of (r,c)),
    plus an aborted flag."""
    region_of = {}
    for r in range(N):
        for c in range(N):
            region_of[(r, c)] = owner[r][c]
    col_used = [False] * N
    region_used = [False] * N
    placed = []
    found = []
    nodes = [0]
    aborted = [False]

    def adjacent_to_any(r, c):
        for pr, pc in placed:
            if abs(pr - r) <= 1 and abs(pc - c) <= 1:
                return True
        return False

    def bt(row):
        if len(found) >= cap or aborted[0]:
            return
        nodes[0] += 1
        if nodes[0] > node_limit:
            aborted[0] = True
            return
        if row == N:
            found.append(list(placed))
            return
        for c in range(N):
            if col_used[c]:
                continue
            reg = region_of[(row, c)]
            if region_used[reg]:
                continue
            if adjacent_to_any(row, c):
                continue
            col_used[c] = True
            region_used[reg] = True
            placed.append((row, c))
            bt(row + 1)
            placed.pop()
            region_used[reg] = False
            col_used[c] = False
            if len(found) >= cap or aborted[0]:
                return

    bt(0)
    return found, aborted[0]


def repair_to_unique(owner, N, target_stars, rng, max_rounds=20):
    """Given a region layout whose puzzle isn't unique, try to reach
    uniqueness by re-growing the regions belonging to cells where an
    alternate solution differs from the target, biasing growth so the
    target star's region absorbs more of the disputed territory. This is
    far cheaper than regenerating a fresh star placement + region layout
    from scratch each time."""
    import time as _time
    start = _time.time()
    cur_owner = [row[:] for row in owner]
    target_set = set(target_stars)
    seen_configs = set()

    for _ in range(max_rounds):
        if _time.time() - start > 1.2:
            return None
        config_sig = tuple(tuple(row) for row in cur_owner)
        if config_sig in seen_configs:
            # we've cycled back to a configuration already tried; force a
            # different candidate order / random perturbation to escape
            pass
        seen_configs.add(config_sig)
        sols, aborted = _find_two_solutions(N, cur_owner, cap=2, node_limit=60000)
        if aborted:
            n = count_solutions(N, cur_owner, cap=2, node_limit=120000)
            if n == 1:
                return cur_owner
            continue
        if len(sols) <= 1:
            return cur_owner
        alt = None
        for s in sols:
            if set(s) != target_set:
                alt = s
                break
        if alt is None:
            return cur_owner
        target_star_in_region = {}
        for (r, c) in target_stars:
            target_star_in_region[cur_owner[r][c]] = (r, c)
        alt_star_in_region = {}
        for (r, c) in alt:
            alt_star_in_region[cur_owner[r][c]] = (r, c)

        candidates = []
        for reg, alt_cell in alt_star_in_region.items():
            tgt_cell = target_star_in_region.get(reg)
            if tgt_cell is not None and tgt_cell != alt_cell:
                candidates.append((reg, alt_cell))
        if not candidates:
            continue
        rng.shuffle(candidates)
        changed = False
        for (reg, (ar, ac)) in candidates:
            if (ar, ac) in target_set:
                continue
            neighbor_regions = set()
            for nr, nc in neighbors4(ar, ac, N):
                nreg = cur_owner[nr][nc]
                if nreg != reg:
                    neighbor_regions.add(nreg)
            if not neighbor_regions:
                continue
            # avoid moving into a region we'd immediately want to move back
            # out of: prefer a neighbor region whose own target star cell is
            # NOT adjacent to (ar,ac), reducing oscillation risk
            neighbor_list = list(neighbor_regions)
            rng.shuffle(neighbor_list)
            moved = False
            for new_reg in neighbor_list:
                old = cur_owner[ar][ac]
                cur_owner[ar][ac] = new_reg
                new_sig = tuple(tuple(row) for row in cur_owner)
                if new_sig in seen_configs:
                    cur_owner[ar][ac] = old
                    continue
                if _region_connected(cur_owner, N, old) and \
                   _region_connected(cur_owner, N, new_reg):
                    moved = True
                    break
                cur_owner[ar][ac] = old
            if moved:
                changed = True
                break
        if not changed:
            continue
    n = count_solutions(N, cur_owner, cap=2, node_limit=150000)
    if n == 1:
        return cur_owner
    return None


def _region_connected(owner, N, region_id):
    cells = [(r, c) for r in range(N) for c in range(N)
             if owner[r][c] == region_id]
    if not cells:
        return False
    seen = {cells[0]}
    dq = deque([cells[0]])
    while dq:
        r, c = dq.popleft()
        for nr, nc in neighbors4(r, c, N):
            if owner[nr][nc] == region_id and (nr, nc) not in seen:
                seen.add((nr, nc))
                dq.append((nr, nc))
    return len(seen) == len(cells)


def make_puzzle(N, rng, max_tries=5):
    for _ in range(max_tries):
        stars = gen_star_placement(N, rng)
        if stars is None:
            continue
        owner = grow_regions(stars, N, rng)
        if owner is None:
            continue
        n = count_solutions(N, owner, cap=2, node_limit=150000)
        if n == 1:
            return owner, stars
        repaired = repair_to_unique(owner, N, stars, rng, max_rounds=40)
        if repaired is not None:
            return repaired, stars
    return None


def serialize(N, owner, stars, pid, tier):
    flat_owner = []
    for r in range(N):
        for c in range(N):
            flat_owner.append(owner[r][c])
    flat_sol = [0] * (N * N)
    for (r, c) in stars:
        flat_sol[r * N + c] = 1
    return {
        "id": pid, "tier": tier, "n": N,
        "regions": flat_owner, "solution": flat_sol,
    }


def main():
    rng = random.Random(20260706)
    tiers = [
        (50, 6, "easy"),
        (50, 8, "medium"),
        (50, 9, "hard"),
    ]
    out = []
    pid = 0
    for cnt, N, tier in tiers:
        made = attempts = 0
        while made < cnt and attempts < cnt * 30:
            attempts += 1
            res = make_puzzle(N, rng, max_tries=20)
            if res is None:
                continue
            owner, stars = res
            out.append(serialize(N, owner, stars, pid, tier))
            pid += 1
            made += 1
            if made % 10 == 0:
                print(f"  {tier} N={N}: {made}/{cnt}", file=sys.stderr)
        print(f"Tier {tier}: {made} ({attempts} attempts)", file=sys.stderr)
    import json
    with open("/home/claude/starbattle/puzzles.json", "w") as f:
        json.dump(out, f)
    print(f"TOTAL: {len(out)}", file=sys.stderr)


if __name__ == "__main__":
    main()
