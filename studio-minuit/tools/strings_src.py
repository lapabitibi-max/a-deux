#!/usr/bin/env python3
"""Source des textes de l'interface (FR = référence, EN = traduction).
Génère data/i18n/strings.json.  Usage : python3 tools/strings_src.py
"""
import json, os

S = {}
def k(key, fr, en):
    assert key not in S, key
    S[key] = {"fr": fr, "en": en}

# ---------------------------------------------------------------- formats
k("dur_days", "{d} j {h} h", "{d}d {h}h")
k("dur_hours", "{h} h {m}", "{h}h {m}")
k("dur_minutes", "{m} min", "{m} min")
k("dur_seconds", "{s} s", "{s}s")
k("ago_now", "à l'instant", "just now")
k("ago", "il y a {d}", "{d} ago")
k("lock_level", "Niveau {n} requis", "Requires level {n}")
k("chart_empty", "Pas encore assez de données", "Not enough data yet")
k("confirm_title", "Es-tu sûr ?", "Are you sure?")
k("confirm_yes", "Oui", "Yes")
k("confirm_no", "Annuler", "Cancel")

# ---------------------------------------------------------------- onglets
k("tab_studio", "Studio", "Studio")
k("tab_channel", "Chaîne", "Channel")
k("tab_gear", "Matériel", "Gear")
k("tab_world", "Monde", "World")
k("tab_profile", "Profil", "Profile")

# ---------------------------------------------------------------- accueil
k("ob_welcome_text", "Deviens le créateur le plus aimé du monde, une vidéo à la fois.", "Become the world's most loved creator, one video at a time.")
k("ob_start", "Commencer", "Start")
k("ob_privacy", "Tout est fictif : aucune donnée personnelle réelle n'est demandée.", "Everything is fictional: no real personal data is ever asked.")
k("ob_step", "Étape {n} sur {total}", "Step {n} of {total}")
k("ob_next", "Suivant", "Next")
k("ob_finish", "Entrer dans mon studio", "Enter my studio")
k("ob_later", "Plus tard", "Maybe later")
k("ob_ideas", "Idées", "Ideas")
k("ob_q_channel", "Comment s'appelle ta chaîne ?", "What's your channel called?")
k("ob_d_channel", "Ton nom de créateur s'affichera sur tes vidéos, ta page et ton enseigne néon.", "Your creator name shows on your videos, your page and your neon sign.")
k("ob_ph_channel_name", "Ex. Planète Nova", "E.g. Planet Nova")
k("ob_q_pseudo", "Et ton personnage, comment s'appelle-t-il ?", "And what's your character's name?")
k("ob_d_pseudo", "Un prénom ou un pseudo inventé pour ton personnage — pas ton vrai nom !", "An invented first name or nickname for your character — not your real name!")
k("ob_ph_pseudo", "Ex. Nova", "E.g. Nova")
k("ob_err_short", "Au moins 2 caractères.", "At least 2 characters.")
k("ob_err_link", "Pas de lien ni d'adresse, juste un nom.", "No links or addresses, just a name.")
k("ob_err_digits", "Trop de chiffres : invente plutôt un nom.", "Too many digits: invent a name instead.")
k("ob_q_age", "Quel âge a ton personnage ?", "How old is your character?")
k("ob_d_age", "Âge fictif, juste pour l'histoire. Chaque tranche offre un petit bonus.", "A fictional age, just for the story. Each range gives a small bonus.")
k("ob_age_bonus", "Bonus : {bonus}", "Bonus: {bonus}")
k("ob_q_avatar", "Crée ton personnage", "Create your character")
k("ob_d_avatar", "Glisse sur la scène pour le faire tourner, touche-le pour qu'il réagisse.", "Swipe the stage to spin, tap your character to see a reaction.")
k("ob_q_creator", "Quel créateur es-tu ?", "What kind of creator are you?")
k("ob_d_creator", "Tes thèmes favoris : bonus de pertinence et premières missions adaptées. Tu pourras tout essayer.", "Your favourite themes: relevance bonus and tailored first missions. You can still try everything.")
k("ob_pick_up_to", "Choisis jusqu'à {n} réponses", "Pick up to {n}")
k("ob_q_personality", "Quelle est ta personnalité ?", "What's your personality like?")
k("ob_d_personality", "Chaque trait donne un petit avantage durable.", "Each trait gives a small lasting perk.")
k("ob_q_dream", "Quel est ton grand rêve ?", "What's your big dream?")
k("ob_d_dream", "Il devient ton objectif de carrière, suivi sur ta chaîne.", "It becomes your career goal, tracked on your channel.")
k("ob_q_room", "Quel style pour ta chambre ?", "Pick a style for your room")
k("ob_d_room", "Ta pièce 3D change en direct. Modifiable plus tard.", "Your 3D room changes live. You can change it later.")
k("ob_q_colors", "Tes couleurs préférées", "Your favourite colours")
k("ob_d_colors", "Elles éclairent tes néons, tes LED et ta page de chaîne.", "They light up your neons, LEDs and channel page.")
k("ob_color_primary", "Couleur principale", "Main colour")
k("ob_color_accent", "Couleur d'accent", "Accent colour")
k("ob_colors_note", "Les LED violettes du haut des murs et l'enseigne néon prennent ces couleurs.", "The LED strips and neon sign use these colours.")
k("ob_q_toby", "Voici Toby !", "Meet Toby!")
k("ob_d_toby", "Un petit bichon maltais blanc qui veut devenir ton compagnon de studio. Il ne disparaît jamais et ne se fâche jamais.", "A little white Maltese who wants to be your studio buddy. He never leaves and never gets upset.")
k("ob_toby_adopt", "Adopter Toby", "Adopt Toby")
k("ob_toby_done", "Toby t'adore déjà ! Caresse-le dans le studio pour un petit bonus de vues.", "Toby already loves you! Pet him in the studio for a small views boost.")
k("ob_toby_bandana", "Bandana", "Bandana")
k("ob_toby_collar", "Collier", "Collar")
k("ob_toby_vest", "Veste polaire", "Fleece vest")
k("ob_toby_harness", "Harnais", "Harness")

