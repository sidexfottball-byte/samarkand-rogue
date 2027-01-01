# Какие приёмы идут в игру (одобрены 2027-01-01). Исходники поз лежат в src/<пятёрка>.
BATCHES = {
    "b1": ["z01", "z03", "z04"],
    "b2": ["z08", "z09"],
    "b4": ["z16", "z17", "z20"],
    "b6": ["z24", "z28"],
    "b8": ["z36", "z43"],
    "my": ["k1", "k4"],
}
TWO = []                               # в этих приёмах есть второй стражник
STYLES = ["guard", "watch", "shield", "captain", "bandit", "archer"]      # с кем приёмы играются целиком
LOOKS = ["doppi", "turban", "wrap", "patch", "chapan", "lamellar", "leather"]      # слои одежды вора (hero3d.gd)


def actors(cid):
    return ["h", "e"] + (["f"] if cid in TWO else [])
