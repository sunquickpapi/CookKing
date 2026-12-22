import SceneKit
import SwiftUI

/// Cook Mode: one large step at a time, with timers and Hands-Free control.
struct CookView: View {
    let recipe: Recipe
    let serving: Serving

    @Environment(CookingTimer.self) private var timer
    @Environment(UserData.self) private var userData
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.openURL) private var openURL
    @State private var voice = CookingVoice()
    @State private var index = 0
    @State private var showIngredients = false
    /// A timer waiting for the user to agree to replace the running one.
    @State private var pendingTimer: StepTimer?

    private let steps: [CookingStep]

    init(recipe: Recipe, serving: Serving) {
        self.recipe = recipe
        self.serving = serving
        steps = serving.method.map(CookingStep.init)
    }

    private var isLastStep: Bool { index == steps.count - 1 }

    var body: some View {
        @Bindable var voice = voice
        VStack(spacing: 0) {
            progress
            TabView(selection: $index) {
                ForEach(steps.indices, id: \.self) { stepPage(steps[$0]).tag($0) }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
        }
        .safeAreaInset(edge: .bottom) { controls }
        .cookKingPage()
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Ingredients", systemImage: "list.bullet") { showIngredients = true }
            }
            ToolbarItem(placement: .topBarTrailing) {
                NavigationLink(value: Route.timer(label: recipe.name)) {
                    Label("Set a Timer", systemImage: "timer")
                }
            }
        }
        .toolbar(.hidden, for: .tabBar)
        .sheet(isPresented: $showIngredients) {
            IngredientsSheet(recipe: recipe, serving: serving)
        }
        .confirmationDialog(
            "A timer is already running",
            isPresented: Binding(get: { pendingTimer != nil }, set: { if !$0 { pendingTimer = nil } }),
            titleVisibility: .visible,
            presenting: pendingTimer
        ) { new in
            Button("Replace with \(new.title)", role: .destructive) { start(new) }
            Button("Keep \(timer.clock)", role: .cancel) {}
        }
        .alert("Voice commands are off", isPresented: $voice.needsPermission) {
            Button("Open Settings") {
                if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
            }
            Button("Not Now", role: .cancel) {}
        } message: {
            Text("Cook King will still read each step. To use your voice, allow the Microphone and Speech Recognition.")
        }
        .onChange(of: index) { voice.speak(steps[index].spokenText) }
        .onChange(of: timer.didFinish) { _, didFinish in
            if didFinish { voice.speak("Time's up! Check your food.") }
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .background { voice.turnOff() }
        }
        .onAppear {
            voice.onCommand = handle
            // Keeps the screen on while the user has messy hands.
            UIApplication.shared.isIdleTimerDisabled = true
        }
        .onDisappear {
            voice.turnOff()
            UIApplication.shared.isIdleTimerDisabled = false
        }
    }

    // MARK: Parts

    private var progress: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Step \(index + 1) of \(steps.count)")
                    .font(.headline)
                    .foregroundStyle(.orange)
                Spacer()
                if let pax = serving.pax {
                    Label("\(pax)", systemImage: "person.fill")
                        .foregroundStyle(.secondary)
                        .accessibilityLabel(pax == 1 ? "For 1 person" : "For \(pax) people")
                }
            }
            ProgressView(value: Double(index + 1), total: Double(steps.count))
                .tint(.orange)
                .accessibilityHidden(true)
        }
        .padding(.horizontal, 20)
        .padding(.top, 8)
        .animation(.snappy, value: index)
    }

    private func stepPage(_ step: CookingStep) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                if let title = step.title {
                    Text(title).font(.largeTitle.bold())
                }
                Text(step.detail)
                    .font(.title.weight(.medium))
                    .lineSpacing(4)
                ForEach(step.timers, id: \.self) { item in
                    Button {
                        tapTimer(item)
                    } label: {
                        Label("Start \(item.title) timer", systemImage: "timer")
                            .font(.headline)
                            .padding(.horizontal, 18)
                            .padding(.vertical, 14)
                            .foregroundStyle(.orange)
                            .background(Color.orange.opacity(0.15))
                            .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(20)
        }
    }

    private var controls: some View {
        VStack(spacing: 14) {
            if timer.isRunning { runningTimer }
            Text(status)
                .font(.footnote)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            HStack {
                roundButton("Previous step", icon: "chevron.left") { move(by: -1) }
                    .disabled(index == 0)
                Spacer()
                handsFreeButton
                Spacer()
                if isLastStep {
                    NavigationLink(value: Route.meal(recipeID: recipe.id)) {
                        roundLabel("checkmark", isFilled: true)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Finish and see your meal")
                } else {
                    roundButton("Next step", icon: "chevron.right") { move(by: 1) }
                }
            }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 14)
        .background(Color.card.ignoresSafeArea())
    }

    private var runningTimer: some View {
        HStack {
            Image(systemName: "timer").accessibilityHidden(true)
            Text(timer.clock).font(.title2.bold().monospacedDigit())
            Text(timer.label).font(.subheadline).lineLimit(1)
            Spacer()
            Button("Stop") { timer.stop() }.font(.headline)
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(Color.orange)
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    private var handsFreeButton: some View {
        Button {
            if voice.isOn {
                voice.turnOff()
            } else {
                voice.turnOn(reading: steps[index].spokenText)
            }
        } label: {
            Label(voice.isOn ? "Hands-Free On" : "Hands-Free",
                  systemImage: voice.isOn ? "waveform" : "mic.fill")
                .font(.headline)
                .foregroundStyle(voice.isOn ? Color.white : Color.primary)
                .padding(.horizontal, 20)
                .frame(minHeight: 56)
                .background(voice.isOn ? Color.green : Color.gray.opacity(0.2))
                .clipShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityHint("Reads each step aloud and listens for commands")
    }

    private func roundButton(
        _ title: String, icon: String, action: @escaping () -> Void
    ) -> some View {
        Button(action: action) { roundLabel(icon, isFilled: false) }
            .buttonStyle(.plain)
            .accessibilityLabel(title)
    }

    private func roundLabel(_ icon: String, isFilled: Bool) -> some View {
        Image(systemName: icon)
            .font(.title2.bold())
            .foregroundStyle(isFilled ? Color.white : Color.orange)
            .frame(width: 60, height: 60)
            .background(isFilled ? Color.green : Color.orange.opacity(0.15))
            .clipShape(Circle())
    }

    private var status: String {
        if !voice.isOn { return "Messy hands? Turn on Hands-Free." }
        if voice.isSpeaking { return "Reading…" }
        if voice.isListening {
            return "Listening. Say “next”, “back”, “repeat”, “start timer” or “stop timer”."
        }
        return voice.cannotListen
            ? "Can't hear you right now. Use the arrows to change step."
            : "Getting ready…"
    }

    // MARK: Actions

    private func move(by amount: Int) {
        let new = index + amount
        guard steps.indices.contains(new) else { return }
        withAnimation { index = new }
    }

    private func tapTimer(_ item: StepTimer) {
        if timer.isRunning {
            pendingTimer = item
        } else {
            start(item)
        }
    }

    private func start(_ item: StepTimer) {
        timer.stop()
        timer.start(seconds: item.seconds, label: "\(recipe.name) step \(index + 1)",
                    alertsOn: userData.timerAlertsOn)
    }

    private func handle(_ command: VoiceCommand) {
        switch command {
        case .next:
            if isLastStep {
                voice.speak("That was the last step. Enjoy your \(recipe.name)!")
            } else {
                move(by: 1)
            }
        case .back:
            if index == 0 {
                voice.speak("This is the first step.")
            } else {
                move(by: -1)
            }
        case .repeatStep:
            voice.speak(steps[index].spokenText)
        case .startTimer:
            if timer.isRunning {
                voice.speak("A timer is already running. Say stop timer first.")
            } else if let item = steps[index].timers.first {
                start(item)
                voice.speak("Timer started.")
            } else {
                voice.speak("This step has no timer.")
            }
        case .stopTimer:
            voice.speak(timer.isRunning ? "Timer stopped." : "No timer is running.")
            timer.stop()
        }
    }
}

private struct IngredientsSheet: View {
    let recipe: Recipe
    let serving: Serving
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                if serving.ingredients.isEmpty {
                    Text("The ingredient list for this dish hasn't been added yet.")
                }
                ForEach(serving.ingredients, id: \.self) { group in
                    Section(group.title ?? "Ingredients") {
                        ForEach(group.items, id: \.self) { Text($0) }
                    }
                }
            }
            .navigationTitle("Ingredients")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
        .presentationDetents([.medium, .large])
    }
}

struct FinishedMealView: View {
    let recipe: Recipe
    @Environment(AppRouter.self) private var router
    @Environment(UserData.self) private var userData
    @State private var scene: SCNScene?

    var body: some View {
        VStack(spacing: 30) {
            Text("Here's Your Meal!").font(.largeTitle.bold())
            Spacer()
            if let scene {
                SceneView(scene: scene, options: [.allowsCameraControl, .autoenablesDefaultLighting])
                    .frame(width: 280, height: 280)
                    .clipShape(RoundedRectangle(cornerRadius: 20))
                    .shadow(radius: 10)
                    .accessibilityLabel("3D model of \(recipe.name)")
                Text("Drag to look around").foregroundStyle(.secondary)
            } else {
                // Dishes without a 3D model show their photo.
                RecipeImage(recipe: recipe)
                    .clipShape(RoundedRectangle(cornerRadius: 20))
                    .shadow(radius: 10)
                    .accessibilityLabel(recipe.name)
            }
            Spacer()
            rating
            Button("Back to Menu") { router.goHome() }
                .buttonStyle(PrimaryButtonStyle())
        }
        .padding()
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .cookKingPage()
        .onAppear {
            if scene == nil, let file = recipe.modelFile { scene = SCNScene(named: file) }
        }
    }
    /// Asked after cooking, when the cook knows how it went.
    private var rating: some View {
        let stars = userData.ratings[recipe.id] ?? 0
        return VStack(spacing: 10) {
            Text(stars == 0 ? "How did it turn out?" : "Thanks for rating!")
                .font(.headline)
            HStack(spacing: 4) {
                ForEach(1...5, id: \.self) { star in
                    Button {
                        withAnimation(.snappy) { userData.rate(recipe, stars: star) }
                    } label: {
                        Image(systemName: star <= stars ? "star.fill" : "star")
                            .font(.title)
                            .foregroundStyle(.orange)
                            .frame(width: 48, height: 48)
                    }
                    .accessibilityLabel(star == 1 ? "1 star" : "\(star) stars")
                    .accessibilityAddTraits(star == stars ? .isSelected : [])
                }
            }
        }
        .frame(maxWidth: .infinity)
        .padding()
        .cardStyle()
    }
}
