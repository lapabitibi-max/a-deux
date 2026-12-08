#!/usr/bin/env python3
"""Génère la bibliothèque d'icônes vectorielles originales de STUDIO MINUIT.

Chaque icône est un SVG 64x64 au style « jouet arrondi » : formes pleines,
dégradés doux, liseré sombre et reflet. Godot importe les SVG nativement.

Usage : python3 tools/gen_icons.py   (depuis le dossier studio-minuit)
"""
import os

OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "icons")

# Palette du design system
P = {
    "night": "#251641", "deep": "#38236A", "violet": "#7045D6", "electric": "#A83CFF",
    "lavender": "#D7C4FF", "pink": "#FF62D0", "cream": "#FFF5E5", "white": "#FAF8FF",
    "gold": "#FFD45C", "gold2": "#F2A93B", "green": "#60D85B", "green2": "#3BAA3F",
    "teal": "#65DDE7", "teal2": "#2FA9C9", "red": "#FF5A6E", "red2": "#D93A55",
    "orange": "#FF9F43", "brown": "#B07A4F", "blue": "#4D8BFF", "blue2": "#2E5FD6",
    "skin": "#F6C9A4", "ink": "#2A1A4A",
}


def grad(gid, c1, c2):
    return f'<linearGradient id="{gid}" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="{c1}"/><stop offset="1" stop-color="{c2}"/></linearGradient>'


def svg(body, defs=""):
    return (
        '<svg xmlns="http://www.w3.org/2000/svg" width="64" height="64" viewBox="0 0 64 64">'
        f"<defs>{defs}</defs>{body}</svg>"
    )


S = 'stroke="#2A1A4A" stroke-width="3" stroke-linejoin="round" stroke-linecap="round"'
HL = 'fill="#FFFFFF" fill-opacity="0.45"'

ICONS = {}

# ----------------------------------------------------------------- ressources
ICONS["coin"] = svg(
    f'<circle cx="32" cy="32" r="26" fill="url(#g)" {S}/>'
    f'<circle cx="32" cy="32" r="18" fill="none" stroke="#E08E1B" stroke-width="3"/>'
    '<path d="M32 20l3.6 7.4 8.1 1.2-5.9 5.7 1.4 8.1L32 38.6l-7.2 3.8 1.4-8.1-5.9-5.7 8.1-1.2z" fill="#FFF3C4" stroke="#E08E1B" stroke-width="2" stroke-linejoin="round"/>'
    f'<ellipse cx="22" cy="17" rx="7" ry="3.5" {HL}/>',
    grad("g", P["gold"], P["gold2"]),
)
ICONS["subs"] = svg(
    f'<circle cx="23" cy="22" r="9" fill="url(#a)" {S}/>'
    f'<path d="M7 50c0-10 7-16 16-16s16 6 16 16z" fill="url(#a)" {S}/>'
    f'<circle cx="42" cy="22" r="9" fill="url(#b)" {S}/>'
    f'<path d="M27 50c0-10 7-16 15-16s15 6 15 16z" fill="url(#b)" {S}/>',
    grad("a", "#FF9AA8", P["red"]) + grad("b", P["teal"], P["teal2"]),
)
ICONS["views"] = svg(
    f'<path d="M4 32C11 19 21 13 32 13s21 6 28 19c-7 13-17 19-28 19S11 45 4 32z" fill="url(#w)" {S}/>'
    f'<circle cx="32" cy="32" r="11" fill="url(#i)" {S}/>'
    '<circle cx="32" cy="32" r="5" fill="#2A1A4A"/><circle cx="35" cy="29" r="2.5" fill="#fff"/>',
    grad("w", "#FFFFFF", P["lavender"]) + grad("i", P["teal"], P["blue"]),
)
ICONS["revenue"] = svg(
    f'<path d="M24 14h16l-4 8c10 4 16 12 16 21 0 8-8 13-20 13S12 51 12 43c0-9 6-17 16-21z" fill="url(#g)" {S}/>'
    f'<path d="M22 10h20l-3 6H25z" fill="{P["gold2"]}" {S}/>'
    '<path d="M28 34h8M32 30v16M28 42c0 2 2 3 4 3s4-1 4-3-2-3-4-3-4-1-4-3 2-3 4-3 4 1 4 3" stroke="#7A4A12" stroke-width="3" fill="none" stroke-linecap="round"/>'
    f'<ellipse cx="22" cy="30" rx="4" ry="6" {HL}/>',
    grad("g", P["gold"], P["gold2"]),
)
ICONS["xp"] = svg(
    f'<path d="M32 5l7.8 16 17.2 2.5-12.5 12.2 3 17.3L32 44.8 16.5 53l3-17.3L7 23.5 24.2 21z" fill="url(#g)" {S}/>'
    f'<ellipse cx="26" cy="20" rx="4" ry="2.5" {HL}/>',
    grad("g", "#C9A7FF", P["violet"]),
)
ICONS["star"] = svg(
    f'<path d="M32 5l7.8 16 17.2 2.5-12.5 12.2 3 17.3L32 44.8 16.5 53l3-17.3L7 23.5 24.2 21z" fill="url(#g)" {S}/>'
    f'<ellipse cx="26" cy="20" rx="4" ry="2.5" {HL}/>',
    grad("g", P["gold"], P["gold2"]),
)
ICONS["heart"] = svg(
    f'<path d="M32 55S7 40 7 23c0-8 6-14 13-14 5 0 9 3 12 7 3-4 7-7 12-7 7 0 13 6 13 14 0 17-25 32-25 32z" fill="url(#g)" {S}/>'
    f'<ellipse cx="19" cy="20" rx="5" ry="3" {HL}/>',
    grad("g", "#FF8FB1", P["red2"]),
)
ICONS["energy"] = svg(
    f'<path d="M36 4L12 36h16l-4 24 26-34H34z" fill="url(#g)" {S}/>',
    grad("g", P["gold"], P["orange"]),
)

