import PrixioCore
import SwiftUI

/// The options of the app, what it is made of and who made it.
struct SettingsView: View {
    let engine: Engine
    @Environment(Store.self) private var store
    @AppStorage(Prefs.openInApp) private var openInApp = true
    @AppStorage(Prefs.askPrice) private var askPrice = true
    @AppStorage(Prefs.haptics) private var haptics = true
    @AppStorage(Prefs.bootAnimation) private var bootAnimation = true
    @AppStorage(Prefs.hiddenMerchants) private var hiddenMerchants = ""
    @AppStorage(Prefs.openPrices) private var openPrices = true
    @AppStorage(Prefs.maxAge) private var maxAge = 90
    @AppStorage(Prefs.autoRefresh) private var autoRefresh = true
    @AppStorage(Prefs.livePrices) private var livePrices = true
    @AppStorage(Prefs.serverPrices) private var serverPrices = true
    @State private var confirmErase = false
    private let t = Strings.current

    private var version: String {
        let info = Bundle.main.infoDictionary
        let number = info?["CFBundleShortVersionString"] as? String ?? "1.0"
        let build = info?["CFBundleVersion"] as? String ?? "1"
        return "\(number) (\(build))"
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Toggle(isOn: $livePrices) {
                        Label(t.liveToggle, systemImage: "bolt.horizontal.circle")
                    }
                    Toggle(isOn: $serverPrices) {
                        Label(t.serverToggle, systemImage: "server.rack")
                    }
                    .disabled(!livePrices)
                } footer: {
                    Text(verbatim: "\(t.liveFooter) \(t.serverFooter)")
                }

                Section {
                    Toggle(isOn: $openPrices) {
                        Label(t.openToggle, systemImage: "checkmark.seal")
                    }
                    Picker(selection: Binding(get: { Prefs.age(maxAge) }, set: { maxAge = $0 })) {
                        ForEach(Prefs.ages, id: \.self) { days in
                            Text(verbatim: Prefs.ageLabel(days)).tag(days)
                        }
                    } label: {
                        Label(t.maxAgeTitle, systemImage: "clock.arrow.circlepath")
                    }
                    Toggle(isOn: $autoRefresh) {
                        Label(t.autoRefresh, systemImage: "arrow.clockwise")
                    }
                } header: {
                    Text(verbatim: t.settingsPrices)
                } footer: {
                    Text(verbatim: "\(t.openFooter) \(t.autoRefreshFooter)")
                }

                Section {
                    Toggle(isOn: $openInApp) {
                        Label(t.openInApp, systemImage: "safari")
                    }
                    Toggle(isOn: $askPrice) {
                        Label(t.askPrice, systemImage: "square.and.pencil")
                    }
                    NavigationLink {
                        MerchantsSettings()
                    } label: {
                        LabeledContent {
                            Text(verbatim: "\(Merchants.all.count - Prefs.hidden(hiddenMerchants).count)")
                        } label: {
                            Label(t.storesTitle, systemImage: "storefront")
                        }
                    }
                } header: {
                    Text(verbatim: t.settingsSearch)
                } footer: {
                    Text(verbatim: t.askPriceFooter)
                }

                Section {
                    NavigationLink {
                        ModelsView(engine: engine)
                    } label: {
                        LabeledContent {
                            Text(verbatim: "\(engine.models.count)")
                        } label: {
                            Label(t.modelsTitle, systemImage: "brain")
                        }
                    }
                    LabeledContent {
                        Text(verbatim: "\(engine.products.count)")
                    } label: {
                        Label(t.bootCatalog, systemImage: "books.vertical")
                    }
                } header: {
                    Text(verbatim: t.settingsIntelligence)
                } footer: {
                    Text(verbatim: t.modelsFooter)
                }

                Section {
                    Toggle(isOn: $bootAnimation) {
                        Label(t.bootAnimation, systemImage: "sparkles.rectangle.stack")
                    }
                    Toggle(isOn: $haptics) {
                        Label(t.haptics, systemImage: "iphone.radiowaves.left.and.right")
                    }
                    Button {
                        store.replayBoot = true
                    } label: {
                        Label(t.replayBoot, systemImage: "play.circle")
                    }
                } header: {
                    Text(verbatim: t.settingsAppearance)
                }

