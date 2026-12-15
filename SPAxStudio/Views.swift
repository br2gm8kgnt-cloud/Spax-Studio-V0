import SwiftUI
import AppKit

// MARK: - Helpers

extension Color {
    static let gold = Color(red: 0.83, green: 0.69, blue: 0.22)
    static let goldLight = Color(red: 0.94, green: 0.82, blue: 0.38)

    init(hex: UInt32) {
        self.init(red: Double((hex >> 16) & 0xFF) / 255.0,
                  green: Double((hex >> 8) & 0xFF) / 255.0,
                  blue: Double(hex & 0xFF) / 255.0)
    }
}

func copyToPasteboard(_ text: String) {
    let pb = NSPasteboard.general
    pb.clearContents()
    pb.setString(text, forType: .string)
}

// MARK: - Fenêtre principale

struct ContentView: View {
    @ObservedObject var session = Session.shared

    var body: some View {
        VStack(spacing: 0) {
            HeaderView(session: session)
            Divider()
            HStack(alignment: .top, spacing: 14) {
                SidebarView(session: session)
                    .frame(width: 250)
                CenterView(session: session)
                    .frame(maxWidth: .infinity, alignment: .topLeading)
                RightPanelView(session: session)
                    .frame(width: 290)
            }
            .padding(14)
            Divider()
            FooterView(session: session)
        }
        .frame(minWidth: 1150, minHeight: 740)
        .sheet(isPresented: $session.showExport) {
            ExportSheet(session: session)
        }
        .sheet(isPresented: $session.showRefine) {
            RefineSheet(session: session)
        }
        .sheet(isPresented: $session.showLyrics) {
            LyricsSheet(session: session)
        }
    }
}

// MARK: - Bannière

struct HeaderView: View {
    @ObservedObject var session: Session

    var body: some View {
        HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 2) {
                Text("🎶 SPAx STUDIO")
                    .font(.title2.bold())
                    .foregroundStyle(Color.goldLight)
                Text("Daniel LOUISE-ADELE Software")
                    .font(.caption.bold())
                    .foregroundStyle(Color.goldLight.opacity(0.85))
                Text("Générateur de prompts Suno v6 · rendu 100 % organique, vivant et anti-Suno · Custom Mode")
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.6))
            }
            Spacer()
            Button("⚡ Funk-Jazz") { session.presetFunkJazz() }
            Button("🎬 Cinématique") { session.presetCine() }
            Button("🎧 Mode D · Boucle Ableton") { session.presetLoop() }
            Button("♻ Réinitialiser") { session.reset() }
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 12)
        .background(LinearGradient(colors: [Color(hex: 0x141024), Color(hex: 0x241a3f)],
                                   startPoint: .leading, endPoint: .trailing))
    }
}

// MARK: - Colonne gauche

struct SidebarView: View {
    @ObservedObject var session: Session

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Mode de création")
                .font(.headline)
                .foregroundStyle(Color.gold)

            ForEach(Catalog.modes) { m in
                Button {
                    session.mode = m.id
                    session.editID = nil
                } label: {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(m.name).font(.callout)
                        Text(m.desc).font(.caption2).foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(8)
                    .background(RoundedRectangle(cornerRadius: 10)
                        .fill(session.mode == m.id ? Color.gold.opacity(0.12) : Color(nsColor: .controlBackgroundColor)))
                    .overlay(RoundedRectangle(cornerRadius: 10)
                        .stroke(session.mode == m.id ? Color.gold : Color(nsColor: .separatorColor), lineWidth: 1))
                }
                .buttonStyle(.plain)
            }

            GaugeView(done: session.progress.done, total: session.progress.total)
                .frame(maxWidth: .infinity)

            VStack(spacing: 3) {
                Text("\(session.progress.done) / \(session.progress.total) questions")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text("Restantes : \(session.progress.total - session.progress.done)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity)

            MiniSummaryView(session: session)
            Spacer()
        }
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 14).fill(Color(nsColor: .controlBackgroundColor)))
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color(nsColor: .separatorColor), lineWidth: 1))
    }
}

struct MiniSummaryView: View {
    @ObservedObject var session: Session