# ----------------------------------------------------------------- navigation
ICONS["home"] = svg(
    f'<path d="M8 30L32 9l24 21" fill="none" {S}/>'
    f'<path d="M14 27v26h36V27L32 12z" fill="url(#g)" {S}/>'
    f'<rect x="26" y="36" width="12" height="17" rx="3" fill="{P["gold"]}" {S}/>'
    f'<rect x="40" y="12" width="7" height="11" fill="{P["pink"]}" {S}/>',
    grad("g", "#B79BFF", P["violet"]),
)
ICONS["channel"] = svg(
    f'<rect x="6" y="12" width="52" height="38" rx="12" fill="url(#g)" {S}/>'
    '<path d="M27 22v18l15-9z" fill="#fff" stroke="#2A1A4A" stroke-width="2.5" stroke-linejoin="round"/>'
    f'<rect x="20" y="52" width="24" height="5" rx="2.5" fill="{P["lavender"]}" {S}/>',
    grad("g", "#B79BFF", P["violet"]),
)
ICONS["gear_tab"] = svg(
    f'<rect x="6" y="18" width="52" height="34" rx="9" fill="url(#g)" {S}/>'
    f'<rect x="20" y="10" width="16" height="10" rx="3" fill="{P["deep"]}" {S}/>'
    f'<circle cx="32" cy="35" r="11" fill="{P["night"]}" {S}/>'
    f'<circle cx="32" cy="35" r="6" fill="url(#l)"/>'
    '<circle cx="35" cy="32" r="2" fill="#fff"/>'
    f'<circle cx="49" cy="25" r="3" fill="{P["pink"]}"/>',
    grad("g", "#B79BFF", P["violet"]) + grad("l", P["teal"], P["blue2"]),
)
ICONS["world"] = svg(
    f'<circle cx="32" cy="32" r="26" fill="url(#o)" {S}/>'
    f'<path d="M14 20c6 0 9 4 8 9s5 6 5 11-4 8-7 10C12 45 8 38 8 31c0-4 2-8 6-11z" fill="url(#l)"/>'
    f'<path d="M36 9c4 3 3 8 8 9s10 4 11 9c-4 2-8 0-10 3s0 8-4 10-6-3-6-7-6-6-4-11 5-6 5-13z" fill="url(#l)"/>'
    f'<circle cx="32" cy="32" r="26" fill="none" {S}/>'
    f'<ellipse cx="22" cy="16" rx="6" ry="3" {HL}/>',
    grad("o", P["teal"], P["blue2"]) + grad("l", "#8BE37E", P["green2"]),
)
ICONS["profile"] = svg(
    f'<circle cx="32" cy="22" r="12" fill="url(#g)" {S}/>'
    f'<path d="M10 56c0-13 10-20 22-20s22 7 22 20z" fill="url(#g)" {S}/>'
    f'<ellipse cx="27" cy="16" rx="4" ry="2.5" {HL}/>',
    grad("g", "#B79BFF", P["violet"]),
)
ICONS["settings"] = svg(
    f'<path d="M28 6h8l1.5 7 5 2.2 6-4 5.7 5.7-4 6 2.2 5 7 1.5v8l-7 1.5-2.2 5 4 6-5.7 5.7-6-4-5 2.2L36 58h-8l-1.5-7-5-2.2-6 4-5.7-5.7 4-6-2.2-5L6 36v-8l7-1.5 2.2-5-4-6 5.7-5.7 6 4 5-2.2z" fill="url(#g)" {S}/>'
    f'<circle cx="32" cy="32" r="9" fill="{P["night"]}" {S}/>',
    grad("g", "#E9E1FF", "#A99BD3"),
)
ICONS["back"] = svg('<path d="M38 12L18 32l20 20" fill="none" stroke="#FFFFFF" stroke-width="8" stroke-linecap="round" stroke-linejoin="round"/>')
ICONS["close"] = svg('<path d="M16 16l32 32M48 16L16 48" fill="none" stroke="#FFFFFF" stroke-width="8" stroke-linecap="round"/>')
ICONS["check"] = svg('<path d="M12 34l13 13 27-29" fill="none" stroke="#FFFFFF" stroke-width="9" stroke-linecap="round" stroke-linejoin="round"/>')
ICONS["plus"] = svg('<path d="M32 12v40M12 32h40" fill="none" stroke="#FFFFFF" stroke-width="9" stroke-linecap="round"/>')
ICONS["chevron"] = svg('<path d="M24 12l20 20-20 20" fill="none" stroke="#FFFFFF" stroke-width="8" stroke-linecap="round" stroke-linejoin="round"/>')
ICONS["lock"] = svg(
    f'<path d="M20 28v-8a12 12 0 0124 0v8" fill="none" stroke="#2A1A4A" stroke-width="9" stroke-linecap="round"/>'
    f'<path d="M20 28v-8a12 12 0 0124 0v8" fill="none" stroke="#C9BDE6" stroke-width="4" stroke-linecap="round"/>'
    f'<rect x="12" y="27" width="40" height="30" rx="8" fill="url(#g)" {S}/>'
    f'<circle cx="32" cy="40" r="4" fill="{P["night"]}"/><rect x="30" y="41" width="4" height="8" rx="2" fill="{P["night"]}"/>',
    grad("g", P["gold"], P["gold2"]),
)
ICONS["edit"] = svg(
    f'<path d="M42 8l14 14-30 30-17 3 3-17z" fill="url(#g)" {S}/>'
    f'<path d="M12 38l14 14" stroke="#2A1A4A" stroke-width="3"/><path d="M36 14l14 14" stroke="#2A1A4A" stroke-width="3"/>'
    f'<path d="M42 8l14 14-6 6-14-14z" fill="{P["pink"]}" {S}/>',
    grad("g", P["gold"], P["orange"]),
)
ICONS["dice"] = svg(
    f'<rect x="8" y="8" width="48" height="48" rx="12" fill="url(#g)" {S}/>'
    '<circle cx="21" cy="21" r="4.5" fill="#2A1A4A"/><circle cx="43" cy="21" r="4.5" fill="#2A1A4A"/>'
    '<circle cx="32" cy="32" r="4.5" fill="#2A1A4A"/><circle cx="21" cy="43" r="4.5" fill="#2A1A4A"/><circle cx="43" cy="43" r="4.5" fill="#2A1A4A"/>'
    f'<ellipse cx="20" cy="14" rx="7" ry="2.5" {HL}/>',
    grad("g", "#FFFFFF", P["lavender"]),
)
ICONS["trophy"] = svg(
    f'<path d="M14 12h-8c0 12 5 18 13 18M50 12h8c0 12-5 18-13 18" fill="none" stroke="#2A1A4A" stroke-width="7" stroke-linecap="round"/>'
    f'<path d="M14 12h-8c0 12 5 18 13 18M50 12h8c0 12-5 18-13 18" fill="none" stroke="{P["gold"]}" stroke-width="3" stroke-linecap="round"/>'
    f'<path d="M14 8h36v10c0 13-8 21-18 21S14 31 14 18z" fill="url(#g)" {S}/>'
    f'<rect x="28" y="38" width="8" height="9" fill="{P["gold2"]}" {S}/>'
    f'<rect x="18" y="47" width="28" height="10" rx="3" fill="{P["deep"]}" {S}/>'
    '<path d="M32 15l2.4 5 5.4.8-3.9 3.8.9 5.4-4.8-2.5-4.8 2.5.9-5.4-3.9-3.8 5.4-.8z" fill="#FFF3C4"/>'
    f'<ellipse cx="22" cy="16" rx="3" ry="6" {HL}/>',
    grad("g", P["gold"], P["gold2"]),
)
ICONS["gift"] = svg(
    f'<rect x="8" y="24" width="48" height="12" rx="3" fill="url(#r)" {S}/>'
    f'<rect x="12" y="36" width="40" height="22" rx="3" fill="url(#r)" {S}/>'
    f'<rect x="28" y="24" width="8" height="34" fill="{P["gold"]}" {S}/>'
    f'<path d="M32 24c-4-10-16-14-16-6 0 5 9 6 16 6zM32 24c4-10 16-14 16-6 0 5-9 6-16 6z" fill="{P["gold"]}" {S}/>',
    grad("r", "#FF8FB1", P["red2"]),
)
ICONS["calendar"] = svg(
    f'<rect x="8" y="12" width="48" height="44" rx="9" fill="#FFFFFF" {S}/>'
    f'<path d="M8 21a9 9 0 019-9h30a9 9 0 019 9v6H8z" fill="url(#g)" {S}/>'
    f'<rect x="18" y="6" width="6" height="12" rx="3" fill="{P["deep"]}"/><rect x="40" y="6" width="6" height="12" rx="3" fill="{P["deep"]}"/>'
    f'<path d="M32 32l2.8 5.6 6.2.9-4.5 4.4 1 6.1-5.5-2.9-5.5 2.9 1-6.1-4.5-4.4 6.2-.9z" fill="{P["gold"]}" stroke="#2A1A4A" stroke-width="2"/>',
    grad("g", "#B79BFF", P["violet"]),
)
ICONS["mission"] = svg(
    f'<path d="M8 26h48v26a6 6 0 01-6 6H14a6 6 0 01-6-6z" fill="url(#g)" {S}/>'
    f'<path d="M7 16l44-10 3 11-44 10z" fill="#FFFFFF" {S}/>'
    '<path d="M16 14l6 9M28 11l6 9M40 8l6 9" stroke="#2A1A4A" stroke-width="4"/>'
    '<path d="M27 34v16l13-8z" fill="#fff" stroke="#2A1A4A" stroke-width="2.5" stroke-linejoin="round"/>',
    grad("g", "#8F6BFF", P["deep"]),
)
ICONS["chart"] = svg(
    f'<rect x="8" y="34" width="10" height="22" rx="3" fill="url(#g)" {S}/>'
    f'<rect x="22" y="24" width="10" height="32" rx="3" fill="url(#g)" {S}/>'
    f'<rect x="36" y="14" width="10" height="42" rx="3" fill="url(#g)" {S}/>'
    f'<rect x="48" y="6" width="9" height="50" rx="3" fill="url(#p)" {S}/>',
    grad("g", "#9C84FF", P["violet"]) + grad("p", P["pink"], P["electric"]),
)
ICONS["comment"] = svg(
    f'<path d="M8 14a8 8 0 018-8h32a8 8 0 018 8v22a8 8 0 01-8 8H28l-12 12v-12a8 8 0 01-8-8z" fill="url(#g)" {S}/>'
    '<circle cx="22" cy="25" r="3.5" fill="#2A1A4A"/><circle cx="32" cy="25" r="3.5" fill="#2A1A4A"/><circle cx="42" cy="25" r="3.5" fill="#2A1A4A"/>',
    grad("g", "#FFFFFF", P["lavender"]),
)
ICONS["like"] = svg(
    f'<path d="M20 28l10-20c5 0 8 3 7 9l-2 9h15c4 0 7 4 6 8l-4 17c-1 4-4 6-8 6H20z" fill="url(#g)" {S}/>'
    f'<rect x="6" y="28" width="12" height="30" rx="4" fill="{P["deep"]}" {S}/>',
    grad("g", "#8FB3FF", P["blue2"]),
)
ICONS["sound"] = svg(
    f'<path d="M8 24h10l14-12v40L18 40H8z" fill="url(#g)" {S}/>'
    '<path d="M40 22c4 3 4 17 0 20M46 16c8 6 8 26 0 32" fill="none" stroke="#FFFFFF" stroke-width="5" stroke-linecap="round"/>',
    grad("g", "#FFFFFF", P["lavender"]),
)
ICONS["music"] = svg(
    f'<path d="M24 46V14l30-7v32" fill="none" stroke="#2A1A4A" stroke-width="8" stroke-linejoin="round"/>'
    f'<path d="M24 46V14l30-7v32" fill="none" stroke="{P["pink"]}" stroke-width="4" stroke-linejoin="round"/>'
    f'<ellipse cx="17" cy="47" rx="9" ry="7" fill="url(#g)" {S}/>'
    f'<ellipse cx="47" cy="40" rx="9" ry="7" fill="url(#g)" {S}/>',
    grad("g", P["pink"], P["electric"]),
)
ICONS["vibrate"] = svg(
    f'<rect x="20" y="8" width="24" height="48" rx="6" fill="url(#g)" {S}/>'
    f'<rect x="25" y="14" width="14" height="30" rx="2" fill="{P["teal"]}"/>'
    '<path d="M12 22l-4 4 4 4-4 4 4 4M52 22l4 4-4 4 4 4-4 4" fill="none" stroke="#FFFFFF" stroke-width="3.5" stroke-linecap="round" stroke-linejoin="round"/>',
    grad("g", "#8F6BFF", P["deep"]),
)
ICONS["sparkle"] = svg(
    f'<path d="M30 4c2 14 6 18 20 20-14 2-18 6-20 20-2-14-6-18-20-20 14-2 18-6 20-20z" fill="url(#g)" {S}/>'
    f'<path d="M50 38c1 7 3 9 10 10-7 1-9 3-10 10-1-7-3-9-10-10 7-1 9-3 10-10z" fill="{P["pink"]}" {S}/>',
    grad("g", "#FFF3B0", P["gold"]),
)
ICONS["clock"] = svg(
    f'<circle cx="32" cy="32" r="25" fill="url(#g)" {S}/>'
    '<path d="M32 16v16l11 7" fill="none" stroke="#2A1A4A" stroke-width="5" stroke-linecap="round" stroke-linejoin="round"/>',
    grad("g", "#FFFFFF", P["lavender"]),
)
ICONS["pin"] = svg(
    f'<path d="M32 60S12 38 12 25a20 20 0 0140 0c0 13-20 35-20 35z" fill="url(#g)" {S}/>'
    '<circle cx="32" cy="25" r="8" fill="#FFFFFF" stroke="#2A1A4A" stroke-width="3"/>',
    grad("g", "#FF8FA0", P["red2"]),
)
ICONS["house"] = svg(
    f'<path d="M6 30L32 8l26 22v26H6z" fill="url(#g)" {S}/>'
    f'<path d="M2 32L32 6l30 26" fill="none" stroke="#2A1A4A" stroke-width="6" stroke-linecap="round" stroke-linejoin="round"/>'
    f'<path d="M2 32L32 6l30 26" fill="none" stroke="{P["red"]}" stroke-width="3" stroke-linecap="round" stroke-linejoin="round"/>'
    f'<rect x="14" y="34" width="12" height="10" rx="2" fill="{P["teal"]}" {S}/>'
    f'<rect x="36" y="36" width="12" height="20" rx="2" fill="{P["brown"]}" {S}/>',
    grad("g", P["cream"], "#F3D9B6"),
)
ICONS["plane"] = svg(
    f'<path d="M6 34l50-24c4-2 6 2 3 5L37 39l-3 17-7-12-9 6 2-10z" fill="url(#g)" {S}/>'
    '<path d="M27 44l30-29" stroke="#2A1A4A" stroke-width="3"/>',
    grad("g", "#FFFFFF", P["teal"]),
)
ICONS["paw"] = svg(
    f'<ellipse cx="32" cy="42" rx="14" ry="12" fill="url(#g)" {S}/>'
    f'<ellipse cx="14" cy="28" rx="6" ry="8" fill="url(#g)" {S}/>'
    f'<ellipse cx="25" cy="16" rx="6" ry="8" fill="url(#g)" {S}/>'
    f'<ellipse cx="39" cy="16" rx="6" ry="8" fill="url(#g)" {S}/>'
    f'<ellipse cx="50" cy="28" rx="6" ry="8" fill="url(#g)" {S}/>',
    grad("g", "#FFD1E8", P["pink"]),
)
ICONS["crown"] = svg(
    f'<path d="M8 20l12 12 12-20 12 20 12-12-5 32H13z" fill="url(#g)" {S}/>'
    f'<rect x="12" y="50" width="40" height="8" rx="3" fill="{P["gold2"]}" {S}/>'
    f'<circle cx="32" cy="36" r="4" fill="{P["pink"]}" stroke="#2A1A4A" stroke-width="2"/>',
    grad("g", P["gold"], P["gold2"]),
)
ICONS["light"] = svg(
    f'<path d="M32 6a18 18 0 0111 32c-2 2-3 4-3 7H24c0-3-1-5-3-7A18 18 0 0132 6z" fill="url(#g)" {S}/>'
    f'<rect x="23" y="45" width="18" height="11" rx="4" fill="{P["deep"]}" {S}/>'
    f'<ellipse cx="25" cy="17" rx="4" ry="6" {HL}/>',
    grad("g", "#FFF3B0", P["gold"]),
)
ICONS["sofa"] = svg(
    f'<rect x="12" y="14" width="40" height="24" rx="8" fill="url(#g)" {S}/>'
    f'<rect x="6" y="28" width="52" height="20" rx="7" fill="url(#g)" {S}/>'
    f'<rect x="4" y="26" width="10" height="24" rx="5" fill="{P["violet"]}" {S}/>'
    f'<rect x="50" y="26" width="10" height="24" rx="5" fill="{P["violet"]}" {S}/>'
    f'<path d="M12 48v8M52 48v8" stroke="#2A1A4A" stroke-width="5" stroke-linecap="round"/>',
    grad("g", "#C9A7FF", P["violet"]),
)
ICONS["team"] = svg(
    f'<circle cx="18" cy="24" r="7" fill="url(#a)" {S}/><path d="M5 50c0-9 6-14 13-14s13 5 13 14z" fill="url(#a)" {S}/>'
    f'<circle cx="46" cy="24" r="7" fill="url(#b)" {S}/><path d="M33 50c0-9 6-14 13-14s13 5 13 14z" fill="url(#b)" {S}/>'
    f'<circle cx="32" cy="20" r="8" fill="url(#c)" {S}/><path d="M17 54c0-10 7-16 15-16s15 6 15 16z" fill="url(#c)" {S}/>',
    grad("a", P["teal"], P["teal2"]) + grad("b", "#FF9AA8", P["red"]) + grad("c", P["gold"], P["gold2"]),
)
ICONS["live"] = svg(
    f'<rect x="6" y="14" width="52" height="36" rx="10" fill="url(#g)" {S}/>'
    '<circle cx="20" cy="32" r="6" fill="#FFFFFF"/>'
    '<path d="M34 24c4 4 4 12 0 16M41 19c7 7 7 19 0 26M48 14c10 10 10 26 0 36" fill="none" stroke="#FFFFFF" stroke-width="4" stroke-linecap="round"/>',
    grad("g", "#FF7A8C", P["red2"]),
)
ICONS["video"] = svg(
    f'<rect x="4" y="16" width="38" height="32" rx="8" fill="url(#g)" {S}/>'
    f'<path d="M42 28l16-9v26l-16-9z" fill="url(#g)" {S}/>'
    f'<circle cx="16" cy="26" r="4" fill="{P["pink"]}"/>',
    grad("g", "#9C84FF", P["violet"]),
)
ICONS["short"] = svg(
    f'<rect x="16" y="4" width="32" height="56" rx="9" fill="url(#g)" {S}/>'
    '<path d="M28 24v16l13-8z" fill="#fff" stroke="#2A1A4A" stroke-width="2.5" stroke-linejoin="round"/>'
    f'<rect x="27" y="9" width="10" height="3" rx="1.5" fill="{P["night"]}"/>',
    grad("g", P["pink"], P["electric"]),
)
ICONS["podcast"] = svg(
    f'<rect x="22" y="6" width="20" height="32" rx="10" fill="url(#g)" {S}/>'
    '<path d="M14 30c0 10 8 17 18 17s18-7 18-17" fill="none" stroke="#2A1A4A" stroke-width="7" stroke-linecap="round"/>'
    f'<path d="M14 30c0 10 8 17 18 17s18-7 18-17" fill="none" stroke="{P["lavender"]}" stroke-width="3" stroke-linecap="round"/>'
    f'<path d="M32 47v9M22 57h20" stroke="#2A1A4A" stroke-width="5" stroke-linecap="round"/>'
    '<path d="M27 15h10M27 21h10M27 27h10" stroke="#FFFFFF" stroke-width="2.5" stroke-linecap="round" opacity="0.7"/>',
    grad("g", "#8F6BFF", P["deep"]),
)
ICONS["collab"] = svg(
    f'<circle cx="22" cy="26" r="14" fill="url(#a)" {S}/>'
    f'<circle cx="42" cy="38" r="14" fill="url(#b)" {S}/>'
    f'<path d="M26 54l6-6 6 6" fill="none" stroke="#fff" stroke-width="0"/>',
    grad("a", P["teal"], P["teal2"]) + grad("b", P["pink"], P["electric"]),
)

