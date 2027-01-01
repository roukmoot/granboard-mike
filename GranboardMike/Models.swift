import SwiftUI

// MARK: - Joueur (compte local, sauvegardé sur l'iPhone)

struct Player: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var name: String
    var colorHex: String
    var dartsThrown: Int = 0
    var totalPoints: Int = 0
    var legsWon: Int = 0

    /// Moyenne pour 3 fléchettes, comme à la télé.
    var average3: Double {
        guard dartsThrown > 0 else { return 0 }
        return Double(totalPoints) / Double(dartsThrown) * 3.0
    }

    var color: Color { Color(hex: colorHex) }
}

extension Color {
    init(hex: String) {
        let cleaned = hex.trimmingCharacters(in: CharacterSet(charactersIn: "#"))
        let value = UInt64(cleaned, radix: 16) ?? 0
        let r = Double((value >> 16) & 0xFF) / 255.0
        let g = Double((value >> 8) & 0xFF) / 255.0
        let b = Double(value & 0xFF) / 255.0
        self.init(red: r, green: g, blue: b)
    }
}

// MARK: - Une fléchette

struct DartHit: Identifiable, Equatable {
    var id: UUID = UUID()
    var label: String      // "S20", "T20", "D16", "25", "BULL", "0"
    var points: Int
    var isDouble: Bool     // pour la sortie en double (le bull intérieur compte)
    var number: Int        // 1 à 20, 25 pour le centre, 0 pour un raté
    var mult: Int          // 0 = raté, 1 = simple, 2 = double, 3 = triple

    static func single(_ n: Int) -> DartHit { DartHit(label: "S\(n)", points: n, isDouble: false, number: n, mult: 1) }
    static func double(_ n: Int) -> DartHit { DartHit(label: "D\(n)", points: n * 2, isDouble: true, number: n, mult: 2) }
    static func triple(_ n: Int) -> DartHit { DartHit(label: "T\(n)", points: n * 3, isDouble: false, number: n, mult: 3) }
    static let outerBull = DartHit(label: "25", points: 25, isDouble: false, number: 25, mult: 1)
    static let innerBull = DartHit(label: "BULL", points: 50, isDouble: true, number: 25, mult: 2)
    static let miss = DartHit(label: "0", points: 0, isDouble: false, number: 0, mult: 0)
}

// MARK: - Événements pour les effets Hue

enum GameEvent {
    case turnChanged(colorHex: String)
    case oneEighty
    case bust
    case legWon(colorHex: String)
}

// MARK: - Les jeux (le meilleur de chaque marque, plus les classiques fun)

enum GameMode: String, CaseIterable, Identifiable {
    // Compétition
    case x01, cricket, cutThroat, tactics
    // Entraînement (façon Gran / Dartslive)
    case countUp, cricketCountUp, eaglesEye, shootOut, halfIt, bermuda, bobs27, targetT20, doublesTour, checkoutChallenge
    // Classiques des pubs
    case clock, shanghai, killer, golf, baseball, allFives, scram
    // Fun
    case ticTacToe, knockout, gotcha, funMission, treasure, survivor

    var id: String { rawValue }

    var title: String {
        switch self {
        case .x01: return "X01 (301 / 501 / 701 / 901)"
        case .cricket: return "Cricket"
        case .cutThroat: return "Cricket Cut-Throat"
        case .tactics: return "Tactics (Mickey Mouse)"
        case .countUp: return "Count-Up"
        case .cricketCountUp: return "Cricket Count-Up"
        case .eaglesEye: return "Eagle's Eye"
        case .shootOut: return "Shoot Out"
        case .halfIt: return "Half-It"
        case .bermuda: return "Bermuda Triangle"
        case .bobs27: return "Bob's 27"
        case .targetT20: return "Cible T20"
        case .doublesTour: return "Tour des Doubles"
        case .checkoutChallenge: return "Défi Sorties"
        case .clock: return "Horloge (Around the Clock)"
        case .shanghai: return "Shanghai"
        case .killer: return "Killer"
        case .golf: return "Golf (9 trous)"
        case .baseball: return "Baseball"
        case .allFives: return "All Fives (51 par 5)"
        case .scram: return "Scram (2 joueurs)"
        case .ticTacToe: return "Morpion (Tic Tac Toe)"
        case .knockout: return "Knockout"
        case .gotcha: return "Gotcha 301"
        case .funMission: return "Fun Mission"
        case .treasure: return "Chasse au trésor"
        case .survivor: return "Survivor"
        }
    }