                Section {
                    Button(role: .destructive) {
                        confirmErase = true
                    } label: {
                        Label(t.erase, systemImage: "trash")
                    }
                } header: {
                    Text(verbatim: t.settingsData)
                } footer: {
                    Text(verbatim: t.eraseFooter)
                }

                Section {
                    LabeledContent(t.version, value: version)
                    Label(t.privacyDevice, systemImage: "iphone.and.arrow.forward")
                    Label {
                        Text(verbatim: t.privacyNone)
                    } icon: {
                        Image(systemName: "eye.slash.fill").foregroundStyle(Theme.accent)
                    }
                    // On GitHub Pages: always up.
                    if let site = URL(string: "https://maxlestage.github.io/PRIXIO/\(Language.current.code)/") {
                        Link(destination: site) {
                            Label(t.website, systemImage: "safari.fill")
                        }
                    }
                    if let policy = URL(string: "https://maxlestage.github.io/PRIXIO/\(Language.current.code)/privacy/") {
                        Link(destination: policy) {
                            Label(t.privacyPolicy, systemImage: "hand.raised.fill")
                        }
                    }
                } header: {
                    Text(verbatim: t.about)
                }

                Section {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(verbatim: t.creditsBy)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Text(verbatim: "Maxime Nathan Lestage")
                            .font(.title3.weight(.bold))
                            .foregroundStyle(
                                LinearGradient(colors: [.white, Theme.accent, Theme.mint], startPoint: .leading, endPoint: .trailing)
                            )
                    }
                    .padding(.vertical, 4)
                    Label(t.creditsSwift, systemImage: "swift")
                    Label(t.creditsModels, systemImage: "brain")
                    Label(t.creditsSite, systemImage: "globe")
                    Label(t.creditsData, systemImage: "checkmark.seal")
                } header: {
                    Text(verbatim: t.credits)
                } footer: {
                    Text(verbatim: "© 2026 Maxime Nathan Lestage. \(t.creditsMarks)")
                }
            }
            .scrollContentBackground(.hidden)
            .background(Theme.background)
            .navigationTitle(t.tabSettings)
            .confirmationDialog(t.eraseConfirm, isPresented: $confirmErase, titleVisibility: .visible) {
                Button(t.erase, role: .destructive) { store.erase() }
            }
            .haptic(openInApp)
            .haptic(bootAnimation)
        }
    }
}

/// The stores PRIXIO offers, each one can be turned off.
private struct MerchantsSettings: View {
    @AppStorage(Prefs.hiddenMerchants) private var hiddenMerchants = ""
    private let t = Strings.current

    private func shown(_ merchant: Merchant) -> Binding<Bool> {
        Binding(
            get: { !Prefs.hidden(hiddenMerchants).contains(merchant.id) },
            set: { on in
                var hidden = Prefs.hidden(hiddenMerchants)
                if on { hidden.remove(merchant.id) } else { hidden.insert(merchant.id) }
                hiddenMerchants = hidden.sorted().joined(separator: ",")
            }
        )
    }

    var body: some View {
        Form {
            ForEach([Merchant.Kind.specialist, .general, .brand, .refurbished, .used], id: \.self) { kind in
                Section {
                    ForEach(Merchants.all.filter { $0.kind == kind }) { merchant in
                        Toggle(isOn: shown(merchant)) {
                            HStack(spacing: 12) {
                                MerchantTile(merchant: merchant, size: 34)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(verbatim: merchant.name)
                                    Text(verbatim: merchant.domain).font(.caption).foregroundStyle(.secondary)
                                }
                            }
                        }
                        .tint(Theme.accent)
                    }
                } header: {
                    Text(verbatim: kind.label)
                }
            }
            Section {
            } footer: {
                Text(verbatim: t.storesFooter)
            }
        }
        .scrollContentBackground(.hidden)
        .background(Theme.background)
        .navigationTitle(t.storesTitle)
        .navigationBarTitleDisplayMode(.inline)
    }
}

/// The trained models: what each one does, what it learned from, and a place to try
/// them on any request.
private struct ModelsView: View {
    let engine: Engine
    @State private var sample = ""
    private let t = Strings.current

