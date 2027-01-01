import SwiftUI

// MARK: - Déroulement d'une partie

extension GameEngine {

    /// Retour à l'écran de lancement : c'est là, et seulement là,
    /// que le Top 10 du jeu choisi s'affiche (jamais pendant la partie).
    func backToSetup() {
        scores = [:]; marks = [:]; progress = [:]; lives = [:]
        isKiller = [:]; assignedNumber = [:]; openedNumbers = [:]
        eliminated = []; finished = []
        ticOwners = []; knockTarget = nil; currentMission = nil
        treasureRound = 1
        scramPhase = 0; scramClosed = []; scramRound = 1
        hiddenTargets = []; ballHolder = nil
        balloonTotal = 0; balloonPopped = false
        roundTotals = [:]
        foxId = nil; leaderId = nil; leaderTargetNumber = 0; leaderTargetMult = 0
        bingoCards = [:]; conquestOwners = []
        battingSide = 0; wicketsDown = 0; inningsPlayed = 0
        currentIndex = 0
        dartsThisTurn = []
        winnerId = nil
        snapshots = []
        resetTurnTrackers()
        message = "Choisis un jeu et les joueurs, puis lance la partie."
    }

    func startMatch() {
        let l = lineup
        guard l.count >= mode.minPlayers else {
            message = mode.minPlayers == 1
                ? "Il faut au moins un joueur."
                : "Il faut au moins \(mode.minPlayers) joueurs pour \(mode.title)."
            return
        }
        if (mode == .freeze01 || mode == .x01Duo || mode == .cricketDuo) && (l.count < 4 || l.count % 2 != 0) {
            message = "\(mode.title) se joue en deux camps : 4, 6, 8 ou 10 joueurs (positions impaires contre paires)."
            return
        }
        scores = [:]; marks = [:]; progress = [:]; lives = [:]
        isKiller = [:]; assignedNumber = [:]; openedNumbers = [:]
        eliminated = []; finished = []
        ticOwners = []; knockTarget = nil; currentMission = nil
        treasureRound = 1
        scramPhase = 0; scramClosed = []; scramRound = 1
        hiddenTargets = []; ballHolder = nil
        balloonTotal = 0; balloonLimit = Int.random(in: 350...550); balloonPopped = false
        roundTotals = [:]
        foxId = nil; leaderId = nil; leaderTargetNumber = 0; leaderTargetMult = 0
        bingoCards = [:]; conquestOwners = []
        battingSide = 0; wicketsDown = 0; inningsPlayed = 0; wildNumber = 20
        currentIndex = 0
        dartsThisTurn = []
        winnerId = nil
        snapshots = []
        resetTurnTrackers()

        switch mode {
        case .x01:
            legStartScore = startScoreSetting
            for p in l { scores[p.id] = legStartScore }
            turnStartScore = legStartScore
        case .killer:
            let numbers = Array(1...20).shuffled()
            for (i, p) in l.enumerated() {
                scores[p.id] = 0; lives[p.id] = 3; isKiller[p.id] = false
                assignedNumber[p.id] = numbers[i % numbers.count]
            }
        case .knockout:
            for p in l { scores[p.id] = 0; lives[p.id] = 3 }
        case .ticTacToe:
            for p in l { scores[p.id] = 0 }
            ticTargets = [20, 19, 18, 17, 25, 16, 15, 14, 13]
            ticOwners = Array(repeating: nil, count: 9)
        case .treasure:
            for p in l { scores[p.id] = 0 }
            treasureHidden = Int.random(in: 1...20)
        case .cricket, .cutThroat:
            for p in l {
                scores[p.id] = 0; progress[p.id] = 0
                marks[p.id] = Dictionary(uniqueKeysWithValues: GameEngine.cricketNumbers.map { ($0, 0) })
            }
        case .tactics:
            for p in l {
                scores[p.id] = 0; progress[p.id] = 0
                marks[p.id] = Dictionary(uniqueKeysWithValues: GameEngine.tacticsTargets.map { ($0, 0) })
            }
        case .noScoreCricket:
            for p in l {
                scores[p.id] = 0; progress[p.id] = 0
                marks[p.id] = Dictionary(uniqueKeysWithValues: GameEngine.cricketNumbers.map { ($0, 0) })
            }
        case .hiddenCricket:
            hiddenTargets = Array((10...20).shuffled().prefix(6)).sorted(by: >) + [25]
            for p in l {
                scores[p.id] = 0; progress[p.id] = 0
                marks[p.id] = Dictionary(uniqueKeysWithValues: hiddenTargets.map { ($0, 0) })
            }
        case .splitScore:
            for p in l { scores[p.id] = 40; progress[p.id] = 0 }
        case .foxHunt:
            foxId = l[0].id
            for p in l { scores[p.id] = 0; progress[p.id] = 0 }
        case .followLeader:
            leaderId = l[0].id
            for p in l { scores[p.id] = 0; lives[p.id] = 3 }
        case .bingo:
            for p in l {
                scores[p.id] = 0
                bingoCards[p.id] = Set(Array((1...20).shuffled().prefix(6)))
                marks[p.id] = [:]
            }
        case .horseRace:
            let numbers = Array(1...20).shuffled()
            for (i, p) in l.enumerated() {
                scores[p.id] = 0
                assignedNumber[p.id] = numbers[i % numbers.count]
            }
        case .conquest:
            conquestOwners = Array(repeating: nil, count: 20)
            for p in l { scores[p.id] = 0; marks[p.id] = [:] }
        case .nineLives:
            for p in l { scores[p.id] = 0; progress[p.id] = 0; lives[p.id] = 3 }
        case .beyondTop:
            knockTarget = 30
            for p in l { scores[p.id] = 0; progress[p.id] = 0; lives[p.id] = 6 }
        case .grandPrix:
            legStartScore = startScoreSetting
            for p in l { scores[p.id] = legStartScore }
            turnStartScore = legStartScore
        case .blindKiller:
            let blindNumbers = Array(1...20).shuffled()
            for (i, p) in l.enumerated() {
                scores[p.id] = 0; lives[p.id] = 3; isKiller[p.id] = false
                assignedNumber[p.id] = blindNumbers[i % blindNumbers.count]
            }
        case .battleship:
            for p in l {
                scores[p.id] = 0
                bingoCards[p.id] = Set(Array((1...20).shuffled().prefix(5)))
                marks[p.id] = [:]
            }
        case .englishCricket:
            for p in l { scores[p.id] = 0; progress[p.id] = 0 }
        case .wildCricket:
            wildNumber = GameEngine.cricketNumbers.randomElement() ?? 20
            for p in l {
                scores[p.id] = 0; progress[p.id] = 0
                marks[p.id] = Dictionary(uniqueKeysWithValues: GameEngine.cricketNumbers.map { ($0, 0) })
            }
        case .freeze01:
            legStartScore = startScoreSetting
            for p in l { scores[p.id] = legStartScore }
            turnStartScore = legStartScore
        case .x01Duo:
            legStartScore = startScoreSetting
            for p in l { scores[p.id] = 0; progress[p.id] = 0 }
            scores[teamLeader(of: l[0]).id] = legStartScore
            scores[teamLeader(of: l[1]).id] = legStartScore
            turnStartScore = legStartScore
        case .cricketDuo:
            for p in l { scores[p.id] = 0; progress[p.id] = 0 }
            for leader in [l[0], l[1]] {
                marks[leader.id] = Dictionary(uniqueKeysWithValues: GameEngine.cricketNumbers.map { ($0, 0) })
            }
        default:
            for p in l { scores[p.id] = 0; progress[p.id] = 0 }
        }
        if mode == .funMission { drawMission() }
        message = "\(mode.title) — à \(l[0].name) de lancer !"
        onEvent?(.turnChanged(colorHex: l[0].colorHex))
    }