    var rules: String {
        switch self {
        case .x01: return "Descends à exactement 0, sortie en double. Le grand classique des compétitions (Gran, Dartslive)."
        case .cricket: return "Ferme le 15 à 20 et le centre (3 marques), puis marque des points tant qu'un adversaire n'a pas fermé."
        case .tactics: return "Le Cricket XXL des pubs anglais : ferme les numéros de 20 à 10, le centre, PLUS un jeu de doubles et un jeu de triples comme cibles séparées. Points comme au Cricket."
        case .cutThroat: return "Cricket inversé : tes points vont aux adversaires qui n'ont pas fermé. Le plus petit score gagne."
        case .countUp: return "8 manches pour marquer le plus de points possible. L'entraînement de base de Gran et Dartslive."
        case .cricketCountUp: return "Façon Dartslive : chaque manche impose un numéro (20, 19, 18, 17, 16, 15, centre). Seul ce numéro marque."
        case .eaglesEye: return "Façon Dartslive : seul le centre compte (25 ou 50), 8 manches. Le plus gros total gagne."
        case .shootOut: return "Façon Dartslive : chaque numéro ne peut être ouvert qu'une fois. Points = numéro × numéros déjà ouverts. 8 manches."
        case .halfIt: return "9 cibles imposées (15, 16, double, 17, 18, triple, 19, 20, centre). Un tour sans toucher la cible = score divisé par deux !"
        case .bermuda: return "Half-It en 13 cibles : 12, 13, 14, double, 15, 16, 17, triple, 18, 19, 20, 25, BULL. Un tour raté = score divisé par deux."
        case .bobs27: return "Entraînement doubles de Bob Anderson : tu pars de 27, 3 fléchettes par double (D1 à D20 puis BULL). Aucun touché = tu perds la valeur du double. Sous 0, éliminé."
        case .targetT20: return "Façon Gran : 8 manches, seul le 20 marque (simple 20, double 40, triple 60). L'entraînement des gros joueurs."
        case .doublesTour: return "L'Horloge en doubles : touche D1, D2, D3… jusqu'à D20, puis le BULL. Le premier au bout gagne."
        case .checkoutChallenge: return "Façon Finish Trainer (Dartslive) : chaque manche, une sortie imposée de plus en plus dure (62, 71, 83, 95, 100, 110, 121, 132), à finir en 3 fléchettes, sortie en double. 8 défis."
        case .clock: return "Touche les numéros dans l'ordre, de 1 à 20, puis le centre. Le premier au bout gagne."
        case .shanghai: return "Manche 1 = le 1, manche 2 = le 2… jusqu'à 7. Simple + double + triple du numéro dans le même tour = Shanghai, victoire immédiate !"
        case .killer: return "Le jeu de groupe des pubs : touche le double de TON numéro pour devenir Killer, puis enlève les 3 vies des autres sur leurs doubles. Dernier vivant gagne."
        case .golf: return "9 trous (le trou N vise le N). Ta meilleure fléchette compte : triple = 1 coup, double = 2, simple = 3, rien = 5. Le plus petit total gagne."
        case .baseball: return "9 manches : la manche N vise le N. Simple = 1 point, double = 2, triple = 3. Le plus de points après 9 manches gagne."
        case .allFives: return "Le total de tes 3 fléchettes doit être divisible par 5 : tu marques total ÷ 5. Premier à exactement 51 (dépasser = 0 point ce tour)."
        case .scram: return "2 joueurs. Le premier bloque des numéros avec ses 3 fléchettes, le second marque des points sur les numéros restés ouverts. Puis on échange les rôles. 4 manches."
        case .ticTacToe: return "2 joueurs. Chaque case a un numéro : touche-le pour prendre la case. Une ligne de 3 gagne. Le centre = le BULL."
        case .knockout: return "Bats le score du joueur précédent, sinon tu perds une de tes 3 vies. Dernier vivant gagne. LE jeu fun des groupes."
        case .gotcha: return "Monte à exactement 301. Si tu tombes exactement sur le total d'un adversaire, il repart à 0 ! Dépasser 301 = tour annulé."
        case .funMission: return "Façon Gran : chaque tour, une mission rigolote tirée au hasard (un double, un triple, le centre, 60 points…). 8 tours, le plus de missions réussies gagne."
        case .survivor: return "Façon Dartslive : Count-Up de 8 manches, mais chaque centre enlève des points à TOUS les adversaires (25 = −10, BULL = −20). Le plus gros total gagne."
        case .treasure: return "Un numéro trésor est caché. Chaque fléchette donne un indice de chaleur sur la cible. Le premier qui trouve marque le trésor. 3 trésors pour gagner."
        }
    }

