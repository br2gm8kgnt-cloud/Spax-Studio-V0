import Foundation
import Combine
import AppKit

// MARK: - Session SPAx Studio

final class Session: ObservableObject {
    static let shared = Session()

    @Published var mode: String { didSet { persist() } }
    @Published var answers: [String: Answer] { didSet { persist() } }
    @Published var weirdness: Int { didSet { persist() } }
    @Published var influence: Int { didSet { persist() } }
    @Published var activeCategory: Category = .creation
    @Published var editID: String? = nil
    @Published var showExport: Bool = false
    @Published var showRefine: Bool = false
    @Published var statusMessage: String = ""

    // Amélioration du prompt (feedback après un rendu Suno)
    @Published var feedbackText: String = ""
    @Published var feedbackTags: Set<String> = []
    @Published var refineApplied: Bool = false
    @Published var refineReport: [String] = []

    // Générateur de paroles par thème (transitoire, non persisté)
    @Published var lyricsTheme: String = ""
    @Published var lyricsOutput: String = ""
    @Published var lyricsInfo: String = ""
    @Published var lyricsApplied: Bool = false
    @Published var showLyrics: Bool = false

    private let storeKey = "spaxStudio_v1"
    private var flashWorkItem: DispatchWorkItem?

    struct PersistState: Codable {
        var mode: String
        var answers: [String: Answer]
        var weirdness: Int
        var influence: Int
    }

    init() {
        var m = "B"
        var a: [String: Answer] = [:]
        var w = 12
        var i = 90
        if let d = UserDefaults.standard.data(forKey: storeKey),
           let st = try? JSONDecoder().decode(PersistState.self, from: d) {
            m = st.mode
            a = st.answers
            w = st.weirdness
            i = st.influence
        }
        if !["A", "B", "C", "D"].contains(m) { m = "B" }
        mode = m
        answers = a
        weirdness = w
        influence = i
    }

    func persist() {
        let st = PersistState(mode: mode, answers: answers, weirdness: weirdness, influence: influence)
        if let d = try? JSONEncoder().encode(st) {
            UserDefaults.standard.set(d, forKey: storeKey)
        }
    }

    func reset() {
        mode = "B"
        answers = [:]
        weirdness = 12
        influence = 90
        activeCategory = .creation
        editID = nil
        clearFeedback()
        statusMessage = ""
        flash("Session réinitialisée.")
    }

    func clearFeedback() {
        feedbackText = ""
        feedbackTags = []
        refineApplied = false
        refineReport = []
    }

    // MARK: Générateur de paroles par thème

    /// Métrique déduite du tempo choisi : BPM cible, syllabes par vers, feel.
    private var lyricMetric: (bpm: Int, syllables: Int, feel: String) {
        let t = value("tempo")
        if t.contains("slow") { return (78, 7, "laid-back slow groove") }
        if t.contains("fast") { return (122, 11, "driving fast groove") }
        if t.contains("variable") { return (100, 9, "dynamic builds with tempo swells") }
        return (100, 9, "steady moderate groove")
    }

    private func lyricImages() -> [String] {
        let theme = lyricsTheme.lowercased()
        var picked: [String] = []
        for bank in Catalog.lyricKeywordBanks
        where bank.patterns.contains(where: { theme.contains($0) }) {
            picked.append(contentsOf: bank.images)
        }
        return picked.isEmpty ? Catalog.lyricDefaultImages : picked
    }

    private func lyricNounPhrase() -> String {
        let theme = lyricsTheme.lowercased()
        return Catalog.lyricKeywordBanks
            .first(where: { $0.patterns.contains(where: { theme.contains($0) }) })?.np ?? "this moment"
    }

    private func lyricHook(np: String) -> String {
        let frames = [
            "\(np), \(np) — keep on burning through the night",
            "All I need is \(np), all I have is time",
            "Hold on to \(np), don't let it get away",
            "\(np) keeps calling me back again",
            "We were made for \(np), made for this"
        ]
        return frames.randomElement() ?? "\(np) keeps calling me back again"
    }