    func resetTurnTrackers() {
        turnPoints = 0
        turnBeds = []
        turnBest = 99
        turnHits = 0
        missionDone = false
        if let current = currentPlayer { turnStartScore = score(of: current) }
    }

    // MARK: Réception d'une fléchette

    func addDart(_ hit: DartHit) {
        guard legInProgress, let player = currentPlayer else { return }
        guard !eliminated.contains(player.id), !finished.contains(player.id) else { return }
        guard dartsThisTurn.count < 3 else { return }
        pushSnapshot()
        applyDart(hit, for: player)
        if winnerId != nil { return }
        if dartsThisTurn.count == 3 { endTurn() }
    }

    func applyDart(_ hit: DartHit, for player: Player) {
        let messageBefore = message
        dartsThisTurn.append(hit)
        if mode == .x01 || mode == .x01Duo || mode == .freeze01 || mode == .grandPrix {
            bumpStats(player, points: hit.points)
        }
        switch mode {
        case .x01: applyX01(hit, player)
        case .grandPrix: applyGrandPrix(hit, player)
        case .blindKiller: applyKiller(hit, player)
        case .battleship: applyBattleship(hit, player)
        case .bowling: applyBowling(hit, player)
        case .englishCricket: applyEnglishCricket(hit, player)
        case .wildCricket: applyWildCricket(hit, player)
        case .x01Duo: applyX01(hit, player)
        case .freeze01: applyFreeze(hit, player)
        case .cricketDuo: applyCricket(hit, player)
        case .cricket, .cutThroat: applyCricket(hit, player)
        case .countUp: scores[player.id, default: 0] += hit.points
        case .cricketCountUp:
            let target = GameEngine.cricketCountUpTargets[min(progress[player.id] ?? 0, 6)]
            if hit.number == target { scores[player.id, default: 0] += hit.points }
        case .eaglesEye:
            if hit.number == 25 { scores[player.id, default: 0] += hit.points }
        case .shootOut: applyShootOut(hit, player)
        case .halfIt: applySequence(hit, player, targets: GameEngine.halfItTargets)
        case .bermuda: applySequence(hit, player, targets: GameEngine.bermudaTargets)
        case .clock: applyClock(hit, player)
        case .shanghai: applyShanghai(hit, player)
        case .golf: applyGolf(hit, player)
        case .baseball:
            let inning = (progress[player.id] ?? 0) + 1
            if hit.number == inning { scores[player.id, default: 0] += hit.mult }
        case .allFives: break // compté en fin de tour
        case .killer: applyKiller(hit, player)
        case .knockout: break // compté en fin de tour
        case .ticTacToe: applyTicTacToe(hit, player)
        case .gotcha: applyGotcha(hit, player)
        case .funMission: checkMissionDart(hit, player)
        case .treasure: applyTreasure(hit, player)
        case .tactics: applyTactics(hit, player)
        case .survivor: applySurvivor(hit, player)
        case .scram: applyScram(hit, player)
        case .noScoreCricket: applyNoScoreCricket(hit, player)
        case .hiddenCricket: applyCricket(hit, player, numbers: hiddenTargets.isEmpty ? GameEngine.cricketNumbers : hiddenTargets)
        case .multipleCountUp:
            let dartIndex = dartsThisTurn.count  // 1, 2 puis 3 (fléchette déjà ajoutée)
            scores[player.id, default: 0] += hit.points * dartIndex
        case .lowScore:
            scores[player.id, default: 0] += hit.mult == 0 ? 60 : hit.points
        case .splitScore: applySequence(hit, player, targets: GameEngine.halfItTargets)
        case .golf18: applyGolf(hit, player)
        case .football: applyFootball(hit, player)
        case .luckyBalloon: applyBalloon(hit, player)
        case .suddenDeath: break // compté en fin de manche
        case .blackjack: break // compté en fin de tour
        case .foxHunt: applyFoxHunt(hit, player)
        case .followLeader: applyFollowLeader(hit, player)
        case .bingo: applyBingo(hit, player)
        case .horseRace: applyHorseRace(hit, player)
        case .conquest: applyConquest(hit, player)
        case .nineLives: applyClock(hit, player)
        case .shanghai20: applyShanghai(hit, player)
        case .beyondTop: break // compté en fin de tour
        }
        if winnerId == nil && message == messageBefore {
            message = "\(player.name) : \(hit.label)."
        }
    }

