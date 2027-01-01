import SwiftUI

// MARK: - Démarrage d'une partie et routage des fléchettes

extension GameEngine {

    func startMatch() {
        let l = lineup
        guard !l.isEmpty else {
            message = "Choisis au moins un joueur dans l'onglet Joueurs."
            return
        }
        if (mode == .freeze01 || mode == .x01Duo || mode == .cricketDuo) && (l.count < 4 || l.count % 2 != 0) {
            message = "\(mode.title) se joue en deux camps : 4, 6, 8 ou 10 joueurs (positions impaires contre paires)."
            return
        }
        if l.count < mode.minPlayers {
            message = "\(mode.title) demande au moins \(mode.minPlayers) joueurs."
            return
        }
        if l.count > 10 {
            message = "10 joueurs maximum."
            return
        }

        legStartScore = startScoreSetting
        scores = [:]
        marks = [:]
        progress = [:]
        lives = [:]
        isKiller = [:]
        assignedNumber = [:]
        openedNumbers = [:]
        eliminated = []
        finished = []
        ticTargets = []
        ticOwners = []
        knockTarget = nil
        currentMission = nil
        treasureRound = 1
        scramPhase = 0
        scramClosed = []
        scramRound = 1
        hiddenTargets = []
        ballHolder = nil
        balloonTotal = 0
        balloonLimit = Int.random(in: 300...700)
        balloonPopped = false
        roundTotals = [:]
        foxId = nil
        leaderId = nil
        leaderTargetNumber = 0
        leaderTargetMult = 0
        bingoCards = [:]
        conquestOwners = Array(repeating: nil, count: 20)
        battingSide = 0
        wicketsDown = 0
        inningsPlayed = 0
        wildNumber = 20
        snapshots = []
        winnerId = nil
        currentIndex = 0
        dartsThisTurn = []
        turnStartScore = legStartScore
        turnPoints = 0
        turnBeds = []
        turnBest = 99
        turnHits = 0
        missionDone = false

        for p in l {
            scores[p.id] = 0
            progress[p.id] = 0
            marks[p.id] = [:]
        }
        switch mode {
        case .x01, .freeze01, .grandPrix:
            for p in l { scores[p.id] = legStartScore }
        case .x01Duo:
            for p in [l[0], l[1]] { scores[p.id] = legStartScore }
        case .gotcha:
            for p in l { scores[p.id] = 0 }
        case .killer, .blindKiller:
            var numbers = Array(1...20).shuffled()
            for p in l {
                lives[p.id] = 3
                assignedNumber[p.id] = numbers.popLast() ?? 20
                isKiller[p.id] = false
            }
        case .knockout, .followLeader:
            for p in l { lives[p.id] = 3 }
        case .beyondTop:
            for p in l { lives[p.id] = 6 }
            knockTarget = 30
        case .nineLives:
            for p in l { lives[p.id] = 3 }
        case .splitScore:
            for p in l { scores[p.id] = 40 }
        case .ticTacToe:
            ticTargets = Array(1...20).shuffled().prefix(8).map { $0 } + [25]
            ticOwners = Array(repeating: nil, count: 9)
        case .funMission:
            currentMission = makeMission()
        case .treasure:
            treasureHidden = Int.random(in: 1...20)
        case .hiddenCricket:
            hiddenTargets = Array(Array(10...20).shuffled().prefix(6)) + [25]
        case .foxHunt:
            foxId = l[0].id
        case .followLeader:
            leaderId = l[0].id
        case .bingo, .battleship:
            for p in l { bingoCards[p.id] = Set(Array(1...20).shuffled().prefix(6)) }
            if mode == .battleship {
                for p in l { bingoCards[p.id] = Set(Array(1...20).shuffled().prefix(5)) }
            }
        case .horseRace:
            var nums = Array(1...20).shuffled()
            for p in l { assignedNumber[p.id] = nums.popLast() ?? 20 }
        case .englishCricket:
            battingSide = 0
        default:
            break
        }

        if let first = l.first {
            message = "🎯 \(mode.title) — à \(first.name) de commencer !"
            onEvent?(.turnChanged(colorHex: first.colorHex))
        }
    }
    /// Point d'entrée de chaque fléchette (cible Bluetooth ou saisie manuelle).
    func addDart(_ hit: DartHit) {
        guard legInProgress, let player = currentPlayer else { return }
        if finished.contains(player.id) || eliminated.contains(player.id) {
            endTurnFromBoard()
            return
        }
        if dartsThisTurn.count >= 3 { return }
        pushSnapshot()
        dartsThisTurn.append(hit)

        // Suivi des statistiques du 501 pour la moyenne
        if mode == .x01 {
            if let idx = players.firstIndex(where: { $0.id == player.id }) {
                players[idx].dartsThrown += 1
                players[idx].totalPoints += hit.points
            }
        }

        switch mode {
        case .x01: applyX01(hit, player)
        case .cricket, .noScoreCricket, .hiddenCricket, .cricketDuo, .wildCricket: applyCricket(hit, player)
        case .tactics: applyTactics(hit, player)
        case .cutThroat: applyCutThroat(hit, player)
        case .countUp, .multipleCountUp, .lowScore: applyCountUpFamily(hit, player)
        case .cricketCountUp: applyCricketCountUp(hit, player)
        case .eaglesEye: applyEaglesEye(hit, player)
        case .shootOut: applyShootOut(hit, player)
        case .halfIt, .bermuda, .splitScore: applyHalving(hit, player)
        case .clock: applyClock(hit, player)
        case .shanghai, .shanghai20: applyShanghai(hit, player)
        case .killer: applyKiller(hit, player, blind: false)
        case .blindKiller: applyKiller(hit, player, blind: true)
        case .golf, .golf18: applyGolf(hit, player)
        case .baseball: applyBaseball(hit, player)
        case .allFives: applyAllFives(hit, player)
        case .scram: applyScram(hit, player)
        case .ticTacToe: applyTicTacToe(hit, player)
        case .knockout: applyKnockout(hit, player)
        case .gotcha: applyGotcha(hit, player)
        case .funMission: applyFunMission(hit, player)
        case .treasure: applyTreasure(hit, player)
        case .survivor: applySurvivor(hit, player)
        case .football: applyFootball(hit, player)
        case .luckyBalloon: applyLuckyBalloon(hit, player)
        case .suddenDeath: applySuddenDeath(hit, player)
        case .blackjack: applyBlackjack(hit, player)
        case .foxHunt: applyFoxHunt(hit, player)
        case .followLeader: applyFollowLeader(hit, player)
        case .bingo: applyBingo(hit, player)
        case .horseRace: applyHorseRace(hit, player)
        case .conquest: applyConquest(hit, player)
        case .nineLives: applyNineLives(hit, player)
        case .beyondTop: applyBeyondTop(hit, player)
        case .freeze01: applyFreeze(hit, player)
        case .x01Duo: applyX01Duo(hit, player)
        case .grandPrix: applyGrandPrix(hit, player)
        case .englishCricket: applyEnglishCricket(hit, player)
        case .battleship: applyBattleship(hit, player)
        case .bowling: applyBowling(hit, player)
        }

        // Manche terminée pour les jeux à étapes (Count-Up et famille)
        let steps = stepsCount(for: mode)
        if steps > 0, winnerId == nil, (progress[player.id] ?? 0) >= steps,
           !finished.contains(player.id) {
            finished.insert(player.id)
            if finished.count == lineup.count {
                finishMatchByScore(lowestWins: mode == .golf || mode == .golf18 || mode == .lowScore || mode == .cutThroat)
            } else {
                message = "✅ \(player.name) a terminé ses \(steps) manches."
            }
        }

        if dartsThisTurn.count == 3, winnerId == nil { endTurn() }
    }
    // MARK: X01 et variantes

