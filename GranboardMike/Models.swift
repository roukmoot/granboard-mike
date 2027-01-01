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

    static func single(_ n: Int) -> DartHit { DartHit(label: "S\(n)", points: n, isDouble: false) }
    static func double(_ n: Int) -> DartHit { DartHit(label: "D\(n)", points: n * 2, isDouble: true) }
    static func triple(_ n: Int) -> DartHit { DartHit(label: "T\(n)", points: n * 3, isDouble: false) }
    static let outerBull = DartHit(label: "25", points: 25, isDouble: false)
    static let innerBull = DartHit(label: "BULL", points: 50, isDouble: true)
    static let miss = DartHit(label: "0", points: 0, isDouble: false)
}

// MARK: - Événements pour les effets Hue

enum GameEvent {
    case turnChanged(colorHex: String)
    case oneEighty
    case bust
    case legWon(colorHex: String)
}

// MARK: - Moteur 301 / 501, de 2 à 10 joueurs

final class GameEngine: ObservableObject {
    @Published var players: [Player] = [] {
        didSet { savePlayers() }
    }
    /// Joueurs de la partie, dans l'ordre de sélection (2 à 10).
    @Published var lineupIds: [UUID] = []
    /// Mode choisi pour la prochaine manche : 301 ou 501.
    @Published var startScoreSetting: Int = 501
    /// Score de départ de la manche en cours.
    @Published var legStartScore: Int = 501

    @Published var scores: [UUID: Int] = [:]
    @Published var currentIndex: Int = 0
    @Published var dartsThisTurn: [DartHit] = []
    @Published var message: String = "Choisis les joueurs (2 à 10) puis lance la manche."
    @Published var winnerId: UUID?

    var onEvent: ((GameEvent) -> Void)?

    private var turnStartScore: Int = 501
    private var snapshots: [Snapshot] = []

    private struct Snapshot {
        var players: [Player]
        var scores: [UUID: Int]
        var currentIndex: Int
        var dartsThisTurn: [DartHit]
        var turnStartScore: Int
        var legStartScore: Int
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

    /// Répartition équilibrée des scores à l'écran : les positions impaires
    /// à gauche, les positions paires à droite (2 joueurs = 1 de chaque côté,
    /// 10 joueurs = 5 de chaque côté).
    var leftPlayers: [Player] { lineup.enumerated().filter { $0.offset % 2 == 0 }.map { $0.element } }
    var rightPlayers: [Player] { lineup.enumerated().filter { $0.offset % 2 == 1 }.map { $0.element } }

    func score(of player: Player) -> Int { scores[player.id] ?? legStartScore }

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

    // MARK: Manche

    func startLeg() {
        let l = lineup
        guard l.count >= 2 else {
            message = "Il faut au moins deux joueurs."
            return
        }
        legStartScore = startScoreSetting
        scores = Dictionary(uniqueKeysWithValues: l.map { ($0.id, legStartScore) })
        currentIndex = 0
        dartsThisTurn = []
        turnStartScore = legStartScore
        winnerId = nil
        snapshots = []
        message = "\(legStartScore) — à \(l[0].name) de lancer !"
        onEvent?(.turnChanged(colorHex: l[0].colorHex))
    }