    /// Écrit des paroles en anglais, coordonnées avec le morceau courant :
    /// tempo → métrique des vers, structure → sections, ambiance → vocabulaire, voix → placement.
    @discardableResult
    func generateLyrics() -> Bool {
        let theme = lyricsTheme.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !theme.isEmpty else {
            flash("Donne d'abord un thème de chanson (ex : l'attente avant l'aube en ville).")
            return false
        }
        guard !isInstrumental else {
            flash("Ce morceau est en mode Instrumental — décoche « Instrumental » dans l'onglet Voix & Lyrics pour écrire des paroles.")
            return false
        }

        let m = lyricMetric
        let bank = Catalog.lyricMoodBanks.first { value("mood").lowercased().contains($0.key) }
        let verses = bank?.verses ?? Catalog.lyricDefaultVerses
        let chorus = bank?.chorus ?? Catalog.lyricDefaultChorus
        let bridge = bank?.bridge ?? Catalog.lyricDefaultBridge
        let images = lyricImages()
        let hook = lyricHook(np: lyricNounPhrase())
        let choirOnly = value("voice").contains("backing choir")

        var imgIdx = 0
        func imgLine() -> String {
            let l = images[imgIdx % images.count]
            imgIdx += 1
            return l
        }
        func verseLines(_ n: Int) -> [String] {
            var ls = [imgLine()]
            for k in 0..<3 { ls.append(verses[((n - 1) * 3 + k) % verses.count]) }
            return ls
        }

        var out: [String] = []
        var verseNo = 0

        func appendSection(_ sec: String) {
            switch sec {
            case "Intro":
                out.append(choirOnly
                    ? "[Intro — 4 bars, choir hums the hook melody, no words yet]"
                    : "[Intro — 4 bars, vocals enter on a hum, setting up the hook]")
            case "Verse":
                verseNo += 1
                out.append("[Verse \(verseNo) — 4 lines, ~\(m.syllables) syllables each, \(m.feel), matching the \(m.bpm) BPM pulse, clear diction, natural dynamics]")
                out.append(contentsOf: verseLines(verseNo))
                out.append("")
            case "Chorus":
                out.append("[Chorus — 4 lines, hook on the theme, full-band groove, widest energy of the song]")
                out.append(hook)
                out.append(contentsOf: chorus.prefix(3))
                out.append("")
            case "Bridge":
                out.append("[Bridge — 4 lines, pulled-back dynamics, breathing live feel before the last chorus]")
                out.append(contentsOf: bridge)
                out.append("")
            case "Solo":
                out.append("[Solo — instrumental, no vocals]")
                out.append("")
            case "Breakdown":
                out.append("[Breakdown — 2 lines, stripped back, half-time feel, call-and-response]")
                out.append(imgLine())
                out.append(bridge[0])
                out.append("")
            case "Outro":
                out.append("[Outro — hook repeated softly, fading with ad-libs]")
                out.append(hook)
                out.append("(repeat and fade)")
                out.append("")
            default: break
            }
        }

        var secs = multiLabels("structure")
        if secs.isEmpty {
            secs = ["Verse", "Chorus", "Verse", "Chorus", "Bridge", "Chorus", "Outro"]
        }
        secs.forEach(appendSection)
        while out.last == "" { out.removeLast() }

        lyricsOutput = out.joined(separator: "\n")
        lyricsApplied = false

        let tempoLabel = answer("tempo")?.label ?? "tempo libre"
        let moodLabel = answer("mood")?.label ?? "ambiance libre"
        let frNames = ["Intro": "Intro", "Verse": "Couplet", "Chorus": "Refrain",
                       "Bridge": "Pont", "Solo": "Solo", "Breakdown": "Breakdown", "Outro": "Outro"]
        let structText = secs.map { frNames[$0] ?? $0 }.joined(separator: " → ")
        lyricsInfo = "Métrique coordonnée : ~\(m.syllables) syllabes / vers · \(m.bpm) BPM (\(tempoLabel))"
                     + " · Structure : \(structText) · Ambiance : \(moodLabel)"
                     + (choirOnly ? " · Voix : chœur seulement" : "")
        flash("Paroles écrites sur le thème « \(theme) » — vérifie-les puis installe-les dans le bloc Lyrics.")
        return true
    }

