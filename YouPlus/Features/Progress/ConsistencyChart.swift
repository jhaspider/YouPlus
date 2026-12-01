import SwiftUI
import Charts

/// SPEC §4 "Progress" · design `13-progress.dc.html`.
///
/// Line chart of daily consistency over the current window, with a soft Did-
/// tinted fill underneath. Days with nothing due contribute `nil`, which Swift
/// Charts breaks the line across. The latest day gets a filled marker on the
/// right, echoing the SVG spec.
struct ConsistencyChart: View {
    /// Oldest-first consistency per day (0…100) or nil for a day with nothing due.
    let series: [Int?]

    private var points: [Point] {
        series.enumerated().compactMap { index, value in
            guard let v = value else { return nil }
            return Point(day: index, percent: v)
        }
    }

    var body: some View {
        Chart {
            ForEach(points) { point in
                AreaMark(
                    x: .value("Day", point.day),
                    y: .value("Consistency", point.percent)
                )
                .foregroundStyle(Color.did.opacity(0.08))
                .interpolationMethod(.linear)
            }
            ForEach(points) { point in
                LineMark(
                    x: .value("Day", point.day),
                    y: .value("Consistency", point.percent)
                )
                .foregroundStyle(Color.did)
                .lineStyle(StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round))
                .interpolationMethod(.linear)
            }
            if let last = points.last {
                PointMark(
                    x: .value("Day", last.day),
                    y: .value("Consistency", last.percent)
                )
                .foregroundStyle(Color.did)
                .symbolSize(60)
            }
        }
        .chartXAxis(.hidden)
        .chartYAxis(.hidden)
        .chartYScale(domain: 0...100)
        .chartXScale(domain: 0...Double(max(series.count - 1, 1)))
        .chartPlotStyle { plot in
            plot.frame(height: 104)
        }
        .accessibilityLabel("Daily consistency")
        .accessibilityValue(summaryLabel)
    }

    private var summaryLabel: String {
        guard let first = points.first?.percent, let last = points.last?.percent else {
            return "No data yet"
        }
        return "From \(first)% to \(last)% across \(points.count) days"
    }

    private struct Point: Identifiable {
        let day: Int
        let percent: Int
        var id: Int { day }
    }
}

#if DEBUG
#Preview("Dark") {
    let s: [Int?] = [40, 50, nil, 60, 55, 70, 65, 80, 75, 85, 90, 80, 85, 95]
    return ConsistencyChart(series: s)
        .padding()
        .background(Color.appBackground)
        .preferredColorScheme(.dark)
}

#Preview("Light") {
    let s: [Int?] = [40, 50, nil, 60, 55, 70, 65, 80, 75, 85, 90, 80, 85, 95]
    return ConsistencyChart(series: s)
        .padding()
        .background(Color.appBackground)
        .preferredColorScheme(.light)
}
#endif