    var body: some View {
        Group {
            if let g = session.answer("genre") ?? session.answer("loopdesc") {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Mode \(session.mode)").font(.caption).bold()
                    Text(g.label).font(.caption).foregroundStyle(.secondary)
                    if let mood = session.answer("mood") {
                        Text(mood.label).font(.caption).foregroundStyle(.secondary)
                    }
                    if let d = session.answer("duration") {
                        Text(d.label).font(.caption).foregroundStyle(.secondary)
                    }
                }
            } else {
                Text("Mode \(session.mode)").font(.caption).foregroundStyle(.secondary)
            }
        }
    }
}

struct GaugeView: View {
    let done: Int
    let total: Int

    var body: some View {
        let fraction: CGFloat = total == 0 ? 0 : CGFloat(done) / CGFloat(total)
        let pct = total == 0 ? 0 : Int(round(fraction * 100))
        return ZStack {
            Circle()
                .stroke(Color(nsColor: .separatorColor), lineWidth: 9)
            Circle()
                .trim(from: 0, to: fraction)
                .stroke(Color.gold, style: StrokeStyle(lineWidth: 9, lineCap: .round))
                .rotationEffect(.degrees(-90))
            Text("\(pct)%")
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(Color.gold)
        }
        .frame(width: 110, height: 110)
        .padding(.top, 8)
    }
}

// MARK: - Colonne centrale

struct CenterView: View {
    @ObservedObject var session: Session

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                tabs
                if session.activeCategory == .production {
                    ProductionRulesView()
                }
                if session.activeCategory == .exportTab {
                    ExportInfoView(session: session)
                } else {
                    questionList
                }
            }
            .frame(maxWidth: .infinity, alignment: .topLeading)
        }
        .background(RoundedRectangle(cornerRadius: 14).fill(Color(nsColor: .controlBackgroundColor)))
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color(nsColor: .separatorColor), lineWidth: 1))
    }

    private var tabs: some View {
        FlowStack(items: Category.allCases) { cat in
            Button {
                session.activeCategory = cat
                session.editID = nil
            } label: {
                Text(cat.label)
                    .font(.caption)
                    .padding(.vertical, 6)
                    .padding(.horizontal, 12)
                    .background(Capsule().fill(session.activeCategory == cat ? Color.gold.opacity(0.14) : Color(nsColor: .controlBackgroundColor)))
                    .overlay(Capsule().stroke(session.activeCategory == cat ? Color.gold : Color(nsColor: .separatorColor), lineWidth: 1))
                    .foregroundStyle(session.activeCategory == cat ? Color.gold : Color.secondary)
            }
            .buttonStyle(.plain)
        }
    }

    private var questionList: some View {
        let qs = session.questions
        let catQs = qs.filter { $0.category == session.activeCategory }
        return Group {
            if catQs.isEmpty {
                Text("Aucune question dans cet onglet pour le mode \(session.mode).")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } else {
                ForEach(Array(catQs.enumerated()), id: \.element.id) { pair in
                    let q = pair.element
                    QuestionCardView(session: session, question: q, number: pair.offset + 1)
                }
            }
        }
    }
}

/// Empilement horizontal avec retour à la ligne (remplace SwiftUI Flow natif absent en macOS 13).
struct FlowStack<Item: Hashable, Content: View>: View {
    let items: [Item]
    let content: (Item) -> Content

    init(items: [Item], @ViewBuilder content: @escaping (Item) -> Content) {
        self.items = items
        self.content = content
    }

    var body: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 120), spacing: 6)], alignment: .leading, spacing: 6) {
            ForEach(items, id: \.self) { item in
                content(item)
            }
        }
    }
}

// MARK: - Règles production (onglet Production)

struct ProductionRulesView: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Volet « Production & Mixage Organique Anti-Suno » — 5 règles invariables, toujours appliquées")
                .font(.callout.bold())
                .foregroundStyle(Color.gold)
            ForEach(Array(Catalog.productionRules.enumerated()), id: \.offset) { _, rule in
                HStack(alignment: .top, spacing: 9) {
                    Text("✔").foregroundStyle(.green).bold()
                    VStack(alignment: .leading, spacing: 2) {
                        Text(rule.title).font(.callout.bold())
                        Text(rule.desc).font(.caption).foregroundStyle(.secondary)
                        Text(rule.code)
                            .font(.system(.caption2, design: .monospaced))
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(9)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(RoundedRectangle(cornerRadius: 10).fill(Color(nsColor: .windowBackgroundColor)))
            }
        }
        .padding(.bottom, 4)
    }
}

