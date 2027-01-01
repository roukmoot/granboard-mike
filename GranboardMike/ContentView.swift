import SwiftUI
import UIKit

struct ContentView: View {
    @StateObject private var engine = GameEngine()
    @StateObject private var ble = GranboardBLE()
    @StateObject private var hue = HueClient()
    @State private var showSplash = true

    var body: some View {
        ZStack {
        TabView {
            GameView(engine: engine, ble: ble)
                .tabItem { Label("Partie", systemImage: "target") }
            PlayersView(engine: engine)
                .tabItem { Label("Joueurs", systemImage: "person.2.fill") }
            BoardView(ble: ble)
                .tabItem { Label("Cible", systemImage: "dot.radiowaves.left.and.right") }
            HueView(hue: hue, engine: engine)
                .tabItem { Label("Hue", systemImage: "lightbulb.fill") }
        }
        .preferredColorScheme(.dark)
        if showSplash {
            SplashView()
                .transition(.opacity)
                .zIndex(1)
        }
        }
        .onAppear {
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.2) {
                withAnimation(.easeOut(duration: 0.5)) { showSplash = false }
            }
            UIApplication.shared.isIdleTimerDisabled = true   // écran toujours allumé en partie
            ble.onHit = { hit in engine.addDart(hit) }
            ble.onResetButton = { engine.endTurnFromBoard() }
            engine.onEvent = { event in
                switch event {
                case .turnChanged(let hex): hue.setColor(hex: hex)
                case .oneEighty: hue.celebrate()
                case .bust: hue.bustFlash()
                case .legWon: hue.celebrate()
                }
            }
        }
    }
}

// MARK: - Écran d'accueil (logo officiel Sacoche Darts)

struct SplashView: View {
    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            Image("LogoSacoche")
                .resizable()
                .scaledToFit()
                .frame(maxWidth: 430)
                .padding(24)
        }
    }
}

// MARK: - Écran de partie (pensé pour la recopie sur la TV via l'Apple TV)
// Scores répartis des deux côtés : positions impaires à gauche, paires à
// droite — 2 joueurs = 1 de chaque côté, 10 joueurs = 5 de chaque côté.

struct GameView: View {
    @ObservedObject var engine: GameEngine
    @ObservedObject var ble: GranboardBLE
    @State private var multiplier: Int = 1

    private let categories = ["Compétition", "Classiques", "Fun"]