# ---------------------------------------------------------------- avatar
for key, fr, en in [("ae_tab_body", "Corps", "Body"), ("ae_tab_face", "Visage", "Face"), ("ae_tab_hair", "Cheveux", "Hair"),
                    ("ae_tab_outfit", "Tenue", "Outfit"), ("ae_tab_acc", "Accessoires", "Accessories"),
                    ("ae_body", "Silhouette", "Body shape"), ("ae_skin", "Teint", "Skin tone"), ("ae_face", "Forme du visage", "Face shape"),
                    ("ae_eye_shape", "Regard", "Eye style"), ("ae_eyes", "Couleur des yeux", "Eye colour"), ("ae_brows", "Sourcils", "Eyebrows"),
                    ("ae_nose", "Nez", "Nose"), ("ae_mouth", "Bouche", "Mouth"), ("ae_extra", "Détails", "Details"),
                    ("ae_hair", "Coiffure", "Hairstyle"), ("ae_hair_color", "Couleur des cheveux", "Hair colour"),
                    ("ae_top", "Haut", "Top"), ("ae_top_color", "Couleur du haut", "Top colour"), ("ae_bottom", "Bas", "Bottom"),
                    ("ae_bottom_color", "Couleur du bas", "Bottom colour"), ("ae_shoes", "Chaussures", "Shoes"),
                    ("ae_shoes_color", "Couleur des chaussures", "Shoe colour"), ("ae_glasses", "Lunettes", "Glasses"),
                    ("ae_hat", "Couvre-chef", "Headwear"), ("ae_accent_color", "Couleur d'accessoire", "Accessory colour")]:
    k(key, fr, en)