# ----------------------------------------------------------------- catégories
def cat_bg(c1, c2):
    return grad("bg", c1, c2)


ICONS["cat_gaming"] = svg(
    f'<path d="M14 20h36c7 0 11 6 11 14 0 10-3 18-9 18-5 0-7-6-12-6H24c-5 0-7 6-12 6-6 0-9-8-9-18 0-8 4-14 11-14z" fill="url(#g)" {S}/>'
    '<path d="M18 28v12M12 34h12" stroke="#FFFFFF" stroke-width="5" stroke-linecap="round"/>'
    f'<circle cx="44" cy="29" r="3.5" fill="{P["gold"]}"/><circle cx="50" cy="35" r="3.5" fill="{P["pink"]}"/>'
    f'<circle cx="38" cy="35" r="3.5" fill="{P["teal"]}"/><circle cx="44" cy="41" r="3.5" fill="{P["green"]}"/>',
    grad("g", "#5C4A8F", P["night"]),
)
ICONS["cat_music"] = ICONS["music"]
ICONS["cat_vlog"] = svg(
    f'<rect x="10" y="14" width="36" height="30" rx="8" fill="url(#g)" {S}/>'
    f'<path d="M46 24l12-7v24l-12-7z" fill="url(#g)" {S}/>'
    f'<circle cx="28" cy="29" r="9" fill="{P["night"]}" {S}/><circle cx="28" cy="29" r="4" fill="{P["teal"]}"/>'
    f'<path d="M22 44l-4 14M34 44l4 14" stroke="#2A1A4A" stroke-width="5" stroke-linecap="round"/>'
    f'<circle cx="16" cy="20" r="2.5" fill="{P["red"]}"/>',
    grad("g", "#FF9AC8", P["pink"]),
)
ICONS["cat_humor"] = svg(
    f'<circle cx="32" cy="32" r="26" fill="url(#g)" {S}/>'
    '<path d="M18 26c2-4 7-4 9 0M37 26c2-4 7-4 9 0" fill="none" stroke="#2A1A4A" stroke-width="4" stroke-linecap="round"/>'
    '<path d="M16 34h32c0 10-7 16-16 16s-16-6-16-16z" fill="#2A1A4A"/>'
    '<path d="M22 44c3 3 7 4 10 4s7-1 10-4c-3-2-7-3-10-3s-7 1-10 3z" fill="#FF7A8C"/>'
    f'<path d="M8 22c-3 3-3 8 0 10" stroke="{P["teal"]}" stroke-width="4" fill="none" stroke-linecap="round"/>',
    grad("g", "#FFE27A", P["gold2"]),
)
ICONS["cat_tech"] = svg(
    f'<rect x="14" y="14" width="36" height="36" rx="7" fill="url(#g)" {S}/>'
    f'<rect x="23" y="23" width="18" height="18" rx="3" fill="{P["teal"]}" {S}/>'
    '<path d="M22 6v8M32 6v8M42 6v8M22 50v8M32 50v8M42 50v8M6 22h8M6 32h8M6 42h8M50 22h8M50 32h8M50 42h8" stroke="#2A1A4A" stroke-width="4" stroke-linecap="round"/>',
    grad("g", "#8FB3FF", P["blue2"]),
)
ICONS["cat_cooking"] = svg(
    f'<path d="M16 22a9 9 0 0111-9 10 10 0 0119 2 8 8 0 015 15H14a8 8 0 012-8z" fill="#FFFFFF" {S}/>'
    f'<rect x="18" y="30" width="28" height="22" rx="4" fill="url(#g)" {S}/>'
    '<path d="M24 38v8M32 38v8M40 38v8" stroke="#FFFFFF" stroke-width="3" stroke-linecap="round" opacity="0.7"/>',
    grad("g", "#FFB27A", P["orange"]),
)
ICONS["cat_travel"] = ICONS["plane"]
ICONS["cat_animals"] = ICONS["paw"]
ICONS["cat_fashion"] = svg(
    f'<path d="M22 8l10 6 10-6 16 10-6 12-6-3v29H18V27l-6 3-6-12z" fill="url(#g)" {S}/>'
    f'<path d="M22 8c2 6 6 9 10 9s8-3 10-9" fill="none" stroke="#2A1A4A" stroke-width="3"/>'
    f'<circle cx="32" cy="36" r="5" fill="{P["gold"]}" stroke="#2A1A4A" stroke-width="2"/>',
    grad("g", "#FF9AC8", P["electric"]),
)
ICONS["cat_sport"] = svg(
    f'<circle cx="32" cy="32" r="25" fill="url(#g)" {S}/>'
    '<path d="M32 20l10 7-4 12H26l-4-12z" fill="#2A1A4A"/>'
    '<path d="M32 7v13M42 27l13-4M38 39l8 11M26 39l-8 11M22 27L9 23" stroke="#2A1A4A" stroke-width="3"/>',
    grad("g", "#FFFFFF", "#D9D3EA"),
)
ICONS["cat_lifestyle"] = ICONS["sparkle"]
ICONS["cat_decor"] = ICONS["sofa"]
ICONS["cat_challenge"] = svg(
    f'<path d="M32 4l6 14 15 1-11 10 4 15-14-8-14 8 4-15-11-10 15-1z" fill="url(#g)" {S}/>'
    f'<rect x="22" y="46" width="20" height="12" rx="4" fill="{P["red"]}" {S}/>'
    '<rect x="30.5" y="48" width="3" height="5" rx="1.5" fill="#fff"/><circle cx="32" cy="55.5" r="1.6" fill="#fff"/>',
    grad("g", "#FFB27A", P["red2"]),
)
ICONS["cat_tutorial"] = svg(
    f'<path d="M6 14c10-4 18-2 26 4v38c-8-6-16-8-26-4z" fill="url(#a)" {S}/>'
    f'<path d="M58 14c-10-4-18-2-26 4v38c8-6 16-8 26-4z" fill="url(#b)" {S}/>'
    '<path d="M12 24c6-2 10-1 14 2M12 32c6-2 10-1 14 2M38 26c4-3 8-4 14-2M38 34c4-3 8-4 14-2" stroke="#2A1A4A" stroke-width="2.5" stroke-linecap="round" opacity="0.6"/>',
    grad("a", "#8FE3EE", P["teal2"]) + grad("b", "#A7F0A0", P["green2"]),
)
ICONS["cat_podcast"] = ICONS["podcast"]