    /// X01 classique : descente, bust, sortie en double. 180 = événement Hue.
    func applyX01(_ hit: DartHit, _ player: Player) {
        let remaining = score(of: player)
        let newScore = remaining - hit.points
        if newScore < 0 || newScore == 1 || (newScore == 0 && !hit.isDouble) {
            onEvent?(.bust)
            scores[player.id] = turnStartScore
            message = "💥 BUST pour \(player.name) ! Retour à \(turnStartScore)."
            dartsThisTurn = [DartHit](repeating: .miss, count: 3)
            return
        }
        scores[player.id] = newScore
        if newScore == 0 {
            finishMatch(winner: player)
            return
        }
        if dartsThisTurn.count == 3 {
            let total = dartsThisTurn.reduce(0) { $0 + $1.points }
            if total == 180 { onEvent?(.oneEighty) }
            message = "\(player.name) marque \(total). Reste \(newScore)."
        }
    }

    /// Freeze 01 : X01 individuel, mais la sortie est refusée si le joueur
    /// est GELÉ (reste du partenaire >= total des adversaires).
    func applyFreeze(_ hit: DartHit, _ player: Player) {
        let frozen = isFrozen(player)
        let remaining = score(of: player)
        let newScore = remaining - hit.points
        if newScore < 0 || newScore == 1 || (newScore == 0 && !hit.isDouble) || (newScore == 0 && frozen) {
            onEvent?(.bust)
            scores[player.id] = turnStartScore
            message = newScore == 0 && frozen
                ? "❄️ \(player.name) était GELÉ : sortie refusée, retour à \(turnStartScore)."
                : "💥 BUST pour \(player.name) ! Retour à \(turnStartScore)."
            dartsThisTurn = [DartHit](repeating: .miss, count: 3)
            return
        }
        scores[player.id] = newScore
        if newScore == 0 {
            finishMatch(winner: player)
            return
        }
        if dartsThisTurn.count == 3 {
            let total = dartsThisTurn.reduce(0) { $0 + $1.points }
            if total == 180 { onEvent?(.oneEighty) }
            message = "\(player.name) marque \(total). Reste \(newScore)."
        }
    }