AV = {
    "body": [("slim", "Mince", "Slim"), ("regular", "Normal", "Regular"), ("round", "Rond", "Round"), ("tall", "Grand", "Tall")],
    "face": [("round", "Rond", "Round"), ("oval", "Ovale", "Oval"), ("soft_square", "Carré doux", "Soft square"), ("heart", "Cœur", "Heart")],
    "eye_shape": [("round", "Ronds", "Round"), ("happy", "Joyeux", "Happy"), ("sparkle", "Pétillants", "Sparkly"), ("sleepy", "Endormis", "Sleepy")],
    "brows": [("soft", "Doux", "Soft"), ("bold", "Épais", "Bold"), ("arched", "Arqués", "Arched"), ("flat", "Droits", "Flat")],
    "nose": [("button", "Bouton", "Button"), ("small", "Petit", "Small"), ("round", "Rond", "Round"), ("none", "Discret", "Hidden")],
    "mouth": [("smile", "Sourire", "Smile"), ("grin", "Grand sourire", "Grin"), ("open", "Ouverte", "Open"), ("smirk", "En coin", "Smirk"), ("tongue", "Langue", "Tongue out")],
    "hair": [("tousled", "Ébouriffés", "Tousled"), ("short", "Courts", "Short"), ("long", "Longs", "Long"), ("bun", "Chignon", "Bun"),
             ("curly", "Bouclés", "Curly"), ("buzz", "Très courts", "Buzz cut"), ("ponytail", "Queue-de-cheval", "Ponytail"),
             ("spiky", "En pointes", "Spiky"), ("bob", "Carré", "Bob"), ("afro", "Afro", "Afro"), ("braids", "Tresses", "Braids"), ("mohawk", "Crête", "Mohawk"),
             ("wavy", "Ondulés", "Wavy"), ("side_swept", "Frange balayée", "Side-swept")],
    "top": [("hoodie", "Sweat à capuche", "Hoodie"), ("tshirt", "T-shirt", "T-shirt"), ("sweater", "Pull", "Sweater"),
            ("jacket", "Veste", "Jacket"), ("dress_top", "Robe", "Dress"), ("tank", "Débardeur", "Tank top")],
    "bottom": [("pants", "Pantalon", "Pants"), ("shorts", "Short", "Shorts"), ("skirt", "Jupe", "Skirt"), ("joggers", "Jogging", "Joggers")],
    "shoes": [("sneakers", "Baskets", "Sneakers"), ("boots", "Bottes", "Boots"), ("slippers", "Chaussons", "Slippers")],
    "glasses": [("none", "Aucune", "None"), ("round", "Rondes", "Round"), ("square", "Carrées", "Square"), ("star", "Étoiles", "Stars"), ("visor", "Visière", "Visor")],
    "hat": [("none", "Aucun", "None"), ("cap", "Casquette", "Cap"), ("beanie", "Bonnet", "Beanie"), ("headphones", "Casque audio", "Headphones"),
            ("bucket", "Bob", "Bucket hat"), ("crown", "Couronne", "Crown")],
    "extra": [("none", "Aucun", "None"), ("earrings", "Boucles d'oreilles", "Earrings"), ("freckles", "Taches de rousseur", "Freckles"),
              ("blush", "Joues roses", "Blush"), ("mole", "Grain de beauté", "Beauty mark")],
}
for field, opts in AV.items():
    for oid, fr, en in opts:
        k(f"av_{field}_{oid}", fr, en)

# ---------------------------------------------------------------- cinématique
k("cine_skip", "Passer", "Skip")
k("cine_1", "{p} pousse la porte de sa toute première chambre-studio…", "{p} opens the door to their very first bedroom studio…")
k("cine_2", "Un vieil ordinateur, un téléphone… c'est modeste, mais c'est un début !", "An old laptop, a phone… it's humble, but it's a start!")
k("cine_3", "Ici, on tournera les vidéos. Le matériel s'améliorera au fil de ta carrière.", "This is where you'll film. Your gear will grow with your career.")
k("cine_4", "Toby est prêt à t'encourager à chaque vidéo !", "Toby is ready to cheer you on for every video!")
k("cine_final", "Toute grande carrière commence par une première vidéo. La tienne commence maintenant !", "Every great career starts with a first video. Yours starts now!")
k("cine_go", "Commencer mon aventure", "Start my adventure")