    private func name(_ id: String) -> String {
        switch id {
        case "rayon": return t.modelRayon
        case "intention": return t.modelIntention
        default: return t.modelEtiquettes
        }
    }

    private func role(_ id: String) -> String {
        switch id {
        case "rayon": return t.modelRayonRole
        case "intention": return t.modelIntentionRole
        default: return t.modelEtiquettesRole
        }
    }

    private func symbol(_ id: String) -> String {
        switch id {
        case "rayon": return "square.grid.2x2"
        case "intention": return "sparkles"
        default: return "tag"
        }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text(verbatim: t.modelsIntro)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)

                VStack(alignment: .leading, spacing: 12) {
                    Label(t.tryModels, systemImage: "wand.and.stars")
                        .font(.headline)
                    TextField(t.searchPrompt, text: $sample)
                        .textFieldStyle(.roundedBorder)
                        .autocorrectionDisabled()
                        .textInputAutocapitalization(.never)
                    let text = sample.isEmpty ? t.examples[0] : sample
                    let understanding = engine.understand(text)
                    if sample.isEmpty {
                        Text(verbatim: "« \(text) »").font(.footnote).foregroundStyle(.secondary)
                    }
                    UnderstandingChips(engine: engine, understanding: understanding)
                    ForEach(engine.departments(for: text), id: \.category) { guess in
                        HStack(spacing: 10) {
                            Text(verbatim: Department.of(guess.category)?.name ?? guess.category)
                                .font(.caption)
                                .frame(width: 120, alignment: .leading)
                            ProgressView(value: guess.confidence)
                                .tint(Theme.accent)
                            Text(verbatim: "\(Int((guess.confidence * 100).rounded())) %")
                                .font(.caption.monospacedDigit())
                                .frame(width: 44, alignment: .trailing)
                        }
                    }
                    if !understanding.tokens.isEmpty {
                        FlowLayout(spacing: 6) {
                            ForEach(Array(zip(understanding.tokens, understanding.tags).enumerated()), id: \.offset) { _, pair in
                                VStack(spacing: 2) {
                                    Text(verbatim: pair.0).font(.caption.weight(.semibold))
                                    Text(verbatim: pair.1.rawValue)
                                        .font(.system(size: 9, weight: .bold))
                                        .foregroundStyle(pair.1 == .other ? Color.secondary : Theme.mint)
                                }
                                .padding(.horizontal, 8)
                                .padding(.vertical, 5)
                                .background(Theme.card, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                            }
                        }
                    }
                }
                .card(highlight: Theme.accent)
                .animation(.snappy, value: sample)

                ForEach(engine.models) { model in
                    VStack(alignment: .leading, spacing: 10) {
                        HStack(spacing: 12) {
                            SymbolTile(symbol: symbol(model.id), size: 40)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(verbatim: name(model.id)).font(.headline)
                                Text(verbatim: model.kind).font(.caption).foregroundStyle(.secondary)
                            }
                        }
                        Text(verbatim: role(model.id)).font(.subheadline)
                        Grid(alignment: .leading, horizontalSpacing: 16, verticalSpacing: 6) {
                            row(t.modelExamples, model.examples.formatted())
                            row(t.modelClasses, "\(model.classes.count)")
                            row(t.modelAccuracy, "\(Int((model.accuracy * 100).rounded())) %")
                            if let right = model.sureAccuracy, let share = model.sureShare {
                                row(t.modelSure, "\(Int((right * 100).rounded())) %")
                                row(t.modelSureShare, "\(Int((share * 100).rounded())) %")
                            }
                            row(t.modelSize, ByteCountFormatter.string(fromByteCount: Int64(model.bytes), countStyle: .file))
                        }
                        .font(.footnote)
                        if model.sureAccuracy != nil {
                            Text(verbatim: t.modelSureNote).font(.caption).foregroundStyle(.secondary)
                        }
                    }
                    .card()
                }
                Text(verbatim: t.modelsFooter)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .padding()
        }
        .background(Theme.background)
        .navigationTitle(t.modelsTitle)
        .navigationBarTitleDisplayMode(.inline)
    }

    private func row(_ label: String, _ value: String) -> some View {
        GridRow {
            Text(verbatim: label).foregroundStyle(.secondary)
            Text(verbatim: value).fontWeight(.semibold).monospacedDigit()
        }
    }
}