struct ExportInfoView: View {
    @ObservedObject var session: Session

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Le livrable final est composé de 5 blocs indépendants, prêts à copier-coller dans Suno :")
                .font(.callout)
            Text("1 · Titre du morceau   ·   2 · Style of Music (≤ 1 000 caractères)   ·   3 · Exclude Styles   ·   4 · Lyrics / Instructions d'arrangement   ·   5 · Réglages Suno.")
                .font(.caption)
                .foregroundStyle(.secondary)
            Button {
                session.generate()
            } label: {
                Text("✦ Générer avec Suno").bold()
            }
            .buttonStyle(.borderedProminent)
            .tint(Color.gold)
        }
    }
}

// MARK: - Carte question

struct QuestionCardView: View {
    @ObservedObject var session: Session
    let question: Question
    let number: Int

    @State private var freeText = ""
    @State private var selected: [String] = []

    private var answered: Bool { session.answer(question.id) != nil }
    private var unlocked: Bool { session.isUnlocked(question) }
    private var isOpen: Bool {
        unlocked && (answered ? session.editID == question.id : session.firstOpenID == question.id)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            header
            if !unlocked {
                lockedBody
            } else if answered && !isOpen {
                chosenBody
            } else if isOpen {
                editorBody
            }
        }
        .background(RoundedRectangle(cornerRadius: 12).fill(Color(nsColor: .windowBackgroundColor)))
        .overlay(RoundedRectangle(cornerRadius: 12)
            .stroke(isOpen ? Color.gold : (answered ? Color.green.opacity(0.5) : Color(nsColor: .separatorColor)), lineWidth: 1))
        .opacity(unlocked ? 1 : 0.45)
        .onAppear { selected = session.multiLabels(question.id) }
        .onChange(of: session.editID) { _ in selected = session.multiLabels(question.id) }
    }

    private var header: some View {
        HStack(spacing: 10) {
            ZStack {
                Circle()
                    .fill(answered ? Color.green.opacity(0.15) : Color(nsColor: .controlBackgroundColor))
                    .overlay(Circle().stroke(answered ? Color.green : Color(nsColor: .separatorColor), lineWidth: 1))
                Text(answered ? "✓" : "\(number)")
                    .font(.caption2)
            }
            .frame(width: 26, height: 26)

            VStack(alignment: .leading, spacing: 1) {
                Text(question.title).font(.callout.bold())
                if !question.hint.isEmpty {
                    Text(question.hint).font(.caption).foregroundStyle(.secondary)
                }
            }
            Spacer()
            Text(stateText).font(.caption2).foregroundStyle(.secondary)
        }
        .padding(11)
        .contentShape(Rectangle())
        .onTapGesture {
            if answered {
                session.editID = session.editID == question.id ? nil : question.id
            }
        }
    }

    private var stateText: String {
        if answered { return "— cliquer pour modifier —" }
        return unlocked ? "à répondre" : "🔒 verrouillée"
    }

    private var lockedBody: some View {
        Text("Réponds d'abord aux questions précédentes de la série.")
            .font(.caption)
            .foregroundStyle(.secondary)
            .padding(.horizontal, 13)
            .padding(.bottom, 11)
    }

    private var chosenBody: some View {
        Text("▸ " + (session.answer(question.id)?.display ?? ""))
            .font(.callout)
            .foregroundStyle(.green)
            .padding(.horizontal, 13)
            .padding(.bottom, 11)
    }

    private var editorBody: some View {
        VStack(alignment: .leading, spacing: 10) {
            if question.multi {
                multiEditor
            } else {
                choiceEditor
            }
        }
        .padding(.top, 4)
        .padding(.horizontal, 13)
        .padding(.bottom, 13)
    }

    private var multiEditor: some View {
        VStack(alignment: .leading, spacing: 10) {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 140), spacing: 7)], alignment: .leading, spacing: 7) {
                ForEach(question.options) { o in
                    Button { toggle(o.label) } label: {
                        Text(o.label)
                            .lineLimit(2)
                            .multilineTextAlignment(.leading)
                            .padding(.vertical, 6)
                            .padding(.horizontal, 12)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(RoundedRectangle(cornerRadius: 999)
                                .fill(selected.contains(o.label) ? Color.gold.opacity(0.12) : Color(nsColor: .controlBackgroundColor)))
                            .overlay(RoundedRectangle(cornerRadius: 999)
                                .stroke(selected.contains(o.label) ? Color.gold : Color(nsColor: .separatorColor), lineWidth: 1))
                            .foregroundStyle(selected.contains(o.label) ? Color.gold : Color.primary)
                    }
                    .buttonStyle(.plain)
                }
            }
            HStack {
                Button {
                    validateMulti()
                } label: {
                    Text("Valider (\(selected.count))").bold()
                }
                .buttonStyle(.borderedProminent)
                .tint(Color.gold)
            }
        }
    }

    private var choiceEditor: some View {
        VStack(alignment: .leading, spacing: 10) {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 150), spacing: 7)], alignment: .leading, spacing: 7) {
                ForEach(question.options) { o in
                    Button {
                        session.setAnswer(question, Answer(label: o.label, value: o.value))
                    } label: {
                        Text(o.label)
                            .lineLimit(3)
                            .multilineTextAlignment(.leading)
                            .padding(.vertical, 6)
                            .padding(.horizontal, 12)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(RoundedRectangle(cornerRadius: 999).fill(Color(nsColor: .controlBackgroundColor)))
                            .overlay(RoundedRectangle(cornerRadius: 999).stroke(Color(nsColor: .separatorColor), lineWidth: 1))
                    }
                    .buttonStyle(.plain)
                }
            }
            if question.free {
                HStack {
                    TextField(question.placeholder.isEmpty ? "Texte libre…" : question.placeholder, text: $freeText)
                        .textFieldStyle(.roundedBorder)
                        .onSubmit { validateFree() }
                    Button("Valider") { validateFree() }
                    if question.optional {
                        Button("Passer") {
                            session.setAnswer(question, Answer(label: "— (passé)", value: ""))
                        }
                    }
                }
            }
        }
    }

    private func toggle(_ label: String) {
        if let idx = selected.firstIndex(of: label) {
            selected.remove(at: idx)
        } else {
            if let max = question.max, selected.count >= max {
                session.flash("Maximum \(max) éléments.")
                return
            }
            selected.append(label)
        }
    }

    private func validateMulti() {
        if selected.isEmpty {
            session.flash("Sélectionne au moins un élément.")
            return
        }
        let labels = selected
        let values = labels.map { l -> String in
            question.options.first { $0.label == l }?.value ?? l
        }
        session.setAnswer(question, Answer(label: labels.joined(separator: ", "),
                                           value: values.joined(separator: ", "),
                                           labels: labels))
    }

    private func validateFree() {
        let t = freeText.trimmingCharacters(in: .whitespacesAndNewlines)
        if t.isEmpty {
            session.flash("Saisis un texte ou choisis une option.")
            return
        }
        session.setAnswer(question, Answer(label: t, value: t))
    }
}