# ---------------------------------------------------------------- HUD / production
k("hud_missions", "Missions", "Missions")
k("hud_trophies", "Succès", "Trophies")
k("hud_main_mission", "Mission principale", "Main mission")
k("hud_level", "Niv. {n}", "Lv. {n}")
k("hud_create", "Créer une vidéo", "Create a video")
k("hud_toby_boost", "Toby motivé : +vues · {t}", "Toby boost: +views · {t}")
k("prod_film", "Tournage en cours…", "Filming…")
k("prod_edit", "Montage en cours…", "Editing…")
k("prod_ready", "Ta vidéo est prête !", "Your video is ready!")
k("prod_publish", "Publier !", "Publish!")
k("prod_mg_film", "Bonus : prise parfaite", "Bonus: perfect take")
k("prod_mg_edit", "Bonus : montage rythmé", "Bonus: rhythm edit")
k("prod_ready_toast", "Montage terminé ! Publie ta vidéo.", "Editing done! Publish your video.")
k("prod_busy", "Une vidéo est déjà en production.", "A video is already in production.")

# ---------------------------------------------------------------- assistant vidéo
k("vw_title", "Nouvelle vidéo", "New video")
k("vw_back", "Retour", "Back")
k("vw_start", "Lancer le tournage", "Start filming")
k("vw_q_format", "Quel format ?", "Which format?")
k("vw_q_category", "Quelle catégorie ?", "Which category?")
k("vw_q_topic", "Quel sujet ?", "Which topic?")
k("vw_q_title", "Donne-lui un titre", "Give it a title")
k("vw_q_thumb", "Crée ta miniature", "Design your thumbnail")
k("vw_q_summary", "Prêt à tourner ?", "Ready to film?")
k("vw_trend_ends", "Les tendances changent dans {t}", "Trends change in {t}")
k("vw_trend_up", "Tendance +{p} %", "Trending +{p}%")
k("vw_trend_down", "En baisse −{p} %", "Cooling −{p}%")
k("vw_fav", "Ton thème", "Your theme")
k("vw_hot", "TENDANCE", "HOT")
k("vw_recent", "Déjà fait récemment : moins de curiosité", "Done recently: less curiosity")
k("vw_title_ph", "Titre de ta vidéo", "Your video title")
k("vw_title_short", "Un peu court : ajoute un détail qui donne envie.", "A bit short: add a detail that sparks interest.")
k("vw_title_long", "Trop long : vise moins de 48 caractères.", "Too long: aim for under 48 characters.")
k("vw_title_caps", "Évite d'écrire tout en majuscules.", "Avoid writing everything in capitals.")
k("vw_title_good", "Titre clair et honnête : parfait !", "Clear, honest title: perfect!")
k("vw_suggestions", "Suggestions", "Suggestions")
k("vw_sug_1", "{t} (je n'en reviens pas)", "{t} (I can't believe it)")
k("vw_sug_2", "{p} : {t}", "{p}: {t}")
k("vw_sug_toby", "{t} avec Toby", "{t} with Toby")
k("vw_sug_city", "{t} à {c}", "{t} in {c}")
k("vw_thumb_text", "Texte (court)", "Text (short)")
k("vw_thumb_text_ph", "Ex. WOW !", "E.g. WOW!")
k("vw_thumb_bg", "Fond", "Background")
k("vw_thumb_style", "Style", "Style")
k("vw_thumb_icon", "Visuel", "Visual")
k("vw_style_0", "Uni", "Plain")
k("vw_style_1", "Rayures", "Stripes")
k("vw_style_2", "Bulle", "Bubble")
k("vw_style_3", "Bandeau", "Banner")
k("vw_with_toby", "Avec Toby sur la miniature", "Toby on the thumbnail")
k("vw_quality", "Qualité estimée", "Estimated quality")
k("vw_f_gear", "Matériel", "Gear")
k("vw_f_trend", "Tendance", "Trend")
k("vw_f_new", "Coup de pouce nouvelle chaîne", "New channel boost")
k("vw_f_fatigue", "Public encore occupé par ta dernière vidéo", "Audience still watching your last video")
k("vw_f_views", "Vues potentielles", "Potential views")
k("vw_f_time", "Durée de production", "Production time")
k("vw_minigame_hint", "Pendant la production, deux mini-jeux facultatifs peuvent améliorer la qualité.", "During production, two optional mini-games can improve quality.")

