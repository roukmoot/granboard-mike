import SwiftUI

// MARK: - Joueur (compte local, sauvegardé sur l'iPhone)

struct Player: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var name: String
    var colorHex: String
    var dartsThrown: Int = 0
    var totalPoints: Int = 0
    var legsWon: Int = 0
    /// Meilleur score par jeu (clé = GameMode.rawValue), gardé sur l'iPhone.
    var records: [String: Int] = [:]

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
    case x01, cricket, cutThroat, tactics, noScoreCricket, hiddenCricket, freeze01, x01Duo, cricketDuo, grandPrix
    // Jeux de score à plusieurs (façon Gran / Dartslive)
    case countUp, cricketCountUp, eaglesEye, shootOut, halfIt, bermuda, multipleCountUp, lowScore
    // Classiques des pubs
    case clock, shanghai, killer, golf, baseball, allFives, scram, splitScore, golf18, shanghai20, englishCricket
    // Fun
    case ticTacToe, knockout, gotcha, funMission, treasure, survivor, football, luckyBalloon, suddenDeath, blackjack, foxHunt, followLeader, bingo, horseRace, conquest, nineLives, beyondTop, battleship, bowling, blindKiller, wildCricket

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
        case .clock: return "Horloge (Around the Clock)"
        case .shanghai: return "Shanghai"
        case .killer: return "Killer"
        case .golf: return "Golf (9 trous)"
        case .baseball: return "Baseball"
        case .allFives: return "All Fives (51 par 5)"
        case .scram: return "Scram"
        case .ticTacToe: return "Morpion (Tic Tac Toe)"
        case .knockout: return "Knockout"
        case .gotcha: return "Gotcha 301"
        case .funMission: return "Fun Mission"
        case .treasure: return "Chasse au trésor"
        case .survivor: return "Survivor"
        case .noScoreCricket: return "Cricket Sans Points"
        case .hiddenCricket: return "Hidden Cricket (Gran)"
        case .multipleCountUp: return "Count-Up Multiple (Dartslive)"
        case .lowScore: return "Low Score (compte inversé)"
        case .splitScore: return "Split Score"
        case .golf18: return "Golf (18 trous)"
        case .football: return "Football"
        case .luckyBalloon: return "Lucky Balloon (Dartslive)"
        case .suddenDeath: return "Mort Subite"
        case .blackjack: return "Blackjack 21"
        case .foxHunt: return "Chasse au Renard"
        case .followLeader: return "Suis le Chef"
        case .bingo: return "Bingo"
        case .horseRace: return "Course de Chevaux"
        case .conquest: return "Conquête"
        case .nineLives: return "Horloge à Vies (Nine Lives)"
        case .shanghai20: return "Grand Shanghai (20 manches)"
        case .beyondTop: return "Beyond Top (Gran)"
        case .freeze01: return "Freeze 01 (équipes, Gran)"
        case .x01Duo: return "X01 Duo (équipes)"
        case .cricketDuo: return "Cricket Duo (équipes)"
        case .grandPrix: return "Grand Prix 501 (double entrée)"
        case .englishCricket: return "Cricket Anglais (English Cricket)"
        case .battleship: return "Bataille Navale"
        case .bowling: return "Bowling"
        case .blindKiller: return "Killer Aveugle"
        case .wildCricket: return "Cricket Joker (Wild Card)"
        }
    }

    var rules: String {
        switch self {
        case .x01: return "Descends à exactement 0, sortie en double. Le grand classique des compétitions (Gran, Dartslive)."
        case .cricket: return "Ferme le 15 à 20 et le centre (3 marques), puis marque des points tant qu'un adversaire n'a pas fermé."
        case .tactics: return "Le Cricket XXL des pubs anglais : ferme les numéros de 20 à 10, le centre, PLUS un jeu de doubles et un jeu de triples comme cibles séparées. Points comme au Cricket."
        case .cutThroat: return "Cricket inversé : tes points vont aux adversaires qui n'ont pas fermé. Le plus petit score gagne."
        case .countUp: return "8 manches pour marquer le plus de points possible. Le jeu de score de base de Gran et Dartslive."
        case .cricketCountUp: return "Façon Dartslive : chaque manche impose un numéro (20, 19, 18, 17, 16, 15, centre). Seul ce numéro marque."
        case .eaglesEye: return "Façon Dartslive : seul le centre compte (25 ou 50), 8 manches. Le plus gros total gagne."
        case .shootOut: return "Façon Dartslive : chaque numéro ne peut être ouvert qu'une fois. Points = numéro × numéros déjà ouverts. 8 manches."
        case .halfIt: return "9 cibles imposées (15, 16, double, 17, 18, triple, 19, 20, centre). Un tour sans toucher la cible = score divisé par deux !"
        case .bermuda: return "Half-It en 13 cibles : 12, 13, 14, double, 15, 16, 17, triple, 18, 19, 20, 25, BULL. Un tour raté = score divisé par deux."
        case .clock: return "Touche les numéros dans l'ordre, de 1 à 20, puis le centre. Le premier au bout gagne."
        case .shanghai: return "Manche 1 = le 1, manche 2 = le 2… jusqu'à 7. Simple + double + triple du numéro dans le même tour = Shanghai, victoire immédiate !"
        case .killer: return "Le jeu de groupe des pubs : touche le double de TON numéro pour devenir Killer, puis enlève les 3 vies des autres sur leurs doubles. Dernier vivant gagne."
        case .golf: return "9 trous (le trou N vise le N). Ta meilleure fléchette compte : triple = 1 coup, double = 2, simple = 3, rien = 5. Le plus petit total gagne."
        case .baseball: return "9 manches : la manche N vise le N. Simple = 1 point, double = 2, triple = 3. Le plus de points après 9 manches gagne."
        case .allFives: return "Le total de tes 3 fléchettes doit être divisible par 5 : tu marques total ÷ 5. Premier à exactement 51 (dépasser = 0 point ce tour)."
        case .scram: return "Le premier joueur bloque des numéros avec ses 3 fléchettes, le suivant marque des points sur les numéros restés ouverts. Puis les rôles tournent. 4 manches."
        case .ticTacToe: return "Chaque case a un numéro : touche-le pour prendre la case. Une ligne de 3 gagne. Le centre = le BULL."
        case .knockout: return "Bats le score du joueur précédent, sinon tu perds une de tes 3 vies. Dernier vivant gagne. LE jeu fun des groupes."
        case .gotcha: return "Monte à exactement 301. Si tu tombes exactement sur le total d'un adversaire, il repart à 0 ! Dépasser 301 = tour annulé."
        case .funMission: return "Façon Gran : chaque tour, une mission rigolote tirée au hasard (un double, un triple, le centre, 60 points…). 8 tours, le plus de missions réussies gagne."
        case .survivor: return "Façon Dartslive : Count-Up de 8 manches, mais chaque centre enlève des points à TOUS les adversaires (25 = −10, BULL = −20). Le plus gros total gagne."
        case .treasure: return "Un numéro trésor est caché. Chaque fléchette donne un indice de chaleur sur la cible. Le premier qui trouve marque le trésor. 3 trésors pour gagner."
        case .noScoreCricket: return "Le Cricket pur, sans points : le premier qui ferme les 7 cibles (15 à 20 + centre, 3 marques chacune) gagne. La course des débutants comme des tacticiens."
        case .hiddenCricket: return "Façon Gran : le Cricket dont les numéros sont tirés au hasard (6 numéros entre 10 et 20 + le centre) et restent cachés ( ? ) tant que personne ne les a touchés. Points comme au Cricket."
        case .multipleCountUp: return "Façon Dartslive : Count-Up de 8 manches où ta 1re fléchette compte simple, la 2e DOUBLE et la 3e TRIPLE. Les dernières fléchettes valent de l'or."
        case .lowScore: return "Le Count-Up à l'envers : 8 manches, le plus PETIT total gagne. Chaque fléchette ajoute ses points… et un raté coûte 60 points ! Vise petit, vise sûr."
        case .splitScore: return "Le cousin anglais du Half-It : tu pars de 40 points, 9 cibles imposées (15, 16, double, 17, 18, triple, 19, 20, centre). Un tour sans toucher la cible = score divisé par deux !"
        case .golf18: return "Le grand parcours : 18 trous (le trou N vise le N). Ta meilleure fléchette compte : triple = 1 coup, double = 2, simple = 3, rien = 5. Le plus petit total gagne."
        case .football: return "Le foot des pubs anglais : touche le centre pour prendre le ballon, puis chaque DOUBLE = 1 but tant que tu as le ballon. L'adversaire te le reprend en touchant le centre. Premier à 5 buts !"
        case .luckyBalloon: return "Façon Dartslive : tous les points gonflent LE MÊME ballon, sans connaître sa limite… Celui qui le fait éclater est éliminé ! Le dernier joueur en jeu gagne."
        case .suddenDeath: return "Dès 3 joueurs : à chaque manche complète, le plus petit total du tour est éliminé (égalité en bas = tous les ex æquo sortent). Le dernier en jeu gagne."
        case .blackjack: return "8 manches : le total de ton tour vaut des points s'il fait 21 ou moins. Plus de 21 = bust, 0 point. Exactement 21 = 30 points bonus ! Le plus gros total gagne."
        case .foxHunt: return "La poursuite autour de la cible, dans l'ordre du cadran (20, 1, 18, 4…). Le premier joueur est le RENARD, parti du 20 ; les chasseurs partent 3 cases derrière (le 9). Touche le numéro où tu te trouves pour avancer d'une case. Le renard gagne en bouclant le tour complet ; un chasseur gagne en le rattrapant."
        case .followLeader: return "Dès 3 joueurs. Le CHEF lance une fléchette pour fixer une cible (ex. T20). Les autres ont 3 fléchettes pour toucher EXACTEMENT le même segment ; raté = une vie en moins (3 vies). Celui qui copie devient le nouveau chef. Dernier vivant gagne."
        case .bingo: return "Chacun reçoit une carte de 6 numéros tirés au hasard. Touche tes numéros pour les cocher, premier qui finit sa carte gagne. Simple, et tout le monde peut gagner."
        case .horseRace: return "Chaque joueur a un numéro-cheval tiré au hasard. Chaque touche sur ton numéro fait avancer ton cheval (simple 1 case, double 2, triple 3). Premier arrivé à 15 cases gagne la course !"
        case .conquest: return "La guerre des territoires : touche un numéro 3 fois pour le conquérir (double = 2 marques, triple = 3). Un numéro pris est verrouillé. Premier à 10 territoires, ou le plus de territoires quand tout est pris."
        case .nineLives: return "L'Horloge en mode survie : avance de numéro en numéro (1 à 20 puis le centre), mais un tour complet sans toucher ton numéro te coûte une vie. 3 vies, dernier en jeu ou premier au bout gagne."
        case .shanghai20: return "Le Shanghai en version longue : 20 manches, la manche N vise le N. Simple + double + triple du numéro dans le même tour = Shanghai, victoire immédiate !"
        case .beyondTop: return "Façon Gran : bats le score du joueur précédent, sinon tu perds une de tes 6 vies. La cible de départ est 30. Chaque dizaine de points au-dessus du score à battre = 1 point bonus. 10 manches, ou dernier vivant."
        case .freeze01: return "LE jeu d'équipe de Gran, en deux camps (positions impaires contre paires), à 4, 6, 8 ou 10 joueurs. Chacun descend son propre score façon X01, mais tu ne peux SORTIR que si le meilleur reste de ton camp est plus petit que le total des adversaires. Sinon tu es GELÉ : descends ton score sans sortir. Premier camp qui sort gagne."
        case .x01Duo: return "Le X01 en deux camps (positions impaires contre paires), à 4, 6, 8 ou 10 joueurs. Un seul score par camp, les partenaires jouent à tour de rôle. Sortie en double, comme au X01."
        case .cricketDuo: return "Le Cricket en deux camps (positions impaires contre paires), à 4, 6, 8 ou 10 joueurs. Marques et points partagés dans le camp. Fermez tout avec le meilleur score d'équipe."
        case .grandPrix: return "Le format du World Grand Prix : 501 où il faut ENTRER par un double avant de marquer, et sortir par un double. Tant que tu n'as pas touché de double, tes points ne comptent pas !"
        case .englishCricket: return "Le classique des pubs anglais, à 2 joueurs ou en deux camps (positions impaires contre paires). Un camp est à la BATTE : ses tours marquent des runs (total du tour au-dessus de 40). L'autre camp LANCE : chaque centre prend un guichet (25 = 1, BULL = 2). À 10 guichets, on change de camp. Le plus de runs après les deux manches gagne."
        case .battleship: return "L'appli cache 5 bateaux (5 numéros secrets) pour chacun. À ton tour, tu vises les bateaux du joueur SUIVANT : touché = un bateau coule. Le premier qui coule les 5 bateaux de son adversaire gagne."
        case .bowling: return "10 manches comme au bowling : la manche N vise le numéro N. Chaque touche fait tomber des quilles (simple 1, double 2, triple 3, 10 quilles max par manche). 10 quilles = 5 points bonus. Le plus gros total gagne."
        case .blindKiller: return "Le Killer dont PERSONNE ne connaît son numéro, pas même toi ! Touche des doubles au hasard : si c'est le tien, tu deviens Killer (et tu découvres ton numéro). Ensuite, enlève les vies des autres sur leurs doubles. Dernier vivant gagne."
        case .wildCricket: return "Le Cricket avec un JOKER : à chaque manche, un numéro joker est tiré au hasard. Le toucher pose tes marques sur ton premier numéro pas encore fermé. Points et fermetures comme au Cricket."
        }
    }

    var minPlayers: Int {
        switch self {
        case .clock, .countUp, .cricketCountUp, .eaglesEye, .shootOut, .halfIt, .bermuda, .multipleCountUp, .lowScore, .splitScore, .golf18, .blackjack, .shanghai20, .nineLives: return 1
        case .suddenDeath, .followLeader: return 3
        default: return 2
        }
    }

    var isCricket: Bool { self == .cricket || self == .cutThroat }
    var usesMarksGrid: Bool { isCricket || self == .tactics || self == .noScoreCricket || self == .hiddenCricket || self == .cricketDuo || self == .wildCricket }

    var category: String {
        switch self {
        case .x01, .cricket, .cutThroat, .tactics, .noScoreCricket, .hiddenCricket, .freeze01, .x01Duo, .cricketDuo, .grandPrix: return "Compétition"
        case .clock, .shanghai, .killer, .golf, .baseball, .allFives, .scram, .splitScore, .golf18, .countUp, .cricketCountUp, .eaglesEye, .shootOut, .halfIt, .bermuda, .multipleCountUp, .shanghai20, .englishCricket: return "Classiques"
        case .ticTacToe, .knockout, .gotcha, .funMission, .treasure, .survivor, .football, .luckyBalloon, .suddenDeath, .blackjack, .lowScore, .foxHunt, .followLeader, .bingo, .horseRace, .conquest, .nineLives, .beyondTop, .battleship, .bowling, .blindKiller, .wildCricket: return "Fun"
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
    @Published var scramPhase: Int = 0                // Scram : 0 = bloqueur, 1 = marqueur
    @Published var scramClosed: Set<Int> = []
    @Published var scramRound: Int = 1
    @Published var hiddenTargets: [Int] = []          // Hidden Cricket : cibles tirées au hasard
    @Published var ballHolder: UUID? = nil            // Football : qui a le ballon
    @Published var balloonTotal: Int = 0              // Lucky Balloon : gonflage partagé
    @Published var balloonLimit: Int = 450            // Lucky Balloon : limite secrète
    @Published var balloonPopped: Bool = false        // Lucky Balloon : éclaté ce tour
    @Published var roundTotals: [UUID: Int] = [:]     // Mort Subite : totaux du tour en cours
    @Published var foxId: UUID? = nil                 // Chasse au Renard : qui est le renard
    @Published var leaderId: UUID? = nil              // Suis le Chef : joueur chef
    @Published var leaderTargetNumber: Int = 0        // Suis le Chef : cible fixée (0 = aucune)
    @Published var leaderTargetMult: Int = 0
    @Published var bingoCards: [UUID: Set<Int>] = [:] // Bingo : carte de chaque joueur
    @Published var conquestOwners: [UUID?] = []       // Conquête : propriétaire de chaque numéro 1-20
    @Published var battingSide: Int = 0               // Cricket Anglais : camp à la batte (0 ou 1)
    @Published var wicketsDown: Int = 0               // Cricket Anglais : guichets perdus par le camp à la batte
    @Published var inningsPlayed: Int = 0             // Cricket Anglais : manches terminées
    @Published var wildNumber: Int = 20               // Cricket Joker : numéro joker de la manche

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
        var scramPhase: Int
        var scramClosed: Set<Int>
        var scramRound: Int
        var hiddenTargets: [Int]
        var ballHolder: UUID?
        var balloonTotal: Int
        var balloonLimit: Int
        var balloonPopped: Bool
        var roundTotals: [UUID: Int]
        var foxId: UUID?
        var leaderId: UUID?
        var leaderTargetNumber: Int
        var leaderTargetMult: Int
        var bingoCards: [UUID: Set<Int>]
        var conquestOwners: [UUID?]
        var battingSide: Int
        var wicketsDown: Int
        var inningsPlayed: Int
        var wildNumber: Int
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

    /// Équipes duo : les joueurs 1+3 forment une équipe, les 2+4 l'autre.
    func teamLeader(of player: Player) -> Player {
        let l = lineup
        guard let idx = l.firstIndex(where: { $0.id == player.id }) else { return player }
        return l[idx % 2]
    }

    func teamIndex(of player: Player) -> Int {
        lineup.firstIndex(where: { $0.id == player.id }).map { $0 % 2 } ?? 0
    }

    /// Clé des marques : le leader de l'équipe en Cricket Duo, sinon le joueur.
    func marksKey(for player: Player) -> UUID {
        mode == .cricketDuo ? teamLeader(of: player).id : player.id
    }

    /// Freeze 01 : un joueur est GELÉ si le reste de son partenaire n'est pas
    /// plus petit que le total des deux adversaires.
    func isFrozen(_ player: Player) -> Bool {
        guard mode == .freeze01 else { return false }
        let l = lineup
        guard let idx = l.firstIndex(where: { $0.id == player.id }) else { return false }
        let mySide = idx % 2
        let mates = l.enumerated().filter { $0.offset % 2 == mySide && $0.offset != idx }.map { $0.element }
        guard !mates.isEmpty else { return false }
        let oppTotal = l.enumerated().filter { $0.offset % 2 != mySide }.reduce(0) { $0 + score(of: $1.element) }
        let bestMate = mates.map { score(of: $0) }.min() ?? 0
        return bestMate >= oppTotal
    }

    func score(of player: Player) -> Int {
        if mode == .x01Duo || mode == .cricketDuo || mode == .englishCricket, let s = scores[teamLeader(of: player).id] { return s }
        if let s = scores[player.id] { return s }
        switch mode {
        case .x01: return legStartScore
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
    /// Ordre des numéros autour du cadran (pour la Chasse au Renard).
    static let boardOrder = [20, 1, 18, 4, 13, 6, 10, 15, 2, 17, 3, 19, 7, 16, 8, 11, 14, 9, 12, 5]
    static let clockTargets = Array(1...20) + [25]
    static let cricketCountUpTargets = [20, 19, 18, 17, 16, 15, 25]
    /// Cibles Half-It / Bermuda encodées : numéro 1-20, 25 = centre,
    /// -1 = n'importe quel double, -2 = n'importe quel triple,
    /// -3 = 25 seulement, -4 = BULL seulement.
    static let halfItTargets = [15, 16, -1, 17, 18, -2, 19, 20, 25]
    static let bermudaTargets = [12, 13, 14, -1, 15, 16, 17, -2, 18, 19, 20, -3, -4]
    /// Tactics : numéros 20 à 10, centre, puis doubles (−1) et triples (−2).
    static let tacticsTargets = [20, 19, 18, 17, 16, 15, 14, 13, 12, 11, 10, 25, -1, -2]
    /// Cibles de la grille de marques selon le jeu (Cricket, Tactics, Hidden).
    var marksTargets: [Int] {
        switch mode {
        case .tactics: return GameEngine.tacticsTargets
        case .hiddenCricket: return hiddenTargets.isEmpty ? GameEngine.cricketNumbers : hiddenTargets
        default: return GameEngine.cricketNumbers
        }
    }

    func markLabel(_ key: Int) -> String {
        if mode == .hiddenCricket {
            let revealed = marks.values.contains { ($0[key] ?? 0) > 0 }
            if !revealed { return "?" }
        }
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
        case .funMission: return 8
        case .survivor: return 8
        case .multipleCountUp, .lowScore, .blackjack: return 8
        case .splitScore: return GameEngine.halfItTargets.count
        case .golf18: return 18
        case .shanghai20: return 20
        case .beyondTop, .bowling: return 10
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
        case .noScoreCricket, .hiddenCricket:
            let closed = marksTargets.filter { (marks[player.id]?[$0] ?? 0) >= 3 }.count
            return "\(closed)/\(marksTargets.count) fermés"
        case .football: return "⚽ \(s)"
        case .luckyBalloon: return eliminated.contains(player.id) ? "💀" : "🎈 \(balloonTotal)"
        case .suddenDeath: return eliminated.contains(player.id) ? "💀" : "🎯 en jeu"
        case .foxHunt:
            let steps = progress[player.id] ?? 0
            let start = player.id == foxId ? 0 : 17
            let target = GameEngine.boardOrder[(start + steps) % 20]
            return player.id == foxId ? "🦊 sur le \(target)" : "🐶 sur le \(target)"
        case .followLeader: return "❤️×\(lives[player.id] ?? 0)"
        case .bingo:
            let found = (bingoCards[player.id] ?? []).filter { (marks[player.id]?[$0] ?? 0) >= 1 }.count
            return "🟩 \(found)/6"
        case .horseRace: return "🐴 \(s)/15"
        case .conquest: return "🏳️ \(s)"
        case .nineLives:
            let np = progress[player.id] ?? 0
            return np >= GameEngine.clockTargets.count ? "🏁" : "🎯 \(GameEngine.clockTargets[np])"
        case .beyondTop: return "\(s) pts"
        case .freeze01: return isFrozen(player) ? "\(s) ❄️" : "\(s)"
        case .englishCricket: return "\(s) runs"
        case .battleship: return "🚢 \(s)/5 coulés"
        case .blindKiller: return String(repeating: "❤️", count: max(lives[player.id] ?? 0, 0)).isEmpty ? "💀" : String(repeating: "❤️", count: max(lives[player.id] ?? 0, 0))
        default: return "\(s)"
        }
    }

    func sideCaption(for player: Player) -> String {
        let p = progress[player.id] ?? 0
        switch mode {
        case .x01, .grandPrix: return String(format: "Moy. %.1f · 🏆 %d", player.average3, player.legsWon)
        case .cricket, .cutThroat: return "points · 🏆 \(player.legsWon)"
        case .countUp, .eaglesEye, .shootOut: return "manche \(min(p + 1, 8))/8 · 🏆 \(player.legsWon)"
        case .cricketCountUp: return "manche \(min(p + 1, 7))/7 · 🏆 \(player.legsWon)"
        case .halfIt: return "cible \(min(p + 1, 9))/9 · 🏆 \(player.legsWon)"
        case .bermuda: return "cible \(min(p + 1, 13))/13 · 🏆 \(player.legsWon)"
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
        case .survivor: return "manche \(min(p + 1, 8))/8 · 🏆 \(player.legsWon)"
        case .scram: return "manche \(scramRound)/4 · 🏆 \(player.legsWon)"
        case .noScoreCricket: return "course aux fermetures · 🏆 \(player.legsWon)"
        case .hiddenCricket: return "points · cibles secrètes · 🏆 \(player.legsWon)"
        case .multipleCountUp, .lowScore: return "manche \(min(p + 1, 8))/8 · 🏆 \(player.legsWon)"
        case .splitScore: return "cible \(min(p + 1, 9))/9 · 🏆 \(player.legsWon)"
        case .golf18: return "trou \(min(p + 1, 18))/18 · 🏆 \(player.legsWon)"
        case .football: return ballHolder == player.id ? "a le ballon ⚽ · 🏆 \(player.legsWon)" : "sans le ballon · 🏆 \(player.legsWon)"
        case .luckyBalloon: return "ballon commun 🎈 · 🏆 \(player.legsWon)"
        case .suddenDeath: return "le plus petit total sort · 🏆 \(player.legsWon)"
        case .blackjack: return "manche \(min(p + 1, 8))/8 · 🏆 \(player.legsWon)"
        case .foxHunt: return player.id == foxId ? "RENARD 🦊 · avance \(progress[player.id] ?? 0)/21 · 🏆 \(player.legsWon)" : "chasseur 🐶 · avance \(progress[player.id] ?? 0) · 🏆 \(player.legsWon)"
        case .followLeader: return leaderId == player.id ? "CHEF 🎯 · ❤️×\(lives[player.id] ?? 0) · 🏆 \(player.legsWon)" : "❤️×\(lives[player.id] ?? 0) · 🏆 \(player.legsWon)"
        case .bingo: return "reste \(6 - (bingoCards[player.id] ?? []).filter { (marks[player.id]?[$0] ?? 0) >= 1 }.count) numéros · 🏆 \(player.legsWon)"
        case .horseRace: return "cheval n° \(assignedNumber[player.id] ?? 0) · 🏆 \(player.legsWon)"
        case .conquest: return "territoires : \(score(of: player))/10 · 🏆 \(player.legsWon)"
        case .nineLives: return "étape \(p)/21 · ❤️×\(lives[player.id] ?? 0) · 🏆 \(player.legsWon)"
        case .shanghai20: return "manche \(min(p + 1, 20))/20 · 🏆 \(player.legsWon)"
        case .beyondTop: return "manche \(min(p + 1, 10))/10 · ❤️×\(lives[player.id] ?? 0) · à battre : \(knockTarget ?? 30) · 🏆 \(player.legsWon)"
        case .freeze01: return "Éq. \(teamIndex(of: player) + 1) · \(isFrozen(player) ? "❄️ GELÉ" : "sortie possible") · 🏆 \(player.legsWon)"
        case .x01Duo: return "Éq. \(teamIndex(of: player) + 1) · score d'équipe · 🏆 \(player.legsWon)"
        case .cricketDuo: return "Éq. \(teamIndex(of: player) + 1) · points d'équipe · 🏆 \(player.legsWon)"
        case .englishCricket: return teamIndex(of: player) == battingSide ? "🏏 à la batte · guichets perdus : \(wicketsDown)/10 · 🏆 \(player.legsWon)" : "🎯 au lancer · 🏆 \(player.legsWon)"
        case .battleship:
            let mine = (bingoCards[player.id] ?? []).filter { (marks[player.id]?[$0] ?? 0) >= 1 }.count
            return "mes bateaux coulés : \(mine)/5 · 🏆 \(player.legsWon)"
        case .bowling: return "manche \(min(p + 1, 10))/10 · 🎳 · 🏆 \(player.legsWon)"
        case .blindKiller: return isKiller[player.id] == true ? "numéro \(assignedNumber[player.id] ?? 0) · KILLER 😈 · 🏆 \(player.legsWon)" : "numéro secret ❓ · 🏆 \(player.legsWon)"
        case .wildCricket: return "points · 🃏 joker : \(wildNumber == 25 ? "BULL" : "\(wildNumber)") · 🏆 \(player.legsWon)"
        }
    }

    /// Consigne affichée en grand pour le joueur en cours.
    func centerInfo(for player: Player) -> String? {
        let p = progress[player.id] ?? 0
        switch mode {
        case .x01, .x01Duo, .grandPrix:
            return legInProgress ? checkoutHint(for: score(of: player)).map { "Sortie : \($0)" } : nil
        case .freeze01:
            let hint = checkoutHint(for: score(of: player)).map { "Sortie : \($0)" } ?? "descends ton score"
            return isFrozen(player)
                ? "❄️ GELÉ : tu ne peux pas sortir (le meilleur reste de ton camp doit passer sous le total adverse) — \(hint)"
                : "✅ Sortie autorisée en double — \(hint)"
        case .cricket, .cutThroat, .cricketDuo:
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
        case .scram:
            return scramPhase == 0
                ? "Manche \(scramRound)/4 — tu BLOQUES : touche les numéros à fermer"
                : "Manche \(scramRound)/4 — tu MARQUES sur les numéros ouverts (fermés : \(scramClosed.sorted().map { $0 == 25 ? "BULL" : "\($0)" }.joined(separator: ", ")))"
        case .survivor: return "Manche \(min(p + 1, 8))/8 — centre = points en moins pour les autres !"
        case .noScoreCricket: return "Ferme les 7 cibles en premier — aucun point, que des marques !"
        case .hiddenCricket: return "Cibles secrètes : touche pour révéler, ferme et marque comme au Cricket"
        case .multipleCountUp: return "Manche \(min(p + 1, 8))/8 — fléchette 1 ×1, fléchette 2 ×2, fléchette 3 ×3 !"
        case .lowScore: return "Manche \(min(p + 1, 8))/8 — le plus PETIT total gagne, un raté coûte 60 !"
        case .splitScore:
            return p < GameEngine.halfItTargets.count ? "Cible : \(targetLabel(GameEngine.halfItTargets[p])) — rater = score ÷ 2 !" : nil
        case .golf18: return "Trou \(min(p + 1, 18))/18 — vise le \(min(p + 1, 18))"
        case .football:
            return ballHolder == player.id
                ? "Tu as le ballon ⚽ — chaque DOUBLE = 1 but !"
                : "Touche le centre pour prendre le ballon !"
        case .luckyBalloon: return "Ballon gonflé à \(balloonTotal)… qui va le faire éclater ? 🎈"
        case .suddenDeath: return "Ne fais pas le plus petit total de la manche !"
        case .blackjack: return "Manche \(min(p + 1, 8))/8 — vise 21 pile (30 points), plus = 0 !"
        case .foxHunt:
            let steps = progress[player.id] ?? 0
            let start = player.id == foxId ? 0 : 17
            let target = GameEngine.boardOrder[(start + steps) % 20]
            if player.id == foxId {
                return "🦊 Tu es le RENARD : touche le \(target) pour avancer — boucle le tour complet pour t'échapper !"
            }
            let foxSteps = foxId.map { progress[$0] ?? 0 } ?? 0
            let foxTarget = GameEngine.boardOrder[foxSteps % 20]
            return "🐶 Chasseur : touche le \(target) pour avancer — le renard est sur le \(foxTarget), rattrape-le !"
        case .followLeader:
            if leaderId == player.id {
                return leaderTargetNumber == 0
                    ? "🎯 Tu es le CHEF : lance UNE fléchette pour fixer la cible, puis passe la main !"
                    : "Cible fixée — passe au joueur suivant, les autres doivent la copier !"
            }
            if leaderTargetNumber == 0 { return "En attente de la cible du chef…" }
            let lbl = leaderTargetMult == 3 ? "T\(leaderTargetNumber)" : (leaderTargetMult == 2 ? (leaderTargetNumber == 25 ? "BULL" : "D\(leaderTargetNumber)") : (leaderTargetNumber == 25 ? "25" : "S\(leaderTargetNumber)"))
            return "Copie EXACTEMENT la cible du chef : \(lbl)"
        case .bingo:
            let remaining = (bingoCards[player.id] ?? []).filter { (marks[player.id]?[$0] ?? 0) < 1 }.sorted()
            return "Ta carte — il te reste : \(remaining.map { "\($0)" }.joined(separator: " · "))"
        case .horseRace: return "Ton cheval : le \(assignedNumber[player.id] ?? 0) — touche-le pour avancer (double ×2, triple ×3), arrivée à 15 !"
        case .conquest: return "Touche un numéro libre 3 fois pour le conquérir — 10 territoires pour gagner !"
        case .nineLives:
            return p < GameEngine.clockTargets.count ? "Touche \(targetLabel(GameEngine.clockTargets[p])) — un tour sans toucher = une vie en moins (❤️×\(lives[player.id] ?? 0))" : nil
        case .shanghai20: return "Manche \(min(p + 1, 20))/20 — vise le \(min(p + 1, 20))"
        case .beyondTop: return "À battre : plus de \(knockTarget ?? 30) points ce tour, sinon une vie en moins !"
        case .englishCricket:
            return teamIndex(of: player) == battingSide
                ? "🏏 Ton camp est à la BATTE : dépasse 40 points ce tour pour marquer des runs !"
                : "🎯 Ton camp LANCE : vise le centre pour prendre des guichets (\(wicketsDown)/10) !"
        case .battleship:
            let sunkByMe = score(of: player)
            let mySunk = (bingoCards[player.id] ?? []).filter { (marks[player.id]?[$0] ?? 0) >= 1 }.count
            return "Bateaux adverses coulés : \(sunkByMe)/5 · Tes bateaux coulés : \(mySunk)/5 — vise les numéros !"
        case .bowling: return "Manche \(min(p + 1, 10))/10 — vise le \(min(p + 1, 10)) : simple 1 quille, double 2, triple 3 !"
        case .blindKiller:
            if eliminated.contains(player.id) { return "Éliminé 💀" }
            return isKiller[player.id] == true
                ? "Tu es KILLER 😈 (ton numéro : \(assignedNumber[player.id] ?? 0)) — vise les doubles des autres !"
                : "Ton numéro est SECRET ❓ — touche des doubles : si c'est le tien, tu deviens Killer !"
        case .wildCricket: return "🃏 JOKER de la manche : le \(wildNumber == 25 ? "BULL" : "\(wildNumber)") — le toucher marque sur ton premier numéro ouvert !"
        }
    }
}