// MARK: - Colonne droite

struct RightPanelView: View {
    @ObservedObject var session: Session

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Vos choix (en cours)")
                .font(.headline)
                .foregroundStyle(Color.gold)

            let answeredQs = session.questions.filter { session.answer($0.id) != nil }
            if answeredQs.isEmpty {
                Text("Aucun choix pour l'instant.")
                    .font(.caption)
                    .italic()
                    .foregroundStyle(.secondary)
            } else {
                ScrollView {
                    VStack(alignment: .leading, spacing: 6) {
                        ForEach(answeredQs) { q in
                            VStack(alignment: .leading, spacing: 2) {
                                Text(q.title).font(.caption2.bold()).foregroundStyle(.secondary)
                                Text(session.answer(q.id)?.display ?? "").font(.caption)
                            }
                            .padding(7)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(RoundedRectangle(cornerRadius: 8).fill(Color(nsColor: .windowBackgroundColor)))
                        }
                    }
                }
            }

            Divider()

            SliderRowView(label: "Weirdness (Étrangeté)",
                          value: Binding(get: { Double(session.weirdness) },
                                         set: { session.weirdness = Int($0) }),
                          hint: "Recommandé SPAx+ : 10 % à 15 %")
            SliderRowView(label: "Style Influence",
                          value: Binding(get: { Double(session.influence) },
                                         set: { session.influence = Int($0) }),
                          hint: "Recommandé SPAx+ : 85 % à 95 %")
            Spacer()
        }
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 14).fill(Color(nsColor: .controlBackgroundColor)))
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color(nsColor: .separatorColor), lineWidth: 1))
    }
}