# ---------------------------------------------------------------- mini-jeux
k("mg_title_film", "Prise parfaite", "Perfect take")
k("mg_title_edit", "Montage rythmé", "Rhythm edit")
k("mg_help_film", "Touche « Action ! » quand le curseur blanc est dans la zone verte (jaune = parfait). 3 prises.", "Tap “Action!” when the white marker is in the green zone (yellow = perfect). 3 takes.")
k("mg_help_edit", "Touche les plans qui s'allument avant qu'ils s'éteignent.", "Tap the clips as they light up, before they fade.")
k("mg_action", "Action !", "Action!")
k("mg_perfect", "Parfait !", "Perfect!")
k("mg_good", "Bien !", "Nice!")
k("mg_miss", "Raté…", "Missed…")
k("mg_cut", "Coupé !", "Cut!")
k("mg_wrong", "Oups !", "Oops!")
k("mg_result", "Score : {p} %", "Score: {p}%")
k("mg_continue", "Continuer", "Continue")

# ---------------------------------------------------------------- publication
k("pub_title", "Vidéo publiée !", "Video published!")
k("pub_viral", "Elle devient virale !", "It's going viral!")
k("pub_views_now", "Vues dès la sortie", "Views at launch")
k("pub_subs", "Abonnés gagnés", "Subscribers gained")
k("pub_xp", "Expérience", "Experience")
k("pub_trend", "Bonus tendance", "Trend bonus")
k("pub_note", "Les vues continuent d'arriver, même quand tu fermes le jeu.", "Views keep coming in, even when the game is closed.")
k("pub_see", "Voir ma chaîne", "See my channel")
k("pub_ok", "Super !", "Great!")

# ---------------------------------------------------------------- actions du studio
k("act_nap", "Petite sieste… Toby veille sur toi.", "A little nap… Toby watches over you.")
k("act_ambiance", "Ambiance : {a}", "Mood: {a}")
k("act_plant", "La plante est arrosée. Elle te remercie !", "Plant watered. It thanks you!")
k("act_toby_boop", "Boop ! Toby adore qu'on touche sa truffe.", "Boop! Toby loves a nose tap.")
k("act_toby", "Toby est ravi ! +8 % de vues pendant {m} min.", "Toby is thrilled! +8% views for {m} min.")
k("amb_auto", "Heure réelle", "Real time")
k("amb_day", "Jour", "Day")
k("amb_sunset", "Coucher de soleil", "Sunset")
k("amb_night", "Nuit", "Night")
k("gear_open_shop", "Voir le matériel", "Open the gear shop")
k("toast_installed", "{item} installé dans ton studio !", "{item} installed in your studio!")
k("toast_property", "{name} t'appartient !", "{name} is yours!")
k("toast_toby_adopted", "Toby fait désormais partie de ton studio !", "Toby is now part of your studio!")
k("toast_moved", "Bienvenue dans ton nouveau logement : {n} !", "Welcome to your new home: {n}!")
k("toast_city", "Te voici à {c} ! Découvre les tendances locales.", "Welcome to {c}! Check out the local trends.")

