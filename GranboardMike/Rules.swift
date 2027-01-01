import SwiftUI

// MARK: - Fins de tour, annulation, victoires et sorties conseillées

extension GameEngine {

    /// Bouton reset de la cible (ou bouton « Joueur suivant ») : termine le
    /// tour en cours même s'il reste des fléchettes.
    func endTurnFromBoard() {
        guard legInProgress, currentPlayer != nil else { return }
        if !dartsThisTurn.isEmpty { pushSnapshot() }
        endTurn()
    }

    func endTurn() {
        guard let player = currentPlayer else { return }
        let l = lineup

        switch mode {
        case .allFives:
            let total = turnPoints
            if total > 0, total % 5 == 0 {
                let gain = total / 5
                let newScore = score(of: player) + gain
                if newScore <= 51 {
                    scores[player.id] = newScore
                    message = "\(player.name) marque \(gain) points (total \(total) ÷ 5)."
                    if newScore == 51 { finishMatch(winner: player); return }
                } else {
                    message = "\(player.name) dépasserait 51 : 0 point ce tour."
                }
            } else {
                message = "Total \(total) non divisible par 5 : 0 point pour \(player.name)."
            }

        case .funMission:
            if let mission = currentMission, mission.kind == "scoreTurn", !missionDone {
                if turnPoints >= mission.param {
                    missionDone = true
                    scores[player.id, default: 0] += 1
                    message = "✅ Mission réussie pour \(player.name) (\(turnPoints) points) !"
                }
            }
            progress[player.id] = (progress[player.id] ?? 0) + 1
            currentMission = makeMission()
            missionDone = false

        case .golf, .golf18:
            let strokes = turnBest == 99 ? 5 : turnBest
            scores[player.id, default: 0] += strokes
            message = "\(player.name) : \(strokes) coup(s) sur ce trou."
            progress[player.id] = (progress[player.id] ?? 0) + 1

        case .halfIt, .bermuda, .splitScore:
            let targets = mode == .bermuda ? GameEngine.bermudaTargets : GameEngine.halfItTargets
            let step = progress[player.id] ?? 0
            if step < targets.count {
                if turnPoints == 0 {
                    let current = mode == .splitScore ? score(of: player) : (scores[player.id] ?? 0)
                    scores[player.id] = current / 2
                    message = "😱 \(player.name) rate sa cible : score divisé par deux (\(current) → \(current / 2)) !"
                } else {
                    if mode != .splitScore {
                        scores[player.id, default: 0] += turnPoints
                    }
                    message = "\(player.name) marque \(turnPoints) sur sa cible."
                }
            }
            progress[player.id] = (progress[player.id] ?? 0) + 1
        case .knockout:
            if let target = knockTarget {
                if turnPoints > target {
                    knockTarget = turnPoints
                    message = "💪 \(player.name) bat le score : \(turnPoints) !"
                } else {
                    lives[player.id] = max((lives[player.id] ?? 3) - 1, 0)
                    message = "💔 \(player.name) fait \(turnPoints) ≤ \(target) : une vie en moins (\(lives[player.id] ?? 0))."
                    if (lives[player.id] ?? 0) <= 0 {
                        eliminated.insert(player.id)
                        message += " Éliminé !"
                        checkLastAlive()
                        if winnerId != nil { return }
                    }
                }
            } else {
                knockTarget = turnPoints
                message = "\(player.name) fixe le score à battre : \(turnPoints)."
            }

        case .gotcha:
            let total = score(of: player) + turnPoints
            if total <= 301 {
                scores[player.id] = total
                if total == 301 { finishMatch(winner: player); return }
                for other in l where other.id != player.id && score(of: other) == total {
                    scores[other.id] = 0
                    message = "🎯 GOTCHA ! \(player.name) tombe sur \(total) : \(other.name) repart à 0 !"
                }
                if message.isEmpty || !message.contains("GOTCHA") {
                    message = "\(player.name) monte à \(total)/301."
                }
            }

        case .scram:
            if scramPhase == 0 {
                scramPhase = 1
                message = "🚫 \(player.name) a bloqué : \(scramClosed.sorted().map { $0 == 25 ? "BULL" : "\($0)" }.joined(separator: ", ")). À l'autre de marquer !"
            } else {
                scramPhase = 0
                scramRound += 1
                message = "Manche \(scramRound)/4 : les rôles tournent."
                if scramRound > 4 {
                    finishMatchByScore(lowestWins: false)
                    return
                }
            }

        case .luckyBalloon:
            if balloonPopped {
                eliminated.insert(player.id)
                balloonPopped = false
                balloonTotal = 0
                balloonLimit = Int.random(in: 300...700)
                checkLastAlive()
                if winnerId != nil { return }
            }

        case .suddenDeath:
            roundTotals[player.id] = turnPoints
            let played = l.filter { !eliminated.contains($0.id) }
            if played.allSatisfy({ roundTotals[$0.id] != nil }) {
                let minTotal = played.map { roundTotals[$0.id] ?? 0 }.min() ?? 0
                let losers = played.filter { (roundTotals[$0.id] ?? 0) == minTotal }
                if losers.count < played.count {
                    for loser in losers {
                        eliminated.insert(loser.id)
                    }
                    message = "💀 Mort Subite : \(losers.map { $0.name }.joined(separator: ", ")) éliminé(s) avec \(minTotal) points."
                } else {
                    message = "Égalité parfaite : personne ne sort ce tour."
                }
                roundTotals = [:]
                checkLastAlive()
                if winnerId != nil { return }
            }
        case .blackjack:
            if turnPoints > 21 {
                message = "💥 BUST au Blackjack pour \(player.name) (\(turnPoints)) : 0 point."
            } else if turnPoints == 21 {
                scores[player.id, default: 0] += 30
                message = "🃏 BLACKJACK ! \(player.name) fait 21 pile : 30 points !"
            } else {
                scores[player.id, default: 0] += turnPoints
                message = "\(player.name) fait \(turnPoints) au Blackjack."
            }
            progress[player.id] = (progress[player.id] ?? 0) + 1

        case .followLeader:
            if player.id != leaderId, leaderTargetNumber != 0 {
                lives[player.id] = max((lives[player.id] ?? 3) - 1, 0)
                message = "💔 \(player.name) ne copie pas la cible : une vie en moins (\(lives[player.id] ?? 0))."
                if (lives[player.id] ?? 0) <= 0 {
                    eliminated.insert(player.id)
                    message += " Éliminé !"
                }
                leaderTargetNumber = 0
                leaderTargetMult = 0
                if let next = l.first(where: { !eliminated.contains($0.id) && $0.id != player.id }) {
                    leaderId = next.id
                }
                checkLastAlive()
                if winnerId != nil { return }
            }

        case .nineLives:
            if turnPoints == 0 {
                lives[player.id] = max((lives[player.id] ?? 3) - 1, 0)
                message = "💔 \(player.name) ne touche pas son numéro : une vie en moins (\(lives[player.id] ?? 0))."
                if (lives[player.id] ?? 0) <= 0 {
                    eliminated.insert(player.id)
                    message += " Éliminé !"
                    checkLastAlive()
                    if winnerId != nil { return }
                }
            }

        case .beyondTop:
            let target = knockTarget ?? 30
            if turnPoints > target {
                let bonus = (turnPoints - target) / 10
                scores[player.id, default: 0] += bonus
                knockTarget = turnPoints
                message = "💪 \(player.name) bat le score (\(turnPoints)) : +\(bonus) point(s) bonus !"
            } else {
                lives[player.id] = max((lives[player.id] ?? 6) - 1, 0)
                message = "💔 \(player.name) fait \(turnPoints) ≤ \(target) : une vie en moins (\(lives[player.id] ?? 0))."
                if (lives[player.id] ?? 0) <= 0 {
                    eliminated.insert(player.id)
                    message += " Éliminé !"
                    checkLastAlive()
                    if winnerId != nil { return }
                }
            }
            progress[player.id] = (progress[player.id] ?? 0) + 1

        case .bowling:
            let pins = min(turnPoints, 10)
            var gain = pins
            if pins >= 10 { gain += 5 }
            scores[player.id, default: 0] += gain
            message = "🎳 \(player.name) : \(pins) quille(s)\(pins >= 10 ? " + bonus 5" : "") = \(gain) points."
            progress[player.id] = (progress[player.id] ?? 0) + 1

        case .englishCricket:
            if teamIndex(of: player) == battingSide {
                let runs = max(turnPoints - 40, 0)
                let leader = teamLeader(of: player)
                scores[leader.id, default: 0] += runs
                message = runs > 0
                    ? "🏏 \(player.name) marque \(runs) runs pour son camp (tour à \(turnPoints))."
                    : "🏏 Tour à \(turnPoints) : aucun run pour \(player.name)."
            }
            // Fin de manche complète (tout le monde a joué) : échange ?
            let nextIdx = nextActiveIndex(after: currentIndex)
            if nextIdx <= currentIndex || l.count == 1 {
                if wicketsDown >= 10 {
                    inningsPlayed += 1
                    if inningsPlayed >= 2 {
                        finishMatchByScore(lowestWins: false)
                        return
                    }
                    battingSide = 1 - battingSide
                    wicketsDown = 0
                    message = "🔄 10 guichets ! Les camps échangent : manche \(inningsPlayed + 1)/2."
                }
            }

        case .countUp, .cricketCountUp, .eaglesEye, .shootOut, .multipleCountUp, .lowScore, .survivor:
            progress[player.id] = (progress[player.id] ?? 0) + 1

        default:
            break
        }

        // Conquête : tout est pris et personne n'a 10 territoires
        if mode == .conquest, winnerId == nil, conquestOwners.allSatisfy({ $0 != nil }) {
            finishMatchByScore(lowestWins: false)
            return
        }

        advanceToNextPlayer()
    }
    /// Prochain joueur actif (on saute éliminés et terminés).
    func nextActiveIndex(after index: Int) -> Int {
        let l = lineup
        guard !l.isEmpty else { return 0 }
        var idx = index
        for _ in 0..<l.count {
            idx = (idx + 1) % l.count
            let p = l[idx]
            if !eliminated.contains(p.id) && !finished.contains(p.id) { return idx }
        }
        return (index + 1) % l.count
    }

