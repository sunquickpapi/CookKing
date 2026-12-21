import SwiftUI

struct TimerView: View {
    let label: String
    @Environment(CookingTimer.self) private var timer
    @Environment(UserData.self) private var userData
    @State private var hours = 0
    @State private var minutes = 10
    @State private var seconds = 0

    private var chosenSeconds: Int { hours * 3600 + minutes * 60 + seconds }

    var body: some View {
        VStack(spacing: 30) {
            Text("Cook King Timer").font(.largeTitle.bold())

            if timer.isRunning {
                Text(timer.label).font(.title3)
                Text(timer.clock)
                    .font(.system(size: 60, weight: .medium).monospacedDigit())
                    .contentTransition(.numericText())
                Button("Stop") { timer.stop() }
                    .buttonStyle(PrimaryButtonStyle(color: .red))
            } else {
                HStack(spacing: 0) {
                    wheel("Hours", value: $hours, range: 0..<24)
                    wheel("Minutes", value: $minutes, range: 0..<60)
                    wheel("Seconds", value: $seconds, range: 0..<60)
                }
                Button("Start") {
                    timer.start(seconds: chosenSeconds, label: label,
                                alertsOn: userData.timerAlertsOn)
                }
                .buttonStyle(PrimaryButtonStyle())
                .disabled(chosenSeconds == 0)
            }
            Spacer()
        }
        .padding()
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .foregroundStyle(.white)
        .background(Color.black.ignoresSafeArea())
        .environment(\.colorScheme, .dark)
        .navigationBarTitleDisplayMode(.inline)
        .toolbarColorScheme(.dark, for: .navigationBar)
    }

    private func wheel(_ title: String, value: Binding<Int>, range: Range<Int>) -> some View {
        VStack {
            Text(title).font(.headline)
            Picker(title, selection: value) {
                ForEach(range, id: \.self) { Text("\($0)").tag($0) }
            }
            .pickerStyle(.wheel)
        }
    }
}
