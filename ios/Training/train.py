"""Trains the on-device models of PRIXIO and writes them, with the catalog, in
ios/Core/Sources/PrixioCore/Resources.

    python3 ios/Training/train.py

Three models, trained on search requests built from data.py (French, English,
Spanish):

- rayon      which department a request belongs to (logistic regression);
- intention  what the request asks for beyond the product (logistic regression);
- etiquettes what each word is: brand, model, storage, size, colour, condition,
             budget (averaged perceptron, read left to right).

All three hash their features (FNV-1a) into a table of 16-bit weights, so the app
needs no dictionary: Words.swift, Classifier.swift and Tagger.swift compute the
same features. parity.json holds what this script predicts for a few hundred
requests; the Swift tests check that the app predicts the same.

Everything is seeded: running it twice writes the same files.
"""

import json
import os
import random
import re
import struct
import sys
import unicodedata

import numpy as np
from scipy import sparse

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import data  # noqa: E402

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "Core", "Sources", "PrixioCore", "Resources")
BUCKETS = 1 << 14
TAGS = ["O", "TYPE", "BRAND", "MODEL", "STORAGE", "SIZE", "COLOR", "COND", "PRICE"]
INTENTS = ["product", "cheapest", "best", "compare", "timing", "alternative"]
LANGS = ["fr", "en", "es"]
UNIT = re.compile(r"^(\d+)(" + "|".join(sorted(data.UNITS, key=len, reverse=True)) + r")$")

ELISION = re.compile(r"(?<![a-z0-9])(?:[ldjnsmtc]|qu)['’ʼ]")

# ----- Text: the same steps as Words.swift ---------------------------------------------


def normalize(text):
    """Lower case, no accents, tokens of letters and digits; "256go" is "256 go"."""
    text = text.replace("œ", "oe").replace("Œ", "oe").replace("æ", "ae").replace("ß", "ss")
    text = text.replace("€", " eur ").replace("$", " usd ").replace("+", " plus ")
    text = "".join(c for c in unicodedata.normalize("NFD", text) if unicodedata.category(c) != "Mn").lower()
    # French elisions are not words: "l'iPhone" is "iphone", "d'angle" is "angle".
    text = ELISION.sub(" ", text)
    tokens = []
    for token in re.findall(r"[a-z0-9]+", text):
        glued = UNIT.match(token)
        if glued:
            tokens.extend(glued.groups())
        else:
            tokens.append(token)
    return tokens


def fnv1a(text):
    value = 2166136261
    for byte in text.encode("utf-8"):
        value = ((value ^ byte) * 16777619) & 0xFFFFFFFF
    return value


_bucket = {}


def bucket(feature):
    found = _bucket.get(feature)
    if found is None:
        found = _bucket[feature] = fnv1a(feature) & (BUCKETS - 1)
    return found


def classifier_features(tokens):
    """Words, pairs of words and pieces of words (3 to 5 letters), as buckets."""
    features = []
    for i, token in enumerate(tokens):
        features.append(bucket("w|" + token))
        if i + 1 < len(tokens):
            features.append(bucket("b|" + token + "|" + tokens[i + 1]))
        padded = "^" + token + "$"
        for n in (3, 4, 5):
            for start in range(len(padded) - n + 1):
                features.append(bucket("c|" + padded[start : start + n]))
    return features


def shape(token):
    if token.isdigit():
        return "d" + str(min(len(token), 5))
    if token.isalpha():
        return "a"
    return "x"


UNITS = set(data.UNITS)


