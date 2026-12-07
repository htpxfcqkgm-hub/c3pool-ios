import SwiftUI

// MARK: - 折线图（算力走势）

struct TrendChart: View {
    let values: [Double]
    var color: Color = Theme.accent
    var showFill: Bool = true
    var lineWidth: CGFloat = 2

    var body: some View {
        GeometryReader { geo in
            let pts = points(size: geo.size)
            ZStack {
                if showFill, pts.count > 1 {
                    fillPath(pts, size: geo.size)
                        .fill(
                            LinearGradient(
                                colors: [color.opacity(0.32), color.opacity(0.0)],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                }
                if pts.count > 1 {
                    linePath(pts)
                        .stroke(color, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round, lineJoin: .round))
                }
            }
        }
    }

    private func points(size: CGSize) -> [CGPoint] {
        guard values.count > 1, size.width > 1, size.height > 1 else { return [] }
        // 接口偶发 null/NaN，直接喂给 CoreGraphics 会让 SwiftUI 崩在 frame/绘制上
        let clean = values.map { $0.isFinite ? $0 : 0 }
        let minV = clean.min() ?? 0
        let maxV = clean.max() ?? 1
        let span = maxV - minV
        let inset = lineWidth
        return clean.enumerated().map { item in
            let idx = item.offset
            let v = item.element
            let x = size.width * CGFloat(idx) / CGFloat(values.count - 1)
            let ratio = span > 0 ? (v - minV) / span : 0.5
            let r = ratio.isFinite ? ratio : 0.5
            let y = size.height - inset - (size.height - inset * 2) * CGFloat(r)
            return CGPoint(x: x.isFinite ? x : 0, y: y.isFinite ? y : size.height - inset)
        }
    }

    private func linePath(_ pts: [CGPoint]) -> Path {
        var p = Path()
        guard let first = pts.first else { return p }
        p.move(to: first)
        for pt in pts.dropFirst() { p.addLine(to: pt) }
        return p
    }

    private func fillPath(_ pts: [CGPoint], size: CGSize) -> Path {
        var p = Path()
        guard let first = pts.first, let last = pts.last else { return p }
        p.move(to: CGPoint(x: first.x, y: size.height))
        p.addLine(to: first)
        for pt in pts.dropFirst() { p.addLine(to: pt) }
        p.addLine(to: CGPoint(x: last.x, y: size.height))
        p.closeSubpath()
        return p
    }
}

// MARK: - 柱状图（每日收益）

struct ColumnChart: View {
    let values: [Double]
    var color: Color = Theme.accent
    var highlightLast: Bool = true

    var body: some View {
        GeometryReader { geo in
            let clean = values.map { $0.isFinite && $0 > 0 ? $0 : 0 }
            let maxV = max(clean.max() ?? 0, 0.000000001)
            let usable = geo.size.height.isFinite ? max(geo.size.height - 2, 0) : 0
            HStack(alignment: .bottom, spacing: 2) {
                ForEach(Array(clean.indices), id: \.self) { i in
                    let v = clean[i]
                    let isLast = highlightLast && i == clean.count - 1
                    RoundedRectangle(cornerRadius: 2, style: .continuous)
                        .fill(v > 0 ? color.opacity(isLast ? 1.0 : 0.55) : Theme.stroke)
                        .frame(height: max(2, usable * CGFloat(min(v / maxV, 1))))
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
        }
    }
}

// MARK: - 极简刻度轴

struct AxisLabels: View {
    let leading: String
    let trailing: String

    var body: some View {
        HStack {
            Text(leading)
            Spacer()
            Text(trailing)
        }
        .font(.system(size: 10.5))
        .foregroundColor(Theme.text3)
    }
}
