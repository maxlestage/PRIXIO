import PrixioCore
import SwiftUI

/// The boot screen: the mark draws itself while the models and the catalog are read,
/// each one ticked as it is ready. `loaded` is the engine when the app already has it
/// (the screen is only replayed).
struct BootView: View {
    let loaded: Engine?
    let finished: (Engine) -> Void

    @AppStorage(Prefs.bootAnimation) private var animated = true
    @State private var tile = false
    @State private var stem: CGFloat = 0
    @State private var bowl: CGFloat = 0
    @State private var dot = false
    @State private var letters = 0
    @State private var steps: [Step] = []
    @State private var done = 0
    @State private var failure: String?
    private let t = Strings.current

    private struct Step: Identifiable {
        let id: Int
        let title: String
        let detail: String
    }

    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()
            RadialGradient(
                colors: [Theme.accent.opacity(0.35), .clear],
                center: .center, startRadius: 10, endRadius: 320
            )
            .scaleEffect(tile ? 1.15 : 0.6)
            .opacity(tile ? 1 : 0)
            .ignoresSafeArea()

            VStack(spacing: 26) {
                Spacer()
                mark
                HStack(spacing: 2) {
                    ForEach(Array("PRIXIO".enumerated()), id: \.offset) { index, letter in
                        Text(String(letter))
                            .font(.system(size: 40, weight: .heavy, design: .rounded))
                            .opacity(index < letters ? 1 : 0)
                            .offset(y: index < letters ? 0 : 14)
                            .blur(radius: index < letters ? 0 : 6)
                    }
                }
                .accessibilityElement()
                .accessibilityLabel("PRIXIO")
                Text(verbatim: t.tagline)
                    .font(.headline)
                    .foregroundStyle(.secondary)
                    .opacity(letters >= 6 ? 1 : 0)
                Spacer()
                log
                Spacer().frame(height: 24)
            }
            .padding(.horizontal, 28)
        }
        .task { await boot() }
    }

    /// The P and the dot of a price, drawn stroke by stroke.
    private var mark: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 30, style: .continuous)
                .fill(Theme.gradient)
                .shadow(color: Theme.accent.opacity(0.7), radius: tile ? 34 : 0, y: 14)
            Capsule()
                .fill(.white)
                .frame(width: 14, height: 54 * stem)
                .frame(height: 54, alignment: .top)
                .offset(x: -20, y: 3)
            Circle()
                .trim(from: 0, to: bowl)
                .stroke(.white, style: StrokeStyle(lineWidth: 14, lineCap: .round))
                .frame(width: 40, height: 40)
                .rotationEffect(.degrees(-180))
                .offset(x: 0, y: -10)
            Circle()
                .fill(Theme.mint)
                .frame(width: 20, height: 20)
                .scaleEffect(dot ? 1 : 0)
                .offset(x: 27, y: 27)
        }
        .frame(width: 128, height: 128)
        .scaleEffect(tile ? 1 : 0.4)
        .opacity(tile ? 1 : 0)
        .accessibilityHidden(true)
    }

    private var log: some View {
        VStack(alignment: .leading, spacing: 10) {
            if let failure {
                Label(failure, systemImage: "exclamationmark.triangle.fill")
                    .foregroundStyle(Theme.coral)
                    .font(.footnote)
            }
            ForEach(steps) { step in
                HStack(spacing: 10) {
                    Image(systemName: step.id < done ? "checkmark.circle.fill" : "circle.dotted")
                        .foregroundStyle(step.id < done ? Theme.mint : Color.secondary)
                        .contentTransition(.symbolEffect(.replace))
                    Text(verbatim: step.title).fontWeight(.semibold)
                    Spacer()
                    Text(verbatim: step.detail).foregroundStyle(.secondary)
                }
                .font(.footnote.monospacedDigit())
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }
            ProgressView(value: Double(done), total: Double(max(steps.count, 1)))
                .tint(Theme.mint)
                .opacity(steps.isEmpty ? 0 : 1)
        }
        .frame(maxWidth: 340, minHeight: 170, alignment: .bottom)
    }

    private func pause(_ seconds: Double) async {
        try? await Task.sleep(for: .seconds(animated ? seconds : 0))
    }

    private func boot() async {
        // The models are read while the mark draws itself.
        let reading = Task.detached(priority: .userInitiated) { () -> Result<Engine, Error> in
            Result { try Engine() }
        }
        withAnimation(.spring(duration: 0.7, bounce: 0.35)) { tile = true }
        await pause(0.25)
        withAnimation(.easeOut(duration: 0.4)) { stem = 1 }
        await pause(0.2)
        withAnimation(.easeInOut(duration: 0.55)) { bowl = 1 }
        await pause(0.35)
        withAnimation(.spring(duration: 0.45, bounce: 0.6)) { dot = true }
        for count in 1...6 {
            withAnimation(.spring(duration: 0.4)) { letters = count }
            await pause(0.06)
        }

        let engine: Engine
        if let loaded {
            engine = loaded
        } else {
            switch await reading.value {
            case .success(let read):
                engine = read
            case .failure(let error):
                failure = "\(t.bootFailed) (\(error))"
                return
            }
        }
        let models = Dictionary(uniqueKeysWithValues: engine.models.map { ($0.id, $0) })
        let listed = [
            Step(id: 0, title: t.modelRayon, detail: String(format: t.bootDepartments, engine.categories.count)),
            Step(id: 1, title: t.modelIntention, detail: String(format: t.bootIntents, models["intention"]?.classes.count ?? 0)),
            Step(id: 2, title: t.modelEtiquettes, detail: String(format: t.bootTags, models["etiquettes"]?.classes.count ?? 0)),
            Step(id: 3, title: t.bootCatalog, detail: String(format: t.bootProducts, engine.products.count)),
            Step(id: 4, title: t.bootStores, detail: String(format: t.bootStoreCount, Merchants.all.count)),
        ]
        for step in listed {
            withAnimation(.spring(duration: 0.35)) { steps.append(step) }
            await pause(0.12)
            withAnimation(.snappy) { done = step.id + 1 }
            await pause(0.1)
        }
        await pause(0.35)
        finished(engine)
    }
}