def static_tag_features(tokens, i):
    token = tokens[i]
    before = tokens[i - 1] if i > 0 else "^"
    after = tokens[i + 1] if i + 1 < len(tokens) else "$"
    before2 = tokens[i - 2] if i > 1 else "^"
    after2 = tokens[i + 2] if i + 2 < len(tokens) else "$"
    return [
        bucket("B"),
        bucket("w|" + token),
        bucket("s|" + shape(token)),
        bucket("p|" + token[:3]),
        bucket("x|" + token[-3:]),
        bucket("w-1|" + before),
        bucket("w+1|" + after),
        bucket("w-2|" + before2),
        bucket("w+2|" + after2),
        bucket("s-1|" + (shape(before) if i > 0 else "^")),
        bucket("s+1|" + (shape(after) if i + 1 < len(tokens) else "$")),
        bucket("u|" + ("1" if token in UNITS else "0")),
        bucket("u+1|" + ("1" if after in UNITS else "0")),
        bucket("i|" + str(min(i, 3))),
        bucket("w-1w|" + before + "|" + token),
    ]


def dynamic_tag_features(token, previous, previous2):
    return [
        bucket("t-1|" + previous),
        bucket("t-2t-1|" + previous2 + "|" + previous),
        bucket("t-1w|" + previous + "|" + token),
    ]


# ----- Requests built from the lists --------------------------------------------------


def storage_text(rng, storage):
    amount, unit = storage.split()
    other = {"Go": "GB", "To": "TB"}[unit]
    return rng.choice([f"{amount} {unit}", f"{amount}{unit}", f"{amount} {other}", f"{amount}{other.lower()}", f"{amount} {unit.lower()}"])


def size_text(rng, size, lang):
    amount, unit = size.split()
    if unit == "pouces":
        words = {"fr": ["pouces", "pouces", '"'], "en": ["inch", "inches", '"'], "es": ["pulgadas", "pulgadas", '"']}[lang]
        return f"{amount} {rng.choice(words)}"
    return rng.choice([f"{amount} {unit}", f"{amount}{unit}"])


def colour_text(rng, key, l):
    """A colour as stores write it: "bleu", "bleu nuit", "midnight black"."""
    word = rng.choice(data.COLOURS[key][l])
    if rng.random() < 0.3:
        qualifier = rng.choice(data.COLOUR_QUALIFIERS[l])
        return f"{qualifier} {word}" if l == 1 else f"{word} {qualifier}"
    return word


def typo(rng, text):
    """One letter dropped or two swapped, as thumbs do."""
    words = text.split()
    candidates = [i for i, w in enumerate(words) if len(w) > 4 and w.isalpha()]
    if not candidates:
        return text
    i = rng.choice(candidates)
    word = words[i]
    at = rng.randrange(1, len(word) - 1)
    if rng.random() < 0.5:
        word = word[:at] + word[at + 1 :]
    else:
        word = word[:at] + word[at + 1] + word[at] + word[at + 2 :]
    words[i] = word
    return " ".join(words)


def product_pieces(rng, product, lang, rich=True):
    """A product as people type it: [(text, tag)], and its department."""
    l = LANGS.index(lang)
    category, *words = data.TYPES[product["type"]]
    pieces = []
    name = rng.choice([product["name"]] * 3 + product["alias"]) if product["alias"] else product["name"]
    if rng.random() < 0.08:
        name = typo(rng, name)
    if rich and rng.random() < 0.22:
        pieces.append((rng.choice(words[l]), "TYPE"))
    named = normalize(name)[:1] == normalize(product["brand"])[:1]
    if not named and rng.random() < 0.45:
        pieces.append((product["brand"], "BRAND"))
    pieces.append((name, "MODEL"))
    extras = []
    if product["storages"] and rng.random() < (0.4 if rich else 0.15):
        extras.append((storage_text(rng, rng.choice(product["storages"])), "STORAGE"))
    if product["sizes"] and rng.random() < (0.5 if rich else 0.2):
        extras.append((size_text(rng, rng.choice(product["sizes"]), lang), "SIZE"))
    if product["colours"] and rng.random() < (0.35 if rich else 0.1):
        extras.append((colour_text(rng, rng.choice(product["colours"]), l), "COLOR"))
    kind = product["type"]
    screen = kind in ("phone", "foldable", "tablet", "laptop")
    if rich and screen and rng.random() < 0.12:
        extras.append((rng.choice(data.SCREENS), "SIZE"))
    if rich and kind in ("phone", "foldable") and not any(tag == "STORAGE" for _, tag in extras) and rng.random() < 0.08:
        # "8/256": memory, then storage, without a unit.
        extras.append((rng.choice(["4", "6", "8", "12", "16"]), "O"))
        extras.append((rng.choice(["64", "128", "256", "512"]), "STORAGE"))
    else:
        rng.shuffle(extras)
    # Store listings: "5G", "Double SIM" and the like, anywhere after the name.
    if rich and rng.random() < 0.3:
        for _ in range(rng.choice([1, 1, 2])):
            extras.insert(rng.randrange(len(extras) + 1), (rng.choice(data.LISTING_NOISE), "O"))
    pieces.extend(extras)
    if rich and rng.random() < 0.12:
        pieces.append((rng.choice(data.CONDITIONS[rng.choice(list(data.CONDITIONS))][l]), "COND"))
        if rng.random() < 0.25:
            pieces.append((rng.choice(["grade a", "grade b", "comme neuf", "très bon état", "like new", "como nuevo"]), "O"))
    return pieces, category


