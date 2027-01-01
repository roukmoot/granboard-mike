import Foundation
import CoreBluetooth

/// Connexion Bluetooth à la Granboard 3S.
///
/// Protocole (documenté publiquement par la communauté) :
/// - service BLE 442f1570-8a00-9a28-cbe1-e1d4212d53eb
/// - la cible envoie une notification par impact, quelques octets ASCII
///   (ex. "3.4@" = triple 20), et "BTN@" pour son bouton reset.
/// L'écran "Cible" affiche le journal brut : si un code inconnu arrive,
/// on le verra et on corrigera la table.
final class GranboardBLE: NSObject, ObservableObject, CBCentralManagerDelegate, CBPeripheralDelegate {
    @Published var statusText: String = "Bluetooth en attente…"
    @Published var isConnected: Bool = false
    @Published var lastHitLabel: String = "—"
    @Published var rawLog: [String] = []

    var onHit: ((DartHit) -> Void)?
    var onResetButton: (() -> Void)?

    private var central: CBCentralManager!
    private var peripheral: CBPeripheral?
    private let serviceUUID = CBUUID(string: "442f1570-8a00-9a28-cbe1-e1d4212d53eb")

    override init() {
        super.init()
        central = CBCentralManager(delegate: self, queue: nil)
    }

    func startScan() {
        guard central.state == .poweredOn else {
            statusText = "Active le Bluetooth de l'iPhone, puis réessaie."
            return
        }
        statusText = "Recherche de la Granboard… (cible allumée, appli Granboard fermée)"
        central.scanForPeripherals(withServices: [serviceUUID], options: nil)
    }

    func disconnect() {
        if let p = peripheral { central.cancelPeripheralConnection(p) }
    }

    // MARK: CBCentralManagerDelegate

    func centralManagerDidUpdateState(_ central: CBCentralManager) {
        switch central.state {
        case .poweredOn:
            statusText = "Bluetooth prêt. Appuie sur « Connecter la cible »."
        case .unauthorized:
            statusText = "Bluetooth refusé pour l'appli : Réglages → Granboard Mike → Bluetooth."
        case .poweredOff:
            statusText = "Bluetooth éteint sur l'iPhone."
        default:
            statusText = "Bluetooth indisponible pour le moment."
        }
    }

    func centralManager(_ central: CBCentralManager, didDiscover peripheral: CBPeripheral,
                        advertisementData: [String: Any], rssi RSSI: NSNumber) {
        self.peripheral = peripheral
        peripheral.delegate = self
        central.stopScan()
        statusText = "Cible trouvée (\(peripheral.name ?? "Granboard")), connexion…"
        central.connect(peripheral, options: nil)
    }

    func centralManager(_ central: CBCentralManager, didConnect peripheral: CBPeripheral) {
        isConnected = true
        statusText = "Connecté à la cible ✅ Lance une fléchette pour tester."
        peripheral.discoverServices([serviceUUID])
    }

    func centralManager(_ central: CBCentralManager, didDisconnectPeripheral peripheral: CBPeripheral, error: Error?) {
        isConnected = false
        statusText = "Cible déconnectée. Appuie sur « Connecter la cible » pour reprendre."
    }

    func centralManager(_ central: CBCentralManager, didFailToConnect peripheral: CBPeripheral, error: Error?) {
        statusText = "Échec de connexion : \(error?.localizedDescription ?? "raison inconnue")"
    }

    // MARK: CBPeripheralDelegate

    func peripheral(_ peripheral: CBPeripheral, didDiscoverServices error: Error?) {
        guard let services = peripheral.services else { return }
        for service in services {
            peripheral.discoverCharacteristics(nil, for: service)
        }
    }

    func peripheral(_ peripheral: CBPeripheral, didDiscoverCharacteristicsFor service: CBService, error: Error?) {
        guard let characteristics = service.characteristics else { return }
        for characteristic in characteristics {
            log("Caractéristique \(characteristic.uuid.uuidString) propriétés=\(characteristic.properties.rawValue)")
            if characteristic.properties.contains(.notify) || characteristic.properties.contains(.indicate) {
                peripheral.setNotifyValue(true, for: characteristic)
            }
        }
    }

