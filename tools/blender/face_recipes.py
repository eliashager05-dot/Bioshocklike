"""Who has which face. Values are MakeHuman sculpting targets; "eyes/", "cheek/" and "ears/" are applied to both sides."""

# Expressions the game mixes: name -> sculpting units.
KEYS = {
    "blink": {"eye-left-closure": 1.0, "eye-right-closure": 1.0},
    "open": {"mouth-open": 0.8, "mouth-part-later": 0.3},
    "wide": {"mouth-retraction": 0.7, "mouth-open": 0.22, "mouth-parling": 0.4},
    "round": {"mouth-pursing": 0.75, "mouth-protusion": 0.7, "mouth-open": 0.25},
    "press": {"mouth-compression": 0.7},
    "smile": {"mouth-corner-puller": 0.75, "eye-left-slit": 0.22, "eye-right-slit": 0.22},
    "sad": {"eyebrows-left-inner-up": 0.9, "eyebrows-right-inner-up": 0.9, "mouth-depression": 0.5},
    "stern": {"eyebrows-left-down": 0.8, "eyebrows-right-down": 0.8, "mouth-compression": 0.35, "eye-left-slit": 0.25, "eye-right-slit": 0.25},
    "alarm": {"eyebrows-left-up": 0.9, "eyebrows-right-up": 0.9, "eye-left-opened-up": 0.8, "eye-right-opened-up": 0.8, "mouth-open": 0.2},
}

RED = (0.80, 0.36, 0.36)
ROSE = (0.90, 0.62, 0.60)
UPDO = {"hair": "ponytail01", "cut": -0.098}

PEOPLE = {
    # Dr. Ilse Marenholt: narrow, awake, tired, grey in the dark hair, reading glasses.
    "marenholt": {"man": False, "age": 0.66, "weight": 0.36, "skin": "middleage_caucasian_female", "eyes": "grey", "brows": "eyebrow006", "tint": (0.17, 0.13, 0.115), **UPDO, "knot": {"volume": 0.10, "size": 0.9, "curls": True},
                  "lips": (0.86, 0.60, 0.58), "lids": (0.86, 0.78, 0.76), "glasses": True,
                  "shape": {"head/head-oval": 0.5, "head/head-invertedtriangular": 0.4, "cheek/cheek-bones-incr": 0.7, "cheek/cheek-volume-decr": 0.4, "nose/nose-scale-vert-incr": 0.35, "nose/nose-hump-incr": 0.35, "nose/nose-scale-horiz-decr": 0.4,
                            "eyes/eye-scale-incr": 0.45, "eyes/eye-bag-incr": 0.25, "chin/chin-prominent-incr": 0.25, "mouth/mouth-scale-horiz-incr": 0.2, "eyebrows/eyebrows-angle-up": 0.25}},
}