    /// Installe les paroles générées dans la réponse « lyricsnotes » (bloc Lyrics de l'export).
    func applyLyrics() {
        guard !lyricsOutput.isEmpty else { return }
        let t = lyricsTheme.trimmingCharacters(in: .whitespacesAndNewlines)
        let themeShort = t.count > 40 ? String(t.prefix(40)) + "…" : t
        setOne("lyricsnotes", "Paroles générées — thème : \(themeShort)", lyricsOutput)
        lyricsApplied = true
        flash("Paroles installées dans le bloc Lyrics — ouvre « ✦ Générer » pour l'export complet.")
    }

    func flash(_ msg: String) {
        statusMessage = msg
        flashWorkItem?.cancel()
        let item = DispatchWorkItem { [weak self] in
            if self?.statusMessage == msg { self?.statusMessage = "" }
        }
        flashWorkItem = item
        DispatchQueue.main.asyncAfter(deadline: .now() + 3.0, execute: item)
    }

    // MARK: Accès réponses

    func answer(_ id: String) -> Answer? { answers[id] }
    func value(_ id: String) -> String { answers[id]?.value ?? "" }
    func multiLabels(_ id: String) -> [String] { answers[id]?.labels ?? [] }

    var isInstrumental: Bool {
        let v = value("voice")
        return v.isEmpty || v.contains("no vocals")
    }

    // MARK: Série de questions

    var questions: [Question] { buildQuestions() }

    func buildQuestions() -> [Question] {
        var qs: [Question] = []

        if mode == "D" {
            qs.append(Question(id: "axis", category: .creation,
                               title: "Axe d'utilisation de la boucle",
                               hint: "Question obligatoire : comment exploiter l'enregistrement externe ?",
                               options: Catalog.axes))
            qs.append(Question(id: "loopdesc", category: .creation,
                               title: "Décris la boucle / l'idée",
                               hint: "Genre, ambiance ou référence de ton enregistrement.",
                               options: [], free: true,
                               placeholder: "Ex : boucle Ableton funk 105 BPM, basse ronde, claviers mats…"))
        } else {
            qs.append(Question(id: "genre", category: .creation,
                               title: "Idée générale / genre principal",
                               hint: "Le cœur stylistique du morceau.",
                               options: Catalog.genres, free: true,
                               placeholder: "Ou décris ton idée en quelques mots"))
        }

        if mode == "C" {
            qs.append(Question(id: "fusion", category: .creation,
                               title: "Fusion de genres",
                               hint: "Genre(s) à fusionner avec le cœur stylistique.",
                               options: Catalog.fusions, free: true,
                               placeholder: "Ex : jazz-funk × afrobeat"))
        }

        qs.append(Question(id: "mood", category: .creation,
                           title: "Ambiance / mood",
                           hint: "L'atmosphère générale du morceau.",
                           options: Catalog.moods, free: true))
        qs.append(Question(id: "duration", category: .creation,
                           title: "Durée globale du morceau",
                           hint: "Cible temporelle explicite.",
                           options: Catalog.durations))
        qs.append(Question(id: "voice", category: .voix,
                           title: "Voix ou instrumental ?",
                           hint: "", options: Catalog.voices))

        let maxI: Int
        switch mode {
        case "A": maxI = 4
        case "C": maxI = 8
        default: maxI = 6
        }
        qs.append(Question(id: "instruments", category: .instruments,
                           title: "Instruments de la session",
                           hint: "Sélectionne tes instruments (max \(maxI)).",
                           options: Catalog.instruments.map { Opt(label: $0.fr, value: $0.en) },
                           multi: true, max: maxI))

        if mode != "A" {
            qs.append(Question(id: "lyricsnotes", category: .voix,
                               title: "Instructions Lyrics / arrangement (optionnel)",
                               hint: "Texte libre inséré au début du bloc Lyrics de Suno.",
                               options: [], free: true, optional: true,
                               placeholder: "Ex : thème de 4 mesures, pas de paroles écrites, onomatopées sur le refrain…"))
        }

        qs.append(Question(id: "tempo", category: .creation,
                           title: "Tempo & dynamique", hint: "",
                           options: Catalog.tempos, free: true))

        if mode != "A" {
            qs.append(Question(id: "structure", category: .structure,
                               title: "Architecture du morceau",
                               hint: "Sections chronologiques (l'ordre de sélection = l'ordre de jeu).",
                               options: Catalog.sections, multi: true))
            qs.append(Question(id: "interplay", category: .structure,
                               title: "Jeu entre instruments",
                               hint: "Questions-réponses, contrepoints, complémentarité…",
                               options: Catalog.interplay, free: true))
            qs.append(Question(id: "solo", category: .structure,
                               title: "Solos — instrument soliste & durée en mesures",
                               hint: "", options: Catalog.solos, free: true,
                               placeholder: "Ex : guitare — 24 mesures, accompagnement feutré"))
        }

        if mode == "C" {
            qs.append(Question(id: "sounddesign", category: .production,
                               title: "Sound design — textures & effets", hint: "",
                               options: Catalog.soundDesign, free: true))
            qs.append(Question(id: "transitions", category: .production,
                               title: "Transitions dynamiques", hint: "",
                               options: Catalog.transitions, free: true))
            qs.append(Question(id: "outrostyle", category: .structure,
                               title: "Breaks & final", hint: "",
                               options: Catalog.outros, free: true))
        }

        if mode != "A" {
            qs.append(Question(id: "panning", category: .production,
                               title: "Image stéréo & panoramique",
                               hint: "Répartition gauche / droite / centre.",
                               options: Catalog.panoramas, free: true))
            if mode == "C" {
                qs.append(Question(id: "reverb", category: .production,
                                   title: "Espace sonore & réverbération", hint: "",
                                   options: Catalog.reverbs, free: true))
            }
        }

        var pos: Int? = nil
        for (idx, q) in qs.enumerated() where q.id == "instruments" { pos = idx + 1 }
        if let pos = pos {
            for name in multiLabels("instruments") {
                guard let inst = Catalog.instruments.first(where: { $0.fr == name }) else { continue }
                qs.insert(Question(id: "instr:" + name, category: .instruments,
                                   title: "Timbre & influence — \(name)",
                                   hint: "Définition précise du timbre et une référence de jeu / style.",
                                   options: inst.sugg, free: true,
                                   placeholder: "Ex : Rhodes chaud façon 70s, jeu lyrique…"),
                          at: pos)
            }
        }

        return qs
    }