struct SliderRowView: View {
    let label: String
    @Binding var value: Double
    let hint: String

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(label).font(.caption)
                Spacer()
                Text("\(Int(value)) %").font(.caption.bold()).foregroundStyle(Color.gold)
            }
            Slider(value: $value, in: 0...100)
            Text(hint).font(.caption2).foregroundStyle(.secondary)
        }
    }
}

// MARK: - Pied de page

struct FooterView: View {
    @ObservedObject var session: Session

    private var statusText: String {
        if !session.statusMessage.isEmpty { return session.statusMessage }
        return session.isComplete ? "✦ Série complète — livrable prêt."
                                  : "Série progressive : \(session.progress.total - session.progress.done) question(s) restante(s)."
    }

    var body: some View {
        HStack {
            Text(statusText).font(.caption).foregroundStyle(.secondary)
            Spacer()
            Button("💾 Sauvegarder") {
                session.persist()
                session.flash("Sauvegardé dans les préférences de l'app (UserDefaults).")
            }
            Button {
                session.showLyrics = true
            } label: {
                Text("✍️ Paroles").bold()
            }
            Button {
                session.showRefine = true
            } label: {
                Text("🔁 Améliorer le prompt").bold()
            }
            Button {
                session.sendToSunoWeb()
            } label: {
                Text("☁️ Suno").bold()
            }
            Button {
                session.generate()
            } label: {
                Text("✦ Générer avec Suno").bold()
            }
            .buttonStyle(.borderedProminent)
            .tint(Color.gold)
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 10)
    }
}

// MARK: - Feuille d'export (5 blocs)

struct ExportSheet: View {
    @ObservedObject var session: Session
    @Environment(\.dismiss) private var dismiss
    @State private var showRefine = false
    @State private var showLyrics = false

    private struct Block {
        let icon: String
        let title: String
        let body: String
        let counter: Bool
    }

    private var blocks: [Block] {
        [
            Block(icon: "🏷", title: "Titre du morceau", body: session.buildTitles().joined(separator: "\n"), counter: false),
            Block(icon: "🎸", title: "Style of Music", body: session.buildStyle(), counter: true),
            Block(icon: "🚫", title: "Exclude Styles (case sous Style of Music)", body: session.buildExclude(), counter: false),
            Block(icon: "📝", title: "Lyrics / Instructions d'arrangement", body: session.buildLyrics(), counter: false),
            Block(icon: "⚙️", title: "Réglages Suno", body: session.buildSettings(), counter: false)
        ]
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Livrable SPAx+ — prêt pour Suno v6")
                .font(.title3.bold())
                .foregroundStyle(Color.gold)
            Text("Copie chaque bloc indépendamment, puis applique les réglages du bloc 5 dans l'interface Suno (Custom Mode activé, « Personalize / My Taste » désactivé).")
                .font(.caption)
                .foregroundStyle(.secondary)

            ForEach(Array(blocks.enumerated()), id: \.offset) { _, b in
                VStack(alignment: .leading, spacing: 0) {
                    HStack {
                        Text("\(b.icon) \(b.title)").font(.callout.bold())
                        if b.counter {
                            Text("\(b.body.count) / 1000 caractères")
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        Button("📋 Copier") { copyToPasteboard(b.body) }
                    }
                    .padding(.horizontal, 11)
                    .padding(.vertical, 8)
                    Divider()
                    ScrollView {
                        Text(b.body)
                            .font(.system(.caption, design: .monospaced))
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(10)
                    }
                    .frame(maxHeight: 210)
                }
                .background(RoundedRectangle(cornerRadius: 12).fill(Color(nsColor: .controlBackgroundColor)))
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color(nsColor: .separatorColor), lineWidth: 1))
            }