PEOPLE.update({
    # Frau Lobwein, the mask maker: round, warm, sharp-eyed, copper hair.
    "lobwein": {"man": False, "age": 0.70, "weight": 0.78, "skin": "middleage_caucasian_female", "eyes": "green", "brows": "eyebrow003", "tint": (0.30, 0.105, 0.04), **UPDO, "knot": {"volume": 0.17, "size": 1.15},
                "lips": RED, "rouge": ROSE, "lids": (0.80, 0.80, 0.78),
                "shape": {"head/head-round": 0.7, "cheek/cheek-volume-incr": 0.5, "nose/nose-scale-horiz-incr": 0.3, "nose/nose-point-up": 0.3, "eyes/eye-scale-incr": 0.4, "mouth/mouth-dimples-in": 0.4, "neck/neck-double-incr": 0.3, "mouth/mouth-cupidsbow-incr": 0.4}},
    # The plum seller: old, weathered, white hair, kind.
    "plum": {"man": False, "age": 0.92, "weight": 0.5, "skin": "old_caucasian_female", "eyes": "lightblue", "brows": "eyebrow010", "tint": (0.62, 0.60, 0.57), **UPDO, "knot": {"volume": 0.09, "size": 0.85, "curls": False},
             "lips": (0.92, 0.72, 0.70), "rouge": (0.95, 0.76, 0.72),
             "shape": {"head/head-oval": 0.4, "nose/nose-volume-incr": 0.35, "nose/nose-point-down": 0.3, "eyes/eye-scale-incr": 0.4, "eyes/eye-bag-incr": 0.4, "ears/ear-lobe-incr": 0.6, "chin/chin-prominent-incr": 0.35, "cheek/cheek-volume-decr": 0.3}},
    # Chief gardener Quint: broad, sunburnt, full grey beard.
    "quint": {"man": True, "age": 0.76, "weight": 0.66, "muscle": 0.65, "skin": "middleage_caucasian_male", "eyes": "brownlight", "brows": "eyebrow009", "tint": (0.24, 0.20, 0.17), "hair": "short02", "beard": "full", "beard_tint": (0.34, 0.31, 0.28),
              "rouge": (1.0, 0.72, 0.62), "shape": {"head/head-square": 0.6, "nose/nose-volume-incr": 0.6, "nose/nose-hump-incr": 0.3, "eyebrows/eyebrows-trans-forward": 0.4, "eyes/eye-bag-incr": 0.4, "mouth/mouth-laugh-lines-in": 0.4, "eyes/eye-scale-incr": 0.25}},
    # The man from number 14: hollow, unshaven, eyes that have not slept.
    "weeper": {"man": True, "age": 0.62, "weight": 0.24, "muscle": 0.4, "skin": "middleage_caucasian_male", "eyes": "deepblue", "brows": "eyebrow011", "tint": (0.10, 0.06, 0.04), "hair": "short02", "beard": "full", "beard_length": 0.22,
               "lids": (0.80, 0.62, 0.60), "shape": {"head/head-rectangular": 0.6, "cheek/cheek-volume-decr": 0.8, "cheek/cheek-bones-incr": 0.6, "eyes/eye-bag-incr": 0.8, "nose/nose-scale-vert-incr": 0.4, "eyebrows/eyebrows-angle-up": 0.6, "mouth/mouth-angles-down": 0.4, "eyes/eye-scale-incr": 0.35}},
    # The lady who receives new arrivals: the city's prettiest smile.
    "greeter": {"man": False, "age": 0.48, "weight": 0.45, "skin": "young_caucasian_female2", "eyes": "bluegreen", "brows": "eyebrow002", "tint": (0.50, 0.30, 0.12), **UPDO, "knot": {"volume": 0.20, "size": 1.1},
                "lips": (0.78, 0.26, 0.28), "rouge": ROSE, "lids": (0.78, 0.74, 0.76),
                "shape": {"head/head-oval": 0.6, "eyes/eye-scale-incr": 0.7, "nose/nose-scale-horiz-decr": 0.4, "nose/nose-point-up": 0.35, "mouth/mouth-upperlip-volume-incr": 0.35, "mouth/mouth-lowerlip-volume-incr": 0.35, "chin/chin-width-decr": 0.4, "cheek/cheek-bones-incr": 0.35}},
    # The clerk of the levy: slicked hair, waxed moustache, glasses.
    "clerk": {"man": True, "age": 0.60, "weight": 0.44, "skin": "middleage_caucasian_male", "eyes": "ice", "brows": "eyebrow012", "tint": (0.055, 0.035, 0.025), "hair": "short04", "beard": "waxed", "glasses": True,
              "shape": {"head/head-diamond": 0.5, "nose/nose-hump-incr": 0.5, "nose/nose-scale-horiz-decr": 0.4, "chin/chin-width-decr": 0.4, "mouth/mouth-scale-horiz-decr": 0.3, "eyes/eye-scale-incr": 0.2}},
    # Everybody else.
    "woman_a": {"man": False, "age": 0.50, "weight": 0.5, "race": {"african": 1.0}, "skin": "young_african_female", "eyes": "brown", "brows": "eyebrow003", "tint": (0.035, 0.022, 0.017), **UPDO, "knot": {"volume": 0.18, "size": 1.25},
                "lips": (0.86, 0.50, 0.50), "rouge": (1.0, 0.78, 0.72), "shape": {"head/head-oval": 0.4, "eyes/eye-scale-incr": 0.5, "cheek/cheek-bones-incr": 0.4, "chin/chin-width-decr": 0.3}},
    "woman_b": {"man": False, "age": 0.52, "weight": 0.44, "race": {"asian": 1.0}, "skin": "young_asian_female", "eyes": "brown", "brows": "eyebrow002", "tint": (0.03, 0.022, 0.02), **UPDO, "knot": {"volume": 0.12, "size": 1.1},
                "lips": RED, "rouge": ROSE, "shape": {"head/head-oval": 0.5, "eyes/eye-scale-incr": 0.35, "nose/nose-scale-horiz-decr": 0.2}},
    "woman_c": {"man": False, "age": 0.62, "weight": 0.62, "skin": "middleage_caucasian_female", "eyes": "brown", "brows": "eyebrow006", "tint": (0.20, 0.09, 0.04), **UPDO, "knot": {"volume": 0.15},
                "lips": RED, "rouge": ROSE, "lids": (0.82, 0.76, 0.80), "shape": {"head/head-square": 0.4, "nose/nose-scale-depth-incr": 0.3, "nose/nose-greek-incr": 0.4, "eyes/eye-scale-incr": 0.3, "mouth/mouth-scale-horiz-incr": 0.3}},
    "woman_d": {"man": False, "age": 0.44, "weight": 0.4, "skin": "young_caucasian_female", "eyes": "blue", "brows": "eyebrow003", "tint": (0.17, 0.05, 0.025), **UPDO, "knot": {"volume": 0.22, "size": 1.35},
                "lips": (0.74, 0.22, 0.25), "rouge": ROSE, "lids": (0.66, 0.62, 0.68), "shape": {"head/head-triangular": 0.4, "eyes/eye-scale-incr": 0.6, "nose/nose-scale-vert-decr": 0.3, "mouth/mouth-cupidsbow-incr": 0.6, "mouth/mouth-scale-horiz-decr": 0.25, "cheek/cheek-volume-incr": 0.3}},
    "man_a": {"man": True, "age": 0.48, "weight": 0.46, "muscle": 0.55, "skin": "young_caucasian_male", "eyes": "green", "brows": "eyebrow009", "tint": (0.15, 0.075, 0.035), "hair": "short04",
              "shape": {"head/head-square": 0.4, "chin/chin-cleft-incr": 0.5, "chin/chin-jaw-drop-incr": 0.2, "nose/nose-greek-incr": 0.4, "eyes/eye-scale-incr": 0.3}},
    "man_b": {"man": True, "age": 0.58, "weight": 0.55, "race": {"african": 1.0}, "skin": "middleage_african_male", "eyes": "brown", "brows": "eyebrow009", "tint": (0.03, 0.022, 0.018), "hair": "short01", "beard": "moustache",
              "shape": {"head/head-oval": 0.4, "cheek/cheek-bones-incr": 0.4, "eyes/eye-scale-incr": 0.3}},
    "man_c": {"man": True, "age": 0.90, "weight": 0.5, "skin": "old_caucasian_male", "eyes": "grey", "brows": "eyebrow011", "tint": (0.42, 0.40, 0.37), "hair": "short04", "beard": "full",
              "shape": {"head/head-rectangular": 0.4, "nose/nose-volume-incr": 0.5, "ears/ear-scale-incr": 0.4, "eyes/eye-bag-incr": 0.4, "eyes/eye-scale-incr": 0.25}},
    "man_d": {"man": True, "age": 0.66, "weight": 0.84, "muscle": 0.4, "skin": "middleage_caucasian_male", "eyes": "brown", "brows": "eyebrow012", "tint": (0.26, 0.11, 0.045), "hair": "short04", "beard": "waxed", "rouge": (1.0, 0.70, 0.64),
              "shape": {"head/head-round": 0.7, "neck/neck-double-incr": 0.7, "nose/nose-point-up": 0.3, "cheek/cheek-volume-incr": 0.5, "eyes/eye-scale-incr": 0.2}},
    "man_e": {"man": True, "age": 0.64, "weight": 0.44, "race": {"asian": 1.0}, "skin": "middleage_asian_male", "eyes": "brown", "brows": "eyebrow009", "tint": (0.05, 0.045, 0.045), "hair": "short04", "beard": "goatee", "beard_length": 0.5,
              "shape": {"head/head-oval": 0.4, "cheek/cheek-bones-incr": 0.5, "eyes/eye-scale-incr": 0.2}},
    # The hunted who hunt: pale, sleepless, one half already porcelain.
    "hunter_a": {"man": True, "age": 0.72, "weight": 0.18, "muscle": 0.3, "skin": "middleage_caucasian_male", "eyes": "ice", "brows": "eyebrow011", "tint": (0.10, 0.08, 0.07), "hair": "short04", "porcelain": "half", "pallor": (0.80, 0.80, 0.84), "lids": (0.46, 0.36, 0.42), "lips": (0.62, 0.52, 0.60),
                 "shape": {"head/head-rectangular": 0.5, "cheek/cheek-bones-incr": 0.9, "cheek/cheek-volume-decr": 0.9, "eyes/eye-bag-incr": 0.6, "nose/nose-hump-incr": 0.4, "eyes/eye-scale-incr": 0.3}},
    "hunter_b": {"man": True, "age": 0.86, "weight": 0.34, "skin": "old_caucasian_male", "eyes": "grey", "brows": "eyebrow009", "tint": (0.30, 0.28, 0.26), "hair": "short04", "beard": "full", "beard_length": 0.22, "porcelain": "half", "pallor": (0.78, 0.78, 0.80), "lids": (0.50, 0.38, 0.42), "lips": (0.62, 0.52, 0.58),
                 "shape": {"head/head-square": 0.5, "cheek/cheek-volume-decr": 0.5, "eyes/eye-bag-incr": 0.7, "nose/nose-volume-incr": 0.5, "eyes/eye-scale-incr": 0.2}},
    "hunter_c": {"man": True, "age": 0.60, "weight": 0.3, "race": {"african": 1.0}, "skin": "middleage_african_male", "eyes": "ice", "brows": "eyebrow009", "tint": (0.03, 0.025, 0.022), "hair": "short01", "porcelain": "half", "pallor": (0.86, 0.90, 0.98), "lids": (0.55, 0.48, 0.55),
                 "shape": {"head/head-oval": 0.4, "cheek/cheek-bones-incr": 0.8, "cheek/cheek-volume-decr": 0.7, "eyes/eye-bag-incr": 0.4, "eyes/eye-scale-incr": 0.4}},
    # The Weightless: only the mouth is still theirs.
    "light_a": {"man": False, "age": 0.50, "weight": 0.12, "skin": "young_caucasian_female", "eyes": "ice", "brows": "eyebrow003", "tint": (0.055, 0.045, 0.045), "hair": "long01", "porcelain": "upper", "pallor": (0.80, 0.82, 0.88), "lips": (0.55, 0.42, 0.52),
                "shape": {"head/head-oval": 0.6, "cheek/cheek-bones-incr": 0.9, "cheek/cheek-volume-decr": 1.0}},
    "light_b": {"man": False, "age": 0.60, "weight": 0.16, "race": {"asian": 1.0}, "skin": "middleage_asian_female", "eyes": "ice", "brows": "eyebrow003", "tint": (0.30, 0.29, 0.28), "hair": "long01", "porcelain": "upper", "pallor": (0.80, 0.82, 0.86), "lips": (0.55, 0.42, 0.50),
                "shape": {"head/head-oval": 0.4, "cheek/cheek-bones-incr": 0.8, "cheek/cheek-volume-decr": 0.9}},
    # Behind the port of the diving helmet.
    "bearer_a": {"man": True, "age": 0.74, "weight": 0.86, "muscle": 0.7, "skin": "middleage_caucasian_male", "eyes": "grey", "brows": "eyebrow009", "tint": (0.12, 0.08, 0.06), "hair": "short04", "beard": "moustache", "porcelain": "half", "pallor": (0.86, 0.82, 0.80), "lids": (0.55, 0.42, 0.42),
                 "shape": {"head/head-round": 0.5, "nose/nose-volume-incr": 0.6, "eyes/eye-bag-incr": 0.7, "cheek/cheek-volume-incr": 0.4}},
    "bearer_first": {"man": False, "age": 0.90, "weight": 0.6, "skin": "old_caucasian_female", "eyes": "ice", "brows": "eyebrow010", "tint": (0.50, 0.49, 0.47), **UPDO, "knot": {"volume": 0.05, "size": 0.8, "curls": False}, "porcelain": "half", "pallor": (0.84, 0.82, 0.82), "lids": (0.55, 0.42, 0.45),
                     "shape": {"head/head-rectangular": 0.4, "cheek/cheek-bones-incr": 0.7, "eyes/eye-bag-incr": 0.6, "nose/nose-hump-incr": 0.5, "eyes/eye-scale-incr": 0.3}},
})
