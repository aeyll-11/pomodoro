import SwiftUI
import AppKit

struct AnimatedImageView: NSViewRepresentable {
    let url: URL
    let size: CGFloat

    func makeNSView(context: Context) -> NSView {
        let container = NSView(frame: NSRect(x: 0, y: 0, width: size, height: size))
        container.wantsLayer = true
        container.layer?.masksToBounds = true
        container.layer?.cornerRadius = 6

        let imageView = NSImageView(frame: container.bounds)
        imageView.imageScaling = .scaleProportionallyUpOrDown
        imageView.animates = true
        imageView.canDrawSubviewsIntoLayer = true
        imageView.autoresizingMask = [.width, .height]

        container.addSubview(imageView)

        // Fixed size constraints
        container.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            container.widthAnchor.constraint(equalToConstant: size),
            container.heightAnchor.constraint(equalToConstant: size),
        ])

        return container
    }

    func updateNSView(_ container: NSView, context: Context) {
        guard let imageView = container.subviews.first as? NSImageView else { return }
        imageView.image = NSImage(contentsOf: url)
        imageView.animates = true
    }
}

struct FloatingWidgetView: View {
    @Bindable var timer: TimerManager
    var settings: SettingsManager
    var tasks: TaskManager
    @State private var isPulsing = false

    private var widgetImageURL: URL? {
        guard let path = settings.widgetImagePath else { return nil }
        let url = URL(fileURLWithPath: path)
        guard FileManager.default.fileExists(atPath: path) else { return nil }
        return url
    }

    private var isGif: Bool {
        widgetImageURL?.pathExtension.lowercased() == "gif"
    }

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
                if let widgetTask = tasks.activeTasks.first {
                    Text(widgetTask.title)
                        .font(.system(size: 9))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .truncationMode(.tail)
                        .frame(maxWidth: 90, alignment: .leading)
                        .id(widgetTask.id)
                        .transition(.opacity.combined(with: .move(edge: .top)))
                }
                Text(timer.phase.label)
                    .font(.system(size: 10))
                    .foregroundStyle(timer.phase.color)
                    .textCase(.uppercase)
            }
            .animation(.snappy, value: tasks.activeTasks.first?.id)

            // Custom image
            if let imageURL = widgetImageURL {
                if isGif {
                    AnimatedImageView(url: imageURL, size: 36)
                        .frame(width: 36, height: 36)
                } else {
                    Image(nsImage: NSImage(contentsOf: imageURL) ?? NSImage())
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                        .frame(width: 36, height: 36)
                        .clipShape(RoundedRectangle(cornerRadius: 6))
                }
            }

            Spacer()
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .frame(width: widgetImageURL != nil ? 250 : 200, height: 78)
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