    // L'écran recopié (TV) est en PAYSAGE : la mise en page s'adapte
    // automatiquement quand la largeur dépasse la hauteur.
    var body: some View {
        GeometryReader { geo in
        let isLandscape = geo.size.width > geo.size.height
        ScrollView {
            VStack(spacing: 14) {
                // Bandeau de marque Sacoche Darts (logo officiel validé par Mike)
                HStack(spacing: 8) {
                    Image("EmblemSacoche")
                        .resizable()
                        .scaledToFit()
                        .frame(height: 54)
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                    Text("SACOCHE DARTS")
                        .font(.system(.headline, design: .serif).bold())
                        .foregroundColor(Color(hex: "#D8BC8A"))
                        .tracking(2)
                }

                // Choix du jeu
                Menu {
                    ForEach(categories, id: \.self) { category in
                        Section(category) {
                            ForEach(GameMode.allCases.filter { $0.category == category }) { gameMode in
                                Button(gameMode.title) { engine.mode = gameMode }
                            }
                        }
                    }
                } label: {
                    HStack {
                        Text("🎯 \(engine.mode.title)")
                            .font(.headline.bold())
                        Image(systemName: "chevron.up.chevron.down")
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .background(Color.white.opacity(0.1))
                    .cornerRadius(12)
                }
                .disabled(engine.legInProgress)

                if engine.mode == .x01 || engine.mode == .x01Duo || engine.mode == .freeze01 || engine.mode == .grandPrix {
                    Picker("Distance", selection: $engine.startScoreSetting) {
                        Text("301").tag(301)
                        Text("501").tag(501)
                        Text("701").tag(701)
                        Text("901").tag(901)
                    }
                    .pickerStyle(.segmented)
                    .frame(maxWidth: 320)
                    .disabled(engine.legInProgress)
                }

                Text(engine.mode.rules)
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: 520)

                if engine.scores.isEmpty {
                    leaderboard
                }

                HStack(alignment: .top, spacing: 10) {
                    // Colonne gauche
                    VStack(spacing: 8) {
                        ForEach(engine.leftPlayers) { player in
                            sideCard(player)
                        }
                    }
                    .frame(width: isLandscape ? 190 : 118)

                    // Centre : joueur en cours, en grand
                    VStack(spacing: 10) {
                        if let current = engine.currentPlayer, !engine.scores.isEmpty {
                            Text(current.name)
                                .font(.title.bold())
                                .foregroundColor(current.color)
                                .lineLimit(1)
                            Text(engine.displayScore(for: current))
                                .font(.system(size: isLandscape ? 128 : 76, weight: .heavy, design: .rounded).monospacedDigit())
                                .lineLimit(1)
                                .minimumScaleFactor(0.5)
                            Text(engine.sideCaption(for: current))
                                .font(.caption)
                                .foregroundColor(.secondary)
                        } else {
                            Text("Prêt ?")
                                .font(.system(size: 60, weight: .heavy, design: .rounded))
                            Text("Choisis le jeu ci-dessus et les joueurs dans l'onglet Joueurs.")
                                .font(.caption)
                                .foregroundColor(.secondary)
                                .multilineTextAlignment(.center)
                        }

                        HStack(spacing: 8) {
                            ForEach(0..<3, id: \.self) { i in
                                Text(i < engine.dartsThisTurn.count ? engine.dartsThisTurn[i].label : "·")
                                    .font(.title3.bold().monospaced())
                                    .frame(width: 62, height: 42)
                                    .background(Color.white.opacity(0.08))
                                    .cornerRadius(10)
                            }
                        }

                        if let current = engine.currentPlayer, engine.legInProgress,
                           let info = engine.centerInfo(for: current) {
                            Text(info)
                                .font(.headline)
                                .foregroundColor(.yellow)
                                .multilineTextAlignment(.center)
                        }

                        if engine.mode.usesMarksGrid, let current = engine.currentPlayer, engine.legInProgress {
                            cricketMarks(for: current)
                        }

                        if engine.mode == .ticTacToe, !engine.ticOwners.isEmpty {
                            ticGrid
                        }
                    }
                    .frame(maxWidth: .infinity)

                    // Colonne droite
                    VStack(spacing: 8) {
                        ForEach(engine.rightPlayers) { player in
                            sideCard(player)
                        }
                    }
                    .frame(width: isLandscape ? 190 : 118)
                }

                Text(engine.message)
                    .font(.title3.bold())
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity)

                HStack(spacing: 12) {
                    if !engine.scores.isEmpty {
                        Button("🏁 Retour au lancement") { engine.backToSetup() }
                            .buttonStyle(.bordered)
                    }
                    Button("▶️ Nouvelle partie") { engine.startMatch() }
                        .buttonStyle(.borderedProminent)
                    Button("↩️ Annuler") { engine.undo() }
                        .buttonStyle(.bordered)
                    Button("Joueur suivant ⏭️") { engine.endTurnFromBoard() }
                        .buttonStyle(.bordered)
                        .disabled(!engine.legInProgress)
                }

                Divider()

                Text(ble.isConnected
                     ? "🎯 Cible connectée — lance tes fléchettes ! (dernier impact : \(ble.lastHitLabel))"
                     : "Saisie manuelle (ou connecte la cible dans l'onglet Cible)")
                    .font(.subheadline)
                    .foregroundColor(.secondary)

                Picker("Multiplicateur", selection: $multiplier) {
                    Text("Simple").tag(1)
                    Text("Double").tag(2)
                    Text("Triple").tag(3)
                }
                .pickerStyle(.segmented)

                LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 5), spacing: 8) {
                    ForEach(1...20, id: \.self) { n in
                        Button("\(n)") {
                            switch multiplier {
                            case 2: engine.addDart(.double(n))
                            case 3: engine.addDart(.triple(n))
                            default: engine.addDart(.single(n))
                            }
                        }
                        .buttonStyle(.bordered)
                        .disabled(!engine.legInProgress)
                    }
                    Button("25") { engine.addDart(.outerBull) }
                        .buttonStyle(.bordered).disabled(!engine.legInProgress)
                    Button("BULL") { engine.addDart(.innerBull) }
                        .buttonStyle(.bordered).disabled(!engine.legInProgress)
                    Button("Raté") { engine.addDart(.miss) }
                        .buttonStyle(.bordered).disabled(!engine.legInProgress)
                }
            }
            .padding()
        }
        .background(Color(hex: "#07090D").ignoresSafeArea())
        }
    }

    // MARK: Classement Top 10 du jeu sélectionné (affiché au lancement du jeu)

    private var leaderboardEntries: [(player: Player, value: String)] {
        let mode = engine.mode
        let lowestWins: Set<GameMode> = [.golf, .golf18, .lowScore, .cutThroat]
        let x01Family: Set<GameMode> = [.x01, .x01Duo, .freeze01, .grandPrix]
        let victoryGames: Set<GameMode> = [.killer, .blindKiller, .knockout, .followLeader]
        if x01Family.contains(mode) {
            return engine.players.filter { $0.dartsThrown > 0 }
                .sorted { $0.average3 > $1.average3 }
                .prefix(10)
                .map { (player: $0, value: String(format: "Moy. %.1f · %d vict.", $0.average3, $0.legsWon)) }
        }
        if victoryGames.contains(mode) {
            return engine.players.filter { $0.legsWon > 0 }
                .sorted { $0.legsWon > $1.legsWon }
                .prefix(10)
                .map { (player: $0, value: "\($0.legsWon) victoire(s)") }
        }
        let key = mode.rawValue
        let entries = engine.players.compactMap { p -> (player: Player, score: Int)? in
            guard let s = p.records[key] else { return nil }
            return (player: p, score: s)
        }
        let sorted = entries.sorted { a, b in
            lowestWins.contains(mode) ? a.score < b.score : a.score > b.score
        }
        return sorted.prefix(10).map { (player: $0.player, value: "\($0.score)") }
    }

    private var leaderboard: some View {
        VStack(spacing: 6) {
            Text("🏆 Top 10 — \(engine.mode.title)")
                .font(.headline)
            if leaderboardEntries.isEmpty {
                Text("Aucun classement pour ce jeu pour l'instant : terminez une partie pour l'ouvrir.")
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
            } else {
                ForEach(Array(leaderboardEntries.enumerated()), id: \.offset) { index, entry in
                    HStack(spacing: 8) {
                        Text(index == 0 ? "🥇" : index == 1 ? "🥈" : index == 2 ? "🥉" : "\(index + 1).")
                            .frame(width: 30)
                        Circle().fill(entry.player.color).frame(width: 14, height: 14)
                        Text(entry.player.name)
                            .font(.subheadline.bold())
                            .lineLimit(1)
                        Spacer()
                        Text(entry.value)
                            .font(.subheadline.monospacedDigit())
                            .foregroundColor(.secondary)
                    }
                    .frame(maxWidth: 420)
                }
            }
        }
        .padding(10)
        .background(Color.white.opacity(0.05))
        .cornerRadius(14)
    }

    private func markSymbol(_ marks: Int) -> String {
        switch marks {
        case 1: return "╱"
        case 2: return "✕"
        case 3: return "⊗"
        default: return "·"
        }
    }

    private func cricketMarks(for player: Player) -> some View {
        LazyVGrid(columns: Array(repeating: GridItem(.fixed(42), spacing: 6), count: 7), spacing: 6) {
            ForEach(engine.marksTargets, id: \.self) { n in
                VStack(spacing: 2) {
                    Text(engine.markLabel(n))
                        .font(.caption2.bold())
                    Text(markSymbol(engine.marks[engine.marksKey(for: player)]?[n] ?? 0))
                        .font(.title3.bold())
                        .foregroundColor((engine.marks[engine.marksKey(for: player)]?[n] ?? 0) >= 3 ? .green : .primary)
                }
                .frame(width: 42, height: 52)
                .background(Color.white.opacity(0.08))
                .cornerRadius(10)
            }
        }
    }

    private var ticGrid: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.fixed(64), spacing: 6), count: 3), spacing: 6) {
            ForEach(0..<9, id: \.self) { i in
                let owner = i < engine.ticOwners.count ? engine.ticOwners[i] : nil
                let ownerPlayer = engine.players.first { $0.id == owner }
                ZStack {
                    RoundedRectangle(cornerRadius: 10)
                        .fill(ownerPlayer?.color.opacity(0.3) ?? Color.white.opacity(0.08))
                    if let ownerPlayer {
                        Text(String(ownerPlayer.name.prefix(1)))
                            .font(.title.bold())
                            .foregroundColor(ownerPlayer.color)
                    } else {
                        Text(i < engine.ticTargets.count ? (engine.ticTargets[i] == 25 ? "BULL" : "\(engine.ticTargets[i])") : "")
                            .font(.headline.bold())
                    }
                }
                .frame(width: 64, height: 64)
            }
        }
    }

    private func sideCard(_ player: Player) -> some View {
        let isCurrent = engine.currentPlayer?.id == player.id && engine.legInProgress
        return VStack(spacing: 3) {
            Text(player.name)
                .font(.subheadline.bold())
                .foregroundColor(player.color)
                .lineLimit(1)
            Text(engine.displayScore(for: player))
                .font(.system(size: 30, weight: .heavy, design: .rounded).monospacedDigit())
                .lineLimit(1)
                .minimumScaleFactor(0.6)
            Text(engine.sideCaption(for: player))
                .font(.caption2)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .background(player.color.opacity(isCurrent ? 0.25 : 0.07))
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .stroke(player.color, lineWidth: isCurrent ? 3 : 1)
        )
        .cornerRadius(14)
    }
}

