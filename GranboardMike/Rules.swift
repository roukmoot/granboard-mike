import SwiftUI

// MARK: - Fin de tour, fin de partie, annulation

extension GameEngine {

    /// Bouton reset de la cible (ou bouton à l'écran) : fin du tour.
    /// Les fléchettes non lancées comptent comme des ratés.
    func endTurnFromBoard() {
        guard legInProgress, let player = currentPlayer else { return }
        guard !eliminated.contains(player.id), !finished.contains(player.id) else { return }
        pushSnapshot()
        while dartsThisTurn.count < 3 && winnerId == nil {
            applyDart(.miss, for: player)
        }
        if winnerId == nil { endTurn() }
    }

    func endTurn() {
        guard let player = currentPlayer else { return }
        let turnTotal = dartsThisTurn.reduce(0) { $0 + $1.points }

        // Résolutions de fin de tour selon le jeu
        switch mode {
        case .x01, .x01Duo, .freeze01, .grandPrix:
            if turnTotal == 180 {
                message = "🎯 180 !!! \(player.name) est en feu !"
                onEvent?(.oneEighty)
            }
        case .countUp:
            if turnTotal == 180 { onEvent?(.oneEighty) }
            advanceProgress(player)
        case .multipleCountUp, .lowScore:
            advanceProgress(player)
        case .cricketCountUp, .eaglesEye, .shootOut:
            advanceProgress(player)
        case .halfIt, .bermuda, .splitScore:
            if turnPoints == 0 && !dartsThisTurn.isEmpty {
                scores[player.id] = (score(of: player)) / 2
                message = "✂️ \(player.name) rate la cible : score divisé par deux (\(score(of: player))) !"
                onEvent?(.bust)
            }
            advanceProgress(player)
        case .golf, .golf18:
            let strokes = turnBest == 99 ? 5 : turnBest
            scores[player.id, default: 0] += strokes
            advanceProgress(player)
        case .shanghai, .shanghai20, .baseball:
            advanceProgress(player)
        case .allFives:
            if turnTotal % 5 == 0 {
                let gain = turnTotal / 5
                let newTotal = score(of: player) + gain
                if newTotal == 51 {
                    scores[player.id] = 51
                    finishMatch(winner: player, text: "🏆 \(player.name) atteint exactement 51 et gagne All Fives !")
                    return
                } else if newTotal < 51 {
                    scores[player.id] = newTotal
                    message = "\(player.name) marque \(gain) points (total \(newTotal)/51)."
                } else {
                    message = "\(player.name) dépasserait 51 : 0 point ce tour."
                }
            } else {
                message = "\(player.name) : \(turnTotal) n'est pas divisible par 5, 0 point."
            }
        case .knockout:
            if let target = knockTarget {
                if turnTotal <= target {
                    lives[player.id] = (lives[player.id] ?? 0) - 1
                    message = "💥 \(player.name) fait \(turnTotal) ≤ \(target) : une vie en moins !"
                    if (lives[player.id] ?? 0) <= 0 {
                        eliminated.insert(player.id)
                        finished.insert(player.id)
                        message = "💀 \(player.name) est éliminé du Knockout !"
                        checkLastStanding()
                        if winnerId != nil { return }
                    }
                } else {
                    message = "\(player.name) bat le score : \(turnTotal) !"
                }
            } else {
                message = "\(player.name) fixe le score à battre : \(turnTotal)."
            }
            knockTarget = turnTotal
        case .funMission:
            if let mission = currentMission, !missionDone {
                switch mission.kind {
                case "scoreTurn": if turnTotal >= mission.param { missionDone = true }
                case "sameNumber":
                    let nums = dartsThisTurn.map { $0.number }.filter { $0 > 0 }
                    if Set(nums).count < nums.count { missionDone = true }
                default: break
                }
            }
            if missionDone {
                scores[player.id, default: 0] += 1
                message = "⭐ \(player.name) réussit sa mission ! (\(score(of: player)) mission(s))"
                onEvent?(.oneEighty)
            }
            advanceProgress(player)
        case .survivor:
            advanceProgress(player)
        case .beyondTop:
            let target = knockTarget ?? 30
            if turnTotal > target {
                let gain = (turnTotal - target) / 10
                scores[player.id, default: 0] += gain
                message = "🔥 \(player.name) bat \(target) avec \(turnTotal) : +\(gain) point(s) bonus !"
                if gain >= 5 { onEvent?(.oneEighty) }
            } else {
                lives[player.id] = (lives[player.id] ?? 0) - 1
                message = "💥 \(player.name) fait \(turnTotal) ≤ \(target) : une vie en moins (plus que \(lives[player.id] ?? 0)) !"
                onEvent?(.bust)
                if (lives[player.id] ?? 0) <= 0 {
                    eliminated.insert(player.id)
                    finished.insert(player.id)
                    message = "💀 \(player.name) est éliminé du Beyond Top !"
                    checkLastStanding()
                    if winnerId != nil { return }
                }
            }
            knockTarget = turnTotal
            advanceProgress(player)
        case .nineLives:
            if turnHits == 0 {
                lives[player.id] = (lives[player.id] ?? 0) - 1
                if (lives[player.id] ?? 0) <= 0 {
                    eliminated.insert(player.id)
                    finished.insert(player.id)
                    message = "💀 \(player.name) perd sa dernière vie et est éliminé de l'Horloge à Vies !"
                    checkLastStanding()
                    if winnerId != nil { return }
                } else {
                    message = "💔 \(player.name) ne touche pas son numéro : une vie en moins (plus que \(lives[player.id] ?? 0)) !"
                    onEvent?(.bust)
                }
            }
        case .followLeader:
            if player.id == leaderId {
                if leaderTargetNumber == 0, !missionDone {
                    let alive = lineup.filter { !eliminated.contains($0.id) }
                    if let idx = alive.firstIndex(where: { $0.id == player.id }), alive.count > 1 {
                        leaderId = alive[(idx + 1) % alive.count].id
                        message = "Le chef n'a pas fixé de cible : \(alive[(idx + 1) % alive.count].name) devient le chef."
                    }
                }
            } else if leaderTargetNumber != 0, !missionDone {
                lives[player.id] = (lives[player.id] ?? 0) - 1
                if (lives[player.id] ?? 0) <= 0 {
                    eliminated.insert(player.id)
                    finished.insert(player.id)
                    message = "💀 \(player.name) ne copie pas la cible et perd sa dernière vie !"
                    checkLastStanding()
                    if winnerId != nil { return }
                } else {
                    message = "💥 \(player.name) ne copie pas la cible : une vie en moins (plus que \(lives[player.id] ?? 0)) !"
                    onEvent?(.bust)
                }
            }
        case .blackjack:
            if turnTotal > 21 {
                message = "💥 \(player.name) fait \(turnTotal) : bust, 0 point !"
                onEvent?(.bust)
            } else if turnTotal == 21 {
                scores[player.id, default: 0] += 30
                message = "🃏 BLACKJACK pour \(player.name) : 30 points !"
                onEvent?(.oneEighty)
            } else {
                scores[player.id, default: 0] += turnTotal
                message = "\(player.name) fait \(turnTotal) au Blackjack."
            }
            advanceProgress(player)
        case .luckyBalloon:
            if balloonPopped {
                eliminated.insert(player.id)
                finished.insert(player.id)
                balloonTotal = 0
                balloonLimit = Int.random(in: 350...550)
                balloonPopped = false
                let alive = lineup.filter { !eliminated.contains($0.id) }
                if alive.count == 1, let winner = alive.first {
                    finishMatch(winner: winner, text: "🏆 \(winner.name) est le dernier en jeu et gagne le Lucky Balloon !")
                    return
                }
                message = "🎈💥 \(player.name) est éliminé ! Nouveau ballon pour les \(alive.count) joueurs restants."
            }
        case .suddenDeath:
            roundTotals[player.id] = turnTotal
            let active = lineup.filter { !eliminated.contains($0.id) }
            if active.allSatisfy({ roundTotals[$0.id] != nil }) {
                let totals = active.map { roundTotals[$0.id] ?? 0 }
                let minTotal = totals.min() ?? 0
                let losers = active.filter { (roundTotals[$0.id] ?? 0) == minTotal }
                if losers.count < active.count {
                    for loser in losers {
                        eliminated.insert(loser.id)
                        finished.insert(loser.id)
                    }
                    message = "💀 Manche terminée : \(losers.map { $0.name }.joined(separator: ", ")) éliminé(s) avec \(minTotal) points !"
                    roundTotals = [:]
                    checkLastStanding()
                    if winnerId != nil { return }
                } else {
                    message = "Égalité à \(minTotal) : personne ne sort, on rejoue la manche !"
                    roundTotals = [:]
                }
            }
        case .bowling:
            var gained = turnPoints
            if gained >= 10 {
                gained += 5
                message = "🎳 DIX QUILLES pour \(player.name) : 10 + 5 points bonus !"
                onEvent?(.oneEighty)
            } else if gained > 0 {
                message = "🎳 \(player.name) fait tomber \(gained) quille(s)."
            }
            scores[player.id, default: 0] += gained
            advanceProgress(player)
        case .englishCricket:
            if teamIndex(of: player) == battingSide {
                let runs = max(0, turnTotal - 40)
                if runs > 0 {
                    let key = teamLeader(of: player).id
                    scores[key, default: 0] += runs
                    message = "🏏 \(player.name) marque \(runs) runs (tour à \(turnTotal)) !"
                } else {
                    message = "🏏 Tour à \(turnTotal) : aucun run (il faut dépasser 40)."
                }
            }
            if wicketsDown >= 10 {
                inningsPlayed += 1
                if inningsPlayed >= 2 {
                    let l = lineup
                    let r0 = score(of: l[0])
                    let r1 = score(of: l[1])
                    if r0 == r1 {
                        message = "🏏 Égalité parfaite : \(r0) runs partout ! Relance une partie."
                        winnerId = l[0].id
                        return
                    }
                    let winnerPlayer = r0 > r1 ? l[0] : l[1]
                    finishMatch(winner: winnerPlayer, text: "🏏🏆 \(winnerPlayer.name) et son camp gagnent le Cricket Anglais, \(max(r0, r1)) runs à \(min(r0, r1)) !")
                    return
                }
                battingSide = 1 - battingSide
                wicketsDown = 0
                message = "🏏 10 guichets : fin de la manche ! L'autre camp passe à la batte."
            }
        case .scram:
            let l2 = lineup
            if scramPhase == 0 {
                scramPhase = 1
                currentIndex = (currentIndex + 1) % max(l2.count, 1)
                message = "🚧 Numéros fermés : \(scramClosed.sorted().map { $0 == 25 ? "BULL" : "\($0)" }.joined(separator: ", ")). À l'autre de marquer !"
            } else {
                scramPhase = 0
                scramClosed = []
                scramRound += 1
                if scramRound > 4 {
                    finishByScore(lowestWins: false, text: nil)
                    return
                }
                currentIndex = (scramRound - 1) % max(l2.count, 1)
                message = "Manche \(scramRound)/4 — au bloqueur !"
            }
            dartsThisTurn = []
            resetTurnTrackers()
            if let np2 = currentPlayer { onEvent?(.turnChanged(colorHex: np2.colorHex)) }
            return
        case .cricket, .cutThroat, .tactics, .cricketDuo, .wildCricket:
            if mode == .wildCricket {
                let newProgress = (progress[player.id] ?? 0) + 1
                if lineup.allSatisfy({ ($0.id == player.id ? newProgress : (progress[$0.id] ?? 0)) >= newProgress }) {
                    wildNumber = GameEngine.cricketNumbers.randomElement() ?? 20
                }
            }
            progress[player.id] = (progress[player.id] ?? 0) + 1
            if lineup.allSatisfy({ (progress[$0.id] ?? 0) >= 30 }) {
                finishByScore(lowestWins: mode == .cutThroat,
                              text: "🏆 30 manches jouées : \(currentLeaderName()) gagne au score !")
                return
            }
        case .noScoreCricket, .hiddenCricket:
            progress[player.id] = (progress[player.id] ?? 0) + 1
            if lineup.allSatisfy({ (progress[$0.id] ?? 0) >= 30 }) {
                let targets = marksTargets
                func rank(_ p: Player) -> Int {
                    let closed = targets.filter { (marks[p.id]?[$0] ?? 0) >= 3 }.count
                    let total = targets.reduce(0) { $0 + (marks[p.id]?[$1] ?? 0) }
                    return closed * 100 + total
                }
                if let best = lineup.max(by: { rank($0) < rank($1) }) {
                    finishMatch(winner: best, text: "🏆 30 manches jouées : \(best.name) a fermé le plus de cibles !")
                }
                return
            }
        default:
            break
        }

        if winnerId != nil { return }

        // Partie terminée pour tout le monde (jeux à étapes) ?
        if stepsCount(for: mode) > 0,
           lineup.allSatisfy({ finished.contains($0.id) || eliminated.contains($0.id) }) {
            finishByScore(lowestWins: mode == .golf || mode == .golf18 || mode == .lowScore, text: nil)
            return
        }

        // Rotation : joueur actif suivant
        let l = lineup
        var next = currentIndex
        for _ in 0..<max(l.count, 1) {
            next = (next + 1) % max(l.count, 1)
            let candidate = l[next]
            if !eliminated.contains(candidate.id) && !finished.contains(candidate.id) { break }
        }
        currentIndex = next
        dartsThisTurn = []
        resetTurnTrackers()
        if mode == .funMission { drawMission() }
        if let nextPlayer = currentPlayer, winnerId == nil {
            onEvent?(.turnChanged(colorHex: nextPlayer.colorHex))
        }
    }

