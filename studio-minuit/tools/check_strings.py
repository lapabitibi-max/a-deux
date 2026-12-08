#!/usr/bin/env python3
"""Vérifie que chaque clé de texte utilisée par le code existe en FR et EN.
- clés littérales : Loc.t("…"), Loc.plural(…, "…", "…"), et chaînes "xx_…" passées
  à des helpers (_sheet, _choice_row, _feedback, specs de listes) ;
- clés dynamiques : préfixe + identifiant issu des données (profile_options,
  progression) ou de constantes du code.
Code de sortie 1 si une clé manque.  Usage : python3 tools/check_strings.py
"""
import json, os, re, sys

ROOT = os.path.normpath(os.path.join(os.path.dirname(__file__), ".."))
strings = json.load(open(os.path.join(ROOT, "data/i18n/strings.json"), encoding="utf-8"))
opts = json.load(open(os.path.join(ROOT, "data/profile_options.json"), encoding="utf-8"))
prog = json.load(open(os.path.join(ROOT, "data/progression.json"), encoding="utf-8"))

src = ""
for dp, _, files in os.walk(os.path.join(ROOT, "scripts")):
    for f in files:
        if f.endswith(".gd"):
            src += open(os.path.join(dp, f), encoding="utf-8").read() + "\n"

used = set(re.findall(r'\b(?:Loc\.)?t\("([a-z0-9_]+)"(?!\s*\+)', src))
used |= set(re.findall(r'Loc\.plural\([^,]+,\s*"([a-z0-9_]+)",\s*"([a-z0-9_]+)"', src) and
            sum(re.findall(r'Loc\.plural\([^,]+,\s*"([a-z0-9_]+)",\s*"([a-z0-9_]+)"', src), ()))
# chaînes-clés passées indirectement (helpers et tableaux de specs)
IGNORE = {"set_basic"}  # identifiants internes qui ne sont pas des textes
PREFIXES = ("pf_", "ch_chart_", "mg_", "credits_", "set_", "ob_err_", "reset_q", "tr_", "lv_", "off_")
for s in re.findall(r'"([a-z][a-z0-9_]+)"', src):
    if s.startswith(PREFIXES) and not s.endswith("_") and s not in IGNORE:
        used.add(s)

dyn = set()
steps = ["channel", "pseudo", "age", "avatar", "creator", "personality", "dream", "room", "colors", "toby"]
dyn |= {f"ob_q_{s}" for s in steps} | {f"ob_d_{s}" for s in steps}
dyn |= {"ob_ph_channel_name", "ob_ph_pseudo", "ob_color_primary", "ob_color_accent", "ob_toby_bandana", "ob_toby_collar"}
dyn |= {f"mg_title_{k}" for k in ("film", "edit")} | {f"mg_help_{k}" for k in ("film", "edit")}
dyn |= {f"tab_{t}" for t in ("studio", "channel", "gear", "world", "profile")}
dyn |= {f"coach_{m['id']}" for m in prog["tutorial"]} | {"coach_tuto_wait", "coach_tuto_publish"}
dyn |= {f"ae_tab_{t}" for t in ("body", "face", "hair", "outfit", "acc")}
for m in re.finditer(r'\[\["(\w+)", "(opt|color)"\]', src):
    pass
for field in re.findall(r'\["(\w+)", "(?:opt|color)"\]', src):
    dyn.add(f"ae_{field}")
for field, values in opts["avatar"].items():
    if isinstance(values, list) and values and isinstance(values[0], str) and not values[0].startswith("#"):
        dyn |= {f"av_{field}_{v}" for v in values}
dyn |= {f"vw_q_{s}" for s in ("format", "category", "topic", "title", "thumb", "summary")}
dyn |= {f"vw_style_{i}" for i in range(4)}
dyn |= {f"ch_tab_{t}" for t in ("videos", "stats", "community", "creators")}
dyn |= {f"wd_tab_{t}" for t in ("map", "homes")}
dyn |= {f"pf_f_{k}" for k in ("channel_name", "pseudo", "age", "creator_types", "personality", "dream", "room_style")}
dyn |= {f"set_{k}" for k in ("music", "sfx", "ambience", "vibration", "reduced_motion")}
dyn |= {f"ms_kind_{k}" for k in ("tutorial", "career", "daily")}

need = used | dyn
missing = sorted(k for k in need if k not in strings)
partial = sorted(k for k, v in strings.items() if not v.get("fr") or not v.get("en"))
# placeholders identiques FR/EN
ph = sorted(k for k, v in strings.items() if set(re.findall(r"\{\w+\}", v.get("fr", ""))) != set(re.findall(r"\{\w+\}", v.get("en", ""))))
unused = sorted(k for k in strings if k not in need)

print(f"clés utilisées : {len(need)} · définies : {len(strings)}")
if unused:
    print(f"(info) {len(unused)} clés définies mais non référencées statiquement : {', '.join(unused)}")
ok = True
for name, lst in (("MANQUANTES", missing), ("TRADUCTION INCOMPLÈTE", partial), ("PARAMÈTRES DIFFÉRENTS FR/EN", ph)):
    if lst:
        ok = False
        print(f"{name} ({len(lst)}) : {', '.join(lst)}")
print("STRINGS_CHECK " + ("OK" if ok else "ÉCHEC"))
sys.exit(0 if ok else 1)
