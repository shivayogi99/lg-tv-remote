//
//  ContentView.swift
//  LG-Tv-Remote
//
//  Created by Anusha on 5/16/26.
//

import SwiftUI
import Network
import Darwin

// MARK: - View

struct ContentView: View {
    @State private var remote = TVRemote()
    @State private var showSettings = false
    @State private var showKeyboard = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 16) {
                Spacer(minLength: 0)

                RemoteButton(title: "Power", systemImage: "power", tint: .red) {
                    Task { await remote.togglePower() }
                }

                HStack(spacing: 12) {
                    RemoteButton(title: "Vol \u{2212}", systemImage: "speaker.wave.1.fill", tint: .blue) {
                        Task { await remote.volumeDown() }
                    }
                    RemoteButton(title: remote.isMuted ? "Unmute" : "Mute",
                                 systemImage: remote.isMuted ? "speaker.fill" : "speaker.slash.fill",
                                 tint: .indigo) {
                        Task { await remote.toggleMute() }
                    }
                    RemoteButton(title: "Vol +", systemImage: "speaker.wave.3.fill", tint: .blue) {
                        Task { await remote.volumeUp() }
                    }
                }

                DPad(
                    up: { Task { await remote.dpadUp() } },
                    down: { Task { await remote.dpadDown() } },
                    left: { Task { await remote.dpadLeft() } },
                    right: { Task { await remote.dpadRight() } },
                    enter: { Task { await remote.dpadEnter() } }
                )
                .padding(.top, 8)

                HStack(spacing: 12) {
                    RemoteButton(title: "Home", systemImage: "house.fill", tint: .teal) {
                        Task { await remote.dpadHome() }
                    }
                    RemoteButton(title: "Back", systemImage: "arrow.uturn.backward", tint: .orange) {
                        Task { await remote.dpadBack() }
                    }
                    RemoteButton(title: "Settings", systemImage: "slider.horizontal.3", tint: .purple) {
                        Task { await remote.dpadMenu() }
                    }
                }

                HStack(spacing: 12) {
                    RemoteButton(title: "Green", systemImage: "circle.fill", tint: .green) {
                        Task { await remote.dpadGreen() }
                    }
                    RemoteButton(title: "Yellow", systemImage: "circle.fill", tint: .yellow) {
                        Task { await remote.dpadYellow() }
                    }
                    RemoteButton(title: "Blue", systemImage: "circle.fill", tint: .blue) {
                        Task { await remote.dpadBlue() }
                    }
                }

                HStack(spacing: 12) {
                    RemoteButton(title: "Rewind", systemImage: "backward.fill", tint: .gray) {
                        Task { await remote.mediaRewind() }
                    }
                    RemoteButton(title: "Forward", systemImage: "forward.fill", tint: .gray) {
                        Task { await remote.mediaFastForward() }
                    }
                }

                Spacer(minLength: 0)

                Text(remote.status)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .frame(minHeight: 32)
                    .padding(.horizontal)
            }
            .padding()
            .navigationTitle("LG TV Remote")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        showKeyboard = true
                    } label: {
                        Image(systemName: "keyboard")
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showSettings = true
                    } label: {
                        Image(systemName: "gearshape")
                    }
                }
            }
            .sheet(isPresented: $showSettings) {
                SettingsView(remote: remote)
            }
            .sheet(isPresented: $showKeyboard) {
                KeyboardView(remote: remote)
            }
            .task {
                if remote.ipAddress.isEmpty && !remote.isSearching {
                    await remote.searchForTV()
                }
            }
        }
    }
}

struct RemoteButton: View {
    let title: String
    let systemImage: String
    let tint: Color
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Label(title, systemImage: systemImage)
                .font(.title2.weight(.semibold))
                .frame(maxWidth: .infinity, minHeight: 64)
                .foregroundStyle(.white)
                .background(tint.gradient)
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
        .buttonStyle(.plain)
    }
}

struct DPad: View {
    let up: () -> Void
    let down: () -> Void
    let left: () -> Void
    let right: () -> Void
    let enter: () -> Void