    /// X01 Duo : score partagé par équipe (stocké chez le leader).
    func applyX01Duo(_ hit: DartHit, _ player: Player) {
        let leader = teamLeader(of: player)
        let remaining = score(of: player)
        let newScore = remaining - hit.points
        if newScore < 0 || newScore == 1 || (newScore == 0 && !hit.isDouble) {
            onEvent?(.bust)
            scores[leader.id] = turnStartScore
            message = "💥 BUST pour l'équipe de \(leader.name) ! Retour à \(turnStartScore)."
            dartsThisTurn = [DartHit](repeating: .miss, count: 3)
            return
        }
        scores[leader.id] = newScore
        if newScore == 0 {
            finishMatch(winner: player)
            return
        }
        if dartsThisTurn.count == 3 {
            let total = dartsThisTurn.reduce(0) { $0 + $1.points }
            if total == 180 { onEvent?(.oneEighty) }
            message = "Équipe \(leader.name) : \(total) points. Reste \(newScore)."
        }
    }

    /// Grand Prix : double entrée (drapeau dans openedNumbers) + double sortie.
    func applyGrandPrix(_ hit: DartHit, _ player: Player) {
        var opened = openedNumbers[player.id] ?? []
        if !opened.contains(1) {
            guard hit.isDouble else {
                message = "🚪 \(player.name) doit d'abord toucher un DOUBLE pour entrer !"
                return
            }
            opened.insert(1)
            openedNumbers[player.id] = opened
            message = "🚪 \(player.name) est entré dans la partie !"
        }
        let remaining = score(of: player)
        let newScore = remaining - hit.points
        if newScore < 0 || newScore == 1 || (newScore == 0 && !hit.isDouble) {
            onEvent?(.bust)
            scores[player.id] = turnStartScore
            message = "💥 BUST pour \(player.name) ! Retour à \(turnStartScore)."
            dartsThisTurn = [DartHit](repeating: .miss, count: 3)
            return
        }
        scores[player.id] = newScore
        if newScore == 0 {
            finishMatch(winner: player)
            return
        }
        if dartsThisTurn.count == 3 {
            let total = dartsThisTurn.reduce(0) { $0 + $1.points }
            if total == 180 { onEvent?(.oneEighty) }
            message = "\(player.name) marque \(total). Reste \(newScore)."
        }
    }
    // MARK: Jeux à bateaux, quilles et joker

    /// Bataille Navale : tes touches marquent sur la carte (bateaux) de
    /// l'adversaire ; 5 bateaux coulés = victoire.
    func applyBattleship(_ hit: DartHit, _ player: Player) {
        guard let myIdx = lineup.firstIndex(where: { $0.id == player.id }), lineup.count >= 2 else { return }
        let opponent = lineup[(myIdx + 1) % lineup.count]
        guard hit.number >= 1, hit.number <= 20 else { return }
        guard (bingoCards[opponent.id] ?? []).contains(hit.number) else {
            message = "🌊 Dans l'eau ! Le \(hit.number) n'est pas un bateau de \(opponent.name)."
            return
        }
        var om = marks[opponent.id] ?? [:]
        if (om[hit.number] ?? 0) >= 1 {
            message = "Déjà coulé, ce bateau de \(opponent.name)."
            return
        }
        om[hit.number] = 1
        marks[opponent.id] = om
        let sunk = score(of: player) + 1
        scores[player.id] = sunk
        message = "💥 TOUCHÉ-COULÉ ! \(player.name) coule un bateau de \(opponent.name) (\(sunk)/5)."
        if sunk >= 5 { finishMatch(winner: player) }
    }