# --------------------------------------------------------------- personnalités
ICONS["pers_creative"] = svg(
    f'<path d="M32 6C16 6 6 18 6 31c0 14 12 26 24 26 5 0 6-4 4-7s0-7 5-7h7c7 0 12-5 12-12C58 16 47 6 32 6z" fill="url(#g)" {S}/>'
    f'<circle cx="20" cy="26" r="5" fill="{P["red"]}" stroke="#2A1A4A" stroke-width="2"/>'
    f'<circle cx="31" cy="17" r="5" fill="{P["gold"]}" stroke="#2A1A4A" stroke-width="2"/>'
    f'<circle cx="44" cy="22" r="5" fill="{P["teal"]}" stroke="#2A1A4A" stroke-width="2"/>'
    f'<circle cx="20" cy="40" r="5" fill="{P["green"]}" stroke="#2A1A4A" stroke-width="2"/>',
    grad("g", P["cream"], "#F3D9B6"),
)
ICONS["pers_funny"] = ICONS["cat_humor"]
ICONS["pers_ambitious"] = svg(
    f'<path d="M32 4c10 8 14 20 12 32H20C18 24 22 12 32 4z" fill="url(#g)" {S}/>'
    f'<circle cx="32" cy="22" r="6" fill="{P["teal"]}" {S}/>'
    f'<path d="M20 30l-8 10 9 2M44 30l8 10-9 2" fill="{P["pink"]}" {S}/>'
    f'<path d="M24 38c0 8 4 14 8 20 4-6 8-12 8-20z" fill="url(#f)" {S}/>',
    grad("g", "#FFFFFF", P["lavender"]) + grad("f", P["gold"], P["orange"]),
)
ICONS["pers_social"] = svg(
    f'<path d="M4 12a7 7 0 017-7h22a7 7 0 017 7v14a7 7 0 01-7 7H18l-9 8v-8a7 7 0 01-5-7z" fill="url(#a)" {S}/>'
    f'<path d="M60 30a7 7 0 00-7-7H31a7 7 0 00-7 7v14a7 7 0 007 7h15l9 8v-8a7 7 0 005-7z" fill="url(#b)" {S}/>'
    f'<path d="M36 36c2-3 6-3 6 0s-6 6-6 6-6-3-6-6 4-3 6 0z" fill="{P["red"]}"/>',
    grad("a", "#FFFFFF", P["lavender"]) + grad("b", P["teal"], P["teal2"]),
)
ICONS["pers_mysterious"] = svg(
    f'<path d="M40 6a26 26 0 1018 36A22 22 0 0140 6z" fill="url(#g)" {S}/>'
    f'<path d="M16 22l1.5 3 3 .5-2.2 2 .6 3-2.9-1.5-2.9 1.5.6-3-2.2-2 3-.5z" fill="{P["gold"]}"/>'
    f'<path d="M50 12l1 2 2 .3-1.5 1.4.4 2-1.9-1-1.9 1 .4-2-1.5-1.4 2-.3z" fill="{P["gold"]}"/>',
    grad("g", "#9C84FF", P["deep"]),
)
ICONS["pers_calm"] = svg(
    f'<path d="M10 54C10 26 26 10 56 8c-2 30-18 46-46 46z" fill="url(#g)" {S}/>'
    '<path d="M12 52C24 40 34 30 46 18" stroke="#2A1A4A" stroke-width="3" stroke-linecap="round"/>',
    grad("g", "#A7F0A0", P["green2"]),
)
ICONS["pers_energetic"] = ICONS["energy"]
ICONS["pers_curious"] = svg(
    f'<circle cx="26" cy="26" r="17" fill="url(#g)" {S}/>'
    f'<path d="M38 38l18 18" stroke="#2A1A4A" stroke-width="11" stroke-linecap="round"/>'
    f'<path d="M38 38l18 18" stroke="{P["violet"]}" stroke-width="6" stroke-linecap="round"/>'
    f'<ellipse cx="20" cy="20" rx="5" ry="3" {HL}/>',
    grad("g", "#E6FBFF", P["teal"]),
)
ICONS["pers_kind"] = ICONS["heart"]

