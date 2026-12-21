import SceneKit
import SwiftUI

struct CookView: View {
    let recipe: Recipe
    let serving: Serving
    @State private var step = 0

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                header

                Image(recipe.image)
                    .resizable()
                    .scaledToFit()
                    .clipShape(RoundedRectangle(cornerRadius: 15))
                    .accessibilityHidden(true)

                HStack {
                    Text("Steps to Cook").font(.title2.bold())
                    Spacer()
                    NavigationLink(value: Route.timer(label: recipe.name)) {
                        Label("Smart Timer", systemImage: "timer")
                    }
                }

                stepCard

                HStack {
                    Button("Previous") { withAnimation { step -= 1 } }
                        .disabled(step == 0)
                    Button("Next") { withAnimation { step += 1 } }
                        .disabled(step == serving.method.count - 1)
                }
                .buttonStyle(PrimaryButtonStyle())

                Image("table")
                    .resizable()
                    .scaledToFit()
                    .clipShape(RoundedRectangle(cornerRadius: 15))
                    .accessibilityHidden(true)

                NavigationLink(value: Route.meal(recipeID: recipe.id)) {
                    Text("See Your Meal")
                }
                .buttonStyle(PrimaryButtonStyle())
            }
            .padding()
        }
        .cookKingPage()
        // Keeps the screen on while the user has messy hands.
        .onAppear { UIApplication.shared.isIdleTimerDisabled = true }
        .onDisappear { UIApplication.shared.isIdleTimerDisabled = false }
    }

    private var header: some View {
        HStack {
            VStack(alignment: .leading, spacing: 5) {
                Text("LET'S COOK!").font(.title.bold())
                Text(recipe.name).font(.subheadline)
            }
            Spacer()
            if let pax = serving.pax {
                Label("\(pax)", systemImage: "person.fill")
                    .font(.title2.bold())
                    .accessibilityLabel(pax == 1 ? "For 1 person" : "For \(pax) people")
            }
        }
        .foregroundStyle(.white)
        .padding()
        .background(LinearGradient(
            colors: [.orange, .orange.opacity(0.8)],
            startPoint: .topLeading, endPoint: .bottomTrailing))
        .clipShape(RoundedRectangle(cornerRadius: 15))
    }

    private var stepCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Step \(step + 1) of \(serving.method.count)")
                .font(.headline)
                .foregroundStyle(.white)
                .padding(.vertical, 5)
                .padding(.horizontal, 10)
                .background(Color.orange)
                .clipShape(RoundedRectangle(cornerRadius: 8))
            Text(serving.method[step])
        }
        .frame(maxWidth: .infinity, minHeight: 130, alignment: .topLeading)
        .padding()
        .cardStyle()
    }
}

struct FinishedMealView: View {
    let recipe: Recipe
    @Environment(AppRouter.self) private var router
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
                Image(recipe.image)
                    .resizable()
                    .scaledToFit()
                    .clipShape(RoundedRectangle(cornerRadius: 20))
                    .shadow(radius: 10)
                    .accessibilityLabel(recipe.name)
            }
            Spacer()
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
}