    var minPlayers: Int {
        switch self {
        case .bobs27, .clock, .countUp, .cricketCountUp, .eaglesEye, .shootOut, .halfIt, .bermuda, .targetT20, .doublesTour, .checkoutChallenge: return 1
        default: return 2
        }
    }

    var isCricket: Bool { self == .cricket || self == .cutThroat }
    var usesMarksGrid: Bool { isCricket || self == .tactics }

    var category: String {
        switch self {
        case .x01, .cricket, .cutThroat, .tactics: return "Compétition"
        case .countUp, .cricketCountUp, .eaglesEye, .shootOut, .halfIt, .bermuda, .bobs27, .targetT20, .doublesTour, .checkoutChallenge: return "Entraînement"
        case .clock, .shanghai, .killer, .golf, .baseball, .allFives, .scram: return "Classiques"
        case .ticTacToe, .knockout, .gotcha, .funMission, .treasure, .survivor: return "Fun"
        }
    }
}

// MARK: - Mission (Fun Mission)

struct Mission: Equatable {
    var kind: String   // hitDouble, hitTriple, hitBull, hitNumber, hitEven, hitOdd, scoreTurn, sameNumber
    var param: Int
    var label: String
}

// MARK: - Moteur de jeu (tous les modes)

final class GameEngine: ObservableObject {
    @Published var players: [Player] = [] {
        didSet { savePlayers() }
    }
    /// Joueurs de la partie, dans l'ordre de sélection (1 à 10 selon le jeu).
    @Published var lineupIds: [UUID] = []
    /// Jeu choisi.
    @Published var mode: GameMode = .x01
    /// Distance X01 choisie : 301, 501, 701 ou 901.
    @Published var startScoreSetting: Int = 501
    /// Score de départ X01 de la partie en cours.
    @Published var legStartScore: Int = 501

    @Published var scores: [UUID: Int] = [:]
    @Published var currentIndex: Int = 0
    @Published var dartsThisTurn: [DartHit] = []
    @Published var message: String = "Choisis un jeu et les joueurs, puis lance la partie."
    @Published var winnerId: UUID?

    // État générique partagé par les jeux
    @Published var marks: [UUID: [Int: Int]] = [:]        // Cricket : numéro -> marques (0 à 3)
    @Published var progress: [UUID: Int] = [:]            // étape / manche du joueur
    @Published var lives: [UUID: Int] = [:]               // Killer, Knockout
    @Published var isKiller: [UUID: Bool] = [:]
    @Published var assignedNumber: [UUID: Int] = [:]      // Killer
    @Published var openedNumbers: [UUID: Set<Int>] = [:] // Shoot Out
    @Published var eliminated: Set<UUID> = []
    @Published var finished: Set<UUID> = []
    @Published var ticTargets: [Int] = []
    @Published var ticOwners: [UUID?] = []
    @Published var knockTarget: Int? = nil
    @Published var currentMission: Mission? = nil
    @Published var treasureHidden: Int = 0
    @Published var treasureRound: Int = 1
    @Published var challengeLeft: [UUID: Int] = [:]   // Défi Sorties : reste à finir (−1 = bust)
    @Published var scramPhase: Int = 0                // Scram : 0 = bloqueur, 1 = marqueur
    @Published var scramClosed: Set<Int> = []
    @Published var scramRound: Int = 1

    var onEvent: ((GameEvent) -> Void)?

    var turnStartScore: Int = 501
    var turnPoints: Int = 0        // points marqués SUR la cible du tour (Half-It, Bermuda…)
    var turnBeds: Set<Int> = []  // multiplicateurs touchés sur le numéro (Shanghai)
    var turnBest: Int = 99         // Golf : meilleur coup du trou en cours
    var turnHits: Int = 0          // Bob's 27 : doubles touchés ce tour
    var missionDone: Bool = false

    var snapshots: [Snapshot] = []

