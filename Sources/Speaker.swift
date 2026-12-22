import Combine
import CoreBluetooth

/// Talks to the Z407 the way its wireless dial does.
/// Protocol: github.com/freundTech/logi-z407-reverse-engineering (doc/Protocol.md)
final class Speaker: NSObject, ObservableObject {
    enum Link { case searching, connecting, ready, bluetoothOff, unauthorized }
    enum Input: CaseIterable { case bluetooth, aux, usb }

    @Published private(set) var link = Link.searching
    /// Unknown until the speaker confirms a switch; it doesn't report its input on connect.
    @Published private(set) var input: Input?

    private let serviceID = CBUUID(string: "FDC2")
    private let commandID = CBUUID(string: "C2E758B9-0E78-41E0-B0CB-98A593193FC5")
    private let responseID = CBUUID(string: "B84AC9C6-29C5-46D4-BBA1-9D534784330F")

    private var central: CBCentralManager!
    private var peripheral: CBPeripheral?
    private var command: CBCharacteristic?
    private var active = true

    override init() {
        super.init()
        central = CBCentralManager(delegate: self, queue: nil)
    }

    func volumeUp() { send(0x80, 0x02) }
    func volumeDown() { send(0x80, 0x03) }
    func bassUp() { send(0x80, 0x00) }
    func bassDown() { send(0x80, 0x01) }

    func select(_ input: Input) {
        switch input {
        case .bluetooth: send(0x81, 0x01)
        case .aux: send(0x81, 0x02)
        case .usb: send(0x81, 0x03)
        }
    }

    /// The speaker takes one remote at a time and hides from the rest while it has one,
    /// so let go in the background or the Mac `z407` script can't reach it.
    func suspend() {
        active = false
        central.stopScan()
        if let peripheral { central.cancelPeripheralConnection(peripheral) }
    }

    func resume() {
        active = true
        search()
    }

    private func search() {
        guard active, central.state == .poweredOn, peripheral == nil else { return }
        link = .searching
        central.scanForPeripherals(withServices: [serviceID])
    }

    private func dropped() {
        peripheral = nil
        command = nil
        if central.state == .poweredOn { link = .searching }
        search()
    }

    private func send(_ bytes: UInt8...) {
        guard let peripheral, let command else { return }
        peripheral.writeValue(Data(bytes), for: command, type: .withoutResponse)
    }
}

extension Speaker: CBCentralManagerDelegate {
    func centralManagerDidUpdateState(_ central: CBCentralManager) {
        switch central.state {
        case .poweredOn:
            search()
        case .unauthorized:
            link = .unauthorized
        case .poweredOff, .unsupported:
            peripheral = nil
            command = nil
            link = .bluetoothOff
        default:
            break
        }
    }

    func centralManager(_ central: CBCentralManager, didDiscover peripheral: CBPeripheral,
                        advertisementData: [String: Any], rssi RSSI: NSNumber) {
        central.stopScan()
        self.peripheral = peripheral // CoreBluetooth doesn't keep it alive for us
        peripheral.delegate = self
        link = .connecting
        central.connect(peripheral)
    }

    func centralManager(_ central: CBCentralManager, didConnect peripheral: CBPeripheral) {
        peripheral.discoverServices([serviceID])
    }

    func centralManager(_ central: CBCentralManager, didFailToConnect peripheral: CBPeripheral, error: Error?) {
        dropped()
    }

    func centralManager(_ central: CBCentralManager, didDisconnectPeripheral peripheral: CBPeripheral, error: Error?) {
        dropped()
    }
}

extension Speaker: CBPeripheralDelegate {
    func peripheral(_ peripheral: CBPeripheral, didDiscoverServices error: Error?) {
        guard let service = peripheral.services?.first(where: { $0.uuid == serviceID }) else { return }
        peripheral.discoverCharacteristics([commandID, responseID], for: service)
    }

    func peripheral(_ peripheral: CBPeripheral, didDiscoverCharacteristicsFor service: CBService, error: Error?) {
        command = service.characteristics?.first { $0.uuid == commandID }
        if let response = service.characteristics?.first(where: { $0.uuid == responseID }) {
            peripheral.setNotifyValue(true, for: response)
        }
    }

    func peripheral(_ peripheral: CBPeripheral, didUpdateNotificationStateFor characteristic: CBCharacteristic, error: Error?) {
        // Listening now, so start the handshake. Without it the speaker hangs up after a few seconds.
        send(0x84, 0x05)
    }

    func peripheral(_ peripheral: CBPeripheral, didUpdateValueFor characteristic: CBCharacteristic, error: Error?) {
        guard let value = characteristic.value else { return }
        switch [UInt8](value) {
        case [0xD4, 0x05, 0x01]: send(0x84, 0x00)
        // The speaker ends the handshake with either code; which one varies between connections
        case [0xD4, 0x00, 0x01], [0xD4, 0x00, 0x03]: link = .ready
        case [0xC1, 0x01], [0xCF, 0x04]: input = .bluetooth
        case [0xC1, 0x02], [0xCF, 0x05]: input = .aux
        case [0xC1, 0x03], [0xCF, 0x06]: input = .usb
        default: break
        }
    }
}