    func addDart(_ hit: DartHit) {
        guard legInProgress, let player = currentPlayer else { return }
        guard dartsThisTurn.count < 3 else { return }
        pushSnapshot()

        if let idx = players.firstIndex(where: { $0.id == player.id }) {
            players[idx].dartsThrown += 1
            players[idx].totalPoints += hit.points
        }
        dartsThisTurn.append(hit)

        let remaining = score(of: player) - hit.points
        if remaining < 0 || remaining == 1 || (remaining == 0 && !hit.isDouble) {
            // Bust : on revient au score du début du tour.
            scores[player.id] = turnStartScore
            message = "BUST pour \(player.name) ! Score remis à \(turnStartScore)."
            onEvent?(.bust)
            endTurn()
            return
        }

        scores[player.id] = remaining

        if remaining == 0 {
            winnerId = player.id
            if let idx = players.firstIndex(where: { $0.id == player.id }) {
                players[idx].legsWon += 1
            }
            message = "🏆 \(player.name) gagne la manche !"
            onEvent?(.legWon(colorHex: player.colorHex))
            return
        }

        if dartsThisTurn.count == 3 {
            let turnTotal = dartsThisTurn.reduce(0) { $0 + $1.points }
            if turnTotal == 180 {
                message = "🎯 180 !!! \(player.name) est en feu !"
                onEvent?(.oneEighty)
            } else {
                message = "\(player.name) marque \(turnTotal). Reste \(remaining)."
            }
            endTurn()
        } else {
            message = "\(player.name) : \(hit.label). Reste \(remaining)."
        }
    }

    /// Bouton reset de la cible (ou bouton à l'écran) : fin du tour.
    /// Les fléchettes non lancées comptent comme des ratés.
    func endTurnFromBoard() {
        guard legInProgress, let player = currentPlayer else { return }
        pushSnapshot()
        while dartsThisTurn.count < 3 {
            dartsThisTurn.append(.miss)
            if let idx = players.firstIndex(where: { $0.id == player.id }) {
                players[idx].dartsThrown += 1
            }
        }
        let turnTotal = dartsThisTurn.reduce(0) { $0 + $1.points }
        message = "\(player.name) marque \(turnTotal). Reste \(score(of: player))."
        endTurn()
    }

    func undo() {
        guard let snap = snapshots.popLast() else { return }
        players = snap.players
        scores = snap.scores
        currentIndex = snap.currentIndex
        dartsThisTurn = snap.dartsThisTurn
        turnStartScore = snap.turnStartScore
        legStartScore = snap.legStartScore
        message = snap.message
        winnerId = snap.winnerId
    }

    private func endTurn() {
        let count = max(lineup.count, 1)
        currentIndex = (currentIndex + 1) % count
        dartsThisTurn = []
        if let next = currentPlayer {
            turnStartScore = score(of: next)
            if winnerId == nil {
                onEvent?(.turnChanged(colorHex: next.colorHex))
            }
        }
    }

    private func pushSnapshot() {
        snapshots.append(Snapshot(
            players: players,
            scores: scores,
            currentIndex: currentIndex,
            dartsThisTurn: dartsThisTurn,
            turnStartScore: turnStartScore,
            legStartScore: legStartScore,
            message: message,
            winnerId: winnerId
        ))
        if snapshots.count > 200 { snapshots.removeFirst() }
    }

    // MARK: Sorties conseillées (les classiques)