    func bumpStats(_ player: Player, points: Int) {
        if let idx = players.firstIndex(where: { $0.id == player.id }) {
            players[idx].dartsThrown += 1
            players[idx].totalPoints += points
        }
    }

    // MARK: X01

    func applyX01(_ hit: DartHit, _ player: Player) {
        let key = mode == .x01Duo ? teamLeader(of: player).id : player.id
        let remaining = score(of: player) - hit.points
        if remaining < 0 || remaining == 1 || (remaining == 0 && !hit.isDouble) {
            scores[key] = turnStartScore
            message = "BUST pour \(player.name) ! Score remis à \(turnStartScore)."
            onEvent?(.bust)
            endTurn()
            return
        }
        scores[key] = remaining
        if remaining == 0 {
            finishMatch(winner: player, text: "🏆 \(player.name) gagne la partie de \(mode.title) !")
        }
    }

    // MARK: Grand Prix (double entrée)

    func applyGrandPrix(_ hit: DartHit, _ player: Player) {
        var opened = openedNumbers[player.id] ?? []
        if !opened.contains(1) {
            guard hit.isDouble else {
                message = "🎬 Double entrée : il faut un DOUBLE pour commencer à marquer, \(player.name) !"
                return
            }
            opened.insert(1)
            openedNumbers[player.id] = opened
            message = "🎬 \(player.name) entre en jeu avec un double !"
        }
        applyX01(hit, player)
    }

    // MARK: Bataille Navale

    func applyBattleship(_ hit: DartHit, _ player: Player) {
        guard let myIdx = lineup.firstIndex(where: { $0.id == player.id }), lineup.count >= 2 else { return }
        let opponent = lineup[(myIdx + 1) % lineup.count]
        guard let ships = bingoCards[opponent.id], ships.contains(hit.number) else {
            message = "💦 Dans l'eau pour \(player.name) !"
            return
        }
        var oppMarks = marks[opponent.id] ?? [:]
        guard (oppMarks[hit.number] ?? 0) < 1 else {
            message = "Ce bateau est déjà coulé !"
            return
        }
        oppMarks[hit.number] = 1
        marks[opponent.id] = oppMarks
        let sunk = ships.filter { (marks[opponent.id]?[$0] ?? 0) >= 1 }.count
        scores[player.id] = sunk
        onEvent?(.oneEighty)
        if sunk >= ships.count {
            finishMatch(winner: player, text: "🚢🏆 \(player.name) coule les 5 bateaux adverses et gagne la Bataille Navale !")
        } else {
            message = "💥 TOUCHÉ ! \(player.name) coule un bateau (\(sunk)/5) !"
        }
    }