    /// Bowling : la manche N vise le numéro N ; quilles = multiplicateur,
    /// plafond 10 par manche ; 10 quilles = +5 points bonus.
    func applyBowling(_ hit: DartHit, _ player: Player) {
        let frame = (progress[player.id] ?? 0) + 1
        guard hit.number == frame, hit.mult >= 1 else { return }
        turnPoints += hit.mult
        message = "🎳 \(player.name) fait tomber des quilles sur le \(frame) !"
    }

    // MARK: Cricket et famille

    /// Cricket standard et variantes (points, sans points, caché, duo, joker).
    func applyCricket(_ hit: DartHit, _ player: Player) {
        if mode == .wildCricket, hit.number == wildNumber {
            // Le joker marque sur le premier numéro pas encore fermé du joueur
            let myKey = marksKey(for: player)
            if let target = marksTargets.first(where: { (marks[myKey]?[$0] ?? 0) < 3 }) {
                let fake = hit.mult >= 3 ? DartHit.triple(target == 25 ? 20 : target)
                    : (hit.mult == 2 ? DartHit.double(target == 25 ? 20 : target)
                       : (target == 25 ? DartHit.outerBull : DartHit.single(target)))
                let savedNumber = fake.number
                _ = savedNumber
                applyCricketOn(number: target, mult: target == 25 ? (hit.mult >= 2 ? 2 : 1) : hit.mult, player: player)
                message = "🃏 JOKER ! \(player.name) marque sur le \(target == 25 ? "BULL" : "\(target)")."
                return
            }
        }
        applyCricketOn(number: hit.number, mult: hit.mult, player: player)
    }

    func applyCricketOn(number: Int, mult: Int, player: Player) {
        guard marksTargets.contains(number) else { return }
        let key = marksKey(for: player)
        var myMarks = marks[key] ?? [:]
        let before = myMarks[number] ?? 0
        let after = min(before + mult, 3)
        myMarks[number] = after
        marks[key] = myMarks
        let extra = (before + mult) - after
        if extra > 0, mode != .noScoreCricket {
            let pts = extra * (number == 25 ? 25 : number)
            let allClosed = lineup.allSatisfy { (marks[marksKey(for: $0)]?[number] ?? 0) >= 3 }
            if !allClosed {
                scores[key, default: 0] += pts
                message = "\(player.name) marque \(pts) points sur le \(number == 25 ? "centre" : "\(number)")."
            }
        }
        if checkCricketWin(player) { return }
    }

    func checkCricketWin(_ player: Player) -> Bool {
        let myKey = marksKey(for: player)
        let allClosed = marksTargets.allSatisfy { (marks[myKey]?[$0] ?? 0) >= 3 }
        guard allClosed else { return false }
        if mode == .noScoreCricket || mode == .hiddenCricket {
            if mode == .hiddenCricket {
                let myScore = score(of: player)
                let bestOther = lineup.filter { $0.id != player.id }.map { score(of: $0) }.max() ?? 0
                if myScore < bestOther { return false }
            } else {
                finishMatch(winner: player)
                return true
            }
            finishMatch(winner: player)
            return true
        }
        let myScore = score(of: player)
        let bestOther = lineup.filter { marksKey(for: $0) != myKey }.map { score(of: $0) }.max() ?? 0
        if myScore >= bestOther {
            finishMatch(winner: player)
            return true
        }
        return false
    }
    /// Tactics : Cricket XXL — les doubles et les triples sont des cibles.
    func applyTactics(_ hit: DartHit, _ player: Player) {
        let key: Int
        if hit.number == 25 { key = 25 }
        else if hit.mult == 2 { key = -1 }
        else if hit.mult == 3 { key = -2 }
        else { key = hit.number }
        guard GameEngine.tacticsTargets.contains(key) else { return }
        var myMarks = marks[player.id] ?? [:]
        let add = key == -1 || key == -2 ? 1 : hit.mult
        let before = myMarks[key] ?? 0
        let after = min(before + add, 3)
        myMarks[key] = after
        marks[player.id] = myMarks
        let extra = (before + add) - after
        if extra > 0 {
            let value = key == 25 ? 25 : (key == -1 ? 20 : (key == -2 ? 20 : key))
            let allClosed = lineup.allSatisfy { (marks[$0.id]?[key] ?? 0) >= 3 }
            if !allClosed {
                scores[player.id, default: 0] += extra * value
                message = "\(player.name) marque \(extra * value) points (Tactics)."
            }
        }
        let allClosed = GameEngine.tacticsTargets.allSatisfy { (marks[player.id]?[$0] ?? 0) >= 3 }
        if allClosed {
            let myScore = score(of: player)
            let bestOther = lineup.filter { $0.id != player.id }.map { score(of: $0) }.max() ?? 0
            if myScore >= bestOther { finishMatch(winner: player) }
        }
    }