    func isUnlocked(_ q: Question) -> Bool {
        let qs = questions
        guard let idx = qs.firstIndex(where: { $0.id == q.id }) else { return false }
        return qs[..<idx].allSatisfy { answers[$0.id] != nil }
    }

    var firstOpen: Question? {
        questions.first { answers[$0.id] == nil }
    }

    var firstOpenID: String? { firstOpen?.id }

    var progress: (done: Int, total: Int) {
        let qs = questions
        let done = qs.filter { answers[$0.id] != nil }.count
        return (done, qs.count)
    }

    var isComplete: Bool { progress.done == progress.total }

    func setAnswer(_ q: Question, _ a: Answer) {
        answers[q.id] = a
        editID = nil
        if let next = firstOpen {
            if next.category != q.category {
                activeCategory = next.category
                flash("Série suivante : \(next.category.label)")
            }
        } else {
            flash("Questionnaire complet ✦ Génère tes 5 blocs Suno !")
        }
    }

    func generate() {
        if let missing = firstOpen {
            activeCategory = missing.category
            flash("Réponds d'abord aux questions restantes — prochaine : « \(missing.title) »")
        } else {
            showExport = true
        }
    }

    // MARK: Amélioration du prompt (itération après rendu Suno)

    /// Tags de correction sélectionnés → snippets anglais à injecter dans le Style of Music.
    private func refinementStyleTags() -> [String] {
        Catalog.refineOptions
            .filter { feedbackTags.contains($0.id) }
            .map { $0.styleTag }
            .filter { !$0.isEmpty }
    }

    var hasFeedback: Bool {
        !feedbackText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || !feedbackTags.isEmpty
    }

