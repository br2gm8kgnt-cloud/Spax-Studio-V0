import Foundation

// MARK: - Types de base

struct Opt: Identifiable, Hashable {
    let label: String
    let value: String
    var id: String { label }
}

struct InstrumentDef {
    let fr: String
    let en: String
    let sugg: [Opt]
}

enum Category: String, CaseIterable, Identifiable {
    case creation
    case instruments
    case structure
    case production
    case voix
    case exportTab = "export"

    var id: String { rawValue }

    var label: String {
        switch self {
        case .creation:    return "🎛 Création"
        case .instruments: return "🎸 Instruments"
        case .structure:   return "🥁 Structure & Solos"
        case .production:  return "🎚 Production"
        case .voix:        return "🎤 Voix & Lyrics"
        case .exportTab:   return "📤 Export Suno"
        }
    }
}

struct Question: Identifiable {
    let id: String
    let category: Category
    let title: String
    let hint: String
    let options: [Opt]
    var free: Bool = false
    var optional: Bool = false
    var multi: Bool = false
    var max: Int? = nil
    var placeholder: String = ""
}

struct Answer: Codable {
    var label: String = ""
    var value: String = ""
    var labels: [String]? = nil

    var display: String { labels?.joined(separator: " → ") ?? label }
}

struct RefineOption: Identifiable, Hashable {
    let id: String
    let label: String
    let desc: String
    let styleTag: String
}

struct ModeInfo: Identifiable {
    let id: String
    let name: String
    let desc: String
}

// MARK: - Catalogue de données (Fichier Maître SPAx+ / Suno v6)

enum Catalog {
    static let organicTags = "tape saturation, natural dynamic range, preserved transients, no digital compression pumping, distinct instrument separation, clear register balance, constant uniform spatial hall reverb, centered bass, centered solid kick drum, guitars panned left, keys panned right, wide stereo overheads, warm analog studio production, human live feel"

    static let excludeBase = "vocals, singing, voice, generic Suno sound, robotic MIDI playing, excessive quantization, generic repetitive loops, changing reverb levels, electronic compression pumping, modern EDM, EDM drops, techno, heavy metal, synth bass, electronic drums, autotune, narrow stereo field, mono mix, collapsed stereo image, centered muddy mix"

    static let modes: [ModeInfo] = [
        ModeInfo(id: "A", name: "⚡ Flash / Rapide", desc: "5 à 8 questions — ~1 minute"),
        ModeInfo(id: "B", name: "🎛 Intermédiaire", desc: "12 à 19 questions — recommandé"),
        ModeInfo(id: "C", name: "🔬 Avancé / Sur-mesure", desc: "max 25 questions ciblées"),
        ModeInfo(id: "D", name: "🎧 Audio / Source externe", desc: "boucle Ableton / DAW")
    ]

    static let genres: [Opt] = [
        Opt(label: "Jazz-funk", value: "jazz-funk"),
        Opt(label: "Soul 70s", value: "70s soul"),
        Opt(label: "Blues organique", value: "organic blues"),
        Opt(label: "Jazz fusion", value: "jazz fusion"),
        Opt(label: "Funk groove", value: "funk"),
        Opt(label: "Bossa nova", value: "bossa nova"),
        Opt(label: "Cinématique soul", value: "cinematic soul"),
        Opt(label: "Rock organique 70s", value: "organic 70s rock"),
        Opt(label: "Afrobeat organique", value: "organic afrobeat"),
        Opt(label: "Lo-fi live session", value: "live lo-fi session"),
        Opt(label: "Gospel organique", value: "organic gospel"),
        Opt(label: "Latin jazz", value: "latin jazz")
    ]

    static let fusions: [Opt] = [
        Opt(label: "Afrobeat", value: "afrobeat"),
        Opt(label: "Nu-jazz", value: "nu-jazz"),
        Opt(label: "Hip-hop live (sans autotune)", value: "live hip-hop"),
        Opt(label: "Folk", value: "folk"),
        Opt(label: "Funk 80s", value: "80s funk"),
        Opt(label: "Trip-hop organique", value: "organic trip-hop")
    ]

