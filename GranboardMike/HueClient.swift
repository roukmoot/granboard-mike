import Foundation
import UIKit

struct HueLight: Identifiable, Equatable {
    var id: String
    var name: String
}

/// Philips Hue en 100 % local (API du pont, aucun compte internet).
/// Première fois : saisir l'adresse IP du pont, appuyer sur son bouton
/// rond, puis « Associer » dans les 30 secondes.
final class HueClient: ObservableObject {
    @Published var bridgeIP: String {
        didSet { UserDefaults.standard.set(bridgeIP, forKey: "hue.bridgeIP") }
    }
    @Published var username: String {
        didSet { UserDefaults.standard.set(username, forKey: "hue.username") }
    }
    @Published var lights: [HueLight] = []
    @Published var selectedLightIds: Set<String> {
        didSet { UserDefaults.standard.set(Array(selectedLightIds), forKey: "hue.selected") }
    }
    @Published var statusText: String = ""

    init() {
        bridgeIP = UserDefaults.standard.string(forKey: "hue.bridgeIP") ?? ""
        username = UserDefaults.standard.string(forKey: "hue.username") ?? ""
        selectedLightIds = Set(UserDefaults.standard.stringArray(forKey: "hue.selected") ?? [])
    }

    var isPaired: Bool { !bridgeIP.isEmpty && !username.isEmpty }

    func pair() {
        let ip = bridgeIP.trimmingCharacters(in: .whitespaces)
        guard !ip.isEmpty, let url = URL(string: "http://\(ip)/api") else {
            statusText = "Saisis d'abord l'adresse IP du pont Hue (visible dans l'appli Hue)."
            return
        }
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.httpBody = try? JSONSerialization.data(withJSONObject: ["devicetype": "granboard_mike#iphone"])
        statusText = "Association… (le bouton du pont doit avoir été pressé il y a moins de 30 s)"
        URLSession.shared.dataTask(with: request) { [weak self] data, _, error in
            DispatchQueue.main.async {
                guard let self else { return }
                if let error {
                    self.statusText = "Pont injoignable : \(error.localizedDescription)"
                    return
                }
                guard let data,
                      let array = try? JSONSerialization.jsonObject(with: data) as? [[String: Any]],
                      let first = array.first else {
                    self.statusText = "Réponse du pont illisible."
                    return
                }
                if let success = first["success"] as? [String: Any],
                   let user = success["username"] as? String {
                    self.username = user
                    self.statusText = "Pont associé ✅ Récupère maintenant la liste des lumières."
                    self.fetchLights()
                } else if let err = first["error"] as? [String: Any],
                          let description = err["description"] as? String {
                    self.statusText = "Le pont refuse : \(description). Appuie sur son bouton rond et réessaie vite."
                } else {
                    self.statusText = "Association échouée, réessaie après avoir pressé le bouton du pont."
                }
            }
        }.resume()
    }

    func fetchLights() {
        guard isPaired, let url = URL(string: "http://\(bridgeIP)/api/\(username)/lights") else {
            statusText = "Associe d'abord le pont."
            return
        }
        URLSession.shared.dataTask(with: url) { [weak self] data, _, error in
            DispatchQueue.main.async {
                guard let self else { return }
                if let error {
                    self.statusText = "Pont injoignable : \(error.localizedDescription)"
                    return
                }
                guard let data,
                      let dict = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
                    self.statusText = "Liste des lumières illisible."
                    return
                }
                self.lights = dict.compactMap { id, value in
                    guard let light = value as? [String: Any],
                          let name = light["name"] as? String else { return nil }
                    return HueLight(id: id, name: name)
                }.sorted { $0.name < $1.name }
                self.statusText = "\(self.lights.count) lumière(s) trouvée(s). Coche celles de la cible."
            }
        }.resume()
    }

    /// Met les lumières choisies à la couleur du joueur.
    func setColor(hex: String) {
        guard isPaired, !selectedLightIds.isEmpty else { return }
        let cleaned = hex.trimmingCharacters(in: CharacterSet(charactersIn: "#"))
        let value = UInt64(cleaned, radix: 16) ?? 0
        let uiColor = UIColor(
            red: CGFloat((value >> 16) & 0xFF) / 255.0,
            green: CGFloat((value >> 8) & 0xFF) / 255.0,
            blue: CGFloat(value & 0xFF) / 255.0,
            alpha: 1
        )
        var h: CGFloat = 0, s: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        uiColor.getHue(&h, saturation: &s, brightness: &b, alpha: &a)
        sendState([
            "on": true,
            "hue": Int(h * 65535),
            "sat": Int(max(s, 0.85) * 254),
            "bri": 254,
            "transitiontime": 4
        ])
    }

    /// Flash doré pour un 180 ou une victoire.
    func celebrate() {
        guard isPaired, !selectedLightIds.isEmpty else { return }
        sendState(["on": true, "hue": 9000, "sat": 254, "bri": 254, "transitiontime": 1])
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.7) { [weak self] in
            self?.sendState(["on": true, "hue": 9000, "sat": 120, "bri": 140, "transitiontime": 6])
        }
    }

    /// Bref passage au rouge pour un bust.
    func bustFlash() {
        guard isPaired, !selectedLightIds.isEmpty else { return }
        sendState(["on": true, "hue": 0, "sat": 254, "bri": 254, "transitiontime": 1])
    }

    private func sendState(_ state: [String: Any]) {
        for id in selectedLightIds {
            guard let url = URL(string: "http://\(bridgeIP)/api/\(username)/lights/\(id)/state") else { continue }
            var request = URLRequest(url: url)
            request.httpMethod = "PUT"
            request.httpBody = try? JSONSerialization.data(withJSONObject: state)
            URLSession.shared.dataTask(with: request).resume()
        }
    }
}