    struct Snapshot {
        var players: [Player]
        var scores: [UUID: Int]
        var currentIndex: Int
        var dartsThisTurn: [DartHit]
        var turnStartScore: Int
        var legStartScore: Int
        var marks: [UUID: [Int: Int]]
        var progress: [UUID: Int]
        var lives: [UUID: Int]
        var isKiller: [UUID: Bool]
        var assignedNumber: [UUID: Int]
        var openedNumbers: [UUID: Set<Int>]
        var eliminated: Set<UUID>
        var finished: Set<UUID>
        var ticOwners: [UUID?]
        var knockTarget: Int?
        var currentMission: Mission?
        var treasureHidden: Int
        var treasureRound: Int
        var challengeLeft: [UUID: Int]
        var scramPhase: Int
        var scramClosed: Set<Int>
        var scramRound: Int
        var turnPoints: Int
        var turnBeds: Set<Int>
        var turnBest: Int
        var turnHits: Int
        var missionDone: Bool
        var message: String
        var winnerId: UUID?
    }

    init() {
        loadPlayers()
        if players.isEmpty {
            players = [
                Player(name: "Mike", colorHex: "#00E676"),
                Player(name: "Joueur 2", colorHex: "#40C4FF")
            ]
        }
        lineupIds = Array(players.prefix(2)).map { $0.id }
    }

    /// Les joueurs de la partie, dans l'ordre.
    var lineup: [Player] { lineupIds.compactMap { id in players.first { $0.id == id } } }
    var currentPlayer: Player? {
        let l = lineup
        guard !l.isEmpty, currentIndex >= 0, currentIndex < l.count else { return nil }
        return l[currentIndex]
    }
    var legInProgress: Bool { !scores.isEmpty && winnerId == nil }

    /// Répartition équilibrée des scores à l'écran : positions impaires à
    /// gauche, paires à droite (2 joueurs = 1 de chaque côté, 10 = 5 et 5).
    var leftPlayers: [Player] { lineup.enumerated().filter { $0.offset % 2 == 0 }.map { $0.element } }
    var rightPlayers: [Player] { lineup.enumerated().filter { $0.offset % 2 == 1 }.map { $0.element } }

    func score(of player: Player) -> Int {
        if let s = scores[player.id] { return s }
        switch mode {
        case .x01: return legStartScore
        case .bobs27: return 27
        default: return 0
        }
    }

    /// Ajoute ou retire un joueur de la partie (ordre = ordre de sélection, max 10).
    func toggleInLineup(_ player: Player) {
        if let idx = lineupIds.firstIndex(of: player.id) {
            lineupIds.remove(at: idx)
        } else if lineupIds.count < 10 {
            lineupIds.append(player.id)
        }
    }

    // MARK: Comptes