    func advanceProgress(_ player: Player) {
        let p = (progress[player.id] ?? 0) + 1
        progress[player.id] = p
        if p >= stepsCount(for: mode) { finished.insert(player.id) }
    }

    func currentLeaderName() -> String {
        lineup.max(by: { score(of: $0) < score(of: $1) })?.name ?? ""
    }

    func finishByScore(lowestWins: Bool, text: String?) {
        let candidates = lineup.filter { !eliminated.contains($0.id) }
        let pool = candidates.isEmpty ? lineup : candidates
        guard let best = pool.max(by: { a, b in
            lowestWins ? score(of: a) > score(of: b) : score(of: a) < score(of: b)
        }) else { return }
        let tied = pool.filter { score(of: $0) == score(of: best) }.count > 1
        finishMatch(winner: best,
                    text: text ?? "🏆 \(best.name) gagne la partie de \(mode.title)\(tied ? " (égalité en tête, premier cité)" : "") !")
    }

    func finishMatch(winner: Player, text: String) {
        winnerId = winner.id
        recordResults()
        if let idx = players.firstIndex(where: { $0.id == winner.id }) {
            players[idx].legsWon += 1
        }
        // Jeux en camps : la victoire compte pour tout le camp du vainqueur.
        if mode == .x01Duo || mode == .cricketDuo || mode == .freeze01 || mode == .englishCricket {
            let l = lineup
            if let li = l.firstIndex(where: { $0.id == winner.id }), l.count >= 4 {
                for (offset, mate) in l.enumerated() where offset % 2 == li % 2 && offset != li {
                    if let pi = players.firstIndex(where: { $0.id == mate.id }) {
                        players[pi].legsWon += 1
                    }
                }
            }
        }
        message = text
        onEvent?(.legWon(colorHex: winner.colorHex))
    }

