import SwiftUI
import UIKit
import QuartzCore

@MainActor
struct AnimatedProgressBar: UIViewRepresentable {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let progress: Double

    func makeUIView(context: Context) -> ProgressBarView {
        let view = ProgressBarView(frame: .zero)
        view.setProgress(progress, animated: false)
        return view
    }

    func updateUIView(_ uiView: ProgressBarView, context: Context) {
        uiView.setProgress(progress, animated: !reduceMotion)
    }
}

@MainActor
final class ProgressBarView: UIView {
    private let trackLayer = CAShapeLayer()
    private let fillLayer = CAShapeLayer()
    private let animationKey = "progressStroke"
    private var progress: CGFloat = 0

    override init(frame: CGRect) {
        super.init(frame: frame)
        isUserInteractionEnabled = false
        isAccessibilityElement = false
        backgroundColor = .clear
        configure(trackLayer, color: UIColor(AppTheme.secondary).withAlphaComponent(0.22))
        configure(fillLayer, color: UIColor(AppTheme.accent))
        fillLayer.strokeEnd = 0
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        let thickness = min(8, bounds.height)
        let inset = thickness / 2
        let path = UIBezierPath()
        if thickness > 0, bounds.width > thickness {
            path.move(to: CGPoint(x: inset, y: bounds.midY))
            path.addLine(to: CGPoint(x: bounds.width - inset, y: bounds.midY))
        }
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        for shape in [trackLayer, fillLayer] {
            shape.frame = bounds
            shape.lineWidth = thickness
            shape.path = path.cgPath
        }
        CATransaction.commit()
    }

    func setProgress(_ value: Double, animated: Bool) {
        let target = value.isFinite ? CGFloat(min(max(value, 0), 1)) : 0
        if !animated {
            fillLayer.removeAnimation(forKey: animationKey)
        }
        guard target != progress else { return }
        let start = fillLayer.presentation()?.strokeEnd ?? fillLayer.strokeEnd
        progress = target
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        fillLayer.strokeEnd = target
        CATransaction.commit()
        if animated, window != nil, start != target {
            let animation = CABasicAnimation(keyPath: "strokeEnd")
            animation.fromValue = start
            animation.toValue = target
            animation.duration = 0.3
            animation.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
            fillLayer.add(animation, forKey: animationKey)
        } else {
            fillLayer.removeAnimation(forKey: animationKey)
        }
    }

    private func configure(_ shape: CAShapeLayer, color: UIColor) {
        shape.fillColor = UIColor.clear.cgColor
        shape.strokeColor = color.cgColor
        shape.lineCap = .round
        layer.addSublayer(shape)
    }
}