    /// Cut-Throat : les points en trop partent chez les adversaires ouverts.
    func applyCutThroat(_ hit: DartHit, _ player: Player) {
        guard GameEngine.cricketNumbers.contains(hit.number) else { return }
        var myMarks = marks[player.id] ?? [:]
        let before = myMarks[hit.number] ?? 0
        let after = min(before + hit.mult, 3)
        myMarks[hit.number] = after
        marks[player.id] = myMarks
        let extra = (before + hit.mult) - after
        if extra > 0 {
            let pts = extra * (hit.number == 25 ? 25 : hit.number)
            for other in lineup where other.id != player.id {
                if (marks[other.id]?[hit.number] ?? 0) < 3 {
                    scores[other.id, default: 0] += pts
                }
            }
            message = "\(player.name) envoie \(pts) points aux adversaires ouverts !"
        }
        let allClosed = GameEngine.cricketNumbers.allSatisfy { (marks[player.id]?[$0] ?? 0) >= 3 }
        if allClosed {
            let myScore = score(of: player)
            let worstOther = lineup.filter { $0.id != player.id }.map { score(of: $0) }.min() ?? Int.max
            if myScore <= worstOther { finishMatch(winner: player) }
        }
    }

    // MARK: Jeux de score (Count-Up et variantes)

    func applyCountUpFamily(_ hit: DartHit, _ player: Player) {
        var pts = hit.points
        if mode == .multipleCountUp {
            pts = hit.points * (dartsThisTurn.count)   // 1re ×1, 2e ×2, 3e ×3
        }
        if mode == .lowScore, hit.mult == 0 { pts = 60 }
        scores[player.id, default: 0] += pts
        turnPoints += pts
    }

    func applyCricketCountUp(_ hit: DartHit, _ player: Player) {
        let step = progress[player.id] ?? 0
        guard step < GameEngine.cricketCountUpTargets.count else { return }
        let target = GameEngine.cricketCountUpTargets[step]
        if hit.number == target {
            turnPoints += hit.points
            scores[player.id, default: 0] += hit.points
        }
    }

    func applyEaglesEye(_ hit: DartHit, _ player: Player) {
        if hit.number == 25 {
            turnPoints += hit.points
            scores[player.id, default: 0] += hit.points
        }
    }

    func applyShootOut(_ hit: DartHit, _ player: Player) {
        guard hit.number >= 1, hit.number <= 20 else { return }
        var opened = openedNumbers[player.id] ?? []
        guard !opened.contains(hit.number) else { return }
        opened.insert(hit.number)
        openedNumbers[player.id] = opened
        let pts = hit.number * opened.count
        scores[player.id, default: 0] += pts
        turnPoints += pts
        message = "\(player.name) ouvre le \(hit.number) : +\(pts) points !"
    }

    /// Half-It / Bermuda / Split Score : cible imposée, rater divise.
    func applyHalving(_ hit: DartHit, _ player: Player) {
        let targets = mode == .bermuda ? GameEngine.bermudaTargets : GameEngine.halfItTargets
        let step = progress[player.id] ?? 0
        guard step < targets.count else { return }
        let target = targets[step]
        let touched: Bool
        switch target {
        case -1: touched = hit.mult == 2
        case -2: touched = hit.mult == 3
        case -3: touched = hit.number == 25 && hit.mult == 1
        case -4: touched = hit.number == 25 && hit.mult == 2
        case 25: touched = hit.number == 25
        default: touched = hit.number == target
        }
        if touched { turnPoints += hit.points }
    }
    // MARK: Classiques des pubs

    func applyClock(_ hit: DartHit, _ player: Player) {
        var p = progress[player.id] ?? 0
        while p < GameEngine.clockTargets.count, hit.number == GameEngine.clockTargets[p] {
            p += 1
        }
        progress[player.id] = p
        if p >= GameEngine.clockTargets.count { finishMatch(winner: player) }
    }

    func applyShanghai(_ hit: DartHit, _ player: Player) {
        let target = (progress[player.id] ?? 0) + 1
        guard hit.number == target else { return }
        scores[player.id, default: 0] += hit.points
        turnPoints += hit.points
        turnBeds.insert(hit.mult)
        if turnBeds == [1, 2, 3] {
            message = "🎉 SHANGHAI pour \(player.name) ! Victoire immédiate !"
            finishMatch(winner: player)
        }
    }