    /// Applique le feedback : réoriente les réponses, ajuste les réglages, puis régénère
    /// les 4 blocs concernés (Style of Music, Exclude Styles, Lyrics, Réglages).
    @discardableResult
    func applyRefinement() -> Bool {
        guard hasFeedback else {
            flash("Décris ce qui ne va pas et/ou choisis au moins une orientation.")
            return false
        }

        var report: [String] = []

        // 1 · Réorientation des réponses selon les orientations choisies
        if feedbackTags.contains("electronic") {
            setOne("panning", "Classique SPAx", Catalog.panoramas[0].value)
            report.append("Grain organique renforcé (règle 5 SPAx+) · panoramique Classique SPAx")
        }
        if feedbackTags.contains("reverb") {
            setOne("reverb", "Hall constant", "constant uniform spatial hall reverb")
            report.append("Réverbération forcée : hall constant du début à la fin (règle 3)")
        }
        if feedbackTags.contains("stereo") {
            setOne("panning", "Large symétrique", Catalog.panoramas[1].value)
            report.append("Image stéréo élargie : panoramique Large symétrique (règle 4)")
        }
        if feedbackTags.contains("dynamics") && value("transitions").isEmpty {
            setOne("transitions", "Montées progressives", "gradual dynamic builds")
            report.append("Dynamique : montées progressives ajoutées à l'arrangement")
        }
        if feedbackTags.contains("solo") {
            if value("solo").isEmpty {
                setOne("solo", "Guitare — 24 mesures, pic émotionnel", "24-bar solo at the emotional peak")
            } else {
                setOne("solo", value("solo") + " — placé au pic émotionnel", value("solo") + " placed at the emotional peak")
            }
            if !multiLabels("structure").contains("Solo") {
                var labels = multiLabels("structure")
                labels.append("Solo")
                setMulti("structure", labels)
            }
            report.append("Solo allongé / repositionné au pic émotionnel de l'arrangement")
        }
        if feedbackTags.contains("separation") {
            if value("interplay").isEmpty {
                setOne("interplay", "Séparation nette des registres", "clear register balance, distinct instrument separation")
            }
            report.append("Séparation des instruments réaffirmée (règle 2 SPAx+)")
        }
        if feedbackTags.contains("tempo") {
            activeCategory = .creation
            editID = answers["tempo"] != nil ? "tempo" : (answers["genre"] != nil ? "genre" : nil)
            report.append("Genre & Tempo rouverts à l'édition dans l'onglet Création")
        }

        // 2 · Ajustement des réglages Étrangeté / Influence du style
        let oldW = weirdness
        let oldI = influence
        if feedbackTags.contains("electronic") || feedbackTags.contains("flat") {
            weirdness = min(weirdness, 10)
            influence = max(influence, 95)
        } else {
            weirdness = min(max(weirdness, 10), 12)
            influence = max(influence, 92)
        }
        if weirdness != oldW || influence != oldI {
            report.append("Réglages recalibrés : Étrangeté \(oldW) % → \(weirdness) % · Influence \(oldI) % → \(influence) %")
        } else {
            report.append("Réglages confirmés : Étrangeté \(weirdness) % · Influence \(influence) %")
        }

        // 3 · Le texte de feedback reste local à la session (il ne pollue pas les blocs Suno)

        refineReport = report
        refineApplied = true
        persist()
        return true
    }

    // MARK: Préréglages

    private func setOne(_ id: String, _ label: String, _ value: String) {
        answers[id] = Answer(label: label, value: value)
    }

    private func setMulti(_ id: String, _ labels: [String]) {
        let qs = buildQuestions()
        var values: [String] = []
        let q = qs.first { $0.id == id }
        for l in labels {
            if let opt = q?.options.first(where: { $0.label == l }) {
                values.append(opt.value)
            } else {
                values.append(l)
            }
        }
        answers[id] = Answer(label: labels.joined(separator: ", "),
                             value: values.joined(separator: ", "),
                             labels: labels)
    }