    func addPlayer(name: String, colorHex: String) {
        let trimmed = name.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return }
        players.append(Player(name: trimmed, colorHex: colorHex))
    }

    func deletePlayer(_ player: Player) {
        players.removeAll { $0.id == player.id }
        lineupIds.removeAll { $0 == player.id }
    }

    private func savePlayers() {
        if let data = try? JSONEncoder().encode(players) {
            UserDefaults.standard.set(data, forKey: "granboard.players")
        }
    }

    private func loadPlayers() {
        guard let data = UserDefaults.standard.data(forKey: "granboard.players"),
              let decoded = try? JSONDecoder().decode([Player].self, from: data) else { return }
        players = decoded
    }

    // MARK: Séquences et constantes des jeux

    static let cricketNumbers = [20, 19, 18, 17, 16, 15, 25]
    static let clockTargets = Array(1...20) + [25]
    static let cricketCountUpTargets = [20, 19, 18, 17, 16, 15, 25]
    /// Cibles Half-It / Bermuda encodées : numéro 1-20, 25 = centre,
    /// -1 = n'importe quel double, -2 = n'importe quel triple,
    /// -3 = 25 seulement, -4 = BULL seulement.
    static let halfItTargets = [15, 16, -1, 17, 18, -2, 19, 20, 25]
    static let bermudaTargets = [12, 13, 14, -1, 15, 16, 17, -2, 18, 19, 20, -3, -4]
    static let bobsTargets = Array(1...20) + [25]
    /// Tactics : numéros 20 à 10, centre, puis doubles (−1) et triples (−2).
    static let tacticsTargets = [20, 19, 18, 17, 16, 15, 14, 13, 12, 11, 10, 25, -1, -2]
    /// Défi Sorties : sorties imposées, de plus en plus dures.
    static let checkoutTargets = [62, 71, 83, 95, 100, 110, 121, 132]

    /// Cibles de la grille de marques selon le jeu (Cricket ou Tactics).
    var marksTargets: [Int] { mode == .tactics ? GameEngine.tacticsTargets : GameEngine.cricketNumbers }

    func markLabel(_ key: Int) -> String {
        switch key {
        case -1: return "DBL"
        case -2: return "TRP"
        case 25: return "BULL"
        default: return "\(key)"
        }
    }

    func targetLabel(_ code: Int) -> String {
        switch code {
        case -1: return "un DOUBLE (au choix)"
        case -2: return "un TRIPLE (au choix)"
        case -3: return "le 25"
        case -4: return "le BULL"
        case 25: return "le centre (25 ou BULL)"
        default: return "le \(code)"
        }
    }

    func stepsCount(for mode: GameMode) -> Int {
        switch mode {
        case .countUp, .eaglesEye, .shootOut: return 8
        case .cricketCountUp: return GameEngine.cricketCountUpTargets.count
        case .halfIt: return GameEngine.halfItTargets.count
        case .bermuda: return GameEngine.bermudaTargets.count
        case .shanghai, .baseball, .golf: return mode == .shanghai ? 7 : 9
        case .bobs27: return GameEngine.bobsTargets.count
        case .funMission: return 8
        case .survivor, .targetT20, .checkoutChallenge: return 8
        default: return 0
        }
    }

    // MARK: Affichage (cartes latérales et centre)

    func displayScore(for player: Player) -> String {
        let s = score(of: player)
        switch mode {
        case .x01: return "\(s)"
        case .clock:
            let p = progress[player.id] ?? 0
            return p >= GameEngine.clockTargets.count ? "🏁" : "🎯 \(GameEngine.clockTargets[p])"
        case .killer:
            let hearts = String(repeating: "❤️", count: max(lives[player.id] ?? 0, 0))
            return hearts.isEmpty ? "💀" : hearts
        case .knockout:
            return "❤️×\(lives[player.id] ?? 0)"
        case .treasure: return "🏆 \(s)"
        case .doublesTour:
            let p = progress[player.id] ?? 0
            if p >= GameEngine.bobsTargets.count { return "🏁" }
            let t = GameEngine.bobsTargets[p]
            return t == 25 ? "🎯 BULL" : "🎯 D\(t)"
        case .checkoutChallenge:
            let left = challengeLeft[player.id] ?? GameEngine.checkoutTargets[0]
            if left == -1 { return "BUST" }
            if left == 0 { return "✅" }
            return "\(left)"
        default: return "\(s)"
        }
    }

    func sideCaption(for player: Player) -> String {
        let p = progress[player.id] ?? 0
        switch mode {
        case .x01: return String(format: "Moy. %.1f · 🏆 %d", player.average3, player.legsWon)
        case .cricket, .cutThroat: return "points · 🏆 \(player.legsWon)"
        case .countUp, .eaglesEye, .shootOut: return "manche \(min(p + 1, 8))/8 · 🏆 \(player.legsWon)"
        case .cricketCountUp: return "manche \(min(p + 1, 7))/7 · 🏆 \(player.legsWon)"
        case .halfIt: return "cible \(min(p + 1, 9))/9 · 🏆 \(player.legsWon)"
        case .bermuda: return "cible \(min(p + 1, 13))/13 · 🏆 \(player.legsWon)"
        case .bobs27: return "double \(min(p + 1, 21))/21 · 🏆 \(player.legsWon)"
        case .clock: return "étape \(p)/21 · 🏆 \(player.legsWon)"
        case .shanghai: return "manche \(min(p + 1, 7))/7 · 🏆 \(player.legsWon)"
        case .golf: return "trou \(min(p + 1, 9))/9 · 🏆 \(player.legsWon)"
        case .baseball: return "manche \(min(p + 1, 9))/9 · 🏆 \(player.legsWon)"
        case .allFives: return "objectif 51 · 🏆 \(player.legsWon)"
        case .killer: return "numéro \(assignedNumber[player.id] ?? 0)\(isKiller[player.id] == true ? " · KILLER" : "") · 🏆 \(player.legsWon)"
        case .knockout: return "à battre : \(knockTarget.map { "\($0)" } ?? "—") · 🏆 \(player.legsWon)"
        case .ticTacToe: return "cases : \(ticOwners.filter { $0 == player.id }.count) · 🏆 \(player.legsWon)"
        case .gotcha: return "objectif 301 · 🏆 \(player.legsWon)"
        case .funMission: return "missions : \(score(of: player)) · 🏆 \(player.legsWon)"
        case .treasure: return "trésors · 🏆 \(player.legsWon)"
        case .tactics: return "points · 🏆 \(player.legsWon)"
        case .survivor, .targetT20: return "manche \(min(p + 1, 8))/8 · 🏆 \(player.legsWon)"
        case .doublesTour: return "double \(p)/21 · 🏆 \(player.legsWon)"
        case .checkoutChallenge: return "défi \(min(p + 1, 8))/8 · réussis : \(score(of: player)) · 🏆 \(player.legsWon)"
        case .scram: return "manche \(scramRound)/4 · 🏆 \(player.legsWon)"
        }
    }

    /// Consigne affichée en grand pour le joueur en cours.
    func centerInfo(for player: Player) -> String? {
        let p = progress[player.id] ?? 0
        switch mode {
        case .x01:
            return legInProgress ? checkoutHint(for: score(of: player)).map { "Sortie : \($0)" } : nil
        case .cricket, .cutThroat:
            return "Ferme : 20 · 19 · 18 · 17 · 16 · 15 · BULL"
        case .countUp: return "Manche \(min(p + 1, 8))/8 — marque un max !"
        case .cricketCountUp:
            let t = GameEngine.cricketCountUpTargets[min(p, 6)]
            return "Manche \(min(p + 1, 7))/7 — seul \(targetLabel(t)) marque"
        case .eaglesEye: return "Manche \(min(p + 1, 8))/8 — que le centre !"
        case .shootOut: return "Manche \(min(p + 1, 8))/8 — vise un numéro pas encore ouvert"
        case .halfIt:
            return p < GameEngine.halfItTargets.count ? "Cible : \(targetLabel(GameEngine.halfItTargets[p]))" : nil
        case .bermuda:
            return p < GameEngine.bermudaTargets.count ? "Cible : \(targetLabel(GameEngine.bermudaTargets[p]))" : nil
        case .bobs27:
            let t = GameEngine.bobsTargets[min(p, 20)]
            return t == 25 ? "Double visé : BULL" : "Double visé : D\(t)"
        case .clock:
            return p < GameEngine.clockTargets.count ? "Touche \(targetLabel(GameEngine.clockTargets[p]))" : nil
        case .shanghai: return "Manche \(min(p + 1, 7))/7 — vise le \(min(p + 1, 7))"
        case .golf: return "Trou \(min(p + 1, 9))/9 — vise le \(min(p + 1, 9))"
        case .baseball: return "Manche \(min(p + 1, 9))/9 — vise le \(min(p + 1, 9))"
        case .allFives: return "Total du tour divisible par 5 = points. Objectif : 51 pile."
        case .killer:
            if eliminated.contains(player.id) { return "Éliminé 💀" }
            return isKiller[player.id] == true
                ? "Tu es KILLER 😈 — vise les doubles des autres !"
                : "Ton numéro : \(assignedNumber[player.id] ?? 0) — touche TON double pour devenir Killer"
        case .knockout:
            return knockTarget.map { "À battre : plus de \($0) points ce tour !" } ?? "Premier tour : fixe le score à battre !"
        case .ticTacToe: return "Touche le numéro d'une case libre"
        case .gotcha: return "Monte à 301 pile — et vise le total d'un adversaire pour le remettre à 0"
        case .funMission: return currentMission.map { "Mission : \($0.label)" }
        case .treasure: return "Trésor caché… écoute les indices 🔥❄️ (manche \(treasureRound))"
        case .tactics: return "Ferme : 20 → 10 · BULL · DBL · TRP"
        case .targetT20: return "Manche \(min(p + 1, 8))/8 — seul le 20 marque !"
        case .doublesTour:
            let t = GameEngine.bobsTargets[min(p, 20)]
            return t == 25 ? "Touche le BULL (double du centre)" : "Touche le double D\(t)"
        case .checkoutChallenge:
            let target = GameEngine.checkoutTargets[min(p, 7)]
            let left = challengeLeft[player.id] ?? target
            if left == -1 { return "Défi \(target) raté (bust) — manche suivante au prochain tour" }
            if left == 0 { return "Défi \(target) réussi ✅" }
            return "Défi : finis \(target) en double — il reste \(left)"
        case .scram:
            return scramPhase == 0
                ? "Manche \(scramRound)/4 — tu BLOQUES : touche les numéros à fermer"
                : "Manche \(scramRound)/4 — tu MARQUES sur les numéros ouverts (fermés : \(scramClosed.sorted().map { $0 == 25 ? "BULL" : "\($0)" }.joined(separator: ", ")))"
        case .survivor: return "Manche \(min(p + 1, 8))/8 — centre = points en moins pour les autres !"
        }
    }
}
