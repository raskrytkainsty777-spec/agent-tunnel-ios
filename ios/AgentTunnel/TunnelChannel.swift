import Foundation
import Network

class TunnelChannel {

    private let connId: String
    private let host: String
    private let port: Int
    private let onData: (Data) -> Void
    private let onClose: () -> Void

    private var connection: NWConnection?
    private var isClosed = false

    init(connId: String, host: String, port: Int,
         onData: @escaping (Data) -> Void,
         onClose: @escaping () -> Void) {
        self.connId = connId
        self.host = host
        self.port = port
        self.onData = onData
        self.onClose = onClose
    }

    func connect() -> Bool {
        let endpoint = NWEndpoint.hostPort(
            host: NWEndpoint.Host(host),
            port: NWEndpoint.Port(integerLiteral: UInt16(port))
        )

        let params = NWParameters.tcp
        connection = NWConnection(to: endpoint, using: params)

        let semaphore = DispatchSemaphore(value: 0)
        var success = false

        connection?.stateUpdateHandler = { state in
            switch state {
            case .ready:
                success = true
                semaphore.signal()
            case .failed, .cancelled:
                semaphore.signal()
            default:
                break
            }
        }

        connection?.start(queue: .global(qos: .userInitiated))
        semaphore.wait()
        return success
    }

    func startReading() {
        receiveData()
    }

    private func receiveData() {
        connection?.receive(minimumIncompleteLength: 1, maximumLength: 8192) { [weak self] data, _, isComplete, error in
            guard let self = self, !self.isClosed else { return }

            if let data = data, !data.isEmpty {
                self.onData(data)
            }

            if isComplete || error != nil {
                self.close()
                return
            }

            self.receiveData()
        }
    }

    func writeToTarget(_ data: Data) {
        guard !isClosed else { return }
        connection?.send(content: data, completion: .contentProcessed { [weak self] error in
            if error != nil {
                self?.close()
            }
        })
    }

    func close() {
        guard !isClosed else { return }
        isClosed = true
        connection?.cancel()
        onClose()
    }
}
