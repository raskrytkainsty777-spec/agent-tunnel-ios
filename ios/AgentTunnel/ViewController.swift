import UIKit

class ViewController: UIViewController {

    // ─── UI Elements ───────────────────────────────────────────
    private let scrollView = UIScrollView()
    private let contentView = UIView()

    private let titleLabel = UILabel()
    private let subtitleLabel = UILabel()

    private let statusCard = UIView()
    private let statusLabel = UILabel()
    private let portLabel = UILabel()

    private let settingsCard = UIView()
    private let serverLabel = UILabel()
    private let serverField = UITextField()
    private let tokenLabel = UILabel()
    private let tokenField = UITextField()

    private let connectButton = UIButton(type: .system)

    private let infoCard = UIView()
    private let infoLabel = UILabel()

    // ─── Init ──────────────────────────────────────────────────
    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = UIColor(red: 0.96, green: 0.96, blue: 0.96, alpha: 1)
        setupUI()
        loadSettings()

        // Слушаем статус от TunnelService
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(onStatusChanged(_:)),
            name: .tunnelStatusChanged,
            object: nil
        )
    }

    // ─── Setup UI ──────────────────────────────────────────────
    private func setupUI() {
        // ScrollView
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(scrollView)
        contentView.translatesAutoresizingMaskIntoConstraints = false
        scrollView.addSubview(contentView)

        NSLayoutConstraint.activate([
            scrollView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            scrollView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            scrollView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            contentView.topAnchor.constraint(equalTo: scrollView.topAnchor),
            contentView.leadingAnchor.constraint(equalTo: scrollView.leadingAnchor),
            contentView.trailingAnchor.constraint(equalTo: scrollView.trailingAnchor),
            contentView.bottomAnchor.constraint(equalTo: scrollView.bottomAnchor),
            contentView.widthAnchor.constraint(equalTo: scrollView.widthAnchor)
        ])

        let padding: CGFloat = 20

        // Title
        titleLabel.text = "Agent Tunnel"
        titleLabel.font = .boldSystemFont(ofSize: 28)
        titleLabel.textColor = UIColor(red: 0.1, green: 0.1, blue: 0.18, alpha: 1)
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(titleLabel)

        subtitleLabel.text = "Мобильный прокси для рассылок"
        subtitleLabel.font = .systemFont(ofSize: 14)
        subtitleLabel.textColor = .gray
        subtitleLabel.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(subtitleLabel)

        // Status Card
        setupCard(statusCard)
        statusLabel.text = "⚪ Отключено"
        statusLabel.font = .boldSystemFont(ofSize: 18)
        statusLabel.textColor = .white
        statusLabel.translatesAutoresizingMaskIntoConstraints = false
        statusCard.addSubview(statusLabel)

        portLabel.text = ""
        portLabel.font = .systemFont(ofSize: 13)
        portLabel.textColor = UIColor(white: 0.9, alpha: 1)
        portLabel.translatesAutoresizingMaskIntoConstraints = false
        statusCard.addSubview(portLabel)

        setStatusDisconnected()

        // Settings Card
        setupCard(settingsCard)
        settingsCard.backgroundColor = .white

        serverLabel.text = "Адрес сервера"
        serverLabel.font = .systemFont(ofSize: 12)
        serverLabel.textColor = .gray
        serverLabel.translatesAutoresizingMaskIntoConstraints = false
        settingsCard.addSubview(serverLabel)

        setupTextField(serverField, placeholder: "ws://123.45.67.89:7000", keyboardType: .URL)
        settingsCard.addSubview(serverField)

        tokenLabel.text = "Токен агента"
        tokenLabel.font = .systemFont(ofSize: 12)
        tokenLabel.textColor = .gray
        tokenLabel.translatesAutoresizingMaskIntoConstraints = false
        settingsCard.addSubview(tokenLabel)

        setupTextField(tokenField, placeholder: "agent_001", keyboardType: .default)
        settingsCard.addSubview(tokenField)

        // Connect Button
        connectButton.setTitle("Подключиться", for: .normal)
        connectButton.titleLabel?.font = .boldSystemFont(ofSize: 16)
        connectButton.setTitleColor(.white, for: .normal)
        connectButton.backgroundColor = UIColor(red: 0.26, green: 0.38, blue: 0.93, alpha: 1)
        connectButton.layer.cornerRadius = 12
        connectButton.translatesAutoresizingMaskIntoConstraints = false
        connectButton.addTarget(self, action: #selector(onConnectTapped), for: .touchUpInside)
        contentView.addSubview(connectButton)

        // Info Card
        setupCard(infoCard)
        infoCard.backgroundColor = .white
        infoLabel.text = "ℹ️ Как это работает\n\n1. Введи адрес сервера и токен\n2. Нажми «Подключиться»\n3. Не закрывай приложение полностью\n4. Твой трафик используется для рассылок"
        infoLabel.font = .systemFont(ofSize: 13)
        infoLabel.textColor = UIColor(red: 0.33, green: 0.33, blue: 0.33, alpha: 1)
        infoLabel.numberOfLines = 0
        infoLabel.translatesAutoresizingMaskIntoConstraints = false
        infoCard.addSubview(infoLabel)

        // Constraints
        NSLayoutConstraint.activate([
            titleLabel.topAnchor.constraint(equalTo: contentView.topAnchor, constant: padding),
            titleLabel.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: padding),

            subtitleLabel.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 4),
            subtitleLabel.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: padding),

            statusCard.topAnchor.constraint(equalTo: subtitleLabel.bottomAnchor, constant: 20),
            statusCard.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: padding),
            statusCard.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -padding),

            statusLabel.topAnchor.constraint(equalTo: statusCard.topAnchor, constant: 16),
            statusLabel.leadingAnchor.constraint(equalTo: statusCard.leadingAnchor, constant: 16),
            statusLabel.trailingAnchor.constraint(equalTo: statusCard.trailingAnchor, constant: -16),

            portLabel.topAnchor.constraint(equalTo: statusLabel.bottomAnchor, constant: 4),
            portLabel.leadingAnchor.constraint(equalTo: statusCard.leadingAnchor, constant: 16),
            portLabel.bottomAnchor.constraint(equalTo: statusCard.bottomAnchor, constant: -16),

            settingsCard.topAnchor.constraint(equalTo: statusCard.bottomAnchor, constant: 16),
            settingsCard.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: padding),
            settingsCard.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -padding),

            serverLabel.topAnchor.constraint(equalTo: settingsCard.topAnchor, constant: 16),
            serverLabel.leadingAnchor.constraint(equalTo: settingsCard.leadingAnchor, constant: 16),

            serverField.topAnchor.constraint(equalTo: serverLabel.bottomAnchor, constant: 6),
            serverField.leadingAnchor.constraint(equalTo: settingsCard.leadingAnchor, constant: 16),
            serverField.trailingAnchor.constraint(equalTo: settingsCard.trailingAnchor, constant: -16),
            serverField.heightAnchor.constraint(equalToConstant: 44),

            tokenLabel.topAnchor.constraint(equalTo: serverField.bottomAnchor, constant: 16),
            tokenLabel.leadingAnchor.constraint(equalTo: settingsCard.leadingAnchor, constant: 16),

            tokenField.topAnchor.constraint(equalTo: tokenLabel.bottomAnchor, constant: 6),
            tokenField.leadingAnchor.constraint(equalTo: settingsCard.leadingAnchor, constant: 16),
            tokenField.trailingAnchor.constraint(equalTo: settingsCard.trailingAnchor, constant: -16),
            tokenField.heightAnchor.constraint(equalToConstant: 44),
            tokenField.bottomAnchor.constraint(equalTo: settingsCard.bottomAnchor, constant: -16),

            connectButton.topAnchor.constraint(equalTo: settingsCard.bottomAnchor, constant: 16),
            connectButton.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: padding),
            connectButton.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -padding),
            connectButton.heightAnchor.constraint(equalToConstant: 54),

            infoCard.topAnchor.constraint(equalTo: connectButton.bottomAnchor, constant: 16),
            infoCard.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: padding),
            infoCard.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -padding),
            infoCard.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -padding),

            infoLabel.topAnchor.constraint(equalTo: infoCard.topAnchor, constant: 16),
            infoLabel.leadingAnchor.constraint(equalTo: infoCard.leadingAnchor, constant: 16),
            infoLabel.trailingAnchor.constraint(equalTo: infoCard.trailingAnchor, constant: -16),
            infoLabel.bottomAnchor.constraint(equalTo: infoCard.bottomAnchor, constant: -16),
        ])
    }

    private func setupCard(_ card: UIView) {
        card.backgroundColor = UIColor(red: 0.4, green: 0.44, blue: 0.56, alpha: 1)
        card.layer.cornerRadius = 12
        card.layer.shadowColor = UIColor.black.cgColor
        card.layer.shadowOpacity = 0.08
        card.layer.shadowOffset = CGSize(width: 0, height: 2)
        card.layer.shadowRadius = 8
        card.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(card)
    }

    private func setupTextField(_ field: UITextField, placeholder: String, keyboardType: UIKeyboardType) {
        field.placeholder = placeholder
        field.keyboardType = keyboardType
        field.autocapitalizationType = .none
        field.autocorrectionType = .no
        field.backgroundColor = UIColor(red: 0.94, green: 0.94, blue: 0.94, alpha: 1)
        field.layer.cornerRadius = 8
        field.leftView = UIView(frame: CGRect(x: 0, y: 0, width: 12, height: 0))
        field.leftViewMode = .always
        field.translatesAutoresizingMaskIntoConstraints = false
    }

    // ─── Actions ───────────────────────────────────────────────
    @objc private func onConnectTapped() {
        view.endEditing(true)

        if TunnelService.shared.isConnected {
            TunnelService.shared.disconnect()
            return
        }

        let serverUrl = serverField.text?.trimmingCharacters(in: .whitespaces) ?? ""
        let token = tokenField.text?.trimmingCharacters(in: .whitespaces) ?? ""

        guard !serverUrl.isEmpty else {
            showAlert("Введи адрес сервера")
            return
        }
        guard !token.isEmpty else {
            showAlert("Введи токен агента")
            return
        }

        saveSettings()
        TunnelService.shared.connect(serverUrl: serverUrl, token: token)
    }

    @objc private func onStatusChanged(_ notification: Notification) {
        DispatchQueue.main.async {
            guard let info = notification.userInfo else { return }
            let status = info["status"] as? String ?? ""
            let port = info["port"] as? Int ?? 0
            let connected = info["connected"] as? Bool ?? false

            self.statusLabel.text = status
            self.portLabel.text = port > 0 ? "SOCKS5 порт: \(port)" : ""

            if connected {
                self.setStatusConnected()
            } else {
                self.setStatusDisconnected()
            }
        }
    }

    private func setStatusConnected() {
        statusCard.backgroundColor = UIColor(red: 0.02, green: 0.84, blue: 0.63, alpha: 1)
        connectButton.setTitle("Отключиться", for: .normal)
        connectButton.backgroundColor = UIColor(red: 0.83, green: 0.18, blue: 0.18, alpha: 1)
    }

    private func setStatusDisconnected() {
        statusCard.backgroundColor = UIColor(red: 0.42, green: 0.46, blue: 0.53, alpha: 1)
        connectButton.setTitle("Подключиться", for: .normal)
        connectButton.backgroundColor = UIColor(red: 0.26, green: 0.38, blue: 0.93, alpha: 1)
    }

    // ─── Settings ──────────────────────────────────────────────
    private func saveSettings() {
        UserDefaults.standard.set(serverField.text, forKey: "server_url")
        UserDefaults.standard.set(tokenField.text, forKey: "agent_token")
    }

    private func loadSettings() {
        serverField.text = UserDefaults.standard.string(forKey: "server_url") ?? ""
        tokenField.text = UserDefaults.standard.string(forKey: "agent_token") ?? ""
    }

    private func showAlert(_ message: String) {
        let alert = UIAlertController(title: nil, message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        present(alert, animated: true)
    }
}