# ---------------------------------------------------------------- chaîne
k("ch_tab_videos", "Vidéos", "Videos")
k("ch_tab_stats", "Stats", "Stats")
k("ch_tab_community", "Fans", "Fans")
k("ch_tab_creators", "Créateurs", "Creators")
k("ch_dream", "Rêve : {d}", "Dream: {d}")
k("ch_empty", "Aucune vidéo pour l'instant. Crée ta première vidéo depuis le studio !", "No videos yet. Create your first one from the studio!")
k("ch_row", "{v} vues · {l} j'aime · {t}", "{v} views · {l} likes · {t}")
k("ch_viral", "VIRALE", "VIRAL")
k("ch_views_curve", "Évolution des vues", "Views over time")
k("ch_comments", "Commentaires ({n})", "Comments ({n})")
k("ch_request", "Idée de fan", "Fan idea")
k("ch_you_replied", "Tu as répondu : {r}", "You replied: {r}")
k("ch_chart_subs", "Abonnés", "Subscribers")
k("ch_chart_views", "Vues totales", "Total views")
k("ch_chart_revenue", "Revenus cumulés", "Total revenue")
k("ch_by_cat", "Vidéos par catégorie", "Videos by category")
k("ch_safe_note", "Ta communauté est fictive et bienveillante. Les réponses sont prédéfinies : aucun message libre n'est échangé.", "Your community is fictional and kind. Replies are preset: no free messages are exchanged.")
k("ch_all_replied", "Tu as répondu à tout le monde. Bravo !", "You've replied to everyone. Well done!")
k("ch_creators_note", "Les autres créateurs du monde. Le format Collab (niveau 8) te permet de tourner avec eux.", "Other creators in the world. The Collab format (level 8) lets you film with them.")
k("ch_subs_n", "{n} abonnés", "{n} subscribers")
k("ch_collab_ok", "Collab possible", "Collab ready")
k("st_subs", "Abonnés", "Subscribers")
k("st_views", "Vues", "Views")
k("st_revenue", "Revenus", "Revenue")
k("st_likes", "J'aime", "Likes")
k("st_subs_gained", "Abonnés gagnés", "Subs gained")
k("st_videos", "Vidéos", "Videos")
k("st_loyalty", "Fidélité", "Loyalty")
k("st_level", "Niveau", "Level")
k("st_trophies", "Trophées", "Trophies")

# ---------------------------------------------------------------- matériel
k("gear_note", "Chaque achat remplace l'objet dans ton studio 3D et augmente la qualité de tes vidéos.", "Every purchase replaces the object in your 3D studio and raises video quality.")
k("gear_total", "Qualité du matériel : {p}", "Gear quality: {p}")
k("gear_tier", "modèle {n}/{m}", "model {n}/{m}")
k("gear_see", "Voir dans le studio", "See in studio")
k("gear_upgrade", "Améliorer (niv. {n}) · {c}", "Upgrade (lv. {n}) · {c}")
k("gear_next", "Suivant : {n}", "Next: {n}")
k("gear_buy", "Acheter · {c}", "Buy · {c}")
k("gear_max", "Meilleur modèle atteint !", "Top model reached!")

# ---------------------------------------------------------------- monde
k("wd_tab_map", "Carte", "Map")
k("wd_tab_homes", "Logements", "Homes")
k("wd_here", "Tu es à {c}", "You're in {c}")
k("wd_trends", "Tendances locales", "Local trends")
k("wd_bonus", "Bonus de vues", "Views bonus")
k("wd_you_are_here", "Tu es ici", "You are here")
k("wd_go", "Voyager · {c}", "Travel · {c}")
k("wd_go_free", "Y retourner", "Go back there")
k("wd_homes_note", "Un logement plus grand agrandit ton studio, débloque des décors et augmente tes gains hors ligne.", "A bigger home enlarges your studio, unlocks decor and boosts offline earnings.")
k("wd_perks", "Qualité {q} · Vues {v} · Hors ligne +{o} h · Revenus {r}", "Quality {q} · Views {v} · Offline +{o}h · Revenue {r}")
k("wd_home_current", "Ton logement actuel", "Your current home")
k("wd_move", "Emménager", "Move in")
k("wd_buy", "Acheter · {c}", "Buy · {c}")