    var body: some View {
        VStack(spacing: 8) {
            DPadButton(systemImage: "chevron.up", action: up)
            HStack(spacing: 8) {
                DPadButton(systemImage: "chevron.left", action: left)
                DPadButton(label: "OK", action: enter)
                DPadButton(systemImage: "chevron.right", action: right)
            }
            DPadButton(systemImage: "chevron.down", action: down)
        }
    }
}

struct DPadButton: View {
    var systemImage: String? = nil
    var label: String? = nil
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Group {
                if let label {
                    Text(label).font(.title3.weight(.bold))
                } else if let systemImage {
                    Image(systemName: systemImage).font(.title2.weight(.bold))
                }
            }
            .frame(width: 70, height: 70)
            .foregroundStyle(.white)
            .background(Color.gray.gradient)
            .clipShape(Circle())
        }
        .buttonStyle(.plain)
    }
}

struct SettingsView: View {
    @Bindable var remote: TVRemote
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section("TV Network") {
                    TextField("IP address", text: $remote.ipAddress)
                        .keyboardType(.numbersAndPunctuation)
                        .autocorrectionDisabled()
                        .textInputAutocapitalization(.never)
                    TextField("MAC address (AA:BB:CC:DD:EE:FF)", text: $remote.macAddress)
                        .autocorrectionDisabled()
                        .textInputAutocapitalization(.never)
                    Button {
                        Task { await remote.searchForTV() }
                    } label: {
                        HStack {
                            if remote.isSearching {
                                ProgressView()
                                Text("Searching\u{2026}")
                            } else {
                                Image(systemName: "magnifyingglass")
                                Text("Search for TV")
                            }
                        }
                    }
                    .disabled(remote.isSearching)
                }
                Section("Pairing") {
                    HStack {
                        Text("Status")
                        Spacer()
                        Text(remote.clientKey.isEmpty ? "Not paired" : "Paired")
                            .foregroundStyle(.secondary)
                    }
                    if !remote.clientKey.isEmpty {
                        Button("Forget pairing", role: .destructive) {
                            remote.forgetPairing()
                        }
                    }
                }
                Section {
                    Text("On first connect, the TV will prompt you to accept this app. For Power On, enable \u{201C}Mobile TV On\u{201D} / \u{201C}LG Connect Apps\u{201D} in the TV\u{2019}s network settings so it listens for Wake-on-LAN.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("Settings")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}

struct KeyboardView: View {
    @Bindable var remote: TVRemote
    @Environment(\.dismiss) private var dismiss
    @State private var text: String = ""
    @State private var isFireStickMode = false
    @FocusState private var focused: Bool

    var body: some View {
        NavigationStack {
            VStack(spacing: 16) {
                Picker("Target", selection: $isFireStickMode) {
                    Text("webOS app").tag(false)
                    Text("Fire Stick").tag(true)
                }
                .pickerStyle(.segmented)

                if isFireStickMode {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Open the Fire Stick search keyboard first.")
                            .font(.footnote)
                        Text("Make sure the highlight is on \u{201C}A\u{201D} (top-left), then tap Reset, then type and Send.")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(10)
                    .background(Color.gray.opacity(0.15), in: RoundedRectangle(cornerRadius: 8))
                }

                TextField("Type and tap Send", text: $text)
                    .textFieldStyle(.roundedBorder)
                    .focused($focused)
                    .autocorrectionDisabled()
                    .textInputAutocapitalization(.never)
                    .submitLabel(.send)
                    .onSubmit { Task { await sendCurrent() } }

                HStack(spacing: 12) {
                    Button {
                        Task { await sendCurrent() }
                    } label: {
                        Label("Send", systemImage: "paperplane.fill")
                            .frame(maxWidth: .infinity, minHeight: 44)
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(text.isEmpty || remote.isFireStickTyping)

                    if isFireStickMode {
                        Button {
                            remote.resetFireStickCursor()
                        } label: {
                            Label("Reset", systemImage: "arrow.uturn.left")
                                .frame(maxWidth: .infinity, minHeight: 44)
                        }
                        .buttonStyle(.bordered)
                        .disabled(remote.isFireStickTyping)
                    } else {
                        Button {
                            Task { await remote.sendBackspace() }
                        } label: {
                            Label("Delete", systemImage: "delete.left.fill")
                                .frame(maxWidth: .infinity, minHeight: 44)
                        }
                        .buttonStyle(.bordered)

                        Button {
                            Task { await remote.sendEnter() }
                        } label: {
                            Label("Enter", systemImage: "return")
                                .frame(maxWidth: .infinity, minHeight: 44)
                        }
                        .buttonStyle(.bordered)
                    }
                }

                Text(remote.status)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .frame(minHeight: 20)

                Spacer()
            }
            .padding()
            .navigationTitle("Keyboard")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
            .onAppear { focused = true }
        }
    }

    private func sendCurrent() async {
        let toSend = text
        text = ""
        if isFireStickMode {
            await remote.sendTextToFireStick(toSend)
        } else {
            await remote.sendText(toSend)
        }
    }
}

#Preview { ContentView() }

// MARK: - Remote

@MainActor
@Observable
final class TVRemote {
    var ipAddress: String {
        didSet { UserDefaults.standard.set(ipAddress, forKey: Self.ipKey) }
    }
    var macAddress: String {
        didSet { UserDefaults.standard.set(macAddress, forKey: Self.macKey) }
    }
    var clientKey: String {
        didSet { UserDefaults.standard.set(clientKey, forKey: Self.keyKey) }
    }
    var status: String = ""
    var isSearching: Bool = false
    var isMuted: Bool = false
    var isFireStickTyping: Bool = false
    private var fireStickRow = 0
    private var fireStickCol = 0
    private let fireStickGrid: [String] = [
        "abcdef",
        "ghijkl",
        "mnopqr",
        "stuvwx",
        "yz0123",
        "456789"
    ]

    private static let ipKey = "lgtv.ip"
    private static let macKey = "lgtv.mac"
    private static let keyKey = "lgtv.clientKey"

    private var webSocket: URLSessionWebSocketTask?
    private var receiveTask: Task<Void, Never>?
    private var pairing: CheckedContinuation<Void, Error>?
    private var pointerSocket: URLSessionWebSocketTask?
    private var pointerReceiveTask: Task<Void, Never>?
    private var pointerRequestId: String?
    private var pointerContinuation: CheckedContinuation<String, Error>?
    private var counter = 0
    private let urlSession: URLSession

    init() {
        let d = UserDefaults.standard
        ipAddress = d.string(forKey: Self.ipKey) ?? ""
        macAddress = d.string(forKey: Self.macKey) ?? ""
        clientKey = d.string(forKey: Self.keyKey) ?? ""
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 4
        config.timeoutIntervalForResource = 8
        urlSession = URLSession(configuration: config,
                                delegate: TVTrustDelegate(),
                                delegateQueue: nil)
    }

    func togglePower() async {
        do {
            try await ensurePaired()
            try await send(uri: "ssap://system/turnOff")
            status = "Turning off\u{2026}"
        } catch {
            disconnect()
            do {
                try sendMagicPacket()
                status = "Waking TV\u{2026}"
            } catch let wolError {
                status = "Power failed: \(wolError.localizedDescription)"
            }
        }
    }

    func volumeUp() async { await run("ssap://audio/volumeUp", success: "Volume up") }
    func volumeDown() async { await run("ssap://audio/volumeDown", success: "Volume down") }
    func toggleMute() async {
        let newValue = !isMuted
        do {
            try await ensurePaired()
            try await send(uri: "ssap://audio/setMute", payload: ["mute": newValue])
            isMuted = newValue
            status = newValue ? "Muted" : "Unmuted"
        } catch {
            status = error.localizedDescription
            disconnect()
        }
    }
    func dpadUp() async { await runButton("UP", success: "Up") }
    func dpadDown() async { await runButton("DOWN", success: "Down") }
    func dpadLeft() async { await runButton("LEFT", success: "Left") }
    func dpadRight() async { await runButton("RIGHT", success: "Right") }
    func dpadEnter() async { await runButton("ENTER", success: "OK") }
    func dpadBack() async { await runButton("BACK", success: "Back") }
    func dpadHome() async { await runButton("HOME", success: "Home") }
    func dpadMenu() async { await runButton("MENU", success: "Menu") }
    func dpadGreen() async { await runButton("GREEN", success: "Green") }
    func dpadYellow() async { await runButton("YELLOW", success: "Yellow") }
    func dpadBlue() async { await runButton("BLUE", success: "Blue") }
    func mediaRewind() async { await runButton("REWIND", success: "Rewind") }
    func mediaFastForward() async { await runButton("FASTFORWARD", success: "Fast forward") }

    func sendText(_ text: String) async {
        guard !text.isEmpty else { return }
        do {
            try await ensurePaired()
            try await send(uri: "ssap://com.webos.service.ime/insertText",
                           payload: ["text": text, "replace": 0])
            status = "Sent \u{201C}\(text)\u{201D}"
        } catch {
            status = error.localizedDescription
            disconnect()
        }
    }

    func sendBackspace() async {
        do {
            try await ensurePaired()
            try await send(uri: "ssap://com.webos.service.ime/deleteCharacters",
                           payload: ["count": 1])
            status = "Backspace"
        } catch {
            status = error.localizedDescription
            disconnect()
        }
    }

    func sendEnter() async {
        do {
            try await ensurePaired()
            try await send(uri: "ssap://com.webos.service.ime/sendEnterKey")
            status = "Enter"
        } catch {
            status = error.localizedDescription
            disconnect()
        }
    }

    // MARK: Fire Stick on-screen keyboard navigation

    func resetFireStickCursor() {
        fireStickRow = 0
        fireStickCol = 0
        status = "Cursor reset to A"
    }

    func sendTextToFireStick(_ text: String) async {
        guard !text.isEmpty else { return }
        isFireStickTyping = true
        defer { isFireStickTyping = false }
        status = "Typing \u{201C}\(text)\u{201D}\u{2026}"

        for char in text.lowercased() {
            guard let target = fireStickPosition(of: char) else { continue }
            do {
                try await fireStickNavigateAndPress(to: target)
            } catch {
                status = error.localizedDescription
                disconnect()
                return
            }
        }
        status = "Sent: \(text)"
    }

    private func fireStickPosition(of char: Character) -> (row: Int, col: Int)? {
        for (row, line) in fireStickGrid.enumerated() {
            if let idx = line.firstIndex(of: char) {
                let col = line.distance(from: line.startIndex, to: idx)
                return (row, col)
            }
        }
        return nil
    }

    private func fireStickNavigateAndPress(to target: (row: Int, col: Int)) async throws {
        let rowDiff = target.row - fireStickRow
        if rowDiff != 0 {
            let key = rowDiff > 0 ? "DOWN" : "UP"
            for _ in 0..<abs(rowDiff) {
                try await sendButton(key)
                try await Task.sleep(nanoseconds: 90_000_000)
            }
        }
        let colDiff = target.col - fireStickCol
        if colDiff != 0 {
            let key = colDiff > 0 ? "RIGHT" : "LEFT"
            for _ in 0..<abs(colDiff) {
                try await sendButton(key)
                try await Task.sleep(nanoseconds: 90_000_000)
            }
        }
        try await sendButton("ENTER")
        try await Task.sleep(nanoseconds: 90_000_000)
        fireStickRow = target.row
        fireStickCol = target.col
    }

    private func runButton(_ name: String, success: String) async {
        do {
            try await sendButton(name)
            status = success
        } catch {
            status = error.localizedDescription
            disconnect()
        }
    }

    func forgetPairing() {
        clientKey = ""
        disconnect()
        status = "Pairing cleared"
    }

    func searchForTV() async {
        guard !isSearching else { return }
        isSearching = true
        defer { isSearching = false }

        guard let localIP = NetworkScanner.localIPv4Address() else {
            status = "Wi-Fi not detected. Connect to Wi-Fi and try again."
            return
        }
        let subnet = NetworkScanner.subnetPrefix(of: localIP) ?? "?"
        status = "Scanning \(subnet).0/24\u{2026} (you are \(localIP))"

        let found = await NetworkScanner.findLGTV(localIP: localIP)
        if let found {
            if ipAddress != found { disconnect() }
            ipAddress = found
            status = "Found TV at \(found)"
        } else {
            status = "No LG TV found on \(subnet).0/24. Make sure the TV is ON (not standby) and on the same Wi-Fi. Check Settings \u{203A} Privacy \u{203A} Local Network is enabled for this app."
        }
    }

    private func run(_ uri: String, success: String) async {
        do {
            try await ensurePaired()
            try await send(uri: uri)
            status = success
        } catch {
            status = error.localizedDescription
            disconnect()
        }
    }

    private func ensurePaired() async throws {
        if webSocket != nil && pairing == nil { return }
        guard !ipAddress.isEmpty else { throw RemoteError.noIP }
        guard let url = URL(string: "wss://\(ipAddress):3001") else { throw RemoteError.badURL }

        if webSocket == nil {
            let task = urlSession.webSocketTask(with: url)
            task.resume()
            webSocket = task
            receiveTask = Task { [weak self] in await self?.receiveLoop() }
        }

        status = clientKey.isEmpty ? "Waiting for TV to accept\u{2026}" : "Connecting\u{2026}"

        var payload: [String: Any] = [
            "forcePairing": false,
            "pairingType": "PROMPT",
            "manifest": LGManifest.dictionary
        ]
        if !clientKey.isEmpty { payload["client-key"] = clientKey }

        let message: [String: Any] = [
            "type": "register",
            "id": "register_0",
            "payload": payload
        ]

        try await withCheckedThrowingContinuation { (cont: CheckedContinuation<Void, Error>) in
            pairing = cont
            Task { [weak self] in
                guard let self else { return }
                do {
                    try await self.sendRaw(message)
                } catch {
                    if let c = self.pairing {
                        self.pairing = nil
                        c.resume(throwing: error)
                    }
                }
            }
        }
    }

    private func send(uri: String, payload: [String: Any] = [:]) async throws {
        counter += 1
        let message: [String: Any] = [
            "type": "request",
            "id": "cmd_\(counter)",
            "uri": uri,
            "payload": payload
        ]
        try await sendRaw(message)
    }

    private func sendRaw(_ object: [String: Any]) async throws {
        guard let webSocket else { throw RemoteError.notConnected }
        let data = try JSONSerialization.data(withJSONObject: object)
        guard let string = String(data: data, encoding: .utf8) else { throw RemoteError.notConnected }
        try await webSocket.send(.string(string))
    }

    // MARK: Pointer input (arrow keys, OK, MUTE, BACK)

    private func sendButton(_ name: String) async throws {
        try await ensurePointerSocket()
        guard let pointerSocket else { throw RemoteError.notConnected }
        let command = "type:button\nname:\(name)\n\n"
        try await pointerSocket.send(.string(command))
    }

    private func ensurePointerSocket() async throws {
        if pointerSocket != nil { return }
        try await ensurePaired()

        counter += 1
        let id = "ptr_\(counter)"

        let socketPath: String = try await withCheckedThrowingContinuation { (cont: CheckedContinuation<String, Error>) in
            pointerRequestId = id
            pointerContinuation = cont
            let message: [String: Any] = [
                "type": "request",
                "id": id,
                "uri": "ssap://com.webos.service.networkinput/getPointerInputSocket"
            ]
            Task { [weak self] in
                guard let self else { return }
                do {
                    try await self.sendRaw(message)
                } catch {
                    if let c = self.pointerContinuation {
                        self.pointerContinuation = nil
                        self.pointerRequestId = nil
                        c.resume(throwing: error)
                    }
                }
            }
        }

        guard let url = URL(string: socketPath) else {
            throw RemoteError.tvError("Bad pointer URL")
        }
        let task = urlSession.webSocketTask(with: url)
        task.resume()
        pointerSocket = task
        pointerReceiveTask = Task { [weak self] in await self?.pointerReceiveLoop() }
    }

    private func pointerReceiveLoop() async {
        while !Task.isCancelled {
            guard let ps = pointerSocket else { return }
            do {
                _ = try await ps.receive()
            } catch {
                pointerSocket = nil
                return
            }
        }
    }

    private func receiveLoop() async {
        while !Task.isCancelled {
            guard let ws = webSocket else { return }
            do {
                let message = try await ws.receive()
                handle(message)
            } catch {
                if let c = pairing { pairing = nil; c.resume(throwing: error) }
                webSocket = nil
                return
            }
        }
    }

    private func handle(_ message: URLSessionWebSocketTask.Message) {
        let text: String
        switch message {
        case .string(let s): text = s
        case .data(let d): text = String(data: d, encoding: .utf8) ?? ""
        @unknown default: return
        }
        guard let data = text.data(using: .utf8),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return }

        let type = json["type"] as? String
        let id = json["id"] as? String

        if type == "registered" {
            if let p = json["payload"] as? [String: Any], let key = p["client-key"] as? String {
                clientKey = key
            }
            if let c = pairing { pairing = nil; c.resume() }
        } else if type == "error", id == "register_0" {
            let msg = (json["error"] as? String) ?? "Pairing failed"
            if let c = pairing { pairing = nil; c.resume(throwing: RemoteError.tvError(msg)) }
        } else if let id, id == pointerRequestId {
            pointerRequestId = nil
            let cont = pointerContinuation
            pointerContinuation = nil
            if type == "error" {
                let msg = (json["error"] as? String) ?? "Pointer request failed"
                cont?.resume(throwing: RemoteError.tvError(msg))
            } else if let p = json["payload"] as? [String: Any], let path = p["socketPath"] as? String {
                cont?.resume(returning: path)
            } else {
                cont?.resume(throwing: RemoteError.tvError("No socketPath in response"))
            }
        }
    }

    private func disconnect() {
        receiveTask?.cancel()
        receiveTask = nil
        webSocket?.cancel(with: .goingAway, reason: nil)
        webSocket = nil
        pointerReceiveTask?.cancel()
        pointerReceiveTask = nil
        pointerSocket?.cancel(with: .goingAway, reason: nil)
        pointerSocket = nil
        if let c = pointerContinuation {
            pointerContinuation = nil
            pointerRequestId = nil
            c.resume(throwing: RemoteError.notConnected)
        }
    }

    // MARK: Wake-on-LAN

    private func sendMagicPacket() throws {
        let bytes = macAddress
            .split(whereSeparator: { ":-".contains($0) })
            .compactMap { UInt8($0, radix: 16) }
        guard bytes.count == 6 else { throw RemoteError.invalidMac }

        var packet = [UInt8](repeating: 0xFF, count: 6)
        for _ in 0..<16 { packet.append(contentsOf: bytes) }

        let fd = Darwin.socket(AF_INET, SOCK_DGRAM, IPPROTO_UDP)
        guard fd >= 0 else { throw RemoteError.socketFailed }
        defer { Darwin.close(fd) }

        var on: Int32 = 1
        setsockopt(fd, SOL_SOCKET, SO_BROADCAST, &on, socklen_t(MemoryLayout<Int32>.size))

        var addr = sockaddr_in()
        addr.sin_len = UInt8(MemoryLayout<sockaddr_in>.size)
        addr.sin_family = sa_family_t(AF_INET)
        addr.sin_port = UInt16(9).bigEndian
        addr.sin_addr.s_addr = inet_addr("255.255.255.255")

        let sent = withUnsafePointer(to: &addr) { ptr -> Int in
            ptr.withMemoryRebound(to: sockaddr.self, capacity: 1) { saPtr in
                packet.withUnsafeBufferPointer { buf in
                    sendto(fd, buf.baseAddress, buf.count, 0, saPtr, socklen_t(MemoryLayout<sockaddr_in>.size))
                }
            }
        }
        if sent < 0 { throw RemoteError.sendFailed }
    }
}

// MARK: - Errors

enum RemoteError: LocalizedError {
    case noIP, badURL, invalidMac, notConnected, socketFailed, sendFailed, tvError(String)

    var errorDescription: String? {
        switch self {
        case .noIP: return "Set the TV\u{2019}s IP in Settings"
        case .badURL: return "Invalid TV IP"
        case .invalidMac: return "Set a valid MAC address"
        case .notConnected: return "Not connected to TV"
        case .socketFailed: return "Could not open socket"
        case .sendFailed: return "Could not send packet"
        case .tvError(let m): return m
        }
    }
}

// MARK: - TLS trust (LG TVs use a self-signed cert on port 3001)

final class TVTrustDelegate: NSObject, URLSessionDelegate, @unchecked Sendable {
    nonisolated func urlSession(_ session: URLSession,
                                didReceive challenge: URLAuthenticationChallenge,
                                completionHandler: @escaping (URLSession.AuthChallengeDisposition, URLCredential?) -> Void) {
        if let trust = challenge.protectionSpace.serverTrust {
            completionHandler(.useCredential, URLCredential(trust: trust))
        } else {
            completionHandler(.performDefaultHandling, nil)
        }
    }
}

// MARK: - Discovery

enum NetworkScanner {
    static let webOSPorts: [UInt16] = [3000, 3001]

    static func subnetPrefix(of ip: String) -> String? {
        let parts = ip.split(separator: ".")
        guard parts.count == 4 else { return nil }
        return "\(parts[0]).\(parts[1]).\(parts[2])"
    }

    static func findLGTV(localIP: String) async -> String? {
        guard let prefix = subnetPrefix(of: localIP) else { return nil }

        return await withTaskGroup(of: String?.self) { group in
            for i in 1...254 {
                let host = "\(prefix).\(i)"
                guard host != localIP else { continue }
                for port in webOSPorts {
                    group.addTask { await probe(host: host, port: port) ? host : nil }
                }
            }
            var found: String?
            for await result in group {
                if let result {
                    found = result
                    group.cancelAll()
                    break
                }
            }
            return found
        }
    }

    private static func probe(host: String, port: UInt16) async -> Bool {
        await withCheckedContinuation { (cont: CheckedContinuation<Bool, Never>) in
            guard let nwPort = NWEndpoint.Port(rawValue: port) else {
                cont.resume(returning: false)
                return
            }
            let conn = NWConnection(host: NWEndpoint.Host(host), port: nwPort, using: .tcp)
            let state = ProbeState()

            conn.stateUpdateHandler = { newState in
                switch newState {
                case .ready:
                    if state.tryFinish() {
                        conn.stateUpdateHandler = nil
                        conn.cancel()
                        cont.resume(returning: true)
                    }
                case .failed, .cancelled, .waiting:
                    if state.tryFinish() {
                        conn.stateUpdateHandler = nil
                        conn.cancel()
                        cont.resume(returning: false)
                    }
                default:
                    break
                }
            }
            conn.start(queue: .global(qos: .userInitiated))

            DispatchQueue.global().asyncAfter(deadline: .now() + 2.0) {
                if state.tryFinish() {
                    conn.stateUpdateHandler = nil
                    conn.cancel()
                    cont.resume(returning: false)
                }
            }
        }
    }

    static func localIPv4Address() -> String? {
        var address: String?
        var ifaddr: UnsafeMutablePointer<ifaddrs>?
        guard getifaddrs(&ifaddr) == 0, let first = ifaddr else { return nil }
        defer { freeifaddrs(ifaddr) }

        for ptr in sequence(first: first, next: { $0.pointee.ifa_next }) {
            let interface = ptr.pointee
            guard interface.ifa_addr.pointee.sa_family == UInt8(AF_INET) else { continue }
            let name = String(cString: interface.ifa_name)
            guard name.hasPrefix("en") else { continue }
            var host = [CChar](repeating: 0, count: Int(NI_MAXHOST))
            getnameinfo(interface.ifa_addr,
                        socklen_t(interface.ifa_addr.pointee.sa_len),
                        &host, socklen_t(host.count),
                        nil, 0, NI_NUMERICHOST)
            let ip = String(cString: host)
            if !ip.isEmpty && !ip.hasPrefix("169.254") {
                address = ip
                break
            }
        }
        return address
    }
}

private final class ProbeState: @unchecked Sendable {
    nonisolated(unsafe) private var done = false
    private let lock = NSLock()
    nonisolated func tryFinish() -> Bool {
        lock.lock(); defer { lock.unlock() }
        if done { return false }
        done = true
        return true
    }
}

// MARK: - LG webOS pairing manifest

enum LGManifest {
    static let dictionary: [String: Any] = [
        "manifestVersion": 1,
        "appVersion": "1.1",
        "signed": [
            "created": "20140509",
            "appId": "com.lge.test",
            "vendorId": "com.lge",
            "localizedAppNames": ["": "LG Remote App"],
            "localizedVendorNames": ["": "LG Electronics"],
            "permissions": [
                "TEST_SECURE", "CONTROL_INPUT_TEXT", "CONTROL_MOUSE_AND_KEYBOARD",
                "READ_INSTALLED_APPS", "READ_LGE_SDX", "READ_NOTIFICATIONS", "SEARCH",
                "WRITE_SETTINGS", "WRITE_NOTIFICATION_ALERT", "CONTROL_POWER",
                "READ_CURRENT_CHANNEL", "READ_RUNNING_APPS", "READ_UPDATE_INFO",
                "UPDATE_FROM_REMOTE_APP", "READ_LGE_TV_INPUT_EVENTS", "READ_TV_CURRENT_TIME"
            ],
            "serial": "2f930e2d2cfe083771f68e4fe7bb07",
            "signatureVersion": 1
        ],
        "permissions": [
            "LAUNCH", "LAUNCH_WEBAPP", "APP_TO_APP", "CLOSE", "TEST_OPEN", "TEST_PROTECTED",
            "CONTROL_AUDIO", "CONTROL_DISPLAY", "CONTROL_INPUT_JOYSTICK",
            "CONTROL_INPUT_MEDIA_RECORDING", "CONTROL_INPUT_MEDIA_PLAYBACK",
            "CONTROL_INPUT_TV", "CONTROL_POWER", "READ_APP_STATUS", "READ_CURRENT_CHANNEL",
            "READ_INPUT_DEVICE_LIST", "READ_NETWORK_STATE", "READ_RUNNING_APPS",
            "READ_TV_CHANNEL_LIST", "WRITE_NOTIFICATION_TOAST", "READ_POWER_STATE",
            "READ_COUNTRY_INFO",
            "TEST_SECURE", "CONTROL_INPUT_TEXT", "CONTROL_MOUSE_AND_KEYBOARD",
            "READ_INSTALLED_APPS", "READ_NOTIFICATIONS", "SEARCH",
            "WRITE_SETTINGS", "WRITE_NOTIFICATION_ALERT",
            "READ_UPDATE_INFO", "UPDATE_FROM_REMOTE_APP",
            "READ_LGE_TV_INPUT_EVENTS", "READ_TV_CURRENT_TIME"
        ],
        "signatures": [[
            "signatureVersion": 1,
            "signature": "eyJhbGdvcml0aG0iOiJSU0EtU0hBMjU2Iiwia2V5SWQiOiJ0ZXN0LXNpZ25pbmctY2VydCIsInNpZ25hdHVyZVZlcnNpb24iOjF9.hrVRgjCwXVvE2OOSpDZ58hR+59aFNwYDyjQgKk3auukd7pcegmE2CzPCa0bJ0ZsRAcKkCTJrWo5iDzNhMBWRyaMOv5zWSrthlf7G128qvIlpMT0YNY+n/FaOHE73uLrS/g7swl3/qH/BGFG2Hu4RlL48eb3lLKqTt2xKHdCs6Cd4RMfJPYnzgvI4BNrFUKsjkcu+WD4OO2A27Pq1n50cMchmcaXadJhGrOqH5YmHdOCj5NSHzJYrsW0HPlpuAx/ECMeIZYDh6RMqaFM2DXzdKX9NmmyqzJ3o/0lkk/N97gK6rIZyZGcJDB80jGmNkSU1f5tnFiTUsKxnzvKcrxRZkPI5FY/9VLG5DGGCfaTPxVoyQ06t8KrnSXFqCEFjUsmZSGoF+ZGszABm6veUcUJVgi5O/3qX7QSekHGRoo37lQs1xDRtkNGEU="
        ]]
    ]
}