    // MARK: Bowling

    func applyBowling(_ hit: DartHit, _ player: Player) {
        let frame = (progress[player.id] ?? 0) + 1
        guard hit.number == frame else { return }
        turnPoints = min(10, turnPoints + hit.mult)
    }

    // MARK: Cricket Anglais

    func applyEnglishCricket(_ hit: DartHit, _ player: Player) {
        // Le camp qui lance ne marque pas de runs : seuls ses centres
        // prennent des guichets. Les runs du camp à la batte sont
        // comptés en fin de tour.
        guard teamIndex(of: player) != battingSide else { return }
        if hit.number == 25 {
            wicketsDown += hit.mult
            message = "🎯 Guichet pour le camp de \(player.name) ! (\(min(wicketsDown, 10))/10)"
            if wicketsDown >= 10 { onEvent?(.oneEighty) }
        }
    }

    // MARK: Cricket Joker

    func applyWildCricket(_ hit: DartHit, _ player: Player) {
        if hit.number == wildNumber {
            let myMarks = marks[player.id] ?? [:]
            if let target = GameEngine.cricketNumbers.first(where: { (myMarks[$0] ?? 0) < 3 }) {
                let fake = DartHit(label: hit.label, points: 0, isDouble: hit.isDouble, number: target, mult: hit.mult)
                message = "🃏 JOKER ! La marque de \(player.name) part sur le \(target == 25 ? "BULL" : "\(target)") !"
                applyCricket(fake, player)
                return
            }
        }
        applyCricket(hit, player)
    }

    // MARK: Freeze 01 (équipes)

    func applyFreeze(_ hit: DartHit, _ player: Player) {
        let remaining = score(of: player) - hit.points
        if remaining < 0 || remaining == 1 || (remaining == 0 && !hit.isDouble) {
            scores[player.id] = turnStartScore
            message = "BUST pour \(player.name) ! Score remis à \(turnStartScore)."
            onEvent?(.bust)
            endTurn()
            return
        }
        if remaining == 0 {
            if isFrozen(player) {
                scores[player.id] = turnStartScore
                message = "❄️ \(player.name) était GELÉ : sortie refusée, tour annulé (score remis à \(turnStartScore)) !"
                onEvent?(.bust)
                endTurn()
                return
            }
            scores[player.id] = 0
            let team = teamIndex(of: player) + 1
            finishMatch(winner: player, text: "🏆 \(player.name) sort et fait gagner l'ÉQUIPE \(team) au Freeze 01 !")
            return
        }
        scores[player.id] = remaining
    }

    // MARK: Cricket

    func applyCricket(_ hit: DartHit, _ player: Player, numbers: [Int] = GameEngine.cricketNumbers) {
        guard numbers.contains(hit.number) else { return }
        let n = hit.number
        let myKey = marksKey(for: player)
        var myMarks = marks[myKey] ?? [:]
        let before = myMarks[n] ?? 0
        let total = before + hit.mult
        myMarks[n] = min(3, total)
        marks[myKey] = myMarks
        let excess = total - 3
        if excess > 0 {
            let value = excess * n
            if mode == .cricket || mode == .hiddenCricket || mode == .cricketDuo {
                let someoneOpen = lineup.contains { other in
                    let otherKey = marksKey(for: other)
                    return otherKey != myKey && (marks[otherKey]?[n] ?? 0) < 3
                }
                if someoneOpen { scores[myKey, default: 0] += value }
            } else {
                for other in lineup where other.id != player.id && (marks[other.id]?[n] ?? 0) < 3 {
                    scores[other.id, default: 0] += value
                }
            }
        }
        // Victoire ? Tout fermé + score gagnant.
        let allClosed = numbers.allSatisfy { (marks[myKey]?[$0] ?? 0) >= 3 }
        if allClosed {
            let myScore = score(of: player)
            let others = lineup.filter { $0.id != player.id }.map { score(of: $0) }
            if mode == .cricket || mode == .hiddenCricket || mode == .cricketDuo, others.allSatisfy({ myScore >= $0 }) {
                finishMatch(winner: player, text: "🏆 \(player.name) ferme tout et gagne le Cricket !")
            }
            if mode == .cutThroat, others.allSatisfy({ myScore <= $0 }) {
                finishMatch(winner: player, text: "🏆 \(player.name) ferme tout et gagne le Cut-Throat !")
            }
        }
    }

