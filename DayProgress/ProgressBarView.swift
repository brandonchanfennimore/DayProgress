import SwiftUI

// MARK: - Progress Bar View

struct ProgressBarView: View {
    let progress: DayProgress
    let displayMode: DisplayMode
    let color: Color
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        let color = readableAccent(color, for: colorScheme) // light colors stay visible on white
        VStack(alignment: .leading, spacing: 6) {
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 8)
                        .fill(progressTrackColor(for: color))
                    Rectangle()
                        .fill(color)
                        .frame(width: geo.size.width * CGFloat(progress.percentage))
                }
                .clipShape(RoundedRectangle(cornerRadius: 8))
            }
            .frame(height: 20)

            HStack {
                if displayMode == .percentageOnly || displayMode == .both {
                    Text(progress.percentageText)
                        .font(.paperMono(.body, weight: .semibold))
                }
                Spacer()
                if displayMode == .timeRemaining || displayMode == .both {
                    Text(progress.timeRemainingText)
                        .font(.paperMono(.body))
                        .foregroundColor(.secondary)
                }
            }
        }
    }
}