    /// Enregistre le meilleur score de chaque joueur pour ce jeu
    /// (gardé dans son compte, sur l'iPhone).
    func recordResults() {
        let lowestWins: Set<GameMode> = [.golf, .golf18, .lowScore, .cutThroat]
        let skipped: Set<GameMode> = [.x01, .x01Duo, .freeze01, .grandPrix, .killer, .blindKiller, .knockout, .followLeader]
        guard !skipped.contains(mode) else { return }
        for p in lineup {
            let s = score(of: p)
            guard let idx = players.firstIndex(where: { $0.id == p.id }) else { continue }
            let key = mode.rawValue
            if let old = players[idx].records[key] {
                players[idx].records[key] = lowestWins.contains(mode) ? min(old, s) : max(old, s)
            } else {
                players[idx].records[key] = s
            }
        }
    }

    func undo() {
        guard let snap = snapshots.popLast() else { return }
        players = snap.players
        scores = snap.scores
        currentIndex = snap.currentIndex
        dartsThisTurn = snap.dartsThisTurn
        turnStartScore = snap.turnStartScore
        legStartScore = snap.legStartScore
        marks = snap.marks
        progress = snap.progress
        lives = snap.lives
        isKiller = snap.isKiller
        assignedNumber = snap.assignedNumber
        openedNumbers = snap.openedNumbers
        eliminated = snap.eliminated
        finished = snap.finished
        ticOwners = snap.ticOwners
        scramPhase = snap.scramPhase
        scramClosed = snap.scramClosed
        scramRound = snap.scramRound
        hiddenTargets = snap.hiddenTargets
        foxId = snap.foxId
        leaderId = snap.leaderId
        leaderTargetNumber = snap.leaderTargetNumber
        leaderTargetMult = snap.leaderTargetMult
        bingoCards = snap.bingoCards
        conquestOwners = snap.conquestOwners
        battingSide = snap.battingSide
        wicketsDown = snap.wicketsDown
        inningsPlayed = snap.inningsPlayed
        wildNumber = snap.wildNumber
        ballHolder = snap.ballHolder
        balloonTotal = snap.balloonTotal
        balloonLimit = snap.balloonLimit
        balloonPopped = snap.balloonPopped
        roundTotals = snap.roundTotals
        knockTarget = snap.knockTarget
        currentMission = snap.currentMission
        treasureHidden = snap.treasureHidden
        treasureRound = snap.treasureRound
        turnPoints = snap.turnPoints
        turnBeds = snap.turnBeds
        turnBest = snap.turnBest
        turnHits = snap.turnHits
        missionDone = snap.missionDone
        message = snap.message
        winnerId = snap.winnerId
    }

