import SwiftUI

struct FloatingWidgetView: View {
    @Bindable var timer: TimerManager
    @State private var isPulsing = false

    var body: some View {
        HStack(spacing: 12) {
            // Progress ring
            ZStack {
                Circle()
                    .stroke(timer.phase.color.opacity(0.2), lineWidth: 3)
                Circle()
                    .trim(from: 0, to: timer.progress)
                    .stroke(timer.phase.color, style: StrokeStyle(lineWidth: 3, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .animation(.linear(duration: 1), value: timer.progress)
            }
            .frame(width: 36, height: 36)

            // Time + Phase
            VStack(alignment: .leading, spacing: 2) {
                Text(TimeFormatting.format(seconds: timer.remainingSeconds))
                    .font(.system(size: 18, weight: .medium, design: .monospaced))
                    .foregroundStyle(.primary)
                Text(timer.phase.label)
                    .font(.system(size: 10))
                    .foregroundStyle(timer.phase.color)
                    .textCase(.uppercase)
            }

            Spacer()
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .frame(width: 200, height: 60)
        .background {
            RoundedRectangle(cornerRadius: 30)
                .fill(.ultraThinMaterial)
                .opacity(isPulsing ? 0.9 : 1.0)
        }
        .clipShape(RoundedRectangle(cornerRadius: 30))
        .onTapGesture {
            if timer.isRunning {
                timer.pause()
            } else if timer.phase != .idle {
                timer.resume()
            } else {
                timer.start()
            }
        }
        .contextMenu {
            if timer.phase == .idle {
                Button("Start") { timer.start() }
            } else {
                if timer.isRunning {
                    Button("Pause") { timer.pause() }
                } else {
                    Button("Resume") { timer.resume() }
                }
                Button("Skip") { timer.skip() }
                Divider()
                Button("Reset") { timer.reset() }
            }
        }
        .onChange(of: timer.phase) { _, _ in
            withAnimation(.easeInOut(duration: 0.3).repeatCount(3, autoreverses: true)) {
                isPulsing = true
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 1) {
                isPulsing = false
            }
        }
    }
}