// MARK: - Comptes joueurs

struct PlayersView: View {
    @ObservedObject var engine: GameEngine
    @State private var newName: String = ""
    @State private var newColorHex: String = "#FFD54F"

    private let palette = ["#00E676", "#40C4FF", "#FFD54F", "#FF6E40",
                           "#FF4081", "#B388FF", "#FF9800", "#FFFFFF",
                           "#69F0AE", "#FF5252"]

    var body: some View {
        NavigationStack {
            Form {
                Section("Qui joue ? (\(engine.lineupIds.count) sélectionné(s), jusqu'à 10)") {
                    ForEach(engine.players) { player in
                        Button {
                            engine.toggleInLineup(player)
                        } label: {
                            HStack {
                                Circle().fill(player.color).frame(width: 22, height: 22)
                                Text(player.name).foregroundColor(.primary)
                                Spacer()
                                if let pos = engine.lineupIds.firstIndex(of: player.id) {
                                    Text("\(pos + 1)")
                                        .font(.headline.bold().monospaced())
                                        .foregroundColor(.black)
                                        .frame(width: 28, height: 28)
                                        .background(player.color)
                                        .clipShape(Circle())
                                }
                            }
                        }
                    }
                    Text("Touche un joueur pour l'ajouter ou le retirer. Le numéro = l'ordre de lancer. Tous les jeux se jouent jusqu'à 10 joueurs ; la plupart demandent 2 joueurs minimum, l'Horloge et les Count-Up se jouent aussi seul, Suis le Chef et Mort Subite demandent au moins 3 joueurs. Les jeux en camps (Freeze 01, X01 Duo, Cricket Duo, Cricket Anglais) opposent les positions impaires aux paires : 4, 6, 8 ou 10 joueurs. À la Bataille Navale, tu coules les bateaux du joueur suivant. À l'écran, les scores se répartissent des deux côtés : 2 joueurs = 1 de chaque côté, 10 joueurs = 5 de chaque côté.")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }

                Section("Comptes (sauvegardés sur l'iPhone)") {
                    ForEach(engine.players) { player in
                        HStack {
                            Circle().fill(player.color).frame(width: 22, height: 22)
                            VStack(alignment: .leading) {
                                Text(player.name).font(.headline)
                                Text(String(format: "Moyenne X01 %.1f · %d fléchettes · %d victoire(s)",
                                            player.average3, player.dartsThrown, player.legsWon))
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                                if !player.records.isEmpty {
                                    ForEach(Array(player.records.keys.sorted()), id: \.self) { key in
                                        Text("🏆 \(GameMode(rawValue: key)?.title ?? key) : \(player.records[key] ?? 0)")
                                            .font(.caption)
                                            .foregroundColor(.secondary)
                                    }
                                }
                            }
                        }
                    }
                    .onDelete { offsets in
                        for index in offsets { engine.deletePlayer(engine.players[index]) }
                    }
                }

                Section("Nouveau joueur") {
                    TextField("Prénom", text: $newName)
                    HStack {
                        ForEach(palette, id: \.self) { hex in
                            Circle()
                                .fill(Color(hex: hex))
                                .frame(width: 34, height: 34)
                                .overlay(Circle().stroke(Color.white,
                                                         lineWidth: newColorHex == hex ? 3 : 0))
                                .onTapGesture { newColorHex = hex }
                        }
                    }
                    Button("Ajouter le joueur") {
                        engine.addPlayer(name: newName, colorHex: newColorHex)
                        newName = ""
                    }
                    .disabled(newName.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
            .navigationTitle("Joueurs")
        }
    }
}

// MARK: - Cible Granboard

struct BoardView: View {
    @ObservedObject var ble: GranboardBLE

    var body: some View {
        NavigationStack {
            List {
                Section("Connexion") {
                    Text(ble.statusText)
                    if ble.isConnected {
                        Button("Déconnecter", role: .destructive) { ble.disconnect() }
                    } else {
                        Button("🎯 Connecter la cible") { ble.startScan() }
                    }
                    Text("Dernier impact lu : \(ble.lastHitLabel)")
                        .font(.headline)
                    Text("Ferme l'appli Granboard officielle avant de connecter : la cible ne parle qu'à une seule appli à la fois. Le bouton reset de la cible passe au joueur suivant.")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                Section("Journal brut (diagnostic)") {
                    if ble.rawLog.isEmpty {
                        Text("Rien pour l'instant.").foregroundColor(.secondary)
                    }
                    ForEach(Array(ble.rawLog.enumerated()), id: \.offset) { _, line in
                        Text(line).font(.caption.monospaced())
                    }
                }
            }
            .navigationTitle("Cible Granboard")
        }
    }
}

// MARK: - Philips Hue

struct HueView: View {
    @ObservedObject var hue: HueClient
    @ObservedObject var engine: GameEngine

    var body: some View {
        NavigationStack {
            Form {
                Section("Pont Hue (réseau local, sans internet)") {
                    TextField("Adresse IP du pont, ex. 192.168.1.20", text: $hue.bridgeIP)
                        .keyboardType(.decimalPad)
                        .autocorrectionDisabled()
                    Text("1. Appuie sur le bouton rond du pont. 2. Dans les 30 secondes, appuie sur « Associer ».")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Button("Associer le pont") { hue.pair() }
                    Button("Récupérer les lumières") { hue.fetchLights() }
                        .disabled(!hue.isPaired)
                    if !hue.statusText.isEmpty {
                        Text(hue.statusText).font(.callout)
                    }
                }

                if !hue.lights.isEmpty {
                    Section("Lumières de la cible") {
                        ForEach(hue.lights) { light in
                            Toggle(light.name, isOn: Binding(
                                get: { hue.selectedLightIds.contains(light.id) },
                                set: { on in
                                    if on { hue.selectedLightIds.insert(light.id) }
                                    else { hue.selectedLightIds.remove(light.id) }
                                }
                            ))
                        }
                    }
                }

                Section("Test") {
                    Button("Couleur du joueur actuel") {
                        if let current = engine.currentPlayer {
                            hue.setColor(hex: current.colorHex)
                        }
                    }
                    .disabled(!hue.isPaired)
                    Button("Flash 180 🎉") { hue.celebrate() }
                        .disabled(!hue.isPaired)
                }
            }
            .navigationTitle("Philips Hue")
        }
    }
}