# --------------------------------------------------------------------- rêves
ICONS["dream_famous"] = ICONS["star"]
ICONS["dream_rich"] = svg(
    f'<ellipse cx="32" cy="50" rx="20" ry="7" fill="url(#g)" {S}/>'
    f'<ellipse cx="32" cy="42" rx="20" ry="7" fill="url(#g)" {S}/>'
    f'<ellipse cx="32" cy="34" rx="20" ry="7" fill="url(#g)" {S}/>'
    f'<circle cx="44" cy="20" r="13" fill="url(#g)" {S}/>'
    f'<circle cx="44" cy="20" r="7" fill="none" stroke="#E08E1B" stroke-width="2.5"/>',
    grad("g", P["gold"], P["gold2"]),
)
ICONS["dream_travel"] = ICONS["world"]
ICONS["dream_community"] = svg(
    f'<path d="M32 58S10 45 10 30c0-7 5-12 11-12 5 0 8 3 11 6 3-3 6-6 11-6 6 0 11 5 11 12 0 15-22 28-22 28z" fill="url(#g)" {S}/>'
    f'<path d="M14 16S4 10 4 4c0-2 2-4 4-4 2 0 4 1 6 3" fill="none"/>'
    f'<path d="M50 6c2-2 4-3 6-3 3 0 5 2 5 5 0 6-11 12-11 12S39 14 39 8c0-3 2-5 5-5 2 0 4 1 6 3z" fill="{P["pink"]}" {S}/>',
    grad("g", "#FF8FB1", P["red2"]),
)
ICONS["dream_empire"] = svg(
    f'<rect x="8" y="26" width="16" height="32" rx="2" fill="url(#a)" {S}/>'
    f'<rect x="24" y="12" width="18" height="46" rx="2" fill="url(#b)" {S}/>'
    f'<rect x="42" y="30" width="14" height="28" rx="2" fill="url(#a)" {S}/>'
    f'<path d="M26 12l7-8 7 8" fill="{P["gold"]}" {S}/>'
    '<path d="M29 20h3M35 20h3M29 28h3M35 28h3M29 36h3M35 36h3M12 32h3M17 32h3M12 40h3M17 40h3M46 36h3M46 44h3" stroke="#FFE27A" stroke-width="3" stroke-linecap="round"/>',
    grad("a", "#8FB3FF", P["blue2"]) + grad("b", "#9C84FF", P["deep"]),
)
ICONS["dream_studio"] = ICONS["house"]