    static let moods: [Opt] = [
        Opt(label: "Chaleureux & feutré", value: "warm and intimate"),
        Opt(label: "Nocturne", value: "nocturnal late-night"),
        Opt(label: "Énergique", value: "energetic and driving"),
        Opt(label: "Mélancolique", value: "melancholic"),
        Opt(label: "Groove festif", value: "festive groovy"),
        Opt(label: "Cinématique épique", value: "cinematic and epic"),
        Opt(label: "Méditatif", value: "meditative"),
        Opt(label: "Sensuel", value: "sensual and smooth")
    ]

    static let tempos: [Opt] = [
        Opt(label: "Lent — 70 à 85 BPM", value: "slow tempo 70-85 BPM"),
        Opt(label: "Modéré — 90 à 110 BPM", value: "moderate tempo 90-110 BPM"),
        Opt(label: "Rapide — 115 à 130 BPM", value: "fast tempo 115-130 BPM"),
        Opt(label: "Variable avec montées dynamiques", value: "variable tempo with dynamic builds")
    ]

    static let durations: [Opt] = [
        Opt(label: "~2 minutes", value: "around 2 minutes"),
        Opt(label: "~3 minutes", value: "around 3 minutes"),
        Opt(label: "3 min 30", value: "around 3 minutes 30"),
        Opt(label: "~5 minutes", value: "around 5 minutes")
    ]

    static let voices: [Opt] = [
        Opt(label: "Instrumental", value: "instrumental, no vocals"),
        Opt(label: "Voix lead féminine", value: "female lead vocals"),
        Opt(label: "Voix lead masculine", value: "male lead vocals"),
        Opt(label: "Chœur seulement (pas de lead)", value: "backing choir only, no lead vocals")
    ]

    static let axes: [Opt] = [
        Opt(label: "Axe Mélodie — le thème de l'enregistrement devient la mélodie principale",
            value: "use the recorded theme as the main melody of the track"),
        Opt(label: "Axe Timbre / Texture — le grain de l'enregistrement devient la matière de l'accompagnement",
            value: "use the timbre, grain and texture of the recording as the seed for the accompaniment and arrangement")
    ]

    static let sections: [Opt] = [
        Opt(label: "Intro", value: "Intro"),
        Opt(label: "Couplet", value: "Verse"),
        Opt(label: "Refrain", value: "Chorus"),
        Opt(label: "Pont", value: "Bridge"),
        Opt(label: "Solo", value: "Solo"),
        Opt(label: "Breakdown", value: "Breakdown"),
        Opt(label: "Outro", value: "Outro")
    ]

    static let interplay: [Opt] = [
        Opt(label: "Questions-réponses entre instruments", value: "call and response between instruments"),
        Opt(label: "Contrepoints entrelacés", value: "interweaving counterpoints"),
        Opt(label: "Complémentarité rythmique serrée", value: "tight rhythmic complementarity"),
        Opt(label: "Dialogue soliste / accompagnement feutré", value: "soloist dialoguing over understated backing")
    ]

    static let solos: [Opt] = [
        Opt(label: "Guitare — 16 mesures", value: "16-bar electric guitar solo"),
        Opt(label: "Guitare — 32 mesures", value: "32-bar electric guitar solo"),
        Opt(label: "Claviers — 16 mesures", value: "16-bar keys solo"),
        Opt(label: "Basse — 8 mesures", value: "8-bar bass solo"),
        Opt(label: "Saxophone — 16 mesures", value: "16-bar saxophone solo"),
        Opt(label: "Cuivres — 16 mesures", value: "16-bar horn solo")
    ]

    static let panoramas: [Opt] = [
        Opt(label: "Classique SPAx",
            value: "centered bass, centered solid kick drum, guitars panned left, keys panned right, wide stereo overheads, centered lead vocals"),
        Opt(label: "Large symétrique",
            value: "centered bass and kick, wide symmetrical stereo placement, wide stereo overheads"),
        Opt(label: "Intimiste centré",
            value: "close warm mics, subtle stereo width, centered core instruments")
    ]