# ---------------------------------------------------------------- profil
k("pf_level_line", "Niveau {n} · {c}", "Level {n} · {c}")
k("pf_xp", "{a} / {b} XP", "{a} / {b} XP")
k("pf_edit_avatar", "Mon avatar", "My avatar")
k("pf_answers", "Mes réponses", "My answers")
k("pf_trophies", "Trophées", "Trophies")
k("pf_settings", "Réglages", "Settings")
k("pf_save", "Sauvegarde", "Save data")
k("pf_tutorial", "Revoir le tutoriel", "Replay tutorial")
k("pf_credits", "Crédits et licences", "Credits & licences")
k("pf_reset", "Recommencer une partie", "Start a new game")
k("pf_privacy", "Ce jeu ne collecte aucune donnée personnelle. Ta sauvegarde reste sur ton appareil.", "This game collects no personal data. Your save stays on your device.")
k("pf_f_channel_name", "Nom de la chaîne", "Channel name")
k("pf_f_pseudo", "Prénom ou pseudo du personnage", "Character name")
k("pf_f_age", "Âge fictif", "Fictional age")
k("pf_f_creator_types", "Types de créateur", "Creator types")
k("pf_f_personality", "Personnalité", "Personality")
k("pf_f_dream", "Rêve", "Dream")
k("pf_f_room_style", "Style de la chambre", "Room style")
k("pf_answers_note", "Tes réponses s'appliquent tout de suite au studio et aux bonus.", "Your answers apply right away to your studio and bonuses.")
k("pf_trophy_won", "Gagné et exposé dans ton studio", "Won and displayed in your studio")
k("pf_trophy_goal", "Objectif : {n} abonnés · récompense {r}", "Goal: {n} subscribers · reward {r}")
k("set_music", "Musique", "Music")
k("set_sfx", "Effets", "Sound effects")
k("set_ambience", "Ambiance", "Ambience")
k("set_vibration", "Vibrations", "Vibration")
k("set_reduced_motion", "Animations réduites", "Reduced motion")
k("set_text", "Taille du texte", "Text size")
k("set_lang", "Langue", "Language")
k("set_quality", "Qualité graphique", "Graphics quality")
k("set_ambiance", "Ambiance du studio", "Studio mood")
k("set_note", "La langue et la taille du texte s'appliquent en fermant ce panneau.", "Language and text size apply when you close this panel.")
k("q_low", "Économie", "Battery saver")
k("q_medium", "Équilibré", "Balanced")
k("q_high", "Haute", "High")
k("save_explain", "Ta partie est sauvegardée automatiquement sur ton appareil (avec une copie de secours). Tu peux aussi l'exporter en texte pour la garder ou la transférer.", "Your game saves automatically on your device (with a backup copy). You can also export it as text to keep or transfer it.")
k("save_export", "Exporter (copier)", "Export (copy)")
k("save_copied", "Sauvegarde copiée dans le presse-papiers.", "Save copied to clipboard.")
k("save_import", "Importer une sauvegarde", "Import a save")
k("save_paste", "Colle ici le texte exporté", "Paste the exported text here")
k("save_import_btn", "Importer", "Import")
k("save_import_bad", "Ce texte n'est pas une sauvegarde valide.", "This text is not a valid save.")
k("save_import_confirm", "Remplacer ta partie actuelle par cette sauvegarde ?", "Replace your current game with this save?")
k("reset_q1", "Recommencer effacera ta progression actuelle.", "Starting over will erase your current progress.")
k("reset_q2", "Vraiment ? Cette action est définitive.", "Really? This cannot be undone.")
k("credits_1", "STUDIO MINUIT – Vlog Tycoon : jeu original, univers et personnages fictifs.", "STUDIO MINUIT – Vlog Tycoon: original game, fictional world and characters.")
k("credits_2", "Modèles 3D, icônes, textures, musiques et sons : créés pour ce jeu (générés par code).", "3D models, icons, textures, music and sounds: made for this game (generated by code).")
k("credits_3", "Polices Fredoka et Nunito : SIL Open Font License 1.1.", "Fredoka and Nunito fonts: SIL Open Font License 1.1.")
k("credits_4", "Aucune marque ni logo de plateforme réelle n'est utilisé.", "No real platform brand or logo is used.")
k("credits_5", "Merci à Toby, le meilleur assistant de studio.", "Thanks to Toby, the best studio assistant.")