# ------------------------------------------------------------ styles chambre
ICONS["style_cosy"] = svg(
    f'<path d="M12 22h32v22a12 12 0 01-12 12h-8a12 12 0 01-12-12z" fill="url(#g)" {S}/>'
    '<path d="M44 28h4a6 6 0 010 12h-4" fill="none" stroke="#2A1A4A" stroke-width="7"/>'
    f'<path d="M44 28h4a6 6 0 010 12h-4" fill="none" stroke="{P["orange"]}" stroke-width="3"/>'
    '<path d="M22 6c-3 4 3 6 0 10M32 4c-3 4 3 6 0 10" stroke="#FFFFFF" stroke-width="3" fill="none" stroke-linecap="round"/>'
    f'<path d="M24 36c2-3 6-3 6 0s-6 6-6 6-6-3-6-6 4-3 6 0z" fill="{P["red"]}"/>',
    grad("g", "#FFB27A", P["orange"]),
)
ICONS["style_minimal"] = svg(
    f'<rect x="10" y="10" width="44" height="44" rx="10" fill="url(#g)" {S}/>'
    f'<path d="M20 44c0-10 6-18 14-20-1 9-6 16-14 20z" fill="{P["green"]}" stroke="#2A1A4A" stroke-width="2.5"/>',
    grad("g", "#FFFFFF", "#E7E2F2"),
)
ICONS["style_gaming"] = ICONS["cat_gaming"]
ICONS["style_vintage"] = svg(
    f'<circle cx="32" cy="32" r="26" fill="url(#g)" {S}/>'
    '<circle cx="32" cy="32" r="18" fill="none" stroke="#FFFFFF" stroke-opacity="0.15" stroke-width="2"/>'
    '<circle cx="32" cy="32" r="13" fill="none" stroke="#FFFFFF" stroke-opacity="0.15" stroke-width="2"/>'
    f'<circle cx="32" cy="32" r="8" fill="{P["orange"]}" {S}/><circle cx="32" cy="32" r="2" fill="#2A1A4A"/>',
    grad("g", "#4A3A5A", "#1E1428"),
)
ICONS["style_modern"] = svg(
    f'<path d="M20 8h24l12 16-24 34L8 24z" fill="url(#g)" {S}/>'
    '<path d="M8 24h48M20 8l12 50M44 8L32 58" stroke="#2A1A4A" stroke-width="2.5" fill="none"/>',
    grad("g", "#E6FBFF", P["teal"]),
)