def generic_pieces(rng, kind, lang, brands):
    """A kind of product without a model: "casque sony", "canapé gris", "tv 65 pouces"."""
    l = LANGS.index(lang)
    category, *words = data.TYPES[kind]
    pieces = [(rng.choice(words[l]), "TYPE")]
    roll = rng.random()
    if brands and roll < 0.35:
        pieces.append((rng.choice(brands), "BRAND"))
    elif roll < 0.55:
        pieces.append((colour_text(rng, rng.choice(list(data.COLOURS)), l), "COLOR"))
    elif roll < 0.62 and kind == "tv":
        pieces.append((size_text(rng, rng.choice(["43 pouces", "50 pouces", "55 pouces", "65 pouces", "75 pouces"]), lang), "SIZE"))
    elif roll < 0.62 and kind in ("phone", "ssd", "storage", "tablet", "laptop"):
        pieces.append((storage_text(rng, rng.choice(["128 Go", "256 Go", "512 Go", "1 To", "2 To"])), "STORAGE"))
    if rng.random() < 0.1:
        pieces.append((rng.choice(data.CONDITIONS[rng.choice(list(data.CONDITIONS))][l]), "COND"))
    if rng.random() < 0.2:
        pieces.reverse()
    return pieces, category


def budget_pieces(rng, lang):
    amount = rng.choice([20, 30, 50, 80, 100, 150, 200, 250, 300, 400, 500, 600, 800, 1000, 1200, 1500, 2000])
    written = rng.choice([str(amount), f"{amount:,}".replace(",", " ")])
    before, after = rng.choice(data.BUDGETS[LANGS.index(lang)]).split("{n}")
    pieces = []
    if before.strip():
        pieces.append((before, "O"))
    pieces.append((written, "PRICE"))
    if after.strip():
        pieces.append((after, "O"))
    return pieces


def tagged(pieces):
    tokens, tags = [], []
    for text, tag in pieces:
        for token in normalize(text):
            tokens.append(token)
            tags.append(tag)
    return tokens, tags