    // MARK: Tactics (Cricket XXL)

    func applyTactics(_ hit: DartHit, _ player: Player) {
        var keys: [Int] = []
        if GameEngine.tacticsTargets.contains(hit.number) { keys.append(hit.number) }
        if hit.mult == 2 { keys.append(-1) }
        if hit.mult == 3 { keys.append(-2) }
        guard !keys.isEmpty else { return }
        for key in keys {
            var myMarks = marks[player.id] ?? [:]
            let before = myMarks[key] ?? 0
            let total = before + hit.mult
            myMarks[key] = min(3, total)
            marks[player.id] = myMarks
            let excess = total - 3
            if excess > 0 {
                let unit = key > 0 ? key : hit.number
                let someoneOpen = lineup.contains { other in
                    other.id != player.id && (marks[other.id]?[key] ?? 0) < 3
                }
                if someoneOpen { scores[player.id, default: 0] += excess * unit }
            }
        }
        let allClosed = GameEngine.tacticsTargets.allSatisfy { (marks[player.id]?[$0] ?? 0) >= 3 }
        if allClosed {
            let myScore = score(of: player)
            let others = lineup.filter { $0.id != player.id }.map { score(of: $0) }
            if others.allSatisfy({ myScore >= $0 }) {
                finishMatch(winner: player, text: "🏆 \(player.name) ferme tout et gagne le Tactics !")
            }
        }
    }

    // MARK: Survivor

    func applySurvivor(_ hit: DartHit, _ player: Player) {
        scores[player.id, default: 0] += hit.points
        if hit.number == 25 {
            let penalty = hit.mult == 2 ? 20 : 10
            for other in lineup where other.id != player.id {
                scores[other.id, default: 0] -= penalty
            }
            message = "💣 \(player.name) touche le centre : −\(penalty) pour tous les adversaires !"
        }
    }

    // MARK: Scram

    func applyScram(_ hit: DartHit, _ player: Player) {
        if scramPhase == 0 {
            if hit.number > 0 { scramClosed.insert(hit.number) }
        } else if !scramClosed.contains(hit.number) {
            scores[player.id, default: 0] += hit.points
        }
    }

    // MARK: Shoot Out

    func applyShootOut(_ hit: DartHit, _ player: Player) {
        guard hit.number > 0 else { return }
        var opened = openedNumbers[player.id] ?? []
        guard !opened.contains(hit.number) else { return }
        opened.insert(hit.number)
        openedNumbers[player.id] = opened
        scores[player.id, default: 0] += hit.number * opened.count
    }

    // MARK: Séquences à cibles (Half-It, Bermuda)

    func dartScores(_ hit: DartHit, target code: Int) -> Int {
        switch code {
        case -1: return hit.mult == 2 ? hit.points : 0
        case -2: return hit.mult == 3 ? hit.points : 0
        case -3: return (hit.number == 25 && hit.mult == 1) ? 25 : 0
        case -4: return (hit.number == 25 && hit.mult == 2) ? 50 : 0
        case 25: return hit.number == 25 ? hit.points : 0
        default: return hit.number == code ? hit.points : 0
        }
    }

    func applySequence(_ hit: DartHit, _ player: Player, targets: [Int]) {
        let p = progress[player.id] ?? 0
        guard p < targets.count else { return }
        let gained = dartScores(hit, target: targets[p])
        if gained > 0 {
            scores[player.id, default: 0] += gained
            turnPoints += gained
        }
    }

    // MARK: Horloge

    func applyClock(_ hit: DartHit, _ player: Player) {
        let p = progress[player.id] ?? 0
        guard p < GameEngine.clockTargets.count else { return }
        if hit.number == GameEngine.clockTargets[p] {
            progress[player.id] = p + 1
            scores[player.id] = p + 1
            turnHits += 1
            if p + 1 == GameEngine.clockTargets.count {
                finishMatch(winner: player, text: "🏆 \(player.name) boucle l'horloge en premier !")
            }
        }
    }

    // MARK: Shanghai

    func applyShanghai(_ hit: DartHit, _ player: Player) {
        let round = (progress[player.id] ?? 0) + 1
        if hit.number == round {
            scores[player.id, default: 0] += hit.points
            turnBeds.insert(hit.mult)
            if turnBeds == [1, 2, 3] {
                finishMatch(winner: player, text: "🎉 SHANGHAI pour \(player.name) ! Victoire immédiate !")
                onEvent?(.oneEighty)
            }
        }
    }

    // MARK: Golf