# --------------------------------------------------------------- équipement
ICONS["eq_camera"] = ICONS["gear_tab"]
ICONS["eq_audio"] = ICONS["podcast"]
ICONS["eq_computer"] = svg(
    f'<rect x="6" y="8" width="52" height="36" rx="6" fill="url(#g)" {S}/>'
    f'<rect x="11" y="13" width="42" height="26" rx="3" fill="url(#s)"/>'
    f'<path d="M26 44l-3 10h18l-3-10" fill="{P["deep"]}" {S}/>'
    f'<rect x="16" y="54" width="32" height="5" rx="2.5" fill="{P["deep"]}" {S}/>',
    grad("g", "#5C4A8F", P["night"]) + grad("s", P["teal"], P["electric"]),
)
ICONS["eq_light"] = svg(
    f'<circle cx="32" cy="24" r="18" fill="none" stroke="#2A1A4A" stroke-width="11"/>'
    f'<circle cx="32" cy="24" r="18" fill="none" stroke="url(#g)" stroke-width="6"/>'
    f'<path d="M32 42v16M22 58h20" stroke="#2A1A4A" stroke-width="5" stroke-linecap="round"/>',
    grad("g", "#FFFFFF", P["gold"]),
)
ICONS["eq_furniture"] = ICONS["sofa"]
ICONS["eq_software"] = svg(
    f'<rect x="6" y="10" width="52" height="44" rx="8" fill="url(#g)" {S}/>'
    f'<rect x="12" y="34" width="40" height="5" rx="2" fill="{P["teal"]}"/>'
    f'<rect x="12" y="42" width="26" height="5" rx="2" fill="{P["pink"]}"/>'
    f'<rect x="12" y="18" width="18" height="12" rx="2" fill="{P["gold"]}"/>'
    '<path d="M42 32V16" stroke="#FFFFFF" stroke-width="3"/>',
    grad("g", "#5C4A8F", P["night"]),
)
ICONS["toby"] = svg(
    f'<ellipse cx="32" cy="36" rx="22" ry="20" fill="url(#f)" {S}/>'
    f'<ellipse cx="13" cy="33" rx="7" ry="12" fill="#EED9C0" {S} transform="rotate(15 13 33)"/>'
    f'<ellipse cx="51" cy="33" rx="7" ry="12" fill="#EED9C0" {S} transform="rotate(-15 51 33)"/>'
    '<circle cx="24" cy="34" r="4.5" fill="#2A1A4A"/><circle cx="40" cy="34" r="4.5" fill="#2A1A4A"/>'
    '<circle cx="25.5" cy="32.5" r="1.6" fill="#fff"/><circle cx="41.5" cy="32.5" r="1.6" fill="#fff"/>'
    '<ellipse cx="32" cy="42" rx="4" ry="3" fill="#2A1A4A"/>'
    '<path d="M28 47c2 2 6 2 8 0" stroke="#2A1A4A" stroke-width="2" fill="none" stroke-linecap="round"/>'
    '<ellipse cx="32" cy="50" rx="3" ry="2.5" fill="#FF8FA0"/>'
    '<path d="M22 18c3-5 7-6 10-6s7 1 10 6" stroke="#FFFFFF" stroke-width="5" fill="none" stroke-linecap="round"/>',
    grad("f", "#FFFFFF", "#ECE6F5"),
)
ICONS["toby_bubble"] = ICONS["toby"]


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    for name, data in ICONS.items():
        with open(os.path.join(OUT, name + ".svg"), "w", encoding="utf-8") as f:
            f.write(data)
    print(len(ICONS), "icônes générées")