# ---------------------------------------------------------------- missions / coach
k("ms_title", "Missions", "Missions")
k("ms_done", "Terminée ! Réclamer", "Done! Claim")
k("ms_kind_tutorial", "Premiers pas", "First steps")
k("ms_kind_career", "Carrière", "Career")
k("ms_kind_daily", "Missions du jour", "Daily missions")
k("ms_reward", "Récompense : {c} pièces · {x} XP", "Reward: {c} coins · {x} XP")
k("ms_claim", "Récupérer", "Claim")
k("ms_claimed", "Récompense obtenue", "Reward claimed")
k("coach_claim", "Récupérer ma récompense", "Claim my reward")
k("coach_reward", "Récompense obtenue !", "Reward claimed!")
k("coach_well_done", "Bravo ! « {m} » est réussi.", "Well done! “{m}” complete.")
k("coach_done", "Tutoriel terminé ! Le studio est à toi.", "Tutorial complete! The studio is yours.")
k("coach_replay", "Le tutoriel reprend depuis l'étape en cours.", "The tutorial resumes from the current step.")
k("coach_tuto_create", "Ouaf ! Touche « Créer une vidéo » pour préparer ta première vidéo.", "Woof! Tap “Create a video” to make your first video.")
k("coach_tuto_wait", "Ta vidéo se prépare ! Pendant l'attente, tente le mini-jeu bonus pour améliorer la qualité.", "Your video is in the works! While you wait, try the bonus mini-game to boost quality.")
k("coach_tuto_publish", "Elle est prête ! Touche « Publier ! » pour la montrer au monde.", "It's ready! Tap “Publish!” to show it to the world.")
k("coach_tuto_collect", "Des pièces flottent au-dessus de ton bureau : touche la bulle dorée pour les récolter !", "Coins are floating above your desk: tap the golden bubble to collect them!")
k("coach_tuto_upgrade", "Ouvre l'onglet Matériel et améliore un équipement : tu le verras apparaître dans le studio.", "Open the Gear tab and upgrade something: you'll see it appear in the studio.")
k("coach_tuto_channel", "Va voir ta chaîne pour suivre tes vues et répondre à tes fans.", "Visit your channel to follow your views and reply to fans.")
k("coach_tuto_toby", "Touche-moi dans le studio pour jouer avec moi !", "Tap me in the studio to play with me!")
k("coach_tuto_subs10", "Publie d'autres vidéos pour atteindre 10 abonnés. Essaie une tendance !", "Publish more videos to reach 10 subscribers. Try a trend!")

# ---------------------------------------------------------------- niveaux / trophées / hors ligne
k("lv_title", "Niveau {n} !", "Level {n}!")
k("lv_chapter", "Nouveau chapitre : {n}", "New chapter: {n}")
k("lv_format", "Nouveau format : {n}", "New format: {n}")
k("lv_cat", "Nouvelle catégorie : {n}", "New category: {n}")
k("lv_gear", "Nouveau matériel : {n}", "New gear: {n}")
k("lv_city", "Nouvelle ville : {n}", "New city: {n}")
k("lv_home", "Nouveau logement : {n}", "New home: {n}")
k("lv_keep_going", "Continue comme ça, ta communauté grandit !", "Keep going, your community is growing!")
k("tr_title", "Nouveau trophée !", "New trophy!")
k("tr_reward", "+{c} pièces · exposé sur ton étagère", "+{c} coins · displayed on your shelf")
k("tr_see", "Voir dans le studio", "See it in the studio")
k("off_title", "Pendant ton absence…", "While you were away…")
k("off_text", "Tes vidéos ont continué de tourner pendant {t}.", "Your videos kept playing for {t}.")
k("off_coins", "Pièces à récolter", "Coins to collect")
k("off_capped", "Les gains hors ligne sont limités à {h} h : reviens régulièrement !", "Offline earnings are capped at {h}h: come back regularly!")
k("off_clock", "L'horloge de l'appareil a changé : aucun gain n'a été compté pour cette période.", "The device clock changed: no earnings were counted for that period.")
k("off_collect", "Récolter", "Collect")

out = os.path.join(os.path.dirname(__file__), "..", "data", "i18n", "strings.json")
with open(out, "w", encoding="utf-8") as f:
    json.dump(S, f, ensure_ascii=False, indent=1, sort_keys=True)
print(f"{len(S)} clés écrites dans {os.path.normpath(out)}")
