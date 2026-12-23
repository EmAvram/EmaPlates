-- EmaPlates: all texts shown to the player, in English (default) and Romanian.
-- Every key exists in both tables. Keys ending in _TIP are the tooltip of the option with the same name.
-- %s is replaced at runtime; keep it in translations.

local _, ns = ...

ns.DEFAULT_LANGUAGE = "enUS"

-- order and names in the language dropdown (each language is listed in its own language)
ns.LANGUAGES = {
    { "enUS", "English" },
    { "roRO", "Romana" },
}

ns.Locales = {}

----------------------------------------------------------------------------
-- English
----------------------------------------------------------------------------
ns.Locales.enUS = {
    -- chat
    MSG_NAME_EMPTY = "the profile name cannot be empty.",
    MSG_NAME_LONG = "the name is too long (40 characters at most).",
    MSG_NAME_EXISTS = "a profile named \"%s\" already exists.",
    MSG_PROFILE_NEW = "new profile: \"%s\" (a copy of the previous one). You are using it now.",
    MSG_PROFILE_LOCKED = "a character's own profile cannot be deleted. To reset it, press \"Defaults\" in the options window.",
    MSG_PROFILE_DELETED = "profile \"%s\" was deleted. You are now using \"%s\".",
    MSG_COMBAT_DEFERRED = "you are in combat: the setting will apply as soon as combat ends.",
    MSG_COMBAT_STACKING = "you are in combat: change the stacking after combat.",
    MSG_LAST_ERROR = "last caught error: %s",
    MSG_NO_ERROR = "no errors caught since the last /reload.",
    MSG_DEBUG_SUMMARY = "nameplates visible to the addon: %s, last error: %s",

    -- popups
    POPUP_NEW_PROFILE = "EmaPlates: name of the new profile\n(starts as a copy of the active profile)",
    POPUP_DELETE_PROFILE = "EmaPlates: delete profile \"%s\"?%s",
    POPUP_DELETE_OTHER_CHAR = "This is the own profile of another character. Its settings will be lost.",

    -- options window: shared texts
    LEGEND = "Blizzard = game setting, shared by all profiles",
    BLIZZ_NOTE = "Blizzard setting (same as in Options > Nameplates), shared by all profiles.",
    COLOR_NOTE = "Click to choose the color.",
    INACTIVE = "Inactive: %s",
    PARENT_OFF = "\"%s\" is off.",
    YOUR_CHARACTER = "%s (your character)",

    -- why an option is gray
    NEED_OTHER_PROFILE = "a character's own profile cannot be deleted (you can reset it with \"Defaults\").",
    NEED_ALLY_PLATES = "\"Ally nameplates\" (first row in this section) is off.",
    NEED_ALLY_BARS = "allies have no bars (see \"Ally bars\").",
    NEED_ALLY_BARS_SOLO = "allies outside your group have no bars (see \"Ally bars\").",
    NEED_ALLY_BARS_PARTY = "allies have no bars in a party (see \"Ally bars\").",
    NEED_ALLY_BARS_RAID = "allies have no bars in a raid (see \"Ally bars\").",
    NEED_ENEMY_PLATES = "\"Enemy nameplates\" (first row in this section) is off.",
    NEED_NPC_PLATES = "\"Friendly NPC nameplates\" (above) is off.",

    -- language
    LANGUAGE = "Language / Limba",
    LANGUAGE_TIP = "The language of EmaPlates: this window, tooltips and chat messages.\n"
        .. "It changes right away and applies to all your characters, whatever their profile.",

    -- profile
    HEADER_PROFILE = "Profile",
    PROFILE_ACTIVE = "Active profile",
    PROFILE_ACTIVE_TIP = "The profile used by this character. Every character automatically has its own.\n"
        .. "You can also pick another character's profile, or one you created, to use the same settings.\n\n"
        .. "\"Defaults\" resets the options of the active profile.\n"
        .. "Settings marked \"Blizzard\" are not part of the profile: they belong to the game and are shared by all profiles.",
    PROFILE_NEW = "New profile",
    PROFILE_NEW_TIP = "Creates a new profile with a name of your choice. It starts as a copy of the active profile.",
    PROFILE_NEW_BUTTON = "Create...",
    PROFILE_DELETE = "Delete active profile",
    PROFILE_DELETE_TIP = "Deletes the active profile and goes back to the character's own profile. A character's own profile cannot be deleted.",
    PROFILE_DELETE_BUTTON = "Delete...",

    -- general
    HEADER_GENERAL = "General",
    SHOW_ALL = "Always show nameplates",
    SHOW_ALL_TIP = "Nameplates stay visible all the time, not only in combat.",
    OFFSCREEN = "Keep at screen edge",
    OFFSCREEN_TIP = "When a unit leaves the screen (e.g. it is behind you), its nameplate stays\n"
        .. "at the edge of the screen instead of disappearing.",
    SIZE = "Nameplate size",
    SIZE_TIP = "How large nameplates are (bar, name and text).\n"
        .. "Same as Blizzard's \"Nameplate Size\" slider.",
    SIZE_SMALL = "Small",
    SIZE_MEDIUM = "Medium",
    SIZE_LARGE = "Large",
    SIZE_EXTRALARGE = "Extra large",
    SIZE_HUGE = "Huge",
    STACKING = "Nameplate stacking",
    STACKING_TIP = "When several nameplates would sit on top of each other:\n"
        .. "\"stacked\" arranges them in a column, so you can read them all;\n"
        .. "\"overlapping\" leaves them exactly above their units, even if they cover each other.",
    STACKING_ENEMY = "Enemies stacked",
    STACKING_ALLY = "Allies stacked",
    STACKING_ALL = "All stacked",
    STACKING_NONE = "Overlapping (no stacking)",
    BLIZZ_PAGE = "All Blizzard settings",
    BLIZZ_PAGE_TIP = "Opens the Nameplates page of Blizzard's settings, with all the game's options.\n"
        .. "Only the most used ones are here, as a shortcut.",
    BLIZZ_PAGE_BUTTON = "Open...",

    -- allies
    HEADER_ALLIES = "Allies (friendly players)",
    ALLY_PLATES = "Ally nameplates",
    ALLY_PLATES_TIP = "Shows nameplates for friendly players.\n"
        .. "Off: most other options in this section have no effect (they turn gray).",
    ALLY_BARS = "Ally bars",
    ALLY_BARS_TIP = "When you see the health bar of friendly players. Otherwise you only see the name.\n\n"
        .. "Useful for healers: \"In party and raid\" shows bars only while you are in a group.\n"
        .. "Works in dungeons/raids too. If you are in combat, it applies right after combat.\n\n"
        .. "\"Never\" = Blizzard's \"Only Show Names\" option always on.\n"
        .. "\"Leave alone\" lets the game decide, following Blizzard's \"Only Show Names\" setting.",
    ALLY_BARS_NEVER = "Never (names only)",
    ALLY_BARS_GROUP = "In party and raid",
    ALLY_BARS_PARTY = "In party only",
    ALLY_BARS_RAID = "In raid only",
    ALLY_BARS_ALWAYS = "Always",
    ALLY_BARS_KEEP = "Leave alone (Blizzard setting)",
    ALLY_NAMES = "Names",
    ALLY_NAMES_TIP = "Names of friendly players. Off: you only see the bars (if shown), while the name\n"
        .. "and <guild> appear only when you click the player (target). The guild always follows the name.\n"
        .. "Stays available without nameplates: it also controls the names above characters.",
    ALLY_NAME_CLASS = "Class-colored names",
    ALLY_NAME_CLASS_TIP = "The names of friendly players on nameplates use their class color.",
    ALLY_BAR_CLASS = "Class-colored bars",
    ALLY_BAR_CLASS_TIP = "The health bars of friendly players use their class color.",
    GUILD = "Guild under name",
    GUILD_TIP = "Shows <guild> under the names of friendly players, in the same font and color as the name.\n"
        .. "With bars shown: name, then <guild>, then the bars.\n"
        .. "Not shown in dungeons/raids (Blizzard does not let addons change ally nameplates there).",
    MY_GUILD = "Your guild in another color",
    MY_GUILD_TIP = "Your guildmates' <guild> is written in the color below (guild chat green by default),\n"
        .. "so you can spot them at a glance. Only the guild text changes, not the name or the outline.",
    MY_GUILD_COLOR = "Color",
    MY_GUILD_COLOR_TIP = "The color of the <guild> text for your guildmates.",
    ROLE_PARTY = "Role icon in party",
    ROLE_PARTY_TIP = "Small tank / heal / dps icon left of the name, for party members.\n"
        .. "Shown only if the player has chosen a role. Not shown in dungeons.",
    ROLE_RAID = "Role icon in raid",
    ROLE_RAID_TIP = "Small tank / heal / dps icon left of the name, for raid members.\n"
        .. "Shown only if the player has chosen a role. Not shown inside raid instances.",
    CLASS_ICON = "Class icon",
    CLASS_ICON_TIP = "Small class icon left of the name, for friendly players who are NOT in your group.\n"
        .. "Group members have the role icon. Not shown in dungeons/raids.",
    ALLY_OUTLINE = "Outline around the bar",
    ALLY_OUTLINE_TIP = "Colored border, rounded like Blizzard's target border, around the bars of friendly players.\n"
        .. "Different colors for allies, party and raid. The target/focus keeps Blizzard's white border.\n"
        .. "Not shown in dungeons/raids.",
    COLOR_SOLO = "Color: outside your group",
    COLOR_SOLO_TIP = "Friendly players who are not in your group.",
    COLOR_PARTY = "Color: party",
    COLOR_PARTY_TIP = "Members of your party.",
    COLOR_RAID = "Color: raid",
    COLOR_RAID_TIP = "Members of your raid.",

    -- enemies
    HEADER_ENEMIES = "Enemies",
    ENEMY_PLATES = "Enemy nameplates",
    ENEMY_PLATES_TIP = "Shows nameplates for enemies (players and NPCs).\n"
        .. "Off: the bar options in this section have no effect (they turn gray).",
    ENEMY_MINIONS = "Minions",
    ENEMY_MINIONS_TIP = "Nameplates for enemy minions too: pets, totems, guardians.\n"
        .. "Off: less clutter on the screen.",
    ENEMY_MINOR = "Minor mobs",
    ENEMY_MINOR_TIP = "Nameplates for minor mobs too (small, weak mobs, e.g. in large packs).\n"
        .. "Off: less clutter on the screen.",
    ENEMY_NAMES = "Names (players)",
    ENEMY_NAMES_TIP = "Names of enemy players. Off: you only see the bars, and the name appears only when you click the player (target).\n"
        .. "Stays available without nameplates: it also controls the names above characters.",
    ENEMY_BAR_CLASS = "Class-colored bars",
    ENEMY_BAR_CLASS_TIP = "The health bars of enemy players use their class color.",
    COMBO = "Combo points under bars",
    COMBO_TIP = "Combo points (rogue, druid in cat form) on the target's nameplate,\n"
        .. "under the health bar and the cast bar. Works in dungeons/raids too.\n"
        .. "Full points are lit, empty ones are dark.",
    ENEMY_OUTLINE = "Outline around the bar",
    ENEMY_OUTLINE_TIP = "The same border as for allies, on enemy bars (players and NPCs). Works in dungeons/raids too.\n"
        .. "The target/focus keeps Blizzard's white border.",
    COLOR_ENEMY = "Color",
    COLOR_ENEMY_TIP = "The outline color for enemies.",

    -- NPCs
    HEADER_NPC = "NPCs",
    NPC_NAMES = "NPC names",
    NPC_NAMES_TIP = "Which NPCs show their names (same list as Blizzard's \"NPC Names\").\n"
        .. "\"None\": you only see the bars; the name appears only when you click the NPC (target).\n"
        .. "Blizzard has no setting for friendly NPCs only or enemy NPCs only;\n"
        .. "the closest one is \"Enemies and quest\" (hides ordinary friendly NPCs).",
    NPC_NAMES_QUEST = "Quest NPCs only",
    NPC_NAMES_HOSTILE = "Enemies and quest",
    NPC_NAMES_INTERACTIVE = "Enemies, quest and interactive",
    NPC_NAMES_ALL = "All NPCs",
    NPC_NAMES_NONE = "None (bars only)",
    NPC_PLATES = "Friendly NPC nameplates",
    NPC_PLATES_TIP = "Shows nameplates with bars for friendly NPCs too (vendors, guards, quest givers etc.).",
    NPC_OUTLINE = "Friendly NPC outline",
    NPC_OUTLINE_TIP = "The same border as for allies, on the bars of friendly NPCs.\n"
        .. "The target/focus keeps Blizzard's white border.",
    COLOR_NPC = "Color",
    COLOR_NPC_TIP = "The outline color for friendly NPCs.",

    -- tooltip
    HEADER_TOOLTIP = "Tooltip",
    TOOLTIP_GUILD = "Guild in tooltip",
    TOOLTIP_GUILD_TIP = "Shows the guild name on the second line of player tooltips.",
}