def build(rng, products, kinds, per_product, per_kind, per_intent):
    """Examples: tokens, tags, department, intent."""
    brands_of = {}
    for product in data.PRODUCTS:
        brands_of.setdefault(product["type"], set()).add(product["brand"])
    examples = []

    def add(pieces, category, intent):
        tokens, tags = tagged(pieces)
        if tokens:
            examples.append({"tokens": tokens, "tags": tags, "category": category, "intent": intent})

    def phrase(lang, rich=True):
        if products and (not kinds or rng.random() < 0.7):
            return product_pieces(rng, rng.choice(products), lang, rich)
        kind = rng.choice(kinds)
        return generic_pieces(rng, kind, lang, sorted(brands_of.get(kind, [])))

    for lang in LANGS:
        l = LANGS.index(lang)
        for product in products:
            for _ in range(per_product):
                pieces, category = product_pieces(rng, product, lang)
                if rng.random() < 0.15:
                    pieces = [(rng.choice(data.INTROS[l]), "O")] + pieces
                if rng.random() < 0.1:
                    pieces = pieces + budget_pieces(rng, lang)
                add(pieces, category, "product")
        for kind in kinds:
            for _ in range(per_kind):
                pieces, category = generic_pieces(rng, kind, lang, sorted(brands_of.get(kind, [])))
                if rng.random() < 0.2:
                    pieces = [(rng.choice(data.INTROS[l]), "O")] + pieces
                if rng.random() < 0.25:
                    pieces = pieces + budget_pieces(rng, lang)
                add(pieces, category, "product")
        for intent, templates in data.INTENTS.items():
            for _ in range(per_intent):
                template = rng.choice(templates[l])
                first, category = phrase(lang, rich=False)
                second, other = phrase(lang, rich=False)
                pieces = []
                for part in re.split(r"(\{p\}|\{q\})", template):
                    if part == "{p}":
                        pieces.extend(first)
                    elif part == "{q}":
                        pieces.extend(second)
                    elif part.strip():
                        pieces.append((part, "O"))
                if intent != "compare" and rng.random() < 0.15:
                    pieces = pieces + budget_pieces(rng, lang)
                # Two departments in one request teach the department model nothing.
                add(pieces, category if "{q}" not in template or other == category else None, intent)
    rng.shuffle(examples)
    return examples


# ----- Models -------------------------------------------------------------------------


def design(examples):
    rows, cols = [], []
    for row, example in enumerate(examples):
        features = classifier_features(example["tokens"])
        rows.extend([row] * len(features))
        cols.extend(features)
    counts = np.ones(len(rows), dtype=np.float32)
    return sparse.csr_matrix((counts, (rows, cols)), shape=(len(examples), BUCKETS), dtype=np.float32)


def train_classifier(examples, labels, classes, epochs=260, rate=0.05, decay=2e-6):
    """Multinomial logistic regression, full batches, Adam."""
    x = design(examples)
    y = np.array([classes.index(label) for label in labels])
    n, k = len(examples), len(classes)
    target = np.zeros((n, k), dtype=np.float32)
    target[np.arange(n), y] = 1
    weights = np.zeros((BUCKETS, k), dtype=np.float32)
    bias = np.zeros(k, dtype=np.float32)
    m_w, v_w, m_b, v_b = np.zeros_like(weights), np.zeros_like(weights), np.zeros_like(bias), np.zeros_like(bias)
    xt = x.T.tocsr()
    for step in range(1, epochs + 1):
        logits = x @ weights + bias
        logits -= logits.max(axis=1, keepdims=True)
        probabilities = np.exp(logits)
        probabilities /= probabilities.sum(axis=1, keepdims=True)
        error = (probabilities - target) / n
        g_w = xt @ error + decay * weights
        g_b = error.sum(axis=0)
        for g, m, v, p in ((g_w, m_w, v_w, weights), (g_b, m_b, v_b, bias)):
            m *= 0.9
            m += 0.1 * g
            v *= 0.999
            v += 0.001 * g * g
            p -= rate * (m / (1 - 0.9**step)) / (np.sqrt(v / (1 - 0.999**step)) + 1e-8)
    return weights, bias


def quantize(weights, bias):
    """16-bit weights; `scale` turns the integer scores back into logits."""
    scale = 32000.0 / max(float(np.abs(weights).max()), float(np.abs(bias).max()), 1e-9)
    return np.round(weights * scale).astype(np.int16), np.round(bias * scale).astype(np.int16), scale


def classify(tokens, weights, bias):
    scores = bias.astype(np.int64).copy()
    for feature in classifier_features(tokens):
        scores += weights[feature]
    return scores