    func presetFunkJazz() {
        mode = "B"
        answers = [:]
        setOne("genre", "Jazz-funk", "jazz-funk")
        setOne("mood", "Nocturne", "nocturnal late-night")
        setOne("duration", "3 min 30", "around 3 minutes 30")
        setOne("voice", "Instrumental", "instrumental, no vocals")
        setMulti("instruments", ["Claviers / Rhodes", "Guitare électrique", "Basse", "Batterie"])
        setOne("tempo", "Modéré — 90 à 110 BPM", "moderate tempo 90-110 BPM")
        setMulti("structure", ["Intro", "Couplet", "Refrain", "Solo", "Breakdown", "Outro"])
        setOne("interplay", "Dialogue soliste / accompagnement feutré", "soloist dialoguing over understated backing")
        setOne("solo", "Guitare — 16 mesures", "16-bar electric guitar solo")
        setOne("panning", "Classique SPAx", Catalog.panoramas[0].value)
        setOne("lyricsnotes", "— (passé)", "")
        activeCategory = .instruments
        editID = nil
        flash("Préréglage Funk-Jazz chargé — complète les timbres & influences.")
    }

    func presetCine() {
        mode = "C"
        answers = [:]
        setOne("genre", "Cinématique soul", "cinematic soul")
        setOne("mood", "Cinématique épique", "cinematic and epic")
        setOne("duration", "~5 minutes", "around 5 minutes")
        setOne("voice", "Instrumental", "instrumental, no vocals")
        setMulti("instruments", ["Cordes", "Piano acoustique", "Cuivres", "Basse", "Batterie", "Percussions"])
        setOne("tempo", "Lent — 70 à 85 BPM", "slow tempo 70-85 BPM")
        setMulti("structure", ["Intro", "Couplet", "Refrain", "Solo", "Breakdown", "Outro"])
        setOne("interplay", "Contrepoints entrelacés", "interweaving counterpoints")
        setOne("solo", "Claviers — 16 mesures", "16-bar keys solo")
        setOne("sounddesign", "Résonances de salle", "natural hall resonances")
        setOne("transitions", "Montées progressives", "gradual dynamic builds")
        setOne("outrostyle", "Final en crescendo", "crescendo ending")
        setOne("panning", "Large symétrique", Catalog.panoramas[1].value)
        setOne("reverb", "Hall constant", "constant uniform spatial hall reverb")
        setOne("lyricsnotes", "— (passé)", "")
        activeCategory = .instruments
        editID = nil
        flash("Préréglage Cinématique chargé — complète les timbres & influences.")
    }

    func presetLoop() {
        mode = "D"
        answers = [:]
        activeCategory = .creation
        editID = nil
        flash("Mode D activé — commence par choisir l'axe (Mélodie ou Timbre / Texture).")
    }

    // MARK: Livrable — 5 blocs

    func buildTitles() -> [String] {
        let g = answer("genre") ?? answer("loopdesc")
        let m = answer("mood")
        let gl = g?.label ?? "Session live"
        let ml = (m?.label ?? "Nocturne").lowercased()
        return [gl + " " + ml, "Nuit de " + gl.lowercased(), gl + " — dernier set avant l'aube"]
    }