    func peripheral(_ peripheral: CBPeripheral, didUpdateValueFor characteristic: CBCharacteristic, error: Error?) {
        guard let data = characteristic.value else { return }
        let bytes = [UInt8](data)
        let key = bytes.map(String.init).joined(separator: "-")
        let ascii = String(bytes: bytes, encoding: .ascii) ?? "?"
        log("Reçu : \(key)  (\"\(ascii)\")")

        if key == "66-84-78-64" {           // "BTN@" : bouton reset de la cible
            lastHitLabel = "Bouton cible"
            onResetButton?()
            return
        }
        if let hit = Self.segmentTable[key] {
            lastHitLabel = hit.label
            onHit?(hit)
        } else {
            lastHitLabel = "Code inconnu : \(key)"
        }
    }

    private func log(_ line: String) {
        rawLog.insert(line, at: 0)
        if rawLog.count > 60 { rawLog.removeLast() }
    }

    // MARK: Table des segments (82 codes : 20 numéros × 4 zones + 25 + BULL)

    static let segmentTable: [String: DartHit] = [
        "50-46-51-64": .single(1),
        "50-46-52-64": .triple(1),
        "50-46-53-64": .single(1),
        "50-46-54-64": .double(1),
        "57-46-49-64": .single(2),
        "57-46-48-64": .triple(2),
        "57-46-50-64": .single(2),
        "56-46-50-64": .double(2),
        "55-46-49-64": .single(3),
        "55-46-48-64": .triple(3),
        "55-46-50-64": .single(3),
        "56-46-52-64": .double(3),
        "48-46-49-64": .single(4),
        "48-46-51-64": .triple(4),
        "48-46-53-64": .single(4),
        "48-46-54-64": .double(4),
        "53-46-49-64": .single(5),
        "53-46-50-64": .triple(5),
        "53-46-52-64": .single(5),
        "52-46-54-64": .double(5),
        "49-46-48-64": .single(6),
        "49-46-49-64": .triple(6),
        "49-46-51-64": .single(6),
        "52-46-52-64": .double(6),
        "49-49-46-49-64": .single(7),
        "49-49-46-50-64": .triple(7),
        "49-49-46-52-64": .single(7),
        "56-46-54-64": .double(7),
        "54-46-50-64": .single(8),
        "54-46-52-64": .triple(8),
        "54-46-53-64": .single(8),
        "54-46-54-64": .double(8),
        "57-46-51-64": .single(9),
        "57-46-52-64": .triple(9),
        "57-46-53-64": .single(9),
        "57-46-54-64": .double(9),
        "50-46-48-64": .single(10),
        "50-46-49-64": .triple(10),
        "50-46-50-64": .single(10),
        "52-46-51-64": .double(10),
        "55-46-51-64": .single(11),
        "55-46-52-64": .triple(11),
        "55-46-53-64": .single(11),
        "55-46-54-64": .double(11),
        "53-46-48-64": .single(12),
        "53-46-51-64": .triple(12),
        "53-46-53-64": .single(12),
        "53-46-54-64": .double(12),
        "48-46-48-64": .single(13),
        "48-46-50-64": .triple(13),
        "48-46-52-64": .single(13),
        "52-46-53-64": .double(13),
        "49-48-46-51-64": .single(14),
        "49-48-46-52-64": .triple(14),
        "49-48-46-53-64": .single(14),
        "49-48-46-54-64": .double(14),
        "51-46-48-64": .single(15),
        "51-46-49-64": .triple(15),
        "51-46-50-64": .single(15),
        "52-46-50-64": .double(15),
        "49-49-46-48-64": .single(16),
        "49-49-46-51-64": .triple(16),
        "49-49-46-53-64": .single(16),
        "49-49-46-54-64": .double(16),
        "49-48-46-49-64": .single(17),
        "49-48-46-48-64": .triple(17),
        "49-48-46-50-64": .single(17),
        "56-46-51-64": .double(17),
        "49-46-50-64": .single(18),
        "49-46-52-64": .triple(18),
        "49-46-53-64": .single(18),
        "49-46-54-64": .double(18),
        "54-46-49-64": .single(19),
        "54-46-48-64": .triple(19),
        "54-46-51-64": .single(19),
        "56-46-53-64": .double(19),
        "51-46-51-64": .single(20),
        "51-46-52-64": .triple(20),
        "51-46-53-64": .single(20),
        "51-46-54-64": .double(20),
        "56-46-48-64": .outerBull,
        "52-46-48-64": .innerBull
    ]
}