    /// Killer (et Killer Aveugle si blind = true).
    func applyKiller(_ hit: DartHit, _ player: Player, blind: Bool) {
        guard hit.mult == 2, hit.number >= 1, hit.number <= 20 else { return }
        if isKiller[player.id] != true {
            if hit.number == (assignedNumber[player.id] ?? -1) {
                isKiller[player.id] = true
                message = blind
                    ? "😈 \(player.name) découvre son numéro (le \(hit.number)) et devient KILLER !"
                    : "😈 \(player.name) devient KILLER !"
            }
            return
        }
        for other in lineup where other.id != player.id && !eliminated.contains(other.id) {
            if (assignedNumber[other.id] ?? -2) == hit.number {
                lives[other.id] = max((lives[other.id] ?? 3) - 1, 0)
                message = "💔 \(other.name) perd une vie (reste \(lives[other.id] ?? 0))."
                if (lives[other.id] ?? 0) <= 0 {
                    eliminated.insert(other.id)
                    checkLastAlive()
                }
            }
        }
    }

    func applyGolf(_ hit: DartHit, _ player: Player) {
        let hole = (progress[player.id] ?? 0) + 1
        guard hit.number == hole else { return }
        let strokes = hit.mult == 3 ? 1 : (hit.mult == 2 ? 2 : 3)
        turnBest = min(turnBest, strokes)
    }

    func applyBaseball(_ hit: DartHit, _ player: Player) {
        let inning = (progress[player.id] ?? 0) + 1
        guard hit.number == inning else { return }
        scores[player.id, default: 0] += hit.mult
        turnPoints += hit.mult
    }

    func applyAllFives(_ hit: DartHit, _ player: Player) {
        turnPoints += hit.points
    }

    /// Scram : phase 0 le joueur bloque, phase 1 il marque.
    func applyScram(_ hit: DartHit, _ player: Player) {
        if scramPhase == 0 {
            if hit.number >= 1 { scramClosed.insert(hit.number) }
        } else {
            if !scramClosed.contains(hit.number) {
                scores[player.id, default: 0] += hit.points
                turnPoints += hit.points
            }
        }
    }
    // MARK: Fun

    func applyTicTacToe(_ hit: DartHit, _ player: Player) {
        guard let idx = ticTargets.firstIndex(of: hit.number) else { return }
        guard ticOwners[idx] == nil else { return }
        ticOwners[idx] = player.id
        let lines = [[0, 1, 2], [3, 4, 5], [6, 7, 8], [0, 3, 6], [1, 4, 7], [2, 5, 8], [0, 4, 8], [2, 4, 6]]
        for line in lines where line.allSatisfy({ ticOwners[$0] == player.id }) {
            finishMatch(winner: player)
            return
        }
        if ticOwners.allSatisfy({ $0 != nil }) {
            finishMatchByScore(lowestWins: false)
        }
    }

    func applyKnockout(_ hit: DartHit, _ player: Player) {
        turnPoints += hit.points
    }

    func applyGotcha(_ hit: DartHit, _ player: Player) {
        turnPoints += hit.points
        let total = score(of: player) + turnPoints
        if total > 301 {
            message = "💥 \(player.name) dépasse 301 : tour annulé !"
            dartsThisTurn = [DartHit](repeating: .miss, count: 3)
        }
    }

    func applyFunMission(_ hit: DartHit, _ player: Player) {
        guard let mission = currentMission, !missionDone else { return }
        let ok: Bool
        switch mission.kind {
        case "hitDouble": ok = hit.mult == 2
        case "hitTriple": ok = hit.mult == 3
        case "hitBull": ok = hit.number == 25
        case "hitNumber": ok = hit.number == mission.param
        case "hitEven": ok = hit.number != 25 && hit.number % 2 == 0 && hit.mult > 0
        case "hitOdd": ok = hit.number % 2 == 1 && hit.mult > 0
        case "sameNumber":
            ok = dartsThisTurn.count >= 2 && dartsThisTurn.allSatisfy { $0.number == hit.number && $0.number != 0 }
        default: ok = false
        }
        if ok {
            missionDone = true
            scores[player.id, default: 0] += 1
            message = "✅ Mission réussie pour \(player.name) !"
        }
    }