    func applyGolf(_ hit: DartHit, _ player: Player) {
        let hole = (progress[player.id] ?? 0) + 1
        guard hit.number == hole else { return }
        let strokes: Int
        switch hit.mult {
        case 3: strokes = 1
        case 2: strokes = 2
        default: strokes = 3
        }
        turnBest = min(turnBest, strokes)
    }

    // MARK: Killer

    func applyKiller(_ hit: DartHit, _ player: Player) {
        guard hit.mult == 2 else { return }  // seuls les doubles comptent
        let myNumber = assignedNumber[player.id] ?? -1
        if hit.number == myNumber {
            if isKiller[player.id] == true {
                loseLife(player, by: player)
            } else {
                isKiller[player.id] = true
                message = "😈 \(player.name) devient KILLER !"
                onEvent?(.oneEighty)
            }
            return
        }
        guard isKiller[player.id] == true else { return }
        if let victim = lineup.first(where: { assignedNumber[$0.id] == hit.number && !eliminated.contains($0.id) }) {
            loseLife(victim, by: player)
        }
    }

    func loseLife(_ victim: Player, by attacker: Player) {
        lives[victim.id] = (lives[victim.id] ?? 0) - 1
        if (lives[victim.id] ?? 0) <= 0 {
            eliminated.insert(victim.id)
            message = "💀 \(victim.name) est éliminé par \(attacker.name) !"
            checkLastStanding()
        } else {
            message = "💥 \(victim.name) perd une vie (plus que \(lives[victim.id] ?? 0)) !"
        }
    }

    func checkLastStanding() {
        let alive = lineup.filter { !eliminated.contains($0.id) }
        if alive.count == 1, let winner = alive.first {
            finishMatch(winner: winner, text: "🏆 \(winner.name) est le dernier vivant !")
        }
    }

    // MARK: Morpion

    func applyTicTacToe(_ hit: DartHit, _ player: Player) {
        guard let idx = ticTargets.firstIndex(of: hit.number),
              idx < ticOwners.count, ticOwners[idx] == nil else { return }
        ticOwners[idx] = player.id
        scores[player.id] = ticOwners.filter { $0 == player.id }.count
        let lines = [[0,1,2],[3,4,5],[6,7,8],[0,3,6],[1,4,7],[2,5,8],[0,4,8],[2,4,6]]
        for line in lines where line.allSatisfy({ ticOwners[$0] == player.id }) {
            finishMatch(winner: player, text: "🏆 \(player.name) aligne 3 cases et gagne le Morpion !")
            return
        }
        if ticOwners.allSatisfy({ $0 != nil }) {
            let counts = lineup.map { p in (player: p, n: ticOwners.filter { owner in owner == p.id }.count) }
            if let best = counts.max(by: { $0.n < $1.n }), counts.filter({ $0.n == best.n }).count == 1 {
                finishMatch(winner: best.player, text: "🏆 Grille pleine : \(best.player.name) a le plus de cases !")
            } else {
                message = "Grille pleine, égalité ! Relance une partie."
                winnerId = lineup.first?.id  // clôt la partie sans vainqueur net
            }
        }
    }

    // MARK: Gotcha

    func applyGotcha(_ hit: DartHit, _ player: Player) {
        let goal = 301
        let newTotal = score(of: player) + hit.points
        if newTotal > goal {
            scores[player.id] = turnStartScore
            message = "BUST pour \(player.name) ! Retour à \(turnStartScore)."
            onEvent?(.bust)
            endTurn()
            return
        }
        scores[player.id] = newTotal
        if newTotal == goal {
            finishMatch(winner: player, text: "🏆 \(player.name) atteint 301 pile et gagne le Gotcha !")
            return
        }
        if newTotal > 0 {
            for other in lineup where other.id != player.id && score(of: other) == newTotal {
                scores[other.id] = 0
                message = "🎯 GOTCHA ! \(player.name) tombe sur le total de \(other.name) : il repart à 0 !"
            }
        }
    }

    // MARK: Chasse au trésor

    func applyTreasure(_ hit: DartHit, _ player: Player) {
        if hit.number == treasureHidden {
            scores[player.id, default: 0] += 1
            onEvent?(.oneEighty)
            if score(of: player) >= 3 {
                finishMatch(winner: player, text: "🏆 \(player.name) trouve 3 trésors et gagne la chasse !")
                return
            }
            treasureRound += 1
            if treasureRound > 10 {
                let best = lineup.max(by: { score(of: $0) < score(of: $1) })
                if let best { finishMatch(winner: best, text: "🏆 Fin de la chasse : \(best.name) a le plus de trésors !") }
                return
            }
            treasureHidden = Int.random(in: 1...20)
            message = "💰 \(player.name) trouve le trésor ! Nouveau trésor caché (manche \(treasureRound))…"
            return
        }
        // Indice de chaleur sur l'ordre circulaire de la cible.
        let order = [20, 1, 18, 4, 13, 6, 10, 15, 2, 17, 3, 19, 7, 16, 8, 11, 14, 9, 12, 5]
        if hit.number >= 1, hit.number <= 20,
           let hi = order.firstIndex(of: hit.number), let ti = order.firstIndex(of: treasureHidden) {
            let d = min(abs(hi - ti), 20 - abs(hi - ti))
            let hint = d <= 1 ? "🔥 BRÛLANT" : (d <= 3 ? "🌡️ Tiède" : "❄️ Glacial")
            message = "\(player.name) : \(hit.label)… \(hint) !"
        } else {
            message = "\(player.name) : \(hit.label)… ❓ Aucun indice."
        }
    }