    func advanceToNextPlayer() {
        let next = nextActiveIndex(after: currentIndex)
        // Nouvelle manche complète (Cricket Joker : nouveau joker)
        if mode == .wildCricket, next <= currentIndex {
            wildNumber = (Array(15...20) + [25]).randomElement() ?? 20
        }
        // Scram : le bloqueur alterne à chaque manche complète
        currentIndex = next
        dartsThisTurn = []
        turnPoints = 0
        turnBeds = []
        turnBest = 99
        turnHits = 0
        missionDone = false
        if let p = currentPlayer {
            turnStartScore = score(of: p)
            onEvent?(.turnChanged(colorHex: p.colorHex))
            if mode != .followLeader || p.id == leaderId {
                message = "À \(p.name) de jouer."
            }
        }
    }

    func checkLastAlive() {
        let alive = lineup.filter { !eliminated.contains($0.id) }
        if alive.count == 1, let winner = alive.first {
            finishMatch(winner: winner)
        }
    }

    /// Victoire immédiate d'un joueur.
    func finishMatch(winner: Player, text: String? = nil) {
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
        message = text ?? "🏆 \(winner.name) gagne la partie de \(mode.title) !"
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

    /// Fin de partie au score (jeux à manches fixes).
    func finishMatchByScore(lowestWins: Bool) {
        let l = lineup
        guard let best = (lowestWins
            ? l.min(by: { score(of: $0) < score(of: $1) })
            : l.max(by: { score(of: $0) < score(of: $1) })) else { return }
        let bestScore = score(of: best)
        let tied = l.filter { score(of: $0) == bestScore }.count > 1
        finishMatch(winner: best,
                    text: text ?? "🏆 \(best.name) gagne la partie de \(mode.title)\(tied ? " (égalité en tête, premier cité)" : "") !")
    }
    // MARK: Annulation

    func pushSnapshot() {
        snapshots.append(Snapshot(
            players: players, scores: scores, currentIndex: currentIndex,
            dartsThisTurn: dartsThisTurn, turnStartScore: turnStartScore,
            legStartScore: legStartScore, marks: marks, progress: progress,
            lives: lives, isKiller: isKiller, assignedNumber: assignedNumber,
            openedNumbers: openedNumbers, eliminated: eliminated, finished: finished,
            ticOwners: ticOwners, knockTarget: knockTarget, currentMission: currentMission,
            treasureHidden: treasureHidden, treasureRound: treasureRound,
            scramPhase: scramPhase, scramClosed: scramClosed, scramRound: scramRound,
            hiddenTargets: hiddenTargets, ballHolder: ballHolder,
            balloonTotal: balloonTotal, balloonLimit: balloonLimit, balloonPopped: balloonPopped,
            roundTotals: roundTotals, foxId: foxId, leaderId: leaderId,
            leaderTargetNumber: leaderTargetNumber, leaderTargetMult: leaderTargetMult,
            bingoCards: bingoCards, conquestOwners: conquestOwners,
            battingSide: battingSide, wicketsDown: wicketsDown, inningsPlayed: inningsPlayed,
            wildNumber: wildNumber,
            turnPoints: turnPoints, turnBeds: turnBeds, turnBest: turnBest,
            turnHits: turnHits, missionDone: missionDone,
            message: message, winnerId: winnerId
        ))
        if snapshots.count > 400 { snapshots.removeFirst() }
    }

    func undo() {
        guard let s = snapshots.popLast() else {
            message = "Rien à annuler."
            return
        }
        players = s.players
        scores = s.scores
        currentIndex = s.currentIndex
        dartsThisTurn = s.dartsThisTurn
        turnStartScore = s.turnStartScore
        legStartScore = s.legStartScore
        marks = s.marks
        progress = s.progress
        lives = s.lives
        isKiller = s.isKiller
        assignedNumber = s.assignedNumber
        openedNumbers = s.openedNumbers
        eliminated = s.eliminated
        finished = s.finished
        ticOwners = s.ticOwners
        knockTarget = s.knockTarget
        currentMission = s.currentMission
        treasureHidden = s.treasureHidden
        treasureRound = s.treasureRound
        scramPhase = s.scramPhase
        scramClosed = s.scramClosed
        scramRound = s.scramRound
        hiddenTargets = s.hiddenTargets
        ballHolder = s.ballHolder
        balloonTotal = s.balloonTotal
        balloonLimit = s.balloonLimit
        balloonPopped = s.balloonPopped
        roundTotals = s.roundTotals
        foxId = s.foxId
        leaderId = s.leaderId
        leaderTargetNumber = s.leaderTargetNumber
        leaderTargetMult = s.leaderTargetMult
        bingoCards = s.bingoCards
        conquestOwners = s.conquestOwners
        battingSide = s.battingSide
        wicketsDown = s.wicketsDown
        inningsPlayed = s.inningsPlayed
        wildNumber = s.wildNumber
        turnPoints = s.turnPoints
        turnBeds = s.turnBeds
        turnBest = s.turnBest
        turnHits = s.turnHits
        missionDone = s.missionDone
        message = "↩️ Annulé. " + s.message
        winnerId = s.winnerId
    }

    // MARK: Sorties conseillées (X01)

    /// Table de sorties vérifiée : couvre toutes les valeurs de 2 à 170.
    func checkoutHint(for remaining: Int) -> String? {
        guard remaining >= 2, remaining <= 170 else { return nil }
        let singles: [(Int, String)] = (1...20).map { ($0, "S\($0)") } + [(25, "25")]
        let doubles: [(Int, String)] = (1...20).map { ($0 * 2, "D\($0)") } + [(50, "BULL")]
        let triples: [(Int, String)] = (1...20).map { ($0 * 3, "T\($0)") }

        // 1 fléchette
        if let d = doubles.first(where: { $0.0 == remaining }) { return d.1 }

        // 2 fléchettes : X + double
        for (v, lbl) in singles + doubles + triples {
            let rest = remaining - v
            if rest >= 2, let d = doubles.first(where: { $0.0 == rest }) {
                return "\(lbl) \(d.1)"
            }
        }
        // 3 fléchettes : X + Y + double
        for (v1, l1) in triples + doubles + singles {
            for (v2, l2) in singles + doubles + triples {
                let rest = remaining - v1 - v2
                if rest >= 2, let d = doubles.first(where: { $0.0 == rest }) {
                    return "\(l1) \(l2) \(d.1)"
                }
            }
        }
        return nil
    }
}