    func checkoutHint(for remaining: Int) -> String? {
        let table: [Int: String] = [
            170: "T20 · T20 · BULL", 167: "T20 · T19 · BULL", 164: "T20 · T18 · BULL",
            161: "T20 · T17 · BULL", 160: "T20 · T20 · D20", 158: "T20 · T20 · D19",
            157: "T20 · T19 · D20", 156: "T20 · T20 · D18", 155: "T20 · T19 · D19",
            154: "T20 · T18 · D20", 153: "T20 · T19 · D18", 152: "T20 · T20 · D16",
            151: "T20 · T17 · D20", 150: "T20 · T18 · D18", 149: "T20 · T19 · D16",
            148: "T20 · T16 · D20", 147: "T20 · T17 · D18", 146: "T20 · T18 · D16",
            145: "T20 · T15 · D20", 144: "T20 · T20 · D12", 143: "T20 · T17 · D16",
            142: "T20 · T14 · D20", 141: "T20 · T15 · D18", 140: "T20 · T20 · D10",
            139: "T20 · T13 · D20", 138: "T20 · T18 · D12", 137: "T20 · T19 · D10",
            136: "T20 · T20 · D8", 135: "T20 · T15 · D15", 134: "T20 · T14 · D16",
            133: "T20 · T19 · D8", 132: "T20 · T16 · D12", 131: "T20 · T13 · D16",
            130: "T20 · T20 · D5", 129: "T19 · T16 · D12", 128: "T18 · T14 · D16",
            127: "T20 · T17 · D8", 126: "T19 · T19 · D6", 125: "25 · T20 · D20",
            124: "T20 · T16 · D8", 123: "T19 · T16 · D9", 122: "T18 · T18 · D7",
            121: "T20 · T11 · D14", 120: "T20 · S20 · D20", 119: "T19 · T12 · D13",
            118: "T20 · S18 · D20", 117: "T20 · S17 · D20", 116: "T20 · S16 · D20",
            115: "T20 · S15 · D20", 114: "T20 · S14 · D20", 113: "T20 · S13 · D20",
            112: "T20 · S12 · D20", 111: "T20 · S11 · D20", 110: "T20 · S10 · D20",
            109: "T20 · S9 · D20", 108: "T20 · S8 · D20", 107: "T19 · S10 · D20",
            106: "T20 · S6 · D20", 105: "T20 · S5 · D20", 104: "T18 · S10 · D20",
            103: "T20 · S3 · D20", 102: "T20 · S10 · D16", 101: "T17 · S10 · D20",
            100: "T20 · D20", 99: "T19 · S10 · D16", 98: "T20 · D19",
            97: "T19 · D20", 96: "T20 · D18", 95: "T19 · D19", 94: "T18 · D20",
            93: "T19 · D18", 92: "T20 · D16", 91: "T17 · D20", 90: "T18 · D18",
            89: "T19 · D16", 88: "T20 · D14", 87: "T17 · D18", 86: "T18 · D16",
            85: "T15 · D20", 84: "T20 · D12", 83: "T17 · D16", 82: "T14 · D20",
            81: "T15 · D18", 80: "T20 · D10", 79: "T13 · D20", 78: "T18 · D12",
            77: "T15 · D16", 76: "T20 · D8", 75: "T17 · D12", 74: "T14 · D16",
            73: "T19 · D8", 72: "T16 · D12", 71: "T13 · D16", 70: "T18 · D8",
            69: "T15 · D12", 68: "T20 · D4", 67: "T17 · D8", 66: "T10 · D18",
            65: "T15 · D10", 64: "T16 · D8", 63: "T13 · D12", 62: "T10 · D16",
            61: "T15 · D8", 60: "S20 · D20", 59: "S19 · D20", 58: "S18 · D20",
            57: "S17 · D20", 56: "S16 · D20", 55: "S15 · D20", 54: "S14 · D20",
            53: "S13 · D20", 52: "S12 · D20", 51: "S11 · D20", 50: "BULL ou S10 · D20",
            49: "S9 · D20", 48: "S16 · D16", 47: "S15 · D16", 46: "S14 · D16",
            45: "S13 · D16", 44: "S12 · D16", 43: "S11 · D16", 42: "S10 · D16",
            41: "S9 · D16", 40: "D20", 39: "S7 · D16", 38: "D19", 37: "S5 · D16",
            36: "D18", 35: "S3 · D16", 34: "D17", 33: "S1 · D16", 32: "D16",
            31: "S15 · D8", 30: "D15", 29: "S13 · D8", 28: "D14", 27: "S11 · D8",
            26: "D13", 25: "S9 · D8", 24: "D12", 23: "S7 · D8", 22: "D11",
            21: "S5 · D8", 20: "D10", 19: "S3 · D8", 18: "D9", 17: "S1 · D8",
            16: "D8", 15: "S7 · D4", 14: "D7", 13: "S5 · D4", 12: "D6",
            11: "S3 · D4", 10: "D5", 9: "S1 · D4", 8: "D4", 7: "S3 · D2",
            6: "D3", 5: "S1 · D2", 4: "D2", 3: "S1 · D1", 2: "D1"
        ]
        return table[remaining]
    }
}