    // MARK: Cricket Sans Points

    func applyNoScoreCricket(_ hit: DartHit, _ player: Player) {
        guard GameEngine.cricketNumbers.contains(hit.number) else { return }
        let n = hit.number
        var myMarks = marks[player.id] ?? [:]
        myMarks[n] = min(3, (myMarks[n] ?? 0) + hit.mult)
        marks[player.id] = myMarks
        if GameEngine.cricketNumbers.allSatisfy({ (marks[player.id]?[$0] ?? 0) >= 3 }) {
            finishMatch(winner: player, text: "🏆 \(player.name) ferme les 7 cibles en premier et gagne le Cricket Sans Points !")
        }
    }

    // MARK: Football

    func applyFootball(_ hit: DartHit, _ player: Player) {
        if hit.number == 25 {
            if ballHolder != player.id {
                ballHolder = player.id
                message = "⚽ \(player.name) prend le ballon !"
            }
            return
        }
        guard ballHolder == player.id, hit.mult == 2 else { return }
        scores[player.id, default: 0] += 1
        message = "⚽ BUT pour \(player.name) ! (\(score(of: player))/5)"
        onEvent?(.oneEighty)
        if score(of: player) >= 5 {
            finishMatch(winner: player, text: "🏆 \(player.name) marque 5 buts et gagne le Football !")
        }
    }

    // MARK: Lucky Balloon

    func applyBalloon(_ hit: DartHit, _ player: Player) {
        guard !balloonPopped else { return }
        balloonTotal += hit.points
        if balloonTotal >= balloonLimit {
            balloonPopped = true
            message = "🎈💥 BOUM ! \(player.name) fait éclater le ballon à \(balloonTotal) points !"
            onEvent?(.bust)
        } else {
            message = "🎈 Le ballon gonfle… \(balloonTotal) points."
        }
    }

    // MARK: Chasse au Renard

    func applyFoxHunt(_ hit: DartHit, _ player: Player) {
        let isFox = player.id == foxId
        let start = isFox ? 0 : 17
        let steps = progress[player.id] ?? 0
        let target = GameEngine.boardOrder[(start + steps) % 20]
        guard hit.number == target else { return }
        let newSteps = steps + 1
        progress[player.id] = newSteps
        scores[player.id] = newSteps
        if isFox {
            if newSteps >= 21 {
                finishMatch(winner: player, text: "🦊 \(player.name) boucle le tour complet et s'échappe : le renard gagne !")
            } else {
                message = "🦊 Le renard avance sur le \(GameEngine.boardOrder[newSteps % 20])…"
            }
        } else {
            let foxSteps = foxId.map { progress[$0] ?? 0 } ?? 0
            if newSteps - 3 >= foxSteps, let fox = lineup.first(where: { $0.id == foxId }) {
                finishMatch(winner: player, text: "🐶 \(player.name) rattrape le renard \(fox.name) : attrapé !")
            } else {
                message = "🐶 \(player.name) avance sur le \(GameEngine.boardOrder[(start + newSteps) % 20])…"
            }
        }
    }

    // MARK: Suis le Chef

    func applyFollowLeader(_ hit: DartHit, _ player: Player) {
        if leaderTargetNumber == 0 {
            if player.id == leaderId, hit.number > 0 {
                leaderTargetNumber = hit.number
                leaderTargetMult = hit.mult
                message = "🎯 Le chef fixe la cible : \(hit.label) — aux autres de copier !"
            }
            return
        }
        guard player.id != leaderId else { return }
        if hit.number == leaderTargetNumber, hit.mult == leaderTargetMult {
            missionDone = true
            leaderId = player.id
            leaderTargetNumber = 0
            leaderTargetMult = 0
            message = "✅ \(player.name) copie la cible et devient le CHEF ! Fixe une nouvelle cible avec ta prochaine fléchette."
            onEvent?(.oneEighty)
        }
    }

    // MARK: Bingo