----------------------------------------------------------------------------
-- Romanian (without diacritics, so every game font can display it)
----------------------------------------------------------------------------
ns.Locales.roRO = {
    -- chat
    MSG_NAME_EMPTY = "numele profilului nu poate fi gol.",
    MSG_NAME_LONG = "numele e prea lung (maxim 40 de caractere).",
    MSG_NAME_EXISTS = "exista deja un profil cu numele \"%s\".",
    MSG_PROFILE_NEW = "profil nou: \"%s\" (copie a celui de dinainte). Il folosesti acum.",
    MSG_PROFILE_LOCKED = "profilul personajului nu poate fi sters. Ca sa-l resetezi, apasa \"Defaults\" in fereastra de optiuni.",
    MSG_PROFILE_DELETED = "profilul \"%s\" a fost sters. Folosesti acum \"%s\".",
    MSG_COMBAT_DEFERRED = "esti in lupta: setarea se aplica imediat ce iesi din lupta.",
    MSG_COMBAT_STACKING = "esti in lupta: schimba asezarea dupa lupta.",
    MSG_LAST_ERROR = "ultima eroare prinsa: %s",
    MSG_NO_ERROR = "nicio eroare prinsa de la ultimul /reload.",
    MSG_DEBUG_SUMMARY = "nameplate-uri vizibile pentru addon: %s, ultima eroare: %s",

    -- popups
    POPUP_NEW_PROFILE = "EmaPlates: numele noului profil\n(porneste ca o copie a profilului activ)",
    POPUP_DELETE_PROFILE = "EmaPlates: stergi profilul \"%s\"?%s",
    POPUP_DELETE_OTHER_CHAR = "Este profilul propriu al altui personaj. Setarile lui se vor pierde.",

    -- options window: shared texts
    LEGEND = "Blizzard = setare a jocului, comuna tuturor profilelor",
    BLIZZ_NOTE = "Setare Blizzard (aceeasi ca in Options > Nameplates), comuna tuturor profilelor.",
    COLOR_NOTE = "Click ca sa alegi culoarea.",
    INACTIVE = "Inactiv: %s",
    PARENT_OFF = "\"%s\" e oprit.",
    YOUR_CHARACTER = "%s (personajul tau)",

    -- why an option is gray
    NEED_OTHER_PROFILE = "profilul personajului nu poate fi sters (il poti reseta cu \"Defaults\").",
    NEED_ALLY_PLATES = "\"Nameplate la aliati\" (primul rand din sectiune) e oprit.",
    NEED_ALLY_BARS = "aliatii nu au bare (vezi \"Bare la aliati\").",
    NEED_ALLY_BARS_SOLO = "aliatii din afara grupului nu au bare (vezi \"Bare la aliati\").",
    NEED_ALLY_BARS_PARTY = "in party aliatii nu au bare (vezi \"Bare la aliati\").",
    NEED_ALLY_BARS_RAID = "in raid aliatii nu au bare (vezi \"Bare la aliati\").",
    NEED_ENEMY_PLATES = "\"Nameplate la inamici\" (primul rand din sectiune) e oprit.",
    NEED_NPC_PLATES = "\"Nameplate la NPC prietenosi\" (deasupra) e oprit.",

    -- language
    LANGUAGE = "Language / Limba",
    LANGUAGE_TIP = "Limba EmaPlates: fereastra aceasta, tooltip-urile si mesajele din chat.\n"
        .. "Se schimba imediat si e aceeasi pentru toate personajele, indiferent de profil.",

    -- profile
    HEADER_PROFILE = "Profil",
    PROFILE_ACTIVE = "Profil activ",
    PROFILE_ACTIVE_TIP = "Profilul folosit de acest personaj. Fiecare personaj are automat profilul lui.\n"
        .. "Poti alege si profilul altui personaj sau unul creat de tine, ca sa folosesti aceleasi setari.\n\n"
        .. "\"Defaults\" reseteaza optiunile profilului activ.\n"
        .. "Setarile marcate \"Blizzard\" nu tin de profil: sunt ale jocului, comune tuturor profilelor.",
    PROFILE_NEW = "Profil nou",
    PROFILE_NEW_TIP = "Creeaza un profil nou cu nume ales de tine. Porneste ca o copie a profilului activ.",
    PROFILE_NEW_BUTTON = "Creeaza...",
    PROFILE_DELETE = "Sterge profilul activ",
    PROFILE_DELETE_TIP = "Sterge profilul activ si revine la profilul personajului. Profilul personajului nu poate fi sters.",
    PROFILE_DELETE_BUTTON = "Sterge...",

    -- general
    HEADER_GENERAL = "General",
    SHOW_ALL = "Arata mereu nameplate-urile",
    SHOW_ALL_TIP = "Nameplate-urile raman vizibile tot timpul, nu doar in lupta.",
    OFFSCREEN = "Raman la marginea ecranului",
    OFFSCREEN_TIP = "Cand o unitate iese din ecran (de ex. e in spatele tau), nameplate-ul ei ramane lipit\n"
        .. "de marginea ecranului in loc sa dispara.",
    SIZE = "Marime nameplate",
    SIZE_TIP = "Cat de mari sunt nameplate-urile (bara, numele si textul).\n"
        .. "La fel ca slider-ul \"Nameplate Size\" din Blizzard.",
    SIZE_SMALL = "Mica",
    SIZE_MEDIUM = "Medie",
    SIZE_LARGE = "Mare",
    SIZE_EXTRALARGE = "Foarte mare",
    SIZE_HUGE = "Uriasa",
    STACKING = "Asezare nameplate-uri",
    STACKING_TIP = "Cand mai multe nameplate-uri ar sta unul peste altul:\n"
        .. "\"unul sub altul\" le aseaza in coloana, ca sa le poti citi pe toate;\n"
        .. "\"suprapuse\" le lasa exact deasupra unitatilor, chiar daca se acopera.",
    STACKING_ENEMY = "Inamici unul sub altul",
    STACKING_ALLY = "Aliati unul sub altul",
    STACKING_ALL = "Toti unul sub altul",
    STACKING_NONE = "Suprapuse (nu se aseaza)",
    BLIZZ_PAGE = "Toate setarile Blizzard",
    BLIZZ_PAGE_TIP = "Deschide pagina Nameplates din setarile Blizzard, cu toate optiunile jocului.\n"
        .. "Aici ai doar cele mai folosite, ca scurtatura.",
    BLIZZ_PAGE_BUTTON = "Deschide...",

    -- allies
    HEADER_ALLIES = "Aliati (jucatori prietenosi)",
    ALLY_PLATES = "Nameplate la aliati",
    ALLY_PLATES_TIP = "Afiseaza nameplate-uri pentru jucatorii prietenosi.\n"
        .. "Oprit: majoritatea optiunilor din aceasta sectiune nu au efect (raman gri).",
    ALLY_BARS = "Bare la aliati",
    ALLY_BARS_TIP = "Cand vezi bara de viata la jucatorii prietenosi. In rest vezi doar numele.\n\n"
        .. "Util ca healer: \"In party si raid\" iti arata barele doar cand esti in grup.\n"
        .. "Merge si in dungeon/raid. Daca esti in lupta, se aplica imediat dupa lupta.\n\n"
        .. "\"Niciodata\" = optiunea Blizzard \"Only Show Names\" pornita mereu.\n"
        .. "\"Nu modifica\" lasa jocul sa decida, dupa setarea Blizzard \"Only Show Names\".",
    ALLY_BARS_NEVER = "Niciodata (doar nume)",
    ALLY_BARS_GROUP = "In party si raid",
    ALLY_BARS_PARTY = "Doar in party",
    ALLY_BARS_RAID = "Doar in raid",
    ALLY_BARS_ALWAYS = "Mereu",
    ALLY_BARS_KEEP = "Nu modifica (setarea Blizzard)",
    ALLY_NAMES = "Nume",
    ALLY_NAMES_TIP = "Numele jucatorilor prietenosi. Oprit: vezi doar barele (daca sunt afisate), iar numele\n"
        .. "si <ghilda> apar doar cand ii dai click (target). Ghilda urmeaza mereu numele.\n"
        .. "Ramane activa si fara nameplate-uri: controleaza si numele de deasupra caracterelor.",
    ALLY_NAME_CLASS = "Nume in culoarea clasei",
    ALLY_NAME_CLASS_TIP = "Numele jucatorilor prietenosi de pe nameplate apare in culoarea clasei.",
    ALLY_BAR_CLASS = "Bare in culoarea clasei",
    ALLY_BAR_CLASS_TIP = "Bara de viata a jucatorilor prietenosi e colorata in culoarea clasei.",
    GUILD = "Ghilda sub nume",
    GUILD_TIP = "Arata <ghilda> sub numele jucatorilor prietenosi, cu acelasi font si culoare ca numele.\n"
        .. "Cu barele afisate: nume, apoi <ghilda>, apoi barele.\n"
        .. "Nu apare in dungeon/raid (acolo Blizzard nu permite addon-urilor sa modifice nameplate-urile aliatilor).",
    MY_GUILD = "Ghilda ta in alta culoare",
    MY_GUILD_TIP = "Colegii tai de ghilda au <ghilda> scrisa in culoarea de mai jos (implicit verdele chat-ului de ghilda),\n"
        .. "ca sa-i recunosti dintr-o privire. Se schimba doar textul ghildei, nu numele sau conturul.",
    MY_GUILD_COLOR = "Culoare",
    MY_GUILD_COLOR_TIP = "Culoarea textului <ghilda> pentru colegii tai de ghilda.",
    ROLE_PARTY = "Icon de rol in party",
    ROLE_PARTY_TIP = "Icon mic de tank / heal / dps in stanga numelui, pentru membrii party-ului.\n"
        .. "Apare doar daca jucatorul are un rol ales. Nu apare in dungeon.",
    ROLE_RAID = "Icon de rol in raid",
    ROLE_RAID_TIP = "Icon mic de tank / heal / dps in stanga numelui, pentru membrii raidului.\n"
        .. "Apare doar daca jucatorul are un rol ales. Nu apare in raid (instanta).",
    CLASS_ICON = "Iconita de clasa",
    CLASS_ICON_TIP = "Iconita mica a clasei in stanga numelui, pentru jucatorii prietenosi care NU sunt in grupul tau.\n"
        .. "Membrii grupului au iconul de rol. Nu apare in dungeon/raid.",
    ALLY_OUTLINE = "Contur in jurul barei",
    ALLY_OUTLINE_TIP = "Rama colorata, rotunjita ca rama de target Blizzard, in jurul barei jucatorilor prietenosi.\n"
        .. "Culori diferite pentru aliati, party si raid. Pe target/focus ramane rama alba Blizzard.\n"
        .. "Nu apare in dungeon/raid.",
    COLOR_SOLO = "Culoare: in afara grupului",
    COLOR_SOLO_TIP = "Jucatori prietenosi care nu sunt in grupul tau.",
    COLOR_PARTY = "Culoare: party",
    COLOR_PARTY_TIP = "Membrii party-ului tau.",
    COLOR_RAID = "Culoare: raid",
    COLOR_RAID_TIP = "Membrii raidului tau.",

    -- enemies
    HEADER_ENEMIES = "Inamici",
    ENEMY_PLATES = "Nameplate la inamici",
    ENEMY_PLATES_TIP = "Afiseaza nameplate-uri pentru inamici (jucatori si NPC).\n"
        .. "Oprit: optiunile de bara din aceasta sectiune nu au efect (raman gri).",
    ENEMY_MINIONS = "Minioni",
    ENEMY_MINIONS_TIP = "Nameplate si la minionii inamicilor: pets, totemuri, gardieni.\n"
        .. "Oprit: mai putina aglomeratie pe ecran.",
    ENEMY_MINOR = "Mobi minori",
    ENEMY_MINOR_TIP = "Nameplate si la mobii minori (mobi mici si slabi, de ex. in pack-uri mari).\n"
        .. "Oprit: mai putina aglomeratie pe ecran.",
    ENEMY_NAMES = "Nume (jucatori)",
    ENEMY_NAMES_TIP = "Numele jucatorilor inamici. Oprit: vezi doar barele, iar numele apare doar cand ii dai click (target).\n"
        .. "Ramane activa si fara nameplate-uri: controleaza si numele de deasupra caracterelor.",
    ENEMY_BAR_CLASS = "Bare in culoarea clasei",
    ENEMY_BAR_CLASS_TIP = "Bara de viata a jucatorilor inamici e colorata in culoarea clasei.",
    COMBO = "Combo points sub bare",
    COMBO_TIP = "Combo points (rogue, druid in cat form) pe nameplate-ul targetului,\n"
        .. "sub bara de viata si sub cast bar. Merge si in dungeon/raid.\n"
        .. "Plinele sunt aprinse, cele goale sunt intunecate.",
    ENEMY_OUTLINE = "Contur in jurul barei",
    ENEMY_OUTLINE_TIP = "Aceeasi rama ca la aliati, la bara inamicilor (jucatori si NPC). Merge si in dungeon/raid.\n"
        .. "Pe target/focus ramane rama alba Blizzard.",
    COLOR_ENEMY = "Culoare",
    COLOR_ENEMY_TIP = "Culoarea conturului la inamici.",

    -- NPCs
    HEADER_NPC = "NPC",
    NPC_NAMES = "Nume la NPC",
    NPC_NAMES_TIP = "Ce NPC-uri isi arata numele (aceeasi lista ca \"NPC Names\" din Blizzard).\n"
        .. "\"Niciunul\": vezi doar barele; numele apare doar cand dai click (target).\n"
        .. "Blizzard nu are o setare doar pentru NPC prietenosi sau doar pentru inamici;\n"
        .. "cel mai aproape e \"Inamici si quest\" (ascunde NPC-urile prietenoase obisnuite).",
    NPC_NAMES_QUEST = "Doar NPC de quest",
    NPC_NAMES_HOSTILE = "Inamici si quest",
    NPC_NAMES_INTERACTIVE = "Inamici, quest si interactivi",
    NPC_NAMES_ALL = "Toate NPC-urile",
    NPC_NAMES_NONE = "Niciunul (doar bare)",
    NPC_PLATES = "Nameplate la NPC prietenosi",
    NPC_PLATES_TIP = "Afiseaza nameplate cu bara si la NPC-urile prietenoase (vendori, gardieni, quest givers etc.).",
    NPC_OUTLINE = "Contur la NPC prietenosi",
    NPC_OUTLINE_TIP = "Aceeasi rama ca la aliati, la bara NPC-urilor prietenoase.\n"
        .. "Pe target/focus ramane rama alba Blizzard.",
    COLOR_NPC = "Culoare",
    COLOR_NPC_TIP = "Culoarea conturului la NPC-urile prietenoase.",

    -- tooltip
    HEADER_TOOLTIP = "Tooltip",
    TOOLTIP_GUILD = "Ghilda in tooltip",
    TOOLTIP_GUILD_TIP = "Arata numele ghildei pe randul 2 din tooltip-ul jucatorilor.",
}