            HStack {
                Button {
                    showLyrics = true
                } label: {
                    Text("✍️ Écrire les paroles").bold()
                }

                Button {
                    showRefine = true
                } label: {
                    Text("🔁 Améliorer le prompt").bold()
                }

                Menu {
                    Button("☁️ Copier les 5 blocs + ouvrir suno.com") {
                        session.sendToSunoWeb()
                    }
                    Divider()
                    Text("Via assistant IA connecté au Suno MCP (api.suno.com/mcp)")
                    Button("🤖 Claude — copier le message @Suno") {
                        session.sendToAssistant("claude")
                    }
                    Button("🤖 ChatGPT — copier le message @Suno") {
                        session.sendToAssistant("chatgpt")
                    }
                    Button("🤖 Gemini — copier le message @Suno") {
                        session.sendToAssistant("gemini")
                    }
                } label: {
                    Text("☁️ Envoyer vers Suno").bold()
                }

                Spacer()
                Button("Fermer") { dismiss() }
            }
        }
        .padding(20)
        .frame(width: 760, height: 720)
        .sheet(isPresented: $showRefine) {
            RefineSheet(session: session)
        }
        .sheet(isPresented: $showLyrics) {
            LyricsSheet(session: session)
        }
    }
}

// MARK: - Feuille d'amélioration du prompt (itération après rendu Suno)

struct RefineSheet: View {
    @ObservedObject var session: Session
    @Environment(\.dismiss) private var dismiss

    private struct RefineBlock {
        let icon: String
        let title: String
        let body: String
        let counter: Bool
    }

    private var correctedBlocks: [RefineBlock] {
        [
            RefineBlock(icon: "🎸", title: "Style of Music (régénéré)", body: session.buildStyle(), counter: true),
            RefineBlock(icon: "🚫", title: "Exclude Styles (régénéré)", body: session.buildExclude(), counter: false),
            RefineBlock(icon: "📝", title: "Lyrics / Instructions d'arrangement (régénéré)", body: session.buildLyrics(), counter: false),
            RefineBlock(icon: "⚙️", title: "Réglages Suno (régénérés)", body: session.buildSettings(), counter: false)
        ]
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 11) {
            Text("🔁 Amélioration du prompt")
                .font(.title3.bold())
                .foregroundStyle(Color.gold)
            Text("Le rendu Suno n'est pas à la hauteur ? Décris ce qui ne va pas et/ou choisis des orientations : SPAx Studio réoriente tes réponses, ajuste Étrangeté / Influence du style, puis te redonne les 4 blocs corrigés (Style, Exclude Styles, Lyrics, Réglages).")
                .font(.caption)
                .foregroundStyle(.secondary)

            VStack(alignment: .leading, spacing: 5) {
                Text("Ce qui ne va pas dans le résultat Suno").font(.callout.bold())
                TextEditor(text: $session.feedbackText)
                    .frame(height: 68)
                    .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color(nsColor: .separatorColor), lineWidth: 1))
            }

            VStack(alignment: .leading, spacing: 5) {
                Text("Orientations de correction").font(.callout.bold())
                FlowStack(items: Catalog.refineOptions) { o in
                    Button { toggle(o.id) } label: {
                        Text(o.label)
                            .font(.caption)
                            .padding(.vertical, 5)
                            .padding(.horizontal, 11)
                            .background(Capsule().fill(session.feedbackTags.contains(o.id) ? Color.gold.opacity(0.14) : Color(nsColor: .controlBackgroundColor)))
                            .overlay(Capsule().stroke(session.feedbackTags.contains(o.id) ? Color.gold : Color(nsColor: .separatorColor), lineWidth: 1))
                            .foregroundStyle(session.feedbackTags.contains(o.id) ? Color.gold : Color.primary)
                    }
                    .buttonStyle(.plain)
                    .help(o.desc)
                }
                ForEach(Catalog.refineOptions.filter { session.feedbackTags.contains($0.id) }) { o in
                    Text("▸ " + o.desc)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            HStack {
                Button {
                    _ = session.applyRefinement()
                } label: {
                    Text("✦ Régénérer les blocs corrigés").bold()
                }
                .buttonStyle(.borderedProminent)
                .tint(Color.gold)
                .disabled(!session.hasFeedback)

                if session.refineApplied {
                    Button("Effacer le feedback") { session.clearFeedback() }
                }
            }

            if session.refineApplied {
                VStack(alignment: .leading, spacing: 5) {
                    Text("Ce que SPAx Studio a réorienté :").font(.callout.bold()).foregroundStyle(Color.gold)
                    ForEach(session.refineReport, id: \.self) { line in
                        Text("✔ " + line).font(.caption).foregroundStyle(.secondary)
                    }
                }
                .padding(9)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(RoundedRectangle(cornerRadius: 10).fill(Color(nsColor: .windowBackgroundColor)))

                ForEach(Array(correctedBlocks.enumerated()), id: \.offset) { _, b in
                    VStack(alignment: .leading, spacing: 0) {
                        HStack {
                            Text("\(b.icon) \(b.title)").font(.callout.bold())
                            if b.counter {
                                Text("\(b.body.count) / 1000 caractères")
                                    .font(.caption2)
                                    .foregroundStyle(b.body.count > 1000 ? Color.red : Color.secondary)
                            }
                            Spacer()
                            Button("📋 Copier") { copyToPasteboard(b.body) }
                        }
                        .padding(.horizontal, 11)
                        .padding(.vertical, 7)
                        Divider()
                        ScrollView {
                            Text(b.body)
                                .font(.system(.caption, design: .monospaced))
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(9)
                        }
                        .frame(maxHeight: 130)
                    }
                    .background(RoundedRectangle(cornerRadius: 10).fill(Color(nsColor: .controlBackgroundColor)))
                    .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color(nsColor: .separatorColor), lineWidth: 1))
                }
            }

            HStack {
                Spacer()
                Button("Fermer") { dismiss() }
            }
        }
        .padding(20)
        .frame(width: 740, height: 820)
    }

    private func toggle(_ id: String) {
        if session.feedbackTags.contains(id) {
            session.feedbackTags.remove(id)
        } else {
            session.feedbackTags.insert(id)
        }
    }
}