    func buildStyle() -> String {
        var s = ""
        let genre = value("genre").isEmpty ? value("loopdesc") : value("genre")
        s += genre.isEmpty ? "organic live studio session" : genre
        if !value("fusion").isEmpty { s += " fused with " + value("fusion") }
        if !value("axis").isEmpty { s += ", " + value("axis") }
        if !value("mood").isEmpty { s += ", " + value("mood") + " atmosphere" }
        if !value("tempo").isEmpty { s += ", " + value("tempo") }
        if !value("duration").isEmpty { s += ", " + value("duration") + " track" }

        let sel = multiLabels("instruments")
        if !sel.isEmpty {
            let parts = sel.map { name -> String in
                let en = Catalog.instruments.first { $0.fr == name }?.en ?? name
                let d = answer("instr:" + name)
                let detail = (d != nil && !(d!.value.isEmpty)) ? d!.value : "organic live playing"
                return "\(en) (\(detail))"
            }
            s += ", " + parts.joined(separator: ", ")
        }

        let v = value("voice")
        if !v.isEmpty && !v.contains("no vocals") {
            s += ", " + v
        } else {
            s += ", fully instrumental performance"
        }

        var dyn: [String] = []
        if !value("interplay").isEmpty { dyn.append(value("interplay")) }
        if !value("solo").isEmpty { dyn.append(value("solo")) }
        if !value("transitions").isEmpty { dyn.append(value("transitions")) }
        if !value("outrostyle").isEmpty { dyn.append(value("outrostyle")) }
        let secs = multiLabels("structure")
        if !dyn.isEmpty { s += ", arrangement with " + dyn.joined(separator: ", ") }
        if !secs.isEmpty { s += " (" + secs.joined(separator: " → ") + ")" }

        s += ", " + Catalog.organicTags

        let refineTags = refinementStyleTags()
        if !refineTags.isEmpty {
            s += ", " + refineTags.joined(separator: ", ")
        }

        let rv = value("reverb")
        if !rv.isEmpty {
            s = s.replacingOccurrences(of: "constant uniform spatial hall reverb", with: rv)
        }

        if s.count > 1000 {
            let cut = String(s.prefix(997))
            var trimmed = cut
            while let last = trimmed.last, last == " " || last == "," || last == "\n" {
                trimmed.removeLast()
            }
            if let r = trimmed.range(of: #"[, ][^, ]*$"#, options: .regularExpression) {
                trimmed = String(trimmed[..<r.lowerBound])
            }
            s = trimmed + "..."
        }
        return s
    }

    func buildExclude() -> String {
        if isInstrumental { return Catalog.excludeBase }
        return Catalog.excludeBase.replacingOccurrences(of: "vocals, singing, voice, ", with: "")
    }

    func buildLyrics() -> String {
        var out: [String] = []
        let notes = value("lyricsnotes")
        if !notes.isEmpty {
            out.append(notes); out.append("")
            // Si les notes contiennent déjà leurs propres balises de sections
            // (ex. paroles générées par thème), on les utilise telles quelles.
            let hasTags = notes.split(separator: "\n").contains {
                $0.trimmingCharacters(in: .whitespaces).hasPrefix("[")
            }
            if hasTags { return out.joined(separator: "\n") }
        }
        let pan = value("panning").isEmpty ? Catalog.panoramas[0].value : value("panning")
        let secs = multiLabels("structure")
        let voice = value("voice").isEmpty ? "instrumental" : value("voice")

        if secs.isEmpty {
            out.append("[Intro — 8 bars, wide stereo image, \(pan), constant hall reverb]")
            out.append("[Main Theme — full dynamic groove, clear instrument separation and tape saturation]")
            out.append("[Solo / Interplay — 16 bars, virtuosic improvisation with tight backing dynamics]")
            out.append("[Breakdown — rhythmic interplay, spatial overheads and warm bass]")
            out.append("[Outro — fading out naturally with constant spatial hall reverb trail]")
            return out.joined(separator: "\n")
        }

        let soloValue = value("solo").isEmpty ? "16 bars solo" : value("solo")
        let soloLine = "[Solo — \(soloValue), tight understated backing dynamics]"
        let outroTail = value("outrostyle").isEmpty ? "fading out naturally" : value("outrostyle")

        for sec in secs {
            switch sec {
            case "Intro":     out.append("[Intro — 8 bars, wide stereo image, \(pan), constant hall reverb]")
            case "Verse":     out.append("[Verse — \(voice), clear instrument separation and natural dynamics]")
            case "Chorus":    out.append("[Chorus — full dynamic groove, tape saturation, distinct instrument separation]")
            case "Bridge":    out.append("[Bridge — dynamic shift, preserved transients, breathing live feel]")
            case "Solo":      out.append(soloLine)
            case "Breakdown": out.append("[Breakdown — rhythmic interplay, spatial overheads and warm bass]")
            case "Outro":     out.append("[Outro — \(outroTail), constant spatial hall reverb trail]")
            default: break
            }
        }
        return out.joined(separator: "\n")
    }