    func applyTreasure(_ hit: DartHit, _ player: Player) {
        guard hit.number >= 1, hit.number <= 20 else { return }
        if hit.number == treasureHidden {
            scores[player.id, default: 0] += 1
            message = "🏆 \(player.name) trouve le trésor (le \(treasureHidden)) !"
            if (scores[player.id] ?? 0) >= 3 {
                finishMatch(winner: player)
            } else {
                treasureHidden = Int.random(in: 1...20)
                treasureRound += 1
                dartsThisTurn = [DartHit](repeating: .miss, count: 3)
            }
            return
        }
        let idx = GameEngine.boardOrder.firstIndex(of: hit.number) ?? 0
        let tidx = GameEngine.boardOrder.firstIndex(of: treasureHidden) ?? 0
        let dist = min(abs(idx - tidx), 20 - abs(idx - tidx))
        let hint = dist <= 1 ? "🔥 BRÛLANT" : (dist <= 3 ? "🌡️ Chaud" : (dist <= 6 ? "😐 Tiède" : "❄️ Froid"))
        message = "Le \(hit.number)… \(hint) (trésor n° \(treasureRound))"
    }
    /// Survivor : Count-Up + les centres enlèvent des points aux adversaires.
    func applySurvivor(_ hit: DartHit, _ player: Player) {
        scores[player.id, default: 0] += hit.points
        turnPoints += hit.points
        if hit.number == 25 {
            let penalty = hit.mult == 2 ? 20 : 10
            for other in lineup where other.id != player.id {
                scores[other.id] = max((scores[other.id] ?? 0) - penalty, 0)
            }
            message = "💣 \(player.name) enlève \(penalty) points à tous les adversaires !"
        }
    }

    /// Football : le centre donne le ballon, les doubles marquent des buts.
    func applyFootball(_ hit: DartHit, _ player: Player) {
        if hit.number == 25 {
            if ballHolder != player.id {
                ballHolder = player.id
                message = "⚽ \(player.name) prend le ballon !"
            }
            return
        }
        if ballHolder == player.id, hit.mult == 2 {
            scores[player.id, default: 0] += 1
            message = "⚽ BUT pour \(player.name) ! (\(scores[player.id] ?? 0)/5)"
            if (scores[player.id] ?? 0) >= 5 { finishMatch(winner: player) }
        }
    }

    /// Lucky Balloon : tous les points gonflent le même ballon.
    func applyLuckyBalloon(_ hit: DartHit, _ player: Player) {
        balloonTotal += hit.points
        turnPoints += hit.points
        if balloonTotal >= balloonLimit {
            balloonPopped = true
            message = "🎈💥 \(player.name) fait ÉCLATER le ballon (\(balloonTotal) points) !"
        }
    }

    func applySuddenDeath(_ hit: DartHit, _ player: Player) {
        turnPoints += hit.points
        roundTotals[player.id] = turnPoints
    }

    func applyBlackjack(_ hit: DartHit, _ player: Player) {
        turnPoints += hit.points
    }

    /// Chasse au Renard : toucher ton numéro te fait avancer d'une case.
    func applyFoxHunt(_ hit: DartHit, _ player: Player) {
        let steps = progress[player.id] ?? 0
        let start = player.id == foxId ? 0 : 17
        let target = GameEngine.boardOrder[(start + steps) % 20]
        guard hit.number == target else { return }
        progress[player.id] = steps + 1
        if player.id == foxId {
            if steps + 1 >= 21 {
                finishMatch(winner: player)
                return
            }
        } else if let fox = foxId {
            let foxSteps = progress[fox] ?? 0
            if steps + 1 - 3 >= foxSteps {
                finishMatch(winner: player)
                return
            }
        }
        message = "\(player.name) avance sur le \(GameEngine.boardOrder[(start + steps + 1) % 20])."
    }

    /// Suis le Chef : le chef fixe la cible avec 1 fléchette ; les autres
    /// doivent la copier exactement dans leurs 3 fléchettes.
    func applyFollowLeader(_ hit: DartHit, _ player: Player) {
        if player.id == leaderId {
            if leaderTargetNumber == 0, hit.mult > 0 {
                leaderTargetNumber = hit.number
                leaderTargetMult = hit.mult
                message = "🎯 Le chef fixe la cible : \(hit.label). Aux autres de copier !"
                dartsThisTurn = [DartHit](repeating: .miss, count: 3)
            }
            return
        }
        if leaderTargetNumber != 0, hit.number == leaderTargetNumber, hit.mult == leaderTargetMult {
            leaderId = player.id
            leaderTargetNumber = 0
            leaderTargetMult = 0
            message = "🎯 \(player.name) copie la cible et devient le nouveau CHEF !"
            dartsThisTurn = [DartHit](repeating: .miss, count: 3)
        }
    }
    func applyBingo(_ hit: DartHit, _ player: Player) {
        guard hit.number >= 1, hit.number <= 20 else { return }
        guard (bingoCards[player.id] ?? []).contains(hit.number) else { return }
        var m = marks[player.id] ?? [:]
        m[hit.number] = 1
        marks[player.id] = m
        let found = (bingoCards[player.id] ?? []).filter { (marks[player.id]?[$0] ?? 0) >= 1 }.count
        message = "🟩 \(player.name) coche le \(hit.number) (\(found)/6)."
        if found >= 6 { finishMatch(winner: player) }
    }

