import Foundation
import UIKit

extension Notification.Name {
    static let tunnelStatusChanged = Notification.Name("tunnelStatusChanged")
}

class TunnelService: NSObject {

    static let shared = TunnelService()

    private(set) var isConnected = false
    private var webSocketTask: URLSessionWebSocketTask?
    private var urlSession: URLSession!
    private var reconnectTimer: Timer?
    private var backgroundTaskID: UIBackgroundTaskIdentifier = .invalid
    private var keepAliveTimer: Timer?

    private var serverUrl = ""
    private var token = ""
    private var assignedPort = 0

    private var channels: [String: TunnelChannel] = [:]
    private let channelsLock = NSLock()

    override init() {
        super.init()
        urlSession = URLSession(configuration: .default, delegate: nil, delegateQueue: .main)
    }

    // ─── Connect ───────────────────────────────────────────────
    func connect(serverUrl: String, token: String) {
        self.serverUrl = serverUrl
        self.token = token
        openWebSocket()
    }

    func disconnect() {
        reconnectTimer?.invalidate()
        keepAliveTimer?.invalidate()
        webSocketTask?.cancel(with: .normalClosure, reason: nil)
        webSocketTask = nil
        isConnected = false
        assignedPort = 0
        closeAllChannels()
        postStatus("⚪ Отключено", port: 0, connected: false)
    }

    // ─── WebSocket ─────────────────────────────────────────────
    private func openWebSocket() {
        guard let url = buildWsURL() else {
            postStatus("❌ Неверный адрес сервера", port: 0, connected: false)
            return
        }

        postStatus("🔄 Подключение...", port: 0, connected: false)

        var request = URLRequest(url: url)
        request.timeoutInterval = 10

        webSocketTask = urlSession.webSocketTask(with: request)
        webSocketTask?.resume()

        // Регистрируем агента
        sendMessage(["type": "register", "token": token])

        // Начинаем читать сообщения
        receiveMessage()

        // Пинг каждые 25 секунд
        keepAliveTimer = Timer.scheduledTimer(withTimeInterval: 25, repeats: true) { [weak self] _ in
            self?.sendMessage(["type": "ping"])
        }
    }

    private func receiveMessage() {
        webSocketTask?.receive { [weak self] result in
            guard let self = self else { return }
            switch result {
            case .success(let message):
                switch message {
                case .string(let text):
                    self.handleMessage(text)
                default:
                    break
                }
                // Продолжаем читать
                self.receiveMessage()

            case .failure(let error):
                print("WebSocket error: \(error)")
                self.isConnected = false
                self.postStatus("⚠️ Соединение потеряно", port: 0, connected: false)
                self.scheduleReconnect()
            }
        }
    }

    private func handleMessage(_ text: String) {
        guard let data = text.data(using: .utf8),
              let msg = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let type = msg["type"] as? String else { return }

        switch type {
        case "registered":
            let port = msg["port"] as? Int ?? 0
            assignedPort = port
            isConnected = true
            postStatus("✅ Активен (порт \(port))", port: port, connected: true)

        case "new_conn":
            guard let connId = msg["conn_id"] as? String,
                  let host = msg["host"] as? String,
                  let port = msg["port"] as? Int else { return }
            openChannel(connId: connId, host: host, port: port)

        case "data":
            guard let connId = msg["conn_id"] as? String,
                  let payload = msg["payload"] as? String,
                  let data = Data(base64Encoded: payload) else { return }
            channelsLock.lock()
            let channel = channels[connId]
            channelsLock.unlock()
            channel?.writeToTarget(data)

        case "conn_close":
            guard let connId = msg["conn_id"] as? String else { return }
            channelsLock.lock()
            channels.removeValue(forKey: connId)?.close()
            channelsLock.unlock()

        case "pong":
            break

        default:
            break
        }
    }

    // ─── Channels ──────────────────────────────────────────────
    private func openChannel(connId: String, host: String, port: Int) {
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            guard let self = self else { return }

            let channel = TunnelChannel(
                connId: connId,
                host: host,
                port: port,
                onData: { [weak self] data in
                    self?.sendMessage([
                        "type": "data",
                        "conn_id": connId,
                        "payload": data.base64EncodedString()
                    ])
                },
                onClose: { [weak self] in
                    self?.channelsLock.lock()
                    self?.channels.removeValue(forKey: connId)
                    self?.channelsLock.unlock()
                    self?.sendMessage(["type": "conn_close", "conn_id": connId])
                }
            )

            if channel.connect() {
                self.channelsLock.lock()
                self.channels[connId] = channel
                self.channelsLock.unlock()

                self.sendMessage(["type": "conn_ready", "conn_id": connId])
                channel.startReading()
            } else {
                self.sendMessage(["type": "conn_close", "conn_id": connId])
            }
        }
    }

    private func closeAllChannels() {
        channelsLock.lock()
        channels.values.forEach { $0.close() }
        channels.removeAll()
        channelsLock.unlock()
    }

    // ─── Helpers ───────────────────────────────────────────────
    func sendMessage(_ dict: [String: Any]) {
        guard let data = try? JSONSerialization.data(withJSONObject: dict),
              let text = String(data: data, encoding: .utf8) else { return }
        webSocketTask?.send(.string(text)) { _ in }
    }

    private func buildWsURL() -> URL? {
        var urlStr = serverUrl.trimmingCharacters(in: .whitespaces)
        if urlStr.hasPrefix("http://") {
            urlStr = urlStr.replacingOccurrences(of: "http://", with: "ws://")
        } else if urlStr.hasPrefix("https://") {
            urlStr = urlStr.replacingOccurrences(of: "https://", with: "wss://")
        } else if !urlStr.hasPrefix("ws://") && !urlStr.hasPrefix("wss://") {
            urlStr = "ws://\(urlStr)"
        }
        if !urlStr.hasSuffix("/tunnel/connect") {
            urlStr += "/tunnel/connect"
        }
        return URL(string: urlStr)
    }

    private func scheduleReconnect() {
        guard !serverUrl.isEmpty else { return }
        reconnectTimer?.invalidate()
        reconnectTimer = Timer.scheduledTimer(withTimeInterval: 5, repeats: false) { [weak self] _ in
            guard let self = self, !self.isConnected else { return }
            self.openWebSocket()
        }
    }

    private func postStatus(_ status: String, port: Int, connected: Bool) {
        DispatchQueue.main.async {
            NotificationCenter.default.post(
                name: .tunnelStatusChanged,
                object: nil,
                userInfo: ["status": status, "port": port, "connected": connected]
            )
        }
    }

    // ─── Background Task ───────────────────────────────────────
    func startBackgroundTask() {
        backgroundTaskID = UIApplication.shared.beginBackgroundTask(withName: "TunnelKeepAlive") {
            // Время истекло — пробуем продлить
            self.startBackgroundTask()
        }
    }

    func stopBackgroundTask() {
        if backgroundTaskID != .invalid {
            UIApplication.shared.endBackgroundTask(backgroundTaskID)
            backgroundTaskID = .invalid
        }
    }
}