    static let soundDesign: [Opt] = [
        Opt(label: "Crackle de vinyle", value: "subtle vinyl crackle texture"),
        Opt(label: "Nappes analogiques", value: "warm analog synth pads"),
        Opt(label: "Ambiance de studio", value: "subtle studio room ambience"),
        Opt(label: "Résonances de salle", value: "natural hall resonances")
    ]

    static let transitions: [Opt] = [
        Opt(label: "Montées progressives", value: "gradual dynamic builds"),
        Opt(label: "Cassures sèches", value: "abrupt dry breaks"),
        Opt(label: "Fondus enchaînés", value: "seamless segues between sections")
    ]

    static let outros: [Opt] = [
        Opt(label: "Résolution naturelle (sans coupure brusque)", value: "natural resolution, no abrupt cut"),
        Opt(label: "Fade out", value: "natural fade out"),
        Opt(label: "Final en crescendo", value: "crescendo ending")
    ]

    static let reverbs: [Opt] = [
        Opt(label: "Hall constant", value: "constant uniform spatial hall reverb"),
        Opt(label: "Room intimiste", value: "small intimate dry room ambience"),
        Opt(label: "Scène live large", value: "wide live stage ambience")
    ]

    static let instruments: [InstrumentDef] = [
        InstrumentDef(fr: "Claviers / Rhodes", en: "keys", sugg: [
            Opt(label: "Rhodes chaud façon 70s", value: "warm 70s Fender Rhodes"),
            Opt(label: "Wurlitzer brillant", value: "bright Wurlitzer electric piano")
        ]),
        InstrumentDef(fr: "Orgue", en: "organ", sugg: [
            Opt(label: "Hammond B3 avec growl", value: "Hammond B3 organ with drawbar growl")
        ]),
        InstrumentDef(fr: "Piano acoustique", en: "acoustic piano", sugg: [
            Opt(label: "Voicings jazz feutrés", value: "felted jazz piano voicings"),
            Opt(label: "Piano percussif 70s", value: "percussive 70s acoustic piano")
        ]),
        InstrumentDef(fr: "Guitare électrique", en: "electric guitar", sugg: [
            Opt(label: "Lyrique style Santana", value: "lyrical electric guitar in the style of Santana"),
            Opt(label: "Jazz smooth style George Benson", value: "smooth jazz guitar in the style of George Benson"),
            Opt(label: "Funk méchouillé", value: "muted funky rhythm guitar"),
            Opt(label: "Crunch vintage à lampes", value: "crunchy vintage tube-amp electric guitar")
        ]),
        InstrumentDef(fr: "Guitare acoustique", en: "acoustic guitar", sugg: [
            Opt(label: "Fingerstyle chaleureux", value: "warm fingerstyle acoustic guitar"),
            Opt(label: "Bossa cordes nylon", value: "nylon-string bossa nova guitar")
        ]),
        InstrumentDef(fr: "Basse", en: "bass", sugg: [
            Opt(label: "Électrique passive groovy", value: "groovy passive electric bass"),
            Opt(label: "Contrebasse", value: "upright acoustic double bass"),
            Opt(label: "Doigté rond et profond", value: "deep round fingered electric bass")
        ]),
        InstrumentDef(fr: "Batterie", en: "drums", sugg: [
            Opt(label: "Jazz aux balais", value: "organic jazz drum kit with brushed snare"),
            Opt(label: "Funk pocket", value: "tight pocket funk drums"),
            Opt(label: "Kit live organique", value: "natural live drum kit with room feel")
        ]),
        InstrumentDef(fr: "Percussions", en: "percussion", sugg: [
            Opt(label: "Congas & shakers", value: "percussive congas and shakers"),
            Opt(label: "Textures de main subtiles", value: "subtle hand percussion texture")
        ]),
        InstrumentDef(fr: "Cuivres", en: "horns", sugg: [
            Opt(label: "Section chaleureuse", value: "warm horn section"),
            Opt(label: "Trompette bouchée (sourdine)", value: "muted jazz trumpet")
        ]),
        InstrumentDef(fr: "Saxophone", en: "saxophone", sugg: [
            Opt(label: "Ténor soul", value: "soulful tenor saxophone"),
            Opt(label: "Alto aérien", value: "breathy alto saxophone")
        ]),
        InstrumentDef(fr: "Cordes", en: "strings", sugg: [
            Opt(label: "Nappes de cordes chaudes", value: "warm string ensemble"),
            Opt(label: "Violoncelle solo", value: "solo cello")
        ]),
        InstrumentDef(fr: "Flûte", en: "flute", sugg: [
            Opt(label: "Flûte jazz aérienne", value: "airy jazz flute")
        ])
    ]