// MARK: - Feuille « Écrire les paroles » (générateur par thème)

struct LyricsSheet: View {
    @ObservedObject var session: Session
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(alignment: .leading, spacing: 11) {
            Text("✍️ Générateur de paroles par thème")
                .font(.title3.bold())
                .foregroundStyle(Color.gold)
            Text("Donne un thème : SPAx Studio écrit des paroles en anglais, calées sur TON morceau — syllabes et respiration adaptés au tempo, sections qui suivent ta structure (Intro → Couplet → Refrain…), vocabulaire accordé à l'ambiance et à la voix choisies.")
                .font(.caption)
                .foregroundStyle(.secondary)

            VStack(alignment: .leading, spacing: 5) {
                Text("Thème de la chanson").font(.callout.bold())
                TextEditor(text: $session.lyricsTheme)
                    .frame(height: 52)
                    .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color(nsColor: .separatorColor), lineWidth: 1))
            }

            HStack {
                Button {
                    _ = session.generateLyrics()
                } label: {
                    Text("✦ Écrire les paroles").bold()
                }
                .buttonStyle(.borderedProminent)
                .tint(Color.gold)
                .disabled(session.lyricsTheme.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)

                if !session.lyricsOutput.isEmpty {
                    Button("📋 Copier") { copyToPasteboard(session.lyricsOutput) }
                    Button(session.lyricsApplied ? "✔ Installées dans le bloc Lyrics" : "✓ Utiliser dans le bloc Lyrics") {
                        session.applyLyrics()
                    }
                    .disabled(session.lyricsApplied)
                }
            }

            if !session.lyricsInfo.isEmpty {
                Text("▸ " + session.lyricsInfo)
                    .font(.caption)
                    .foregroundStyle(Color.goldLight)
            }
            if !session.statusMessage.isEmpty {
                Text(session.statusMessage)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            if !session.lyricsOutput.isEmpty {
                ScrollView {
                    Text(session.lyricsOutput)
                        .font(.system(.caption, design: .monospaced))
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(9)
                }
                .frame(maxHeight: .infinity)
                .background(RoundedRectangle(cornerRadius: 10).fill(Color(nsColor: .controlBackgroundColor)))
                .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color(nsColor: .separatorColor), lineWidth: 1))
            } else {
                Spacer()
            }

            HStack {
                Spacer()
                Button("Fermer") { dismiss() }
            }
        }
        .padding(20)
        .frame(width: 680, height: 700)
    }
}