    func applyHorseRace(_ hit: DartHit, _ player: Player) {
        guard hit.number == (assignedNumber[player.id] ?? -1), hit.mult >= 1 else { return }
        scores[player.id, default: 0] += hit.mult
        message = "🐴 Le cheval de \(player.name) avance à \(scores[player.id] ?? 0)/15 !"
        if (scores[player.id] ?? 0) >= 15 { finishMatch(winner: player) }
    }

    /// Conquête : 3 marques prennent un numéro, verrouillé ensuite.
    func applyConquest(_ hit: DartHit, _ player: Player) {
        guard hit.number >= 1, hit.number <= 20, hit.mult >= 1 else { return }
        let idx = hit.number - 1
        guard conquestOwners[idx] == nil else { return }
        var m = marks[player.id] ?? [:]
        m[hit.number] = min((m[hit.number] ?? 0) + hit.mult, 3)
        marks[player.id] = m
        if (m[hit.number] ?? 0) >= 3 {
            conquestOwners[idx] = player.id
            scores[player.id, default: 0] += 1
            message = "🏳️ \(player.name) conquiert le \(hit.number) ! (\(scores[player.id] ?? 0)/10)"
            if (scores[player.id] ?? 0) >= 10 { finishMatch(winner: player) }
        }
    }

    /// Horloge à Vies : comme l'Horloge, mais un tour sans toucher coûte
    /// une vie (géré en fin de tour).
    func applyNineLives(_ hit: DartHit, _ player: Player) {
        var p = progress[player.id] ?? 0
        let before = p
        while p < GameEngine.clockTargets.count, hit.number == GameEngine.clockTargets[p] {
            p += 1
        }
        if p > before { turnPoints = 1 }
        progress[player.id] = p
        if p >= GameEngine.clockTargets.count { finishMatch(winner: player) }
    }

    func applyBeyondTop(_ hit: DartHit, _ player: Player) {
        turnPoints += hit.points
    }

    // MARK: Cricket Anglais

    /// Cricket Anglais : le camp à la batte marque les runs au-dessus de 40
    /// par tour (fin de tour) ; le camp au lancer prend des guichets sur les
    /// centres (25 = 1, BULL = 2). Échange à 10 guichets, 2 manches.
    func applyEnglishCricket(_ hit: DartHit, _ player: Player) {
        turnPoints += hit.points
        if teamIndex(of: player) != battingSide, hit.number == 25 {
            wicketsDown += hit.mult == 2 ? 2 : 1
            message = "🎯 Guichet pour le camp au lancer ! (\(min(wicketsDown, 10))/10)"
        }
    }

    // MARK: Missions (Fun Mission)

    func makeMission() -> Mission {
        let all: [Mission] = [
            Mission(kind: "hitDouble", param: 0, label: "Touche un DOUBLE"),
            Mission(kind: "hitTriple", param: 0, label: "Touche un TRIPLE"),
            Mission(kind: "hitBull", param: 0, label: "Touche le CENTRE (25 ou BULL)"),
            Mission(kind: "hitNumber", param: Int.random(in: 1...20), label: "Touche le \(Int.random(in: 1...20))"),
            Mission(kind: "hitEven", param: 0, label: "Touche un numéro PAIR"),
            Mission(kind: "hitOdd", param: 0, label: "Touche un numéro IMPAIR"),
            Mission(kind: "scoreTurn", param: 60, label: "Marque au moins 60 points ce tour"),
            Mission(kind: "sameNumber", param: 0, label: "Touche 3 fois le même numéro")
        ]
        var m = all.randomElement()!
        if m.kind == "hitNumber" {
            let n = Int.random(in: 1...20)
            m = Mission(kind: "hitNumber", param: n, label: "Touche le \(n)")
        }
        return m
    }
}