    func buildSettings() -> String {
        var lines: [String] = []
        lines.append("Custom Mode : ACTIVÉ")
        lines.append("Personalize / My Taste : DÉSACTIVÉ (Profil / Paramètres)")
        lines.append("Instrumental : " + (isInstrumental ? "COCHÉ" : "décoché (morceau avec voix)"))
        lines.append("Weirdness : \(weirdness) %")
        lines.append("Style Influence : \(influence) %")
        lines.append("")
        lines.append("Rappel SPAx+ : garder Weirdness entre 10 et 15 % et Style Influence entre 85 et 95 %")
        lines.append("pour un rendu 100 % organique, vivant et anti-Suno.")
        return lines.joined(separator: "\n")
    }

    // MARK: - Export vers Suno & assistants IA (Suno MCP)

    /// Les 5 blocs assemblés en un seul texte (pour tout copier d'un coup).
    func buildAllBlocks() -> String {
        var lines: [String] = []
        lines.append("1 · TITRE DU MORCEAU")
        lines.append(buildTitles().joined(separator: "\n"))
        lines.append("")
        lines.append("2 · STYLE OF MUSIC (≤ 1000 caractères)")
        lines.append(buildStyle())
        lines.append("")
        lines.append("3 · EXCLUDE STYLES (case sous le champ Style)")
        lines.append(buildExclude())
        lines.append("")
        lines.append("4 · LYRICS / INSTRUCTIONS D'ARRANGEMENT")
        lines.append(buildLyrics())
        lines.append("")
        lines.append("5 · RÉGLAGES SUNO")
        lines.append(buildSettings())
        return lines.joined(separator: "\n")
    }

    /// Message prêt à coller dans un assistant IA connecté au Suno MCP officiel
    /// (https://api.suno.com/mcp — @Suno dans Claude, ChatGPT, Gemini, Cursor…).
    func buildMCPMessage() -> String {
        var lines: [String] = []
        lines.append("@Suno Crée ce morceau avec Suno en Custom Mode, en appliquant exactement les paramètres suivants :")
        lines.append("")
        lines.append("— Titre (choisis-en un, ou propose mieux) :")
        lines.append(buildTitles()[0])
        lines.append("")
        lines.append("— Style of Music (champ Style, respecte la limite de caractères) :")
        lines.append(buildStyle())
        lines.append("")
        lines.append("— Styles à exclure (Exclude Styles / negative tags) :")
        lines.append(buildExclude())
        lines.append("")
        lines.append("— Lyrics / instructions d'arrangement (champ Lyrics) :")
        lines.append(buildLyrics())
        lines.append("")
        lines.append("— Réglages obligatoires : Custom Mode activé · Personalize / My Taste désactivé · "
                     + (isInstrumental ? "Instrumental coché" : "Instrumental décoché")
                     + " · Weirdness \(weirdness) % · Style Influence \(influence) %")
        lines.append("")
        lines.append("Génère la chanson avec ces paramètres exacts, puis donne-moi le lien.")
        return lines.joined(separator: "\n")
    }

    /// Ouvre une URL dans le navigateur par défaut.
    @discardableResult
    func openURL(_ urlString: String) -> Bool {
        guard let url = URL(string: urlString) else { return false }
        return NSWorkspace.shared.open(url)
    }

    /// Copie les 5 blocs puis ouvre Suno (création).
    func sendToSunoWeb() {
        copyToPasteboard(buildAllBlocks())
        let ok = openURL("https://suno.com/create")
        flash(ok ? "5 blocs copiés — colle-les dans Suno (Custom Mode)."
                 : "5 blocs copiés — ouvre suno.com/create manuellement.")
    }

    /// Copie le message @Suno (Suno MCP) puis ouvre l'assistant IA choisi.
    func sendToAssistant(_ assistant: String) {
        copyToPasteboard(buildMCPMessage())
        let url: String
        switch assistant {
        case "claude":  url = "https://claude.ai/new"
        case "chatgpt": url = "https://chatgpt.com/"
        case "gemini":  url = "https://gemini.google.com/app"
        default:        url = "https://claude.ai/new"
        }
        let ok = openURL(url)
        flash(ok ? "Message @Suno copié — colle-le dans \(assistant) (connecté au Suno MCP)."
                 : "Message @Suno copié — colle-le dans ton assistant IA connecté au Suno MCP.")
    }
}