def train_tagger(examples, epochs=6):
    """Averaged perceptron, greedy from left to right."""
    k = len(TAGS)
    index = {tag: i for i, tag in enumerate(TAGS)}
    weights = np.zeros((BUCKETS, k), dtype=np.float64)
    totals = np.zeros_like(weights)
    stamps = np.zeros((BUCKETS, k), dtype=np.int64)
    prepared = [
        ([np.array(static_tag_features(e["tokens"], i)) for i in range(len(e["tokens"]))], e["tokens"], [index[t] for t in e["tags"]])
        for e in examples
    ]
    rng = random.Random(7)
    clock = 0
    for _ in range(epochs):
        rng.shuffle(prepared)
        for statics, tokens, gold in prepared:
            previous, previous2 = "^", "^"
            for i, static in enumerate(statics):
                clock += 1
                features = np.concatenate([static, dynamic_tag_features(tokens[i], previous, previous2)])
                guess = int(np.add.reduce(weights[features], axis=0).argmax())
                truth = gold[i]
                if guess != truth:
                    for tag, delta in ((truth, 1.0), (guess, -1.0)):
                        np.add.at(totals[:, tag], features, (clock - stamps[features, tag]) * weights[features, tag])
                        stamps[features, tag] = clock
                        np.add.at(weights[:, tag], features, delta)
                # The model reads its own tags, as it will in the app.
                previous2, previous = previous, TAGS[guess]
    totals += (clock - stamps) * weights
    return totals / max(clock, 1)


def tag(tokens, weights):
    tags, previous, previous2 = [], "^", "^"
    for i in range(len(tokens)):
        scores = np.zeros(len(TAGS), dtype=np.int64)
        for feature in static_tag_features(tokens, i) + dynamic_tag_features(tokens[i], previous, previous2):
            scores += weights[feature]
        guess = TAGS[int(scores.argmax())]
        tags.append(guess)
        previous2, previous = previous, guess
    return tags


def write_model(name, weights, bias, scale):
    path = os.path.join(OUT, name + ".bin")
    with open(path, "wb") as out:
        out.write(b"PXM1")
        out.write(struct.pack("<IIf", weights.shape[0], weights.shape[1], scale))
        out.write(bias.astype("<i2").tobytes())
        out.write(weights.astype("<i2").tobytes())
    return os.path.getsize(path)


# ----- Main ---------------------------------------------------------------------------


def split_products(rng):
    """One product in ten is kept aside, to measure the models on names they have
    never seen. The kinds of products ("casque", "téléviseur"…) are a list the models
    always know: none is kept aside."""
    products = list(data.PRODUCTS)
    rng.shuffle(products)
    cut = len(products) // 10
    return products[cut:], sorted(data.TYPES), products[:cut], []


def fit(examples):
    with_category = [e for e in examples if e["category"]]
    # Held back harder than the others: it then knows when it does not know, and says a
    # department only when it is nearly always right.
    rayon = quantize(*train_classifier(with_category, [e["category"] for e in with_category], data.CATEGORIES, decay=5e-5))
    intention = quantize(*train_classifier(examples, [e["intent"] for e in examples], INTENTS))
    perceptron = train_tagger(examples)
    scale = 32000.0 / max(float(np.abs(perceptron).max()), 1e-9)
    etiquettes = (np.round(perceptron * scale).astype(np.int16), np.zeros(len(TAGS), dtype=np.int16), scale)
    return rayon, intention, etiquettes


SURE = 0.8


def sureness(model, examples):
    """Of the requests whose department the model is sure of (at least SURE): how
    many it gets right, and what share of all requests they are."""
    weights, bias, scale = model
    right = sure = total = 0
    for e in examples:
        if not e["category"]:
            continue
        total += 1
        logits = classify(e["tokens"], weights, bias) / scale
        odds = np.exp(logits - logits.max())
        best = int(odds.argmax())
        if odds[best] / odds.sum() >= SURE:
            sure += 1
            right += data.CATEGORIES[best] == e["category"]
    return right / max(sure, 1), sure / max(total, 1)


