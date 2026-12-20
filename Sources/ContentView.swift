import SwiftUI

struct ContentView: View {
    @EnvironmentObject var engine: PatchEngine
    @State private var selectedTab = 1

    private let accentOrange = Color(red: 0.98, green: 0.65, blue: 0.38)
    private let cardBg = Color(red: 0.11, green: 0.11, blue: 0.13)

    var body: some View {
        TabView(selection: $selectedTab) {
            homeTab
                .tabItem { Label("Trang chủ", systemImage: "house.fill") }
                .tag(0)

            featuresTab
                .tabItem { Label("Chức năng", systemImage: "slider.horizontal.3") }
                .tag(1)

            packageTab
                .tabItem { Label("Gói Patch", systemImage: "shippingbox.fill") }
                .tag(2)

            settingsTab
                .tabItem { Label("Cài đặt", systemImage: "gearshape.fill") }
                .tag(3)
        }
        .tint(accentOrange)
    }

    // MARK: - Tab 0: Trang chủ
    private var homeTab: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    gameCard
                    HStack(spacing: 12) {
                        Label("ODEAN v1.0", systemImage: "checkmark.shield.fill")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.green)
                        Spacer()
                        Text("com.garena.game.kgvn")
                            .font(.caption.monospaced())
                            .foregroundStyle(.secondary)
                    }
                    .padding()
                    .background(cardBg, in: RoundedRectangle(cornerRadius: 14))

                    Text(engine.statusMessage)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 4)
                }
                .padding()
            }
            .navigationTitle("ODEAN")
        }
    }

    // MARK: - Tab 1: Chức năng (Migul-style)
    private var featuresTab: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    gameCard

                    HStack(spacing: 8) {
                        Circle()
                            .fill(engine.isReady ? Color.green : Color.orange)
                            .frame(width: 8, height: 8)
                        Text(engine.statusMessage)
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }

                    HStack(spacing: 12) {
                        Button {
                            setAll(true)
                        } label: {
                            Label("Bật tất cả", systemImage: "checkmark.circle.fill")
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 10)
                        }
                        .background(cardBg, in: RoundedRectangle(cornerRadius: 12))

                        Button {
                            setAll(false)
                        } label: {
                            Label("Tắt tất cả", systemImage: "nosign")
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 10)
                        }
                        .background(cardBg, in: RoundedRectangle(cornerRadius: 12))
                    }
                    .foregroundStyle(.white)

                    sectionTitle("TẦM NHÌN & ESP")
                    VStack(spacing: 1) {
                        toggleRow("Camera xa", icon: "camera.metering.center.weighted", isOn: $engine.cameraEnabled)
                        if engine.cameraEnabled {
                            VStack(spacing: 6) {
                                HStack {
                                    Text("Mức camera")
                                        .font(.subheadline)
                                    Spacer()
                                    Text(String(format: "%.1fx", engine.cameraZoom))
                                        .font(.subheadline.monospacedDigit())
                                        .foregroundStyle(accentOrange)
                                }
                                Slider(value: $engine.cameraZoom, in: 1.0...3.0, step: 0.1)
                                    .tint(accentOrange)
                            }
                            .padding()
                            .background(cardBg)
                        }
                        toggleRow("ESP đối thủ", icon: "eye.fill", isOn: $engine.enemyESP)
                        toggleRow("ESP minimap (Quái / Rồng)", icon: "map.fill", isOn: $engine.minimapMonsters)
                    }
                    .clipShape(RoundedRectangle(cornerRadius: 14))

                    sectionTitle("CHIẾN ĐẤU & NÚT NHANH")
                    VStack(spacing: 1) {
                        toggleRow("Đường ngắm (AIM)", icon: "scope", isOn: $engine.aimEnabled)
                        toggleRow("Tự Trừng Trị (Auto Smite)", icon: "bolt.fill", isOn: $engine.autoSmite)
                        toggleRow("Auto Ban/Pick (AutoBP)", icon: "sparkles", isOn: $engine.autoBP)
                        toggleRow("Hiện nút BUY (Bán/đổi đồ)", icon: "bag.fill", isOn: $engine.quickEquipBuy)
                        toggleRow("Full Skin (Client)", icon: "tshirt.fill", isOn: $engine.fullSkin)
                    }
                    .clipShape(RoundedRectangle(cornerRadius: 14))

                    sectionTitle("TÀI KHOẢN & HỆ THỐNG")
                    VStack(spacing: 1) {
                        HStack {
                            Image(systemName: "person.crop.circle")
                                .foregroundStyle(accentOrange)
                            TextField("UID_world (tuỳ chọn)", text: $engine.accountWorldUID)
                                .textInputAutocapitalization(.never)
                        }
                        .padding()
                        .background(cardBg)

                        toggleRow("Hồ sơ hai đội", icon: "person.2.fill", isOn: $engine.dualProfile)
                        toggleRow("Rank đối thủ", icon: "list.number", isOn: $engine.enemyRank)
                        toggleRow("Theo dõi tố cáo", icon: "exclamationmark.bubble.fill", isOn: $engine.reportTracker)
                        toggleRow("Nhúng thêm gói Lua Mèo", icon: "cat.fill", isOn: $engine.useMeoLuaPkg)
                    }
                    .clipShape(RoundedRectangle(cornerRadius: 14))

                    Button {
                        engine.injectDirect()
                    } label: {
                        Label("Inject", systemImage: "bolt.fill")
                            .font(.headline)
                            .foregroundStyle(.black)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 16)
                            .background(accentOrange, in: RoundedRectangle(cornerRadius: 16))
                    }
                }
                .padding()
            }
            .navigationTitle("Liên Quân")
        }
    }

    // MARK: - Tab 2: Gói Patch
    private var packageTab: some View {
        NavigationStack {
            List {
                Section("Xuất gói 3105PATCH (.Migul Pro)") {
                    Button {
                        engine.export3105Package()
                    } label: {
                        Label("Tạo file ODEAN_AOV.Migul Pro", systemImage: "square.and.arrow.up")
                    }
                    if let url = engine.lastExportURL {
                        ShareLink(item: url) {
                            Label("Chia sẻ ODEAN_AOV.Migul Pro", systemImage: "paperplane.fill")
                        }
                    }
                }
                Section("Khôi phục") {
                    Button(role: .destructive) {
                        engine.restoreDirect()
                    } label: {
                        Label("Khôi phục file gốc của Liên Quân", systemImage: "arrow.uturn.backward")
                    }
                }
            }
            .navigationTitle("Gói Patch")
        }
    }

    // MARK: - Tab 3: Cài đặt
    private var settingsTab: some View {
        NavigationStack {
            List {
                Section("Thông tin ứng dụng") {
                    LabeledContent("Tên", value: "ODEAN")
                    LabeledContent("Game mục tiêu", value: "com.garena.game.kgvn (1.64.1)")
                    LabeledContent("Engine", value: "Thanos/IFix + 3105PATCH v9")
                }
            }
            .navigationTitle("Cài đặt")
        }
    }

    private var gameCard: some View {
        HStack(spacing: 14) {
            RoundedRectangle(cornerRadius: 12)
                .fill(accentOrange.opacity(0.2))
                .frame(width: 52, height: 52)
                .overlay(
                    Image(systemName: "gamecontroller.fill")
                        .font(.title2)
                        .foregroundStyle(accentOrange)
                )
            VStack(alignment: .leading, spacing: 3) {
                Text("Liên Quân Mobile")
                    .font(.headline)
                Text("com.garena.game.kgvn")
                    .font(.caption.monospaced())
                    .foregroundStyle(.secondary)
            }
            Spacer()
        }
        .padding()
        .background(cardBg, in: RoundedRectangle(cornerRadius: 16))
    }

    private func sectionTitle(_ text: String) -> some View {
        Text(text)
            .font(.caption.weight(.semibold))
            .foregroundStyle(.secondary)
    }

    private func toggleRow(_ title: String, icon: String, isOn: Binding<Bool>) -> some View {
        Toggle(isOn: isOn) {
            Label(title, systemImage: icon)
                .font(.subheadline)
        }
        .tint(accentOrange)
        .padding(.horizontal)
        .padding(.vertical, 10)
        .background(cardBg)
    }

    private func setAll(_ val: Bool) {
        engine.cameraEnabled = val
        engine.enemyESP = val
        engine.minimapMonsters = val
        engine.aimEnabled = val
        engine.autoSmite = val
        engine.autoBP = val
        engine.quickEquipBuy = val
        engine.fullSkin = val
        engine.dualProfile = val
        engine.enemyRank = val
        engine.reportTracker = val
    }
}