    func pushSnapshot() {
        snapshots.append(Snapshot(
            players: players,
            scores: scores,
            currentIndex: currentIndex,
            dartsThisTurn: dartsThisTurn,
            turnStartScore: turnStartScore,
            legStartScore: legStartScore,
            marks: marks,
            progress: progress,
            lives: lives,
            isKiller: isKiller,
            assignedNumber: assignedNumber,
            openedNumbers: openedNumbers,
            eliminated: eliminated,
            finished: finished,
            ticOwners: ticOwners,
            knockTarget: knockTarget,
            currentMission: currentMission,
            treasureHidden: treasureHidden,
            treasureRound: treasureRound,
            scramPhase: scramPhase,
            scramClosed: scramClosed,
            scramRound: scramRound,
            hiddenTargets: hiddenTargets,
            ballHolder: ballHolder,
            balloonTotal: balloonTotal,
            balloonLimit: balloonLimit,
            balloonPopped: balloonPopped,
            roundTotals: roundTotals,
            foxId: foxId,
            leaderId: leaderId,
            leaderTargetNumber: leaderTargetNumber,
            leaderTargetMult: leaderTargetMult,
            bingoCards: bingoCards,
            conquestOwners: conquestOwners,
            battingSide: battingSide,
            wicketsDown: wicketsDown,
            inningsPlayed: inningsPlayed,
            wildNumber: wildNumber,
            turnPoints: turnPoints,
            turnBeds: turnBeds,
            turnBest: turnBest,
            turnHits: turnHits,
            missionDone: missionDone,
            message: message,
            winnerId: winnerId
        ))
        if snapshots.count > 300 { snapshots.removeFirst() }
    }

    // MARK: Sorties conseillées X01 (les classiques)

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
