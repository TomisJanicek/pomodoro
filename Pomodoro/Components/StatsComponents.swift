import SwiftUI
import Charts

struct StatCard: View {
    let title: String
    let value: String
    let systemImage: String
    let tint: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Image(systemName: systemImage)
                .font(.title3.weight(.semibold))
                .foregroundStyle(tint)
                .frame(width: 40, height: 40)
                .background(tint.opacity(0.14), in: .circle)
            Text(value)
                .font(.title2.weight(.bold))
                .contentTransition(.numericText())
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Text(title)
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
        .card(padding: 16)
        .accessibilityElement(children: .combine)
    }
}

/// Today's harvest – progress towards the daily goal shown as a basket of tomatoes.
struct TodayHarvestCard: View {
    let count: Int
    let goal: Int
    let progress: Double
    let headline: String

    private var slots: Int { max(goal, count) }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .center) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Dnešní sklizeň")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.secondary)
                    HStack(alignment: .firstTextBaseline, spacing: 4) {
                        Text("\(count)")
                            .font(.system(size: 48, weight: .heavy, design: .rounded))
                            .foregroundStyle(Theme.tomato)
                            .contentTransition(.numericText())
                        Text("/ \(goal)")
                            .font(.title2.weight(.semibold))
                            .foregroundStyle(.secondary)
                    }
                }
                Spacer()
                Gauge(value: progress) {
                    Image(systemName: "basket.fill")
                } currentValueLabel: {
                    Text("\(Int(progress * 100)) %")
                        .font(.caption.weight(.bold))
                }
                .gaugeStyle(.accessoryCircularCapacity)
                .tint(progress >= 1 ? Theme.leaf : Theme.tomato)
                .scaleEffect(1.2)
            }

            LazyVGrid(columns: [GridItem(.adaptive(minimum: 30, maximum: 36), spacing: 8)], spacing: 8) {
                ForEach(0..<slots, id: \.self) { index in
                    TomatoView(color: index < count ? Theme.tomato : Theme.unripe)
                        .frame(width: 30, height: 30)
                        .opacity(index < count ? 1 : 0.28)
                }
            }

            Text(headline)
                .font(.callout.weight(.medium))
                .foregroundStyle(progress >= 1 ? Theme.leafDeep : .primary)
        }
        .card()
    }
}

struct WeeklyHarvestChart: View {
    let data: [DailyHarvest]
    let goal: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Posledních 7 dní", systemImage: "chart.bar.fill")
                .font(.headline)
                .foregroundStyle(Theme.tomatoDeep)

            Chart {
                ForEach(data) { day in
                    BarMark(
                        x: .value("Den", day.date, unit: .day),
                        y: .value("Rajčata", day.count)
                    )
                    .foregroundStyle(
                        day.count >= goal ? Theme.leaf.gradient : Theme.tomato.gradient
                    )
                    .cornerRadius(8)
                }
                RuleMark(y: .value("Cíl", goal))
                    .lineStyle(StrokeStyle(lineWidth: 1.5, dash: [5, 4]))
                    .foregroundStyle(Theme.leaf)
                    .annotation(position: .top, alignment: .leading) {
                        Text("cíl")
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(Theme.leaf)
                    }
            }
            .chartXAxis {
                AxisMarks(values: .stride(by: .day)) { _ in
                    AxisValueLabel(format: .dateTime.weekday(.abbreviated), centered: true)
                }
            }
            .chartYAxis {
                AxisMarks(position: .leading) { _ in
                    AxisGridLine().foregroundStyle(.quaternary)
                    AxisValueLabel()
                }
            }
            .frame(height: 180)
        }
        .card()
    }
}

struct SessionRow: View {
    let session: FocusSession
    var topicName: String? = nil

    var body: some View {
        HStack(spacing: 12) {
            TomatoView()
                .frame(width: 34, height: 34)
            VStack(alignment: .leading, spacing: 2) {
                Text(session.presetName)
                    .font(.subheadline.weight(.semibold))
                HStack(spacing: 4) {
                    Text(session.endDate, format: .relative(presentation: .named))
                    if let topicName {
                        Text("·")
                        Text(topicName).foregroundStyle(Theme.leafDeep)
                    }
                }
                .font(.caption)
                .foregroundStyle(.secondary)
            }
            Spacer()
            Text(DurationText.minutes(session.minutes))
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Theme.tomato)
        }
        .accessibilityElement(children: .combine)
    }
}