    func applyBingo(_ hit: DartHit, _ player: Player) {
        guard let card = bingoCards[player.id], card.contains(hit.number) else { return }
        var myMarks = marks[player.id] ?? [:]
        guard (myMarks[hit.number] ?? 0) < 1 else { return }
        myMarks[hit.number] = 1
        marks[player.id] = myMarks
        let found = card.filter { (marks[player.id]?[$0] ?? 0) >= 1 }.count
        scores[player.id] = found
        if found >= card.count {
            finishMatch(winner: player, text: "🏆 BINGO ! \(player.name) complète sa carte en premier !")
            onEvent?(.oneEighty)
        } else {
            message = "🟩 \(player.name) coche le \(hit.number) (\(found)/\(card.count)) !"
        }
    }

    // MARK: Course de Chevaux

    func applyHorseRace(_ hit: DartHit, _ player: Player) {
        guard hit.number == (assignedNumber[player.id] ?? -1) else { return }
        let total = score(of: player) + hit.mult
        scores[player.id] = total
        if total >= 15 {
            finishMatch(winner: player, text: "🐴🏆 Le cheval de \(player.name) franchit la ligne : \(total) cases !")
            onEvent?(.oneEighty)
        } else {
            message = "🐴 \(player.name) avance à \(total)/15 cases."
        }
    }

    // MARK: Conquête

    func applyConquest(_ hit: DartHit, _ player: Player) {
        guard hit.number >= 1, hit.number <= 20 else { return }
        let idx = hit.number - 1
        guard idx < conquestOwners.count, conquestOwners[idx] == nil else { return }
        var myMarks = marks[player.id] ?? [:]
        let total = min(3, (myMarks[hit.number] ?? 0) + hit.mult)
        myMarks[hit.number] = total
        marks[player.id] = myMarks
        guard total >= 3 else { return }
        conquestOwners[idx] = player.id
        let owned = conquestOwners.filter { $0 == player.id }.count
        scores[player.id] = owned
        onEvent?(.oneEighty)
        if owned >= 10 {
            finishMatch(winner: player, text: "🏆 \(player.name) conquiert 10 territoires et gagne la Conquête !")
            return
        }
        if conquestOwners.allSatisfy({ $0 != nil }) {
            let counts = lineup.map { pl in (player: pl, n: conquestOwners.filter { $0 == pl.id }.count) }
            if let best = counts.max(by: { $0.n < $1.n }), counts.filter({ $0.n == best.n }).count == 1 {
                finishMatch(winner: best.player, text: "🏆 Tous les territoires sont pris : \(best.player.name) en a le plus (\(best.n)) !")
            } else {
                message = "Tous les territoires sont pris, égalité en tête ! Relance une partie."
                winnerId = lineup.first?.id
            }
            return
        }
        message = "🏳️ \(player.name) conquiert le \(hit.number) (\(owned) territoire(s)) !"
    }

    // MARK: Fun Mission

    func drawMission() {
        let pool: [Mission] = [
            Mission(kind: "hitDouble", param: 0, label: "Touche un DOUBLE"),
            Mission(kind: "hitTriple", param: 0, label: "Touche un TRIPLE"),
            Mission(kind: "hitBull", param: 0, label: "Touche le centre (25 ou BULL)"),
            Mission(kind: "hitEven", param: 0, label: "Touche un numéro PAIR"),
            Mission(kind: "hitOdd", param: 0, label: "Touche un numéro IMPAIR"),
            Mission(kind: "scoreTurn", param: 40, label: "Marque au moins 40 points dans ton tour"),
            Mission(kind: "scoreTurn", param: 60, label: "Marque au moins 60 points dans ton tour"),
            Mission(kind: "scoreTurn", param: 80, label: "Marque au moins 80 points dans ton tour"),
            Mission(kind: "sameNumber", param: 0, label: "Touche deux fois le même numéro dans ton tour"),
        ]
        var mission = pool.randomElement() ?? pool[0]
        if Int.random(in: 0...3) == 0 {
            let n = Int.random(in: 1...20)
            mission = Mission(kind: "hitNumber", param: n, label: "Touche le \(n)")
        }
        currentMission = mission
        missionDone = false
    }

    func checkMissionDart(_ hit: DartHit, _ player: Player) {
        guard let mission = currentMission, !missionDone else { return }
        switch mission.kind {
        case "hitDouble": if hit.mult == 2 { missionDone = true }
        case "hitTriple": if hit.mult == 3 { missionDone = true }
        case "hitBull": if hit.number == 25 { missionDone = true }
        case "hitNumber": if hit.number == mission.param { missionDone = true }
        case "hitEven": if hit.number >= 1, hit.number <= 20, hit.number % 2 == 0 { missionDone = true }
        case "hitOdd": if hit.number >= 1, hit.number <= 20, hit.number % 2 == 1 { missionDone = true }
        default: break
        }
        if missionDone { message = "⭐ Mission réussie pour \(player.name) !" }
    }
}