    // MARK: Amélioration du prompt — orientations de correction

    static let refineOptions: [RefineOption] = [
        RefineOption(id: "electronic",
                     label: "Trop électronique / MIDI",
                     desc: "Le rendu sonne synthétique : on renforce le grain organique anti-Suno.",
                     styleTag: "raw organic acoustic playing, human micro-timing, no quantization, analog tape warmth, wooden vintage tone"),
        RefineOption(id: "reverb",
                     label: "Réverbération instable",
                     desc: "L'espace sonore change en cours de morceau : on force un hall constant.",
                     styleTag: "constant uniform spatial hall reverb from first to last second"),
        RefineOption(id: "stereo",
                     label: "Image stéréo trop étroite",
                     desc: "Tout est au centre : on élargit la scène stéréo (règle 4 SPAx+).",
                     styleTag: "wide stereo image, guitars panned left, keys panned right, wide stereo overheads, centered bass and kick"),
        RefineOption(id: "dynamics",
                     label: "Manque de dynamique / énergie",
                     desc: "Le morceau est linéaire : on impose des contrastes et des respirations.",
                     styleTag: "strong dynamic contrasts, natural crescendos, preserved transients, breathing live band energy"),
        RefineOption(id: "solo",
                     label: "Solo trop court / mal placé",
                     desc: "Le solo arrive trop tard ou n'existe pas : on le met à la bonne place avec la bonne durée.",
                     styleTag: "extended virtuosic solo section placed at the emotional peak of the arrangement, soloist clearly featured"),
        RefineOption(id: "separation",
                     label: "Instruments pas assez distincts",
                     desc: "Ça manque de clarté : on réaffirme la séparation des registres (règle 2 SPAx+).",
                     styleTag: "clear instrument separation, distinct frequency pockets for each instrument, no frequency masking"),
        RefineOption(id: "flat",
                     label: "Rendu trop plat / sur-comprimé",
                     desc: "Son écrasé type master radio : on interdit le pompage et la compression excessive.",
                     styleTag: "no brickwall limiting, natural dynamic range, breathing headroom, zero over-compression"),
        RefineOption(id: "tempo",
                     label: "Tempo ou genre à réajuster",
                     desc: "L'orientation musicale n'est pas la bonne : tu pourras modifier Genre et Tempo après application.",
                     styleTag: ""),
        RefineOption(id: "vocals",
                     label: "Voix mal placée / trop présente",
                     desc: "La voix écrase les instruments : on la recadre dans le mix.",
                     styleTag: "lead vocals sitting naturally in the mix, backing instruments clearly audible, balanced vocal level")
    ]

    static let productionRules: [(title: String, desc: String, code: String)] = [
        ("1. Dynamique & Compression",
         "attaques naturelles préservées, jeu respirant façon prise live, zéro pompage numérique.",
         "tape saturation, natural dynamic range, preserved transients, no digital compression pumping"),
        ("2. Équilibre des Niveaux",
         "dosage naturel entre les pistes, séparation nette des registres, espace dédié aux solistes.",
         "distinct instrument separation, clear register balance"),
        ("3. Stabilité de l'Espace & Réverbération",
         "réverbération ambiante uniforme et strictement constante du début à la fin.",
         "constant uniform spatial hall reverb"),
        ("4. Image Stéréo & Panoramique",
         "basse, contrebasse, kick et voix lead au centre ; guitares, claviers, cuivres et percussions en largeur stéréo.",
         "centered bass, centered solid kick drum, guitars panned left, keys panned right, wide stereo overheads"),
        ("5. Grain Organique Anti-Suno",
         "son boisé, analogique, vintage chaleureux, zéro sonorité MIDI synthétique.",
         "warm analog studio production, human live feel")
    ]
}
