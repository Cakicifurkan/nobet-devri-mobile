"""Gereksinim -> prompt -> kod -> test zincirini denetler.

Kullanım (proje klasöründe):  python tool/izlenebilirlik.py
Kopukluk bulursa 1, bulmazsa 0 ile çıkar.
"""
import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
EXPECTED = {"FR": 84, "IK": 28, "SD": 29, "KG": 14, "TH": 12}
CODE = re.compile(r"\b(?:FR|IK|SD|KG|TH)-\d\d\b")


def read(path):
    return path.read_text(encoding="utf-8")


def join(folder, pattern):
    return {p: read(p) for p in sorted((ROOT / folder).rglob(pattern))}


def main():
    problems = []
    spec = read(ROOT / "docs/02-functional-requirements.md")

    defined = set()
    for kind, count in EXPECTED.items():
        rows = set(re.findall(rf"^\| ({kind}-\d\d) \|", spec, re.M))
        want = {f"{kind}-{i:02d}" for i in range(1, count + 1)}
        defined |= rows
        for code in sorted(want - rows):
            problems.append(f"{code} gereksinim dokümanında tanımlı değil")

    docs = join("docs", "*.md")
    code = join("lib", "*.dart")
    tests = {**join("test", "*.dart"),
             **{p: read(p) for p in sorted((ROOT / "test/rules").glob("*.mjs"))}}
    rules_file = read(ROOT / "firestore.rules")

    for path, text in {**docs, **code, **tests,
                       ROOT / "firestore.rules": rules_file}.items():
        for ref in sorted(set(CODE.findall(text)) - defined):
            problems.append(f"{path.relative_to(ROOT)}: tanımsız kod {ref}")

    for path, text in code.items():
        first = text.split("\n", 1)[0]
        if path.name != "main.dart" and not re.match(r"// P-\d+\.\d+", first):
            problems.append(f"{path.relative_to(ROOT)}: ilk satırda prompt kodu yok")

    prompts = "\n".join(t for p, t in docs.items() if p.parent.name == "prompts")
    prompt_ids = set(re.findall(r"^### (P-\d+\.\d+)", prompts, re.M))
    for path, text in {**code, **tests}.items():
        for ref in sorted(set(re.findall(r"\bP-\d+\.\d+", text)) - prompt_ids):
            problems.append(f"{path.relative_to(ROOT)}: olmayan prompt {ref}")

    # Kod üreten kümelerde (3 ve sonrası) her kabul kriterinin adıyla testi olmalı.
    criteria = re.findall(r"\*\*(AC-(\d+)\.\d+)\*\*", prompts)
    test_text = "\n".join(tests.values())
    tested = set(re.findall(r"['\"](AC-\d+\.\d+)\b", test_text))
    rule_tests = "\n".join(re.findall(r"test\('([^']+)'", "\n".join(
        t for p, t in tests.items() if p.suffix == ".mjs")))
    coded = [ac for ac, group in criteria if int(group) >= 3]
    for ac in coded:
        if ac not in tested:
            problems.append(f"{ac} için test yok")

    code_text = "\n".join(code.values())
    rules = [f"IK-{i:02d}" for i in range(1, EXPECTED["IK"] + 1)]
    # Yorumda geçmesi yetmez: kodda ihlal olarak fırlatılmalı, testte ihlali sınanmalı.
    in_code = [r for r in rules if f"'{r}'" in code_text]
    in_test = [r for r in rules if f"violates('{r}')" in test_text]
    # Sunucu tarafı: firestore.rules içinde geçmeli ve emülatör testinin adında olmalı.
    in_rules = [r for r in rules if r in rules_file]
    in_rule_test = [r for r in rules if r in rule_tests]
    for r in rules:
        if r not in in_test and r not in in_rule_test:
            problems.append(f"{r} için hiçbir ihlal testi yok")
    threats = [f"TH-{i:02d}" for i in range(1, EXPECTED["TH"] + 1)]

    print(f"Tanımlı kod          : {len(defined)}")
    print(f"Prompt               : {len(prompt_ids)}")
    print(f"Testi olan kriter    : {sum(ac in tested for ac in coded)}/{len(coded)}")
    print(f"Kodda uygulanan kural: {len(in_code)}/{len(rules)}")
    print(f"İhlali sınanan kural : {len(in_test)}/{len(rules)}")
    print(f"Sunucu kuralında geçen: {len(in_rules)}/{len(rules)}")
    print(f"Sunucuda sınanan kural: {len(in_rule_test)}/{len(rules)}")
    print(f"Sınanan tehdit       : {sum(t in rule_tests or t in test_text for t in threats)}/{len(threats)}")
    print("Yalnızca sunucuda    : " + ", ".join(r for r in rules if r not in in_code))
    for r in in_code:
        if r not in in_test:
            problems.append(f"{r} kodda uygulanıyor ama ihlal testi yok")

    if problems:
        print(f"\n{len(problems)} kopukluk:")
        print("\n".join(f"  - {p}" for p in problems))
        return 1
    print("\nZincirde kopukluk yok.")
    return 0


if __name__ == "__main__":
    sys.stdout.reconfigure(encoding="utf-8")
    sys.exit(main())