def measure(models, examples):
    rayon, intention, etiquettes = models
    with_category = [e for e in examples if e["category"]]
    right_category = sum(data.CATEGORIES[int(classify(e["tokens"], rayon[0], rayon[1]).argmax())] == e["category"] for e in with_category)
    right_intent = sum(INTENTS[int(classify(e["tokens"], intention[0], intention[1]).argmax())] == e["intent"] for e in examples)
    right_tags = total_tags = 0
    for e in examples:
        guess = tag(e["tokens"], etiquettes[0])
        right_tags += sum(a == b for a, b in zip(guess, e["tags"]))
        total_tags += len(guess)
    return right_category / len(with_category), right_intent / len(examples), right_tags / total_tags


def main():
    os.makedirs(OUT, exist_ok=True)
    rng = random.Random(2026)

    # 1. How good on products never seen: train without one in ten, test on those.
    seen_p, seen_k, unseen_p, unseen_k = split_products(rng)
    practice = build(rng, seen_p, seen_k, per_product=6, per_kind=30, per_intent=700)
    exam = build(rng, unseen_p, unseen_k, per_product=8, per_kind=0, per_intent=60)
    practised = fit(practice)
    unseen = measure(practised, exam)
    sure = sureness(practised[0], exam)
    print(f"on unseen products: rayon {unseen[0]:.1%}, intention {unseen[1]:.1%}, etiquettes {unseen[2]:.1%} ({len(exam)} requests)")
    print(f"rayon, when sure (>= {SURE}): right {sure[0]:.1%}, on {sure[1]:.0%} of the requests")

    # 2. The models of the app: trained on everything.
    examples = build(rng, list(data.PRODUCTS), sorted(data.TYPES), per_product=8, per_kind=36, per_intent=900)
    models = fit(examples)
    seen = measure(models, examples[:4000])
    print(f"on the training requests: rayon {seen[0]:.1%}, intention {seen[1]:.1%}, etiquettes {seen[2]:.1%} ({len(examples)} requests)")

    names = ["rayon", "intention", "etiquettes"]
    classes = [data.CATEGORIES, INTENTS, TAGS]
    kinds = ["logistic regression", "logistic regression", "averaged perceptron"]
    described = []
    for name, labels, kind, model, accuracy in zip(names, classes, kinds, models, unseen):
        size = write_model(name, *model)
        described.append({
            "id": name, "kind": kind, "classes": labels, "buckets": BUCKETS,
            "examples": len([e for e in examples if e["category"]]) if name == "rayon" else len(examples),
            "accuracy": round(float(accuracy), 4), "bytes": size,
        })
    # The department model says a department only when it is sure.
    described[0].update({"sure": SURE, "sureAccuracy": round(float(sure[0]), 4), "sureShare": round(float(sure[1]), 4)})
    with open(os.path.join(OUT, "models.json"), "w", encoding="utf-8") as out:
        json.dump({"models": described, "languages": LANGS, "units": data.UNITS}, out, ensure_ascii=False, indent=1)

    # 3. The catalog and the words the app shows and recognizes.
    catalog = []
    for product in data.PRODUCTS:
        identifier = "-".join(normalize(product["brand"] + " " + product["name"]))
        catalog.append({
            "id": identifier, "brand": product["brand"], "name": product["name"],
            "category": data.TYPES[product["type"]][0], "type": product["type"],
            "storages": product["storages"], "colours": product["colours"],
            "sizes": product["sizes"], "alias": product["alias"],
        })
    assert len({p["id"] for p in catalog}) == len(catalog)
    lexicon = {
        "colours": {key: {lang: words[i][0] for i, lang in enumerate(LANGS)} for key, words in data.COLOURS.items()},
        "colourWords": {key: sorted({" ".join(normalize(w)) for group in words for w in group}) for key, words in data.COLOURS.items()},
        # Words that describe a kind of product, a colour or a condition: they name no
        # product in particular.
        "generic": sorted(
            {token for value in data.TYPES.values() for group in value[1:] for word in group for token in normalize(word)}
            | {token for words in data.COLOURS.values() for group in words for word in group for token in normalize(word)}
            | {token for words in data.CONDITIONS.values() for group in words for word in group for token in normalize(word)}
            | {token for group in data.COLOUR_QUALIFIERS for word in group for token in normalize(word)}
            | {token for word in data.STOPWORDS + data.UNITS for token in normalize(word)}
        ),
        "conditions": {key: sorted({" ".join(normalize(w)) for group in words for w in group}) for key, words in data.CONDITIONS.items()},
        "types": {key: {lang: value[1 + i][0] for i, lang in enumerate(LANGS)} for key, value in data.TYPES.items()},
        # Every way a kind of product is named, in the three languages: what a listing
        # starts with says what it sells.
        "typeWords": {key: sorted({" ".join(normalize(w)) for group in value[1:] for w in group}) for key, value in data.TYPES.items()},
        "kindGroups": [group for group in data.KIND_GROUPS if all(kind in data.TYPES for kind in group)],
        # Words that say nothing of what is sold: articles, offers, "5G", "neuf".
        "neutral": sorted(
            {token for word in data.STOPWORDS + data.LISTING_NOISE + data.NEUTRAL + data.UNITS for token in normalize(word)}
            | {token for words in data.CONDITIONS.values() for group in words for word in group for token in normalize(word)}
        ),
    }
    with open(os.path.join(OUT, "catalog.json"), "w", encoding="utf-8") as out:
        json.dump({"products": catalog, "lexicon": lexicon}, out, ensure_ascii=False, separators=(",", ":"))

    # 4. What this script predicts, for the Swift tests to compare.
    by_hand = [
        "iPhone 17 pro Max", "iphone 17 pro max 256 go bleu", "Samsung Galaxy S25 Ultra 512Go noir reconditionné",
        "trouve-moi les AirPods les moins chers", "casque sony wh-1000xm6", "tv oled 65 pouces moins de 1500 €",
        "meilleur ordinateur portable pour moins de 1 000 €", "PS5 Pro vs Xbox Series X", "perceuse visseuse bosch",
        "croquettes pour chat", "est-ce le bon moment pour acheter un MacBook Air 13 M4", "alternative moins chère à l'iPhone 17",
        "cheapest nintendo switch 2", "auriculares inalámbricos por menos de 100 €", "zapatillas nike air force 1 blancas",
        "lego star wars", "pneus michelin crossclimate 2", "canapé d'angle gris", "Dyson V15 Detect", "nutella 1 kg",
        "", "???", "256go", "ÉCOUTEURS SANS FIL", "S25+",
    ]
    parity = []
    for text in by_hand + [" ".join(e["tokens"]) for e in exam[:260]]:
        tokens = normalize(text)
        parity.append({
            "text": text, "tokens": tokens,
            "rayon": [int(s) for s in classify(tokens, models[0][0], models[0][1])],
            "intention": [int(s) for s in classify(tokens, models[1][0], models[1][1])],
            "tags": tag(tokens, models[2][0]),
        })
    with open(os.path.join(OUT, "..", "..", "..", "Tests", "PrixioCoreTests", "parity.json"), "w", encoding="utf-8") as out:
        json.dump(parity, out, ensure_ascii=False, separators=(",", ":"))
    for case in parity[:20]:
        tokens = case["tokens"]
        category = data.CATEGORIES[int(np.argmax(case["rayon"]))]
        intent = INTENTS[int(np.argmax(case["intention"]))]
        print(f"  {case['text'][:52]:52} {category:11} {intent:11} " + " ".join(f"{t}/{g}" for t, g in zip(tokens, case["tags"]) if g != "O"))


if __name__ == "__main__":
    main()
